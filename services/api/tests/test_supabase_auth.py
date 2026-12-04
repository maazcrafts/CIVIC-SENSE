import unittest
from datetime import datetime, timedelta, timezone
from uuid import uuid4

from fastapi import HTTPException
from jose import jwt

from app.core.config import settings
from app.security.supabase_auth import verify_supabase_token


class SupabaseJwtVerificationTests(unittest.IsolatedAsyncioTestCase):
    def setUp(self):
        self.original_url = settings.supabase_url
        self.original_secret = settings.supabase_jwt_secret
        self.original_jwks_url = settings.supabase_jwks_url
        settings.supabase_url = "https://civic-test.supabase.co"
        settings.supabase_jwt_secret = "test-only-secret-that-is-not-used-in-production"
        settings.supabase_jwks_url = None
        self.user_id = uuid4()

    def tearDown(self):
        settings.supabase_url = self.original_url
        settings.supabase_jwt_secret = self.original_secret
        settings.supabase_jwks_url = self.original_jwks_url

    def make_token(self, **overrides):
        now = datetime.now(timezone.utc)
        claims = {
            "sub": str(self.user_id),
            "email": "citizen@example.com",
            "role": "authenticated",
            "aud": "authenticated",
            "iss": "https://civic-test.supabase.co/auth/v1",
            "iat": int(now.timestamp()),
            "exp": int((now + timedelta(minutes=5)).timestamp()),
            "user_metadata": {
                "full_name": "Test Citizen",
                "mobile_number": "+919876543210",
            },
        }
        claims.update(overrides)
        return jwt.encode(claims, settings.supabase_jwt_secret, algorithm="HS256")

    async def test_accepts_valid_authenticated_user_token(self):
        user = await verify_supabase_token(self.make_token())
        self.assertEqual(user.id, self.user_id)
        self.assertEqual(user.email, "citizen@example.com")
        self.assertEqual(user.claims["role"], "authenticated")

    async def test_rejects_wrong_signature(self):
        token = jwt.encode(
            {
                "sub": str(self.user_id),
                "email": "citizen@example.com",
                "role": "authenticated",
                "aud": "authenticated",
                "iss": "https://civic-test.supabase.co/auth/v1",
                "exp": int((datetime.now(timezone.utc) + timedelta(minutes=5)).timestamp()),
            },
            "different-secret",
            algorithm="HS256",
        )
        with self.assertRaises(HTTPException) as error:
            await verify_supabase_token(token)
        self.assertEqual(error.exception.status_code, 401)

    async def test_rejects_expired_token(self):
        expired = int((datetime.now(timezone.utc) - timedelta(minutes=5)).timestamp())
        with self.assertRaises(HTTPException) as error:
            await verify_supabase_token(self.make_token(exp=expired))
        self.assertEqual(error.exception.status_code, 401)

    async def test_rejects_wrong_issuer(self):
        with self.assertRaises(HTTPException) as error:
            await verify_supabase_token(
                self.make_token(iss="https://attacker.example/auth/v1")
            )
        self.assertEqual(error.exception.status_code, 401)

    async def test_rejects_wrong_audience(self):
        with self.assertRaises(HTTPException) as error:
            await verify_supabase_token(self.make_token(aud="anon"))
        self.assertEqual(error.exception.status_code, 401)

    async def test_rejects_non_authenticated_role(self):
        with self.assertRaises(HTTPException) as error:
            await verify_supabase_token(self.make_token(role="anon"))
        self.assertEqual(error.exception.status_code, 401)


if __name__ == "__main__":
    unittest.main()
