# CIVIC SENSE authentication setup

This repository implements passwordless email OTP authentication for the citizen app.

## Authentication contract

- Registration requires full name, email address, and an Indian mobile number.
- The mobile number is stored in E.164 format (for example, `+919876543210`).
- The mobile number is profile information only. It is not verified and is never sent an SMS.
- Supabase Auth sends and verifies the six-digit email OTP.
- Login also uses email OTP. There are no passwords, SMS codes, or Google sign-in paths.
- Every new account receives the `citizen` application role.
- The client cannot choose or modify its application role.
- FastAPI verifies Supabase access-token signatures, issuer, audience, expiry, and authenticated role.
- The Supabase access/refresh session is stored using Android Keystore or iOS Keychain through `flutter_secure_storage`.

## 1. Configure Supabase Auth

Create a Supabase project and record:

- Project URL.
- Publishable key or legacy anon key.

Do not use the service-role/secret key in Flutter, a `VITE_*` variable, or any other public client configuration.

In Supabase Dashboard:

1. Open **Authentication → Providers → Email** and enable email authentication.
2. Use email OTP for sign-in. The app calls `signInWithOtp` and verifies with `OtpType.email`.
3. Set the OTP length to six digits and choose a suitable expiry.
4. In the email template used for OTP sign-in, render the token using `{{ .Token }}`. Do not configure the app around a magic-link-only template.
5. Configure a production SMTP provider before inviting real users. Verify the sender domain and its SPF/DKIM records; publish DMARC according to the mail provider's guidance.
6. Keep Supabase Auth rate limits enabled. The mobile UI adds a resend cooldown, but the provider's server-side rate limits are the security boundary.
7. Do not configure phone/SMS authentication for this flow.

The Supabase default email sender is suitable only for limited testing and may be rate-limited. A real delivery test is not complete until the project's SMTP and email template are configured.

## 2. Apply the Supabase database migration

Apply `supabase/migrations/202612040001_auth_profiles.sql` to the Supabase project's PostgreSQL database using the Supabase SQL Editor or your linked Supabase CLI workflow.

The migration creates:

- `public.profiles`, linked to `auth.users`.
- `public.user_roles`, with the allowed roles constrained to citizen, department staff, and super-admin.
- An Auth trigger that creates the profile and grants only the citizen role.
- An email-change trigger to keep the profile email synchronized.
- RLS policies that let users read/update their own profile and read their own role.
- No client-side policy for granting or changing roles.

The trigger requires `full_name` and a valid E.164 `mobile_number` in Supabase Auth user metadata. The Flutter registration flow sends both values.

### Local PostgreSQL development

The Docker Compose development database does not contain Supabase's `auth.users` schema.

For a clean local development database, the existing development-only SQLAlchemy bootstrap creates the complaint, profile, and role tables when `ENVIRONMENT=development` and `AUTO_CREATE_TABLES=true` (the value in the root `.env.example`). This is the simplest local path.

If you have an existing local database where the complaint table already exists but the new profile/role tables do not, set `AUTO_CREATE_TABLES=false` and apply the Alembic auth migration:

```bash
cd services/api
alembic upgrade head
```

Do not run that Alembic migration after the development bootstrap has already created `profiles` and `user_roles`. Do not apply both the Alembic and Supabase table-creation migrations to the same database. For the hosted Supabase database, use the Supabase SQL migration above. In production, set `ENVIRONMENT=production` and `AUTO_CREATE_TABLES=false`.

## 3. Configure FastAPI

Set these server-side variables in the API environment:

```env
ENVIRONMENT=production
AUTO_CREATE_TABLES=false
DATABASE_URL=postgresql+psycopg://<user>:<password>@<host>:5432/<database>
SUPABASE_URL=https://<project-ref>.supabase.co
SUPABASE_JWKS_URL=https://<project-ref>.supabase.co/auth/v1/.well-known/jwks.json
SUPABASE_JWT_SECRET=
```

The JWKS URL is derived from `SUPABASE_URL` when `SUPABASE_JWKS_URL` is omitted. Prefer Supabase asymmetric JWT signing keys (ES256/RS256). `SUPABASE_JWT_SECRET` is only for legacy HS256 projects and should not be populated when asymmetric signing is used.

The backend database must point to the same Supabase PostgreSQL project in production so the Auth trigger-created profiles and application queries use the same records. Use the SQLAlchemy `postgresql+psycopg://` driver prefix shown above (the API uses psycopg v3); do not paste a plain `postgresql://` URI unchanged. The standalone local Docker database is supported for development.

Do not log bearer tokens or place database credentials, signing secrets, or service-role keys in client applications.

## 4. Run the Flutter app

From `apps/mobile`:

```bash
flutter pub get
flutter run \
  --dart-define=SUPABASE_URL=https://<project-ref>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<publishable-or-anon-key> \
  --dart-define=API_BASE_URL=http://<computer-lan-ip>:8000
```

Use a reachable LAN address for a physical phone. `localhost` on the phone refers to the phone itself, not the development computer. For production, use an HTTPS API URL.

Only the Supabase publishable/anon key belongs in the Flutter app. It is not a secret; database access is controlled by RLS. Never pass a service-role key to `--dart-define`.

## 5. API contract

All endpoints below require a valid Supabase access token except `GET /health`.

| Method | Endpoint | Purpose |
|---|---|---|
| `GET` | `/health` | API health |
| `GET` | `/api/v1/me` | Read the authenticated user's profile and application role |
| `POST` | `/api/v1/me/sync` | Idempotently create a local app profile after verified login |
| `POST` | `/api/v1/complaints` | Create a complaint as the authenticated citizen |
| `GET` | `/api/v1/complaints/{tracking_code}` | Retrieve only the authenticated citizen's complaint |

The app sends `Authorization: Bearer <supabase-access-token>`. FastAPI validates the JWT and derives the user ID from its signed `sub` claim. It does not accept a user ID or role from the request body.

`POST /api/v1/me/sync` reads the signed `user_metadata` claim only when creating a missing profile. It never reads a role from user metadata and never upgrades a user's role. The database trigger creates the profile and citizen role on the hosted Supabase database; the sync endpoint is idempotent and also supports the standalone local development database.

## 6. End-to-end verification

Before calling authentication ready, verify all of the following with a real Supabase project and a real inbox:

- [ ] Registration accepts full name, valid Indian mobile number, and email.
- [ ] Registration sends a real six-digit email OTP.
- [ ] The mobile number does not trigger an SMS request.
- [ ] Correct OTP creates/authenticates the user.
- [ ] Incorrect and expired OTPs are rejected.
- [ ] Resend works and provider rate limits are respected.
- [ ] The database creates one profile and one citizen role.
- [ ] Duplicate registration does not create duplicate profiles or roles.
- [ ] Existing users can request and verify a login OTP.
- [ ] Session survives app restart and is restored from secure storage.
- [ ] Logout clears the local session.
- [ ] Missing, malformed, expired, wrong-issuer, wrong-audience, and wrong-signature JWTs are rejected by FastAPI.
- [ ] A citizen cannot read another citizen's complaint by guessing its tracking code.
- [ ] Client requests cannot grant staff or super-admin roles.

A successful Flutter build alone does not prove email delivery or backend JWT verification. Those require a configured Supabase project and live end-to-end tests.
