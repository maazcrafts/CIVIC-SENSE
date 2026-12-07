# Development checklist
- [ ] Configure Supabase project and JWT/JWKS validation.
- [ ] Add role-based authorization for citizen, officer and administrator.
- [x] Add Alembic migrations for authentication profiles and complaint reporting records. (PostGIS point geometry and GiST index remain pending.)
- [x] Implement citizen complaint creation, listing, and owned detail endpoints. (Admin status and assignment endpoints remain pending.)
- [x] Add private local-volume media upload, file validation, and authenticated owner-only photo retrieval. (Production object storage remains pending.)
- [ ] Connect the React + Vite authority dashboard to the FastAPI API.
- [ ] Add authority dashboard routing, complaint filters, assignment workflow and GIS map.
- [ ] Add Redis/Celery worker, retry strategy and monitoring when background jobs are introduced.
- [x] Connect Flutter report confirmation to authenticated FastAPI complaint creation. (Server-backed tracking/list refresh remains pending.)
- [ ] Add notifications, feedback, reopening and audit history.
- [ ] Add automated tests, CI, rate limits, observability and deployment configuration.

## Admin dashboard

The authority dashboard uses React, TypeScript and Vite. It is a client-side application and communicates with FastAPI over HTTP. Copy `apps/admin/.env.example` to `apps/admin/.env.local` and configure `VITE_API_BASE_URL`. Do not put service-role keys or other secrets in `VITE_*` variables: Vite exposes these values to browser code.

Use the FastAPI backend as the enforcement point for authentication, role permissions and data access. Frontend route guards improve navigation but are not a security boundary.

## Physical Android device API connection

The example Flutter API URL `http://10.0.2.2:8000` is for the Android emulator only. For a physical Android phone, run the API on your development computer and set `API_BASE_URL` in `apps/mobile/env.json` to the computer's private LAN IPv4 address, for example `http://192.168.1.20:8000`. Keep the phone and computer on the same trusted Wi-Fi network, allow inbound TCP port 8000 in the computer firewall, and bind Uvicorn to `0.0.0.0`. For access outside the local network, use an HTTPS deployment rather than exposing the development server directly.
