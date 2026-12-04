# CIVIC SENSE authentication

## Authentication flow

- Registration uses full name, Indian mobile number, email address, password, and confirm password.
- Supabase Auth stores and verifies the email/password credentials.
- New registrations receive a six-digit email verification code. The app verifies it with Supabase using the signup OTP type.
- Mobile number is profile information only. No SMS or phone verification is requested.
- Login uses email + password.
- Google sign-in uses Supabase OAuth. A first-time Google user is asked to provide a mobile number before the profile is created.
- Forgot password sends a Supabase recovery email; the app handles the password-recovery event and lets the user set a new password.
- Every new account receives the `citizen` role from the backend. The client cannot choose or elevate its role.
- FastAPI validates Supabase JWT signature, issuer, audience, expiry, and authenticated role.
- The Supabase session is stored with `flutter_secure_storage` using Android Keystore / iOS Keychain.

## 1. Supabase Auth dashboard

In Supabase Dashboard:

1. Open **Authentication → Providers → Email** and enable email/password sign-in.
2. Enable email confirmation.
3. In the **Confirm signup** email template, include the six-digit token using `{{ .Token }}`. The Flutter app expects a six-digit signup OTP, not a magic-link-only email.
4. Configure Supabase **Custom SMTP** for Brevo: host `smtp-relay.brevo.com`, port `587` (STARTTLS), the SMTP login shown on Brevo's SMTP page, and a Brevo SMTP key as the password. Do not use a Brevo API key.
5. Activate transactional sending in Brevo and set Supabase's From address to a verified sender (or a sender on a domain authenticated in Brevo). The SMTP login is not the From address.
6. Keep Supabase's server-side rate limits enabled. The app adds a resend cooldown, but provider rate limits remain the security boundary.
7. Do not enable phone/SMS authentication for this flow.

Supabase Auth uses only the SMTP settings configured in its dashboard; it does not read Brevo credentials from Flutter or the FastAPI `.env`.

## 2. Google OAuth and app redirects

- Keep Google enabled under **Authentication → Providers → Google** and store the Google OAuth Client ID and Client Secret there.
- In Google Cloud, the Authorized redirect URI must be the exact callback URL shown by Supabase for its Google provider. It is not the mobile app's redirect URI.
- Add these app redirect URLs to **Authentication → URL Configuration → Redirect URLs**:
  - `civicsense://login-callback/`
  - `civicsense://reset-password/`
- The Android/iOS application must register the `civicsense` URL scheme so Supabase can return OAuth and password-recovery sessions to the app. The native Android/iOS platform project files are not currently tracked in this repository; the matching intent-filter / URL-scheme entries must be added to the generated platform projects before Google OAuth and in-app password recovery can be considered end-to-end tested.

## 3. Environment variables

### Backend root `.env`

Required by FastAPI:

```env
DATABASE_URL=postgresql+asyncpg://<user>:<password>@<session-pooler-host>:5432/postgres?sslmode=require
SUPABASE_URL=https://<project-ref>.supabase.co
SUPABASE_JWKS_URL=https://<project-ref>.supabase.co/auth/v1/.well-known/jwks.json
SUPABASE_JWT_SECRET=<legacy-hs256-secret>
```

- The current Supabase project uses HS256, so the backend verifies tokens with `SUPABASE_JWT_SECRET`. The JWKS URL is retained for future asymmetric signing but is not used for HS256 tokens.
- Keep the JWT secret and database password in the backend environment only. Never put either in Flutter or GitHub.
- The async SQLAlchemy engine accepts `postgresql+asyncpg://` and normalizes older `postgresql+psycopg://` values automatically.
- Use the Supabase Session Pooler URI. Do not paste the database password into chat or commit `.env`.

### Flutter `apps/mobile/env.json`

Copy `apps/mobile/env.example.json` to `apps/mobile/env.json` and fill:

- `SUPABASE_URL`: the project URL.
- `SUPABASE_ANON_KEY`: the Supabase publishable key (the legacy anon key also works).
- `API_BASE_URL`: the FastAPI base URL reachable from the device. Android emulator uses `http://10.0.2.2:8000`; a physical phone needs the computer's LAN IP.

The local `apps/mobile/env.json` file is git-ignored. Run Flutter with:

```bash
cd apps/mobile
flutter pub get
flutter run --dart-define-from-file=env.json
```

Never use the Supabase secret/service-role key in the mobile app.

## 4. Database and API

- In development, when `ENVIRONMENT=development` and `AUTO_CREATE_TABLES=true`, FastAPI creates the complaint, profile, and role tables. With a Supabase URL configured, it enables PostGIS and applies RLS policies for users to read/update only their own profile and read their own role.
- For production, set `ENVIRONMENT=production`, set `AUTO_CREATE_TABLES=false`, and apply the versioned Supabase SQL migration at `supabase/migrations/202612040001_auth_profiles.sql` before deploying the API.
- The migration creates `profiles` and `user_roles`, applies RLS, and provisions the `citizen` role only. The Google OAuth trigger deliberately leaves profiles without a mobile number for the authenticated profile-completion endpoint.
- FastAPI's `POST /api/v1/me/sync` is idempotent. It uses signed Supabase user metadata for email registrations; for a first-time Google user, it accepts the missing name/mobile values from the authenticated session's profile-completion screen. It never accepts a role from the client.
- The API database connection uses the Supabase project database in hosted deployments. Redis remains a local Compose dependency.

## 5. Authentication API

| Method | Endpoint | Purpose |
|---|---|---|
| GET | `/health` | API health |
| GET | `/api/v1/me` | Read the authenticated user's profile and role |
| POST | `/api/v1/me/sync` | Idempotently create/synchronize the profile after verified sign-in |

The app sends `Authorization: Bearer <supabase-access-token>`. FastAPI derives the user ID from the verified JWT `sub` claim; it does not trust a user ID or role supplied by the client.

## 6. Verification checklist

Before production release, test with a real Supabase project and a real inbox:

- [ ] Register with name, Indian mobile, email, password, and matching confirmation.
- [ ] Receive a real six-digit email OTP and verify it.
- [ ] Confirm no SMS is sent or requested.
- [ ] Confirm the profile and citizen role are created exactly once.
- [ ] Log in with the registered email and password.
- [ ] Reject wrong passwords and unverified email accounts.
- [ ] Resend signup code with provider rate limits respected.
- [ ] Complete Google OAuth on a real Android/iOS build after native deep links are configured.
- [ ] Complete password reset from email through the app's recovery screen.
- [ ] Confirm sessions persist after app restart and sign-out clears the local session.
- [ ] Confirm the backend rejects expired, wrong-issuer, wrong-audience, wrong-signature, and non-authenticated JWTs.
- [ ] Confirm RLS prevents one user from reading or changing another user's profile or role.
