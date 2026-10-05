# Test-P1 Backend Foundation

Python 3.13 + FastAPI + SQLite + SQLAlchemy + Alembic.

## Setup (Windows PowerShell)

```powershell
cd backend
py -3.13 -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install --upgrade pip
pip install -r requirements-dev.txt
```

## Setup (macOS)

```bash
cd backend
python3.13 -m venv .venv
source .venv/bin/activate
python -m pip install --upgrade pip
pip install -r requirements-dev.txt
```

## Run

```powershell
uvicorn app.main:app --reload --port 8000
# GET http://127.0.0.1:8000/api/v1/health
# GET http://127.0.0.1:8000/api/v1/ready
```

## Quality

```powershell
pytest
ruff check .
ruff format --check .
alembic upgrade head
```
