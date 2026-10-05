# Engineering Stack — Test-P1 Backend Foundation (Task A1)

## Language and runtime

- Python 3.13 (local virtual environment at `backend/.venv`).
- No Docker, no microservices.

## Web framework

- FastAPI: exposes versioned JSON APIs under `/api/v1`.
- Uvicorn: ASGI server for local development (`--reload --port 8000`).

## Data

- SQLite: local file database (`testp1.db` by default, see `DATABASE_URL`).
- SQLAlchemy 2.0: engine, session factory (`SessionLocal`), declarative `Base`.
  No tables are defined yet; schema work is out of scope for Task A1.
- Alembic: migration tooling (`backend/alembic.ini`, `backend/alembic/env.py`).
  No revisions exist yet.

## Validation and configuration

- Pydantic v2: request/response schemas (see `app/schemas/health.py`).
- pydantic-settings: environment-driven configuration (`app/core/config.py`).

## Testing

- pytest: `backend/tests/test_health.py` covers `/api/v1/health`, `/api/v1/ready`, `/`.
- httpx: installed as a test dependency (TestClient transport).

## Linting and formatting

- Ruff (`line-length = 100`, target `py313`, rules `E,F,I,UP`).
- Run `ruff check .` and `ruff format --check .` from `backend/`.

## Out of scope

Authentication, users, health records, AI, reports, analytics,
PostgreSQL, Redis, Docker, cloud services.
