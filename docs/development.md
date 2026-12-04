# Development checklist

## Authentication first

- [x] Add Supabase email OTP request and verification to Flutter.
- [x] Collect full name, email, and mobile number at registration; mobile is not SMS-verified.
- [x] Store Supabase sessions in Android Keystore / iOS Keychain.
- [x] Add FastAPI Supabase JWT verification using JWKS (with legacy HS256 compatibility).
- [x] Add profile and citizen-role schema plus a Supabase Auth user trigger.
- [x] Add authenticated `GET /api/v1/me` and idempotent `POST /api/v1/me/sync`.
- [x] Require authentication for the current complaint create/read endpoints and restrict reads to the owner.
- [ ] Configure a real Supabase project, six-digit email OTP template, and production SMTP.
- [ ] Apply the correct database migration to the target database.
- [ ] Run the live email OTP, session persistence, logout, and negative JWT tests on Android and iOS.

See [authentication setup](authentication.md) for the exact Supabase dashboard settings, migration paths, environment variables, and run commands.

## Backend and complaint platform

- [ ] Add reviewed Alembic migrations for the remaining complaint schema.
- [ ] Add complaint list, filters, status history, assignment and department authorization.
- [ ] Add private media upload, file validation and controlled access URLs.
- [ ] Connect the React + Vite authority dashboard to FastAPI.
- [ ] Add authority dashboard routing, complaint filters, assignment workflow and GIS map.
- [ ] Add Redis/Celery workers, retry strategy and monitoring when background jobs are introduced.
- [ ] Add notifications, feedback, reopening and audit history.
- [ ] Add automated tests, CI, rate limits, observability and deployment configuration.

## Admin dashboard

The authority dashboard uses React, TypeScript and Vite. It is a client-side application and communicates with FastAPI over HTTP. Copy `apps/admin/.env.example` to `apps/admin/.env.local` and configure `VITE_API_BASE_URL`. Do not put service-role keys or other secrets in `VITE_*` variables: Vite exposes these values to browser code.

Use the FastAPI backend as the enforcement point for authentication, role permissions and data access. Frontend route guards improve navigation and are not a security boundary.
