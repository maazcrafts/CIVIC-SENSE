from __future__ import annotations

import asyncio
import time
from dataclasses import dataclass
from typing import Any
from uuid import UUID

import httpx
from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from jose import JWTError, jwt

from app.core.config import settings

_bearer = HTTPBearer(auto_error=False)
_jwks_cache: dict[str, Any] | None = None
_jwks_expires_at = 0.0
_jwks_lock = asyncio.Lock()
_JWKS_TTL_SECONDS = 300


@dataclass(frozen=True)
class AuthenticatedUser:
    id: UUID
    email: str
    claims: dict[str, Any]


async def _get_jwks(*, force_refresh: bool = False) -> dict[str, Any]:
    global _jwks_cache, _jwks_expires_at

    if not settings.supabase_url:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Authentication provider is not configured.",
        )

    jwks_url = settings.supabase_jwks_url or (
        f"{settings.supabase_url.rstrip('/')}/auth/v1/.well-known/jwks.json"
    )

    async with _jwks_lock:
        if (
            not force_refresh
            and _jwks_cache is not None
            and time.monotonic() < _jwks_expires_at
        ):
            return _jwks_cache

        try:
            async with httpx.AsyncClient(timeout=5.0) as client:
                response = await client.get(jwks_url)
                response.raise_for_status()
                payload = response.json()
        except (httpx.HTTPError, ValueError) as exc:
            raise HTTPException(
                status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
                detail="Authentication provider is temporarily unavailable.",
            ) from exc

        if not isinstance(payload, dict):
            raise HTTPException(
                status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
                detail="Authentication provider returned invalid signing keys.",
            )

        keys = payload.get("keys")
        if not isinstance(keys, list):
            raise HTTPException(
                status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
                detail="Authentication provider returned invalid signing keys.",
            )

        _jwks_cache = payload
        _jwks_expires_at = time.monotonic() + _JWKS_TTL_SECONDS
        return payload


async def verify_supabase_token(token: str) -> AuthenticatedUser:
    if not settings.supabase_url:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Authentication provider is not configured.",
        )

    issuer = f"{settings.supabase_url.rstrip('/')}/auth/v1"

    try:
        header = jwt.get_unverified_header(token)
        algorithm = header.get("alg")
        if algorithm == "HS256":
            if not settings.supabase_jwt_secret:
                raise HTTPException(
                    status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
                    detail="Legacy JWT verification is not configured.",
                )
            signing_key: Any = settings.supabase_jwt_secret
        elif algorithm in {"ES256", "RS256"}:
            kid = header.get("kid")
            if not isinstance(kid, str) or not kid:
                raise JWTError("Missing signing key identifier.")

            jwks = await _get_jwks()
            signing_key = next(
                (key for key in jwks["keys"] if key.get("kid") == kid),
                None,
            )
            if signing_key is None:
                jwks = await _get_jwks(force_refresh=True)
                signing_key = next(
                    (key for key in jwks["keys"] if key.get("kid") == kid),
                    None,
                )
            if signing_key is None:
                raise JWTError("Unknown signing key.")
        else:
            raise JWTError("Unsupported JWT signing algorithm.")

        claims = jwt.decode(
            token,
            signing_key,
            algorithms=[algorithm],
            audience="authenticated",
            issuer=issuer,
            options={"verify_aud": True, "verify_iss": True},
        )

        if claims.get("role") != "authenticated":
            raise JWTError("Token is not an authenticated user session.")

        subject = UUID(str(claims["sub"]))
        email = claims.get("email")
        if not isinstance(email, str) or not email.strip():
            raise JWTError("Token does not contain a verified email identity.")

        return AuthenticatedUser(
            id=subject,
            email=email.strip().lower(),
            claims=claims,
        )
    except HTTPException:
        raise
    except (JWTError, KeyError, TypeError, ValueError) as exc:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid or expired authentication token.",
            headers={"WWW-Authenticate": "Bearer"},
        ) from exc


async def get_current_user(
    credentials: HTTPAuthorizationCredentials | None = Depends(_bearer),
) -> AuthenticatedUser:
    if credentials is None or credentials.scheme.lower() != "bearer":
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Authentication is required.",
            headers={"WWW-Authenticate": "Bearer"},
        )
    return await verify_supabase_token(credentials.credentials)
