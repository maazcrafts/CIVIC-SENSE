from sqlalchemy.engine import make_url
from sqlalchemy.ext.asyncio import async_sessionmaker, create_async_engine

from app.core.config import settings


def _async_database_url():
    """Normalize Supabase and local PostgreSQL URLs for SQLAlchemy's async engine."""
    url = make_url(settings.database_url)
    if url.drivername in {"postgresql", "postgresql+psycopg", "postgresql+psycopg2"}:
        url = url.set(drivername="postgresql+asyncpg")

    query = dict(url.query)
    sslmode = str(query.pop("sslmode", "")).lower()
    connect_args = {}
    if sslmode and sslmode != "disable":
        # Supabase pooler connections require TLS. asyncpg accepts an SSL
        # boolean/context rather than libpq's sslmode URL parameter.
        connect_args["ssl"] = True

    return url.set(query=query), connect_args


_database_url, _connect_args = _async_database_url()
engine = create_async_engine(
    _database_url,
    pool_pre_ping=True,
    connect_args=_connect_args,
)
AsyncSessionLocal = async_sessionmaker(engine, expire_on_commit=False)


async def get_db():
    async with AsyncSessionLocal() as session:
        yield session
