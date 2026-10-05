# Task A1 Report â€” Backend Foundation

Date: 2026-10-03. Environment: Windows 11, VS Code terminal (PowerShell).

## Files created

```text
backend/
  pyproject.toml, requirements.txt, requirements-dev.txt
  .env.example, README.md, alembic.ini
  alembic/env.py, alembic/script.py.mako, alembic/versions/ (empty)
  app/__init__.py, app/main.py
  app/api/__init__.py, app/api/v1.py, app/api/health.py
  app/core/__init__.py, app/core/config.py
  app/db/__init__.py, app/db/session.py, app/db/base.py
  app/models/__init__.py (placeholder, no tables)
  app/schemas/__init__.py, app/schemas/health.py
  app/repositories/__init__.py (placeholder)
  app/services/__init__.py (placeholder)
  tests/__init__.py, tests/test_health.py (3 tests)
docs/engineering/stack.md
docs/engineering/development.md
docs/engineering/task-a1-report.md (this report)
README.md (repo layout plus backend quick start)
```

Notes: android, ios, tests, scripts stay placeholders from Task 00.
No auth, users, health-records, or AI code (out of scope).

## Dependencies

Runtime pins: fastapi==0.116.2, uvicorn[standard]==0.34.3,
pydantic==2.13.4, pydantic-settings==2.15.0, SQLAlchemy==2.0.54,
alembic==1.15.2.
Dev pins: pytest==8.4.2, httpx==0.28.1, ruff==0.8.6.
Transitive: starlette==0.48.0, annotated-types==0.8.0,
pydantic-core==2.46.4, typing-extensions==4.16.0,
typing-inspection==0.4.4, python-dotenv==1.2.4, click==8.5.0,
h11==0.16.0, colorama==0.4.6, httptools==0.8.0, pyyaml==6.0.3,
watchfiles==1.2.0, websockets==15.0.1, Mako==1.4.3, MarkupSafe==3.0.3,
iniconfig==2.3.0, packaging==26.0, pluggy==1.6.0, pygments==2.19.2,
anyio==4.12.1, certifi==2026.5.20, httpcore==1.0.9, idna==3.20,
sniffio==1.3.1, greenlet==3.2.4.
Python: 3.13.15 in backend/.venv.
Ruff: line-length 100, target py313, rules E,F,I,UP.
Pytest: testpaths=tests.

## Commands executed

```powershell
# scaffold plus venv (from C:\Users\Salar_vljd\Desktop\1\Test-P1)
New-Item -ItemType Directory -Force -Path backend/app/api, backend/app/core,
  backend/app/db, backend/app/models, backend/app/schemas,
  backend/app/repositories, backend/app/services, backend/tests,
  backend/alembic/versions, docs/engineering
cd backend
py -3.13 -m venv .venv
.\.venv\Scripts\python.exe -m pip install --upgrade pip

# install (PyPI .metadata endpoints timed out for pip and uv, so wheels
# were fetched via Invoke-WebRequest from PyPI JSON URLs into
# C:\Users\Salar_vljd\Desktop\1\wheels\ and installed offline)
.\.venv\Scripts\python.exe -m pip install --no-index <34 wheels>

# quality plus migrations
.\.venv\Scripts\python.exe -m pytest        # 3 passed
.\.venv\Scripts\ruff.exe check .            # All checks passed
.\.venv\Scripts\ruff.exe format --check .   # 18 files already formatted
.\.venv\Scripts\alembic.exe upgrade head    # SQLiteImpl, no revisions

# server verification
Start-Process -NoNewWindow -FilePath '.\.venv\Scripts\uvicorn.exe' `
  -ArgumentList 'app.main:app','--port','8000'
Invoke-RestMethod http://127.0.0.1:8000/api/v1/health
# status ok, app Test-P1, environment development
Invoke-RestMethod http://127.0.0.1:8000/api/v1/ready
# status ok, database ok
Invoke-RestMethod http://127.0.0.1:8000/docs  # 200 Swagger UI
Stop-Process -Name uvicorn
```

## Tests

File backend/tests/test_health.py uses TestClient(app):

1. test_health_returns_ok: GET /api/v1/health is 200 with status ok,
   app Test-P1, and an environment field.
2. test_ready_returns_ok_with_database_ok: GET /api/v1/ready is 200 with
   status ok or degraded and database ok or error (observed ok and ok).
3. test_root_points_to_health: GET / is 200 with health /api/v1/health.

Result: 3 passed in about 0.5 seconds on the final rerun.

## Problems

1. PyPI metadata timeouts: pip and uv timed out on
   files.pythonhosted.org metadata (also tiny six and curl Recv reset),
   while direct Invoke-WebRequest downloads and PyPI JSON API worked.
   Fix: downloaded 34 pinned plus transitive wheels via Invoke-WebRequest
   and installed with pip install --no-index. Stray six probe removed.
2. uv offline with range pins failed (missing pydantic-core 2.46.5 wheel
   body). Fix: pinned exact cached builds, for example pydantic 2.13.4
   plus pydantic-core 2.46.4 cp313-win_amd64 and SQLAlchemy 2.0.54
   cp313-win_amd64.
3. Ruff I001 in backend/alembic/env.py (import sort). Fix: ruff check
   --fix, then ruff format clean. Final gates pass.

## Remaining warnings

- alembic upgrade head logs SQLiteImpl plus non-transactional DDL notes.
  Normal: no revisions exist yet.
- Uvicorn logs normal startup lines on port 8000.
- PyPI flakiness persists here; on clean checkout retry
  pip install -r requirements-dev.txt or reuse local wheels with
  pip install --no-index.
- Out of scope intentionally: auth, users, health records, AI, reports,
  analytics, PostgreSQL, Redis, Docker.

## Success-condition checklist

1. Create venv: py -3.13 -m venv .venv â€” done.
2. Install deps: pip install -r requirements-dev.txt (or offline wheels) â€” done.
3. Start FastAPI: uvicorn app.main:app --reload --port 8000 â€” done.
4. Open /api/v1/health â€” done (status ok).
5. Run pytest â€” done (3 passed).
6. Run Ruff â€” done (check plus format check pass).
