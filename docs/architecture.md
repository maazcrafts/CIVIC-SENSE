# Architecture

CIVIC SENSE uses separate client applications and a Python API:

- Citizen app: Flutter + Dart.
- Authority console: React + TypeScript + Vite (client-side web application).
- Backend: FastAPI REST API.
- Persistent data: PostgreSQL + PostGIS.
- Optional asynchronous processing: Redis + Celery workers, introduced when background jobs are implemented.
- External integrations: Supabase Auth, map provider, private object storage, push/email notifications, and AI inference services.

`Flutter app / React admin console → FastAPI REST API → PostgreSQL + PostGIS`

The browser and mobile clients must not connect directly to privileged database credentials. FastAPI validates requests, verifies identity tokens, enforces role-based permissions, and applies complaint lifecycle rules.

## Initial API

- `GET /health` — service health
- `POST /api/v1/complaints` — create a report (multipart fields + optional image)
- `GET /api/v1/complaints` — list the authenticated citizen's reports
- `GET /api/v1/complaints/{tracking_code}` — retrieve an owned report
- `GET /api/v1/complaints/{tracking_code}/photo` — retrieve owned evidence after authentication

## Lifecycle

`submitted → under_review → in_progress → resolved`; `rejected` and `reopened` are additional states.

## Geospatial data

The current reporting migration stores validated latitude/longitude values. A PostGIS `geography(Point, 4326)` column and GiST index are the next geospatial database step before implementing radius-based duplicate matching and map heatmaps. Define the appropriate retention and access policy for precise citizen-submitted locations.

## Security and data

PostgreSQL is the source of truth; PostGIS supports spatial queries. Redis is for cache and task transport, not permanent records. Evidence belongs in private object storage with signed or otherwise access-controlled URLs. Configure Supabase Auth and validate JWTs/JWKS server-side before private endpoints. Never expose Supabase service-role credentials in frontend environment variables. AI outputs remain advisory and require human review.
