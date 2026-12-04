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
- `POST /api/v1/complaints` — create a report
- `GET /api/v1/complaints/{tracking_code}` — retrieve a report

## Lifecycle

`submitted → under_review → in_progress → resolved`; `rejected` and `reopened` are additional states.

## Geospatial data

Use PostGIS geometry/geography types for spatial queries rather than relying only on separate floating-point latitude and longitude columns. Store point locations with SRID 4326 and add a GiST index when the schema migration is implemented. Define the appropriate retention and access policy for precise citizen-submitted locations.

## Security and data

PostgreSQL is the source of truth; PostGIS supports spatial queries. Redis is for cache and task transport, not permanent records. Evidence belongs in private object storage with signed or otherwise access-controlled URLs. Configure Supabase Auth and validate JWTs/JWKS server-side before private endpoints. Never expose Supabase service-role credentials in frontend environment variables. AI outputs remain advisory and require human review.
