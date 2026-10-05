# Test-P1

Health-monitoring mobile application (Android + iOS clients planned).
This repository currently contains the backend foundation only (tasks A1–A10 —
the backend is frozen for v1, see `docs/engineering/backend-freeze.md`).

## Layout

```text
Test-P1/
├── backend/   # Python 3.13 + FastAPI + SQLite backend (see backend/README.md)
│   ├── app/   # api, core, db, models, schemas, repositories, services, main.py
│   ├── tests/ # pytest suite
│   └── alembic/ # migration environment (A2 model + A4 auth + A5 profile + A6 source seed + A7 sync + A8 analytics revisions; A9 adds no migration)
├── mobile/    # Flutter client (Android + iOS, com.testp1/test_p1; see mobile/README.md)
│   ├── lib/     # Dart source (untouched demo in F00)
│   ├── android/ # Android host app
│   ├── ios/     # iOS host app
│   └── test/    # widget tests
├── docs/      # Engineering documentation (api, adr, domain, engineering, security)
├── tests/     # Repository-level tests placeholder
├── scripts/   # Helper scripts
├── .gitignore
└── README.md
```

## Quick start

```powershell
cd backend
py -3.13 -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements-dev.txt
uvicorn app.main:app --reload --port 8000
```

Open `http://127.0.0.1:8000/api/v1/health`.

