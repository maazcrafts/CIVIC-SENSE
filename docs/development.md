# Development checklist
- [ ] Configure Supabase project and JWT/JWKS validation.
- [ ] Add role-based authorization for citizen, officer and administrator.
- [ ] Add Alembic initial migration and PostGIS geometry column with a GiST index.
- [ ] Implement complaint list, filters, status and assignment endpoints.
- [ ] Add private media upload, file validation and controlled access URLs.
- [ ] Connect the React + Vite authority dashboard to the FastAPI API.
- [ ] Add authority dashboard routing, complaint filters, assignment workflow and GIS map.
- [ ] Add Redis/Celery worker, retry strategy and monitoring when background jobs are introduced.
- [ ] Implement Flutter authentication, report form, GPS/manual pin and tracking.
- [ ] Add notifications, feedback, reopening and audit history.
- [ ] Add automated tests, CI, rate limits, observability and deployment configuration.

## Admin dashboard

The authority dashboard uses React, TypeScript and Vite. It is a client-side application and communicates with FastAPI over HTTP. Configure `VITE_API_BASE_URL` in a local `.env` file (see `.env.example` at the repository root for backend configuration; a dashboard-specific `.env.example` can be added when API integration is implemented). Do not put service-role keys or other secrets in `VITE_*` variables: Vite exposes these values to browser code.

Use the FastAPI backend as the enforcement point for authentication, role permissions and data access. Frontend route guards improve navigation but are not a security boundary.
