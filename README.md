# CIVIC SENSE

A civic issue reporting and resolution platform. Citizens can submit location-aware reports, follow progress, and provide feedback; municipal teams can triage, assign, resolve, and analyse issues.

## Monorepo

- `apps/admin` — Next.js + TypeScript authority dashboard
- `apps/mobile` — Flutter citizen application
- `services/api` — FastAPI backend
- `infra` — Docker Compose and database bootstrap
- `docs` — architecture and development notes

## Technology baseline

Flutter/Dart · Next.js/TypeScript · Python/FastAPI · PostgreSQL/PostGIS · Redis/Celery · Supabase Auth integration (JWT verification to be configured) · PyTorch/scikit-learn AI extensions.

## Quick start (backend infrastructure)

1. Copy `.env.example` to `.env` and set secure values.
2. Start services: `docker compose up --build`.
3. API health: http://localhost:8000/health
4. API docs: http://localhost:8000/docs

The Compose setup starts PostgreSQL/PostGIS, Redis, and the API. The admin and mobile apps are source foundations and can be run independently (see their folders).

## Important implementation notes

- This is a foundation scaffold, not a production-ready service.
- Configure Supabase project URL/JWT settings before enabling authenticated routes.
- Keep secrets out of Git. Never commit a real `.env`.
- AI outputs are advisory; a human authority remains responsible for priority and resolution decisions.
- Store uploaded evidence in private object storage in production; do not expose public bucket URLs by default.
- Apply Alembic migrations before deploying schema changes.

## Development

Backend: `cd services/api && python -m venv .venv && pip install -r requirements.txt && uvicorn app.main:app --reload`

Admin: `cd apps/admin && npm install && npm run dev`

Mobile: `cd apps/mobile && flutter pub get && flutter run`

## Project status

Initial repository foundation. Core workflows, Supabase verification, media upload, notifications, AI inference, and production deployment still require implementation and testing.
