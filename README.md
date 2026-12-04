# CIVIC SENSE

**Smart Civic Issue Reporting & Resolution Platform**

CIVIC SENSE is a proposed Smart City / GovTech platform for reporting, tracking, prioritising, and resolving public infrastructure and sanitation issues. It connects citizens with municipal teams through a traceable complaint lifecycle.

Citizens can report issues such as potholes, overflowing garbage, damaged streetlights, water leaks, blocked drainage, and damaged public infrastructure. Authority teams can review reports, prioritise work, assign teams, record resolution evidence, and monitor service performance.

> **Project status:** This repository is an initial development scaffold. The architecture and roadmap below describe the intended system; features are not represented as complete unless explicitly identified in the implementation status section.

## Contents

- [Problem](#problem)
- [Proposed solution](#proposed-solution)
- [Issue reporting workflow](#issue-reporting-workflow)
- [Core capabilities](#core-capabilities)
- [AI-assisted capabilities](#ai-assisted-capabilities)
- [System architecture](#system-architecture)
- [Technology stack](#technology-stack)
- [Data and security](#data-and-security)
- [Repository structure](#repository-structure)
- [Run locally](#run-locally)
- [API foundation](#api-foundation)
- [Implementation status](#implementation-status)
- [Roadmap](#roadmap)
- [Expected impact](#expected-impact)
- [Contribution guidelines](#contribution-guidelines)

## Problem

Civic issues are often reported through disconnected channels, making it difficult for residents to know where to report a problem or track its progress. Municipal teams may receive incomplete or duplicate reports, lack consistent prioritisation, and have limited visibility into recurring problems and resolution timelines.

The intended platform addresses these gaps with a common reporting workflow, location-aware records, transparent status tracking, and an authority-facing work queue.

## Proposed solution

CIVIC SENSE provides two primary experiences:

1. **Citizen application:** submit an issue with a description, category, location, and supporting evidence; receive a tracking reference and follow status changes.
2. **Authority dashboard:** review and validate reports, identify duplicates, set priority, assign responsible teams, update progress, and record resolution.

The platform is intended to support a traceable process from initial submission through review and resolution. It does not replace municipal judgement or existing emergency channels.

## Issue reporting workflow

1. A citizen selects an issue category and describes the problem.
2. The citizen adds the issue location and, when available, a photograph or other evidence.
3. The backend validates the submission and creates a complaint with a tracking code.
4. An authorised municipal reviewer checks the report, its location, and any possible duplicate.
5. The issue is prioritised and assigned to the responsible department or field team.
6. The team updates the complaint as work progresses and records resolution details.
7. The citizen can check the status and provide feedback or request a review, subject to the final workflow design.

## Core capabilities

The following are target product capabilities; they are not all implemented yet.

- **Location-aware reporting:** capture coordinates and associate issues with relevant geographic areas.
- **Structured categories:** organise reports such as roads, waste, streetlights, water, drainage, and public assets.
- **Complaint tracking:** provide a unique reference and a clear status history.
- **Authority triage:** review submissions, correct categorisation, and identify incomplete or duplicate reports.
- **Assignment and escalation:** route validated complaints to the responsible team and support escalation rules.
- **Resolution evidence:** allow authorised teams to record work notes and attach completion evidence.
- **Citizen feedback:** collect feedback after resolution and support reopening or review where appropriate.
- **Operational analytics:** monitor complaint volumes, categories, geographic patterns, and resolution times.

## AI-assisted capabilities

AI is planned as decision support for municipal staff, not as an autonomous decision-maker.

- **Image classification:** suggest an issue category from a submitted photograph.
- **Text classification:** identify likely category and relevant keywords from the complaint description.
- **Duplicate detection:** identify reports with similar text, nearby coordinates, and close submission times.
- **Priority recommendations:** estimate urgency using configurable factors such as issue type, reported severity, location, and corroborating reports.
- **Geospatial trend analysis:** identify clusters and recurring hotspots for operational planning.

AI recommendations should be explainable where practical, monitored for errors and bias, and subject to human review. No AI model or inference pipeline is currently claimed as deployed.

## System architecture

The intended high-level flow is:

`Flutter citizen app / React + Vite authority dashboard → FastAPI services → PostgreSQL + PostGIS`

Redis and Celery are planned for asynchronous processing such as notifications, image analysis, and other background tasks. External services may provide authentication, maps, push notifications, and private evidence storage.

### Main components

| Component | Responsibility |
|---|---|
| Flutter mobile app | Citizen reporting, tracking, and feedback |
| React + Vite web app | Authority review and operational dashboard |
| FastAPI backend | API endpoints, validation, and business logic |
| PostgreSQL + PostGIS | Complaint records and geospatial queries |
| Redis + Celery | Planned background jobs and task processing |
| Supabase Auth | Email OTP integration implemented; project configuration pending |
| AI services | Planned classification, duplicate detection, and recommendations |
| Maps provider | Map display and location selection |
| FCM / email provider | Planned status notifications |

## Technology stack

| Layer | Technology |
|---|---|
| Citizen application | Flutter, Dart |
| Authority dashboard | React, TypeScript, Vite |
| Backend API | Python, FastAPI |
| Database | PostgreSQL, PostGIS |
| Cache / task queue | Redis, Celery |
| Authentication | Supabase Auth email OTP (live configuration pending) |
| AI / machine learning | PyTorch, scikit-learn, Sentence Transformers; lightweight image models such as YOLO or MobileNet may be evaluated |
| Maps | Leaflet + OpenStreetMap or MapLibre initially; evaluate a commercial provider if needed |
| Notifications | Firebase Cloud Messaging (FCM), SMTP/Brevo |
| Local infrastructure | Docker Compose |

The stack is a baseline and may be adjusted as implementation and deployment requirements become clearer.

## Data and security

The system is intended to apply the following controls before production use:

- Authenticate users with Supabase email OTP; validate JWTs on FastAPI and enforce ownership on the current citizen complaint endpoints.
- Verify authentication tokens on the backend; do not trust client-side role claims.
- Validate and limit uploaded files, store evidence in private object storage, and use controlled access links.
- Restrict access to personal information and precise location data to authorised purposes.
- Keep credentials and secrets in environment variables or a managed secrets service; never commit real secrets.
- Maintain an audit trail for status changes, assignments, and administrative actions.
- Apply database migrations and backups, and define retention policies for complaint records and uploaded evidence.
- Use HTTPS and appropriate rate limits, logging, monitoring, and input validation in deployed environments.

These are implementation requirements, not a claim that all controls are already active.

## Repository structure

```text
CIVIC-SENSE/
├── apps/
│   ├── admin/          # React + Vite authority dashboard foundation
│   └── mobile/         # Flutter citizen app foundation
├── services/
│   └── api/            # FastAPI backend
├── infra/
│   └── postgres/       # Database initialisation
├── docs/               # Architecture and development notes
├── docker-compose.yml
├── .env.example
└── README.md
```

## Run locally

### Prerequisites

- Docker and Docker Compose
- Python 3.11 or a compatible version supported by the API dependencies
- Node.js >=20.19.0 and npm for the admin app (Vite 8 requirement)
- Flutter SDK for the mobile app

### Start backend infrastructure

1. Clone the repository:

   ```bash
   git clone https://github.com/maazcrafts/CIVIC-SENSE.git
   cd CIVIC-SENSE
   ```

2. Create a local environment file:

   ```bash
   cp .env.example .env
   ```

3. Review the values in `.env`. Use local development credentials and do not commit this file.

4. Start the database, Redis, and API:

   ```bash
   docker compose up --build
   ```

5. Check the API:

   - Health endpoint: http://localhost:8000/health
   - Interactive API documentation: http://localhost:8000/docs

### Run the API without Docker

From the repository root:

```bash
cd services/api
python -m venv .venv
# Activate the virtual environment for your operating system
pip install -r requirements.txt
uvicorn app.main:app --reload
```

The API requires a correctly configured database connection. See `.env.example` and `docs/development.md`.

### Run the admin dashboard

The authority console uses React, TypeScript and Vite. It runs as a client-side application and calls the FastAPI backend; authentication and role enforcement must be implemented by the backend.

```bash
cd apps/admin
npm install
npm run dev
```

Vite serves the dashboard at http://localhost:5173 by default. Set the backend CORS origin to `http://localhost:5173` for local development. Do not place private keys or Supabase service-role credentials in `VITE_*` variables because Vite exposes them to browser code.

### Run the mobile application

The Flutter app retains its branded splash screen and three-step onboarding and now has a passwordless email OTP registration/login implementation. Registration collects full name, email, and mobile number; the mobile number is profile data only and is not SMS-verified. Supabase session persistence uses Android Keystore/iOS Keychain. Live authentication still requires Supabase project, email template, SMTP, and API configuration.

```bash
cd apps/mobile
flutter pub get
flutter run
```

Email OTP delivery and verification are wired to Supabase Auth, and FastAPI JWT/profile endpoints are implemented. These integrations are not operational until a Supabase project and SMTP sender are configured and the live end-to-end flow is tested. Google sign-in and password authentication are intentionally not part of the chosen flow. The React + Vite admin and Flutter mobile applications are starter foundations and are not yet connected to a complete end-to-end production workflow.

## API foundation

The current backend scaffold includes:

| Method | Endpoint | Purpose |
|---|---|---|
| `GET` | `/health` | Basic API health check |\n| `GET` | `/api/v1/me` | Read the authenticated user's profile and application role |\n| `POST` | `/api/v1/me/sync` | Idempotently initialize the authenticated user's application profile |
| `POST` | `/api/v1/complaints` | Create a complaint |
| `GET` | `/api/v1/complaints/{tracking_code}` | Retrieve a complaint by tracking code |

The complaint data model includes a tracking code, title, description, category, status, optional latitude/longitude, priority score, and timestamps. The current status model includes submitted, under review, in progress, resolved, rejected, and reopened.

Refer to the interactive API documentation at `/docs` while the backend is running for the current request and response schemas.

## Implementation status

### Present in this repository

- Initial monorepo structure for mobile, admin, backend, infrastructure, and documentation.
- FastAPI application scaffold and basic complaint endpoints.
- SQLAlchemy complaint model and asynchronous database session setup.
- PostgreSQL/PostGIS and Redis services in Docker Compose.
- Minimal React + Vite admin application foundation.
- Minimal Flutter application foundation.
- Environment-variable example and development documentation.

### Still to implement and verify

- Complete citizen reporting and tracking screens.
- Live authority dashboard, review queue, assignment, and status management.
- Supabase JWT signature/issuer/audience/expiry verification and initial citizen-role profile sync (implementation added; live project verification pending).
- Evidence upload and private object storage.
- Background job execution and notification delivery.
- AI model training/inference, evaluation, and human-review workflow.
- Audit logging, monitoring, automated tests, and production deployment hardening.

The API currently includes a local-development table bootstrap. Use reviewed Alembic migrations for shared environments and production rather than relying on automatic table creation.

## Roadmap

1. **Complete core reporting:** implement citizen submission, validation, tracking, and complaint detail flows.
2. **Build authority operations:** add authentication, role permissions, triage, assignment, status history, and resolution evidence.
3. **Add communications:** implement push/email notifications and citizen feedback.
4. **Add geospatial intelligence:** implement map views, nearby duplicate checks, and issue hotspot analysis.
5. **Introduce AI assistance:** evaluate text/image classification and priority recommendations against labelled data; keep decisions under human control.
6. **Prepare for deployment:** add automated tests, security review, observability, backups, migration procedures, and deployment pipelines.

## Expected impact

If implemented and adopted by participating municipal teams, CIVIC SENSE is intended to:

- Make civic issue reporting more accessible and traceable.
- Improve visibility into complaint ownership and status.
- Help teams identify recurring issues and geographic hotspots.
- Support more consistent triage and resource allocation.
- Give residents a clearer feedback loop after reporting an issue.

These are intended outcomes, not measured results. Impact should be evaluated using real operational data, such as acknowledgement time, resolution time, repeat complaints, and citizen feedback.

## Contribution guidelines

Contributions are welcome. Before opening a pull request:

1. Keep changes focused and document new configuration.
2. Do not commit secrets, personal data, or real citizen evidence.
3. Add or update tests for changed behaviour.
4. Update API and architecture documentation when contracts change.
5. Clearly distinguish implemented functionality from planned functionality.

For local development details, see [docs/development.md](docs/development.md). For system design notes, see [docs/architecture.md](docs/architecture.md).
