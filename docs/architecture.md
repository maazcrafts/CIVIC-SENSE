# Architecture
Citizen Flutter app / authority Next.js console → FastAPI REST API → PostgreSQL + PostGIS and Redis → Celery workers (planned) → AI services (planned).
## Initial API
- GET /health — service health
- POST /api/v1/complaints — create a report
- GET /api/v1/complaints/{tracking_code} — retrieve a report
## Lifecycle
submitted → under_review → in_progress → resolved; rejected and reopened are additional states.
## Security and data
PostgreSQL is the source of truth; PostGIS supports spatial queries. Redis is for cache and task transport, not permanent records. Evidence belongs in private object storage with signed URLs. Configure Supabase Auth and validate JWT/JWKS server-side before private endpoints. AI outputs remain advisory and require human review.
