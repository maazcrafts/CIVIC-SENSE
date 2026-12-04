from functools import lru_cache

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    app_name: str = "CIVIC SENSE API"
    environment: str = "development"
    auto_create_tables: bool = True
    database_url: str = "postgresql+psycopg://civic:civic@localhost:5432/civic_sense"
    redis_url: str = "redis://localhost:6379/0"
    cors_origins: str = "http://localhost:5173"
    supabase_url: str | None = None
    supabase_jwks_url: str | None = None
    # Only required for projects still using legacy HS256 JWT signing.
    # Prefer Supabase asymmetric signing keys and JWKS verification.
    supabase_jwt_secret: str | None = None

    @property
    def allowed_origins(self) -> list[str]:
        return [
            origin.strip()
            for origin in self.cors_origins.split(",")
            if origin.strip()
        ]


@lru_cache
def get_settings() -> Settings:
    return Settings()


settings = get_settings()
