import unittest
from datetime import datetime, timezone
from types import SimpleNamespace
from uuid import uuid4

from fastapi import HTTPException

from app.api.auth import get_my_profile, sync_my_profile
from app.models.profile import Profile, UserRole
from app.schemas.auth import ProfileSyncRequest
from app.security.supabase_auth import AuthenticatedUser


class _FakeExecuteResult:
    def __init__(self, row=None):
        self._row = row

    def one_or_none(self):
        return self._row


class _InMemoryAsyncSession:
    """Minimal async session double for testing profile/role sync idempotency."""

    def __init__(self):
        self.profiles: dict = {}
        self.roles: dict = {}
        self.commits = 0

    async def get(self, model, key):
        if model is Profile:
            return self.profiles.get(key)
        return None

    async def execute(self, statement):
        table_name = getattr(statement.table, "name", None) if hasattr(statement, "table") else None
        if table_name == "profiles":
            params = statement.compile().params
            user_id = params["id"]
            if user_id not in self.profiles:
                self.profiles[user_id] = Profile(
                    id=user_id,
                    email=params["email"],
                    full_name=params["full_name"],
                    mobile_number=params["mobile_number"],
                    avatar_key=None,
                    created_at=datetime.now(timezone.utc),
                    updated_at=datetime.now(timezone.utc),
                )
            return _FakeExecuteResult()

        if table_name == "user_roles":
            params = statement.compile().params
            user_id = params["user_id"]
            if user_id not in self.roles:
                self.roles[user_id] = UserRole(
                    id=uuid4(),
                    user_id=user_id,
                    role=params["role"],
                    created_at=datetime.now(timezone.utc),
                )
            return _FakeExecuteResult()

        # SELECT(Profile, UserRole.role).join(UserRole).where(Profile.id == user_id)
        for uid, profile in self.profiles.items():
            role_row = self.roles.get(uid)
            if role_row is not None:
                return _FakeExecuteResult((profile, role_row.role))
        return _FakeExecuteResult(None)

    async def commit(self):
        self.commits += 1


class ProfileSyncTests(unittest.IsolatedAsyncioTestCase):
    def make_user(self, *, full_name="Asha Citizen", mobile_number="+919876543210"):
        uid = uuid4()
        metadata = {}
        if full_name is not None:
            metadata["full_name"] = full_name
        if mobile_number is not None:
            metadata["mobile_number"] = mobile_number
        return AuthenticatedUser(
            id=uid,
            email="citizen@gmail.com",
            claims={"sub": str(uid), "email": "citizen@gmail.com", "user_metadata": metadata},
        )

    async def test_sync_creates_profile_and_citizen_role_idempotently(self):
        db = _InMemoryAsyncSession()
        user = self.make_user()

        first = await sync_my_profile(payload=None, user=user, db=db)
        second = await sync_my_profile(payload=None, user=user, db=db)

        self.assertEqual(first.id, user.id)
        self.assertEqual(first.email, "citizen@gmail.com")
        self.assertEqual(first.full_name, "Asha Citizen")
        self.assertEqual(first.mobile_number, "+919876543210")
        self.assertEqual(first.role, "citizen")
        self.assertEqual(second.id, first.id)
        self.assertEqual(len(db.profiles), 1)
        self.assertEqual(len(db.roles), 1)

    async def test_get_my_profile_retrieves_existing_profile(self):
        db = _InMemoryAsyncSession()
        user = self.make_user()
        await sync_my_profile(payload=None, user=user, db=db)

        fetched = await get_my_profile(user=user, db=db)
        self.assertEqual(fetched.id, user.id)
        self.assertEqual(fetched.role, "citizen")

    async def test_sync_returns_409_when_registration_metadata_missing(self):
        db = _InMemoryAsyncSession()
        user_missing_mobile = self.make_user(mobile_number=None)

        with self.assertRaises(HTTPException) as exc:
            await sync_my_profile(payload=None, user=user_missing_mobile, db=db)
        self.assertEqual(exc.exception.status_code, 409)

        # Completing profile via payload succeeds when metadata was absent.
        completed = await sync_my_profile(
            payload=ProfileSyncRequest(full_name="Asha Citizen", mobile_number="+919876543210"),
            user=user_missing_mobile,
            db=db,
        )
        self.assertEqual(completed.role, "citizen")


if __name__ == "__main__":
    unittest.main()
