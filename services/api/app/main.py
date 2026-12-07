from contextlib import asynccontextmanager

from fastapi import FastAPI, HTTPException, status
from sqlalchemy import text
from sqlalchemy.exc import SQLAlchemyError
from fastapi.middleware.cors import CORSMiddleware

from app.api.auth import router as auth_router
from app.api.routes import router as complaint_router
from app.core.config import settings
from app.core.error_handlers import register_exception_handlers
from app.db.session import engine
from app.models import Base


@asynccontextmanager
async def lifespan(app: FastAPI):
    # Convenience only for local development. Shared/production databases
    # must be upgraded explicitly with Alembic.
    if settings.environment == "development" and settings.auto_create_tables:
        async with engine.begin() as connection:
            if settings.supabase_url:
                # Enable PostGIS for the location-aware database schema.
                await connection.execute(
                    text("CREATE EXTENSION IF NOT EXISTS postgis")
                )
            await connection.run_sync(Base.metadata.create_all)

            # Supabase clients use the authenticated role. The API connects
            # server-side and remains responsible for profile writes.
            if settings.supabase_url:
                await connection.execute(
                    text("ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY")
                )
                await connection.execute(
                    text("ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY")
                )
                await connection.execute(text("""
                    DO $civic$
                    BEGIN
                      IF NOT EXISTS (
                        SELECT 1 FROM pg_policies
                        WHERE schemaname = 'public'
                          AND tablename = 'profiles'
                          AND policyname = 'profiles_select_own'
                      ) THEN
                        CREATE POLICY profiles_select_own
                          ON public.profiles FOR SELECT TO authenticated
                          USING (auth.uid() = id);
                      END IF;
                      IF NOT EXISTS (
                        SELECT 1 FROM pg_policies
                        WHERE schemaname = 'public'
                          AND tablename = 'profiles'
                          AND policyname = 'profiles_update_own'
                      ) THEN
                        CREATE POLICY profiles_update_own
                          ON public.profiles FOR UPDATE TO authenticated
                          USING (auth.uid() = id)
                          WITH CHECK (auth.uid() = id);
                      END IF;
                      IF NOT EXISTS (
                        SELECT 1 FROM pg_policies
                        WHERE schemaname = 'public'
                          AND tablename = 'user_roles'
                          AND policyname = 'user_roles_select_own'
                      ) THEN
                        CREATE POLICY user_roles_select_own
                          ON public.user_roles FOR SELECT TO authenticated
                          USING (auth.uid() = user_id);
                      END IF;
                    END
                    $civic$;
                """))
    yield
    await engine.dispose()


app = FastAPI(title=settings.app_name, version="0.3.0", lifespan=lifespan)
register_exception_handlers(app)
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.allowed_origins,
    allow_credentials=True,
    allow_methods=["GET", "POST", "PATCH", "OPTIONS"],
    allow_headers=["Authorization", "Content-Type"],
)
app.include_router(auth_router, prefix="/api/v1")
app.include_router(complaint_router, prefix="/api/v1")


@app.get("/health")
async def health():
    try:
        async with engine.connect() as connection:
            await connection.execute(text("SELECT 1"))
    except SQLAlchemyError as exc:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Database connection is unavailable.",
        ) from exc

    return {
        "status": "ok",
        "service": "civic-sense-api",
        "database": "connected",
    }
