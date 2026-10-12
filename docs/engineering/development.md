# Development Guide — Test-P1 Backend (Task A1)

## Prerequisites

- Python 3.13 installed (`python --version` → `Python 3.13.x`).
- Windows PowerShell or macOS Terminal. No Docker required.

## 1. Create the virtual environment

Windows (PowerShell):

```powershell
cd backend
py -3.13 -m venv .venv
.\.venv\Scripts\Activate.ps1
```

macOS:

```bash
cd backend
python3.13 -m venv .venv
source .venv/bin/activate
```

## 2. Install dependencies

```powershell
python -m pip install --upgrade pip
pip install -r requirements-dev.txt
```

Runtime-only install: `pip install -r requirements.txt`.

## 3. Configure environment (optional)

```powershell
Copy-Item .env.example .env
```

Defaults work without a `.env` file:

| Variable       | Default                  |
| -------------- | ------------------------ |
| `APP_NAME`     | `Test-P1`                |
| `APP_ENV`      | `development`            |
| `API_V1_PREFIX`| `/api/v1`                |
| `DATABASE_URL` | `sqlite:///./testp1.db`  |
| `LOG_LEVEL`    | `INFO`                   |

Never commit real secrets.

## 4. Start the backend

```powershell
uvicorn app.main:app --reload --port 8000
```

Verify:

- `GET http://127.0.0.1:8000/api/v1/health` → `{"status":"ok",...}`
- `GET http://127.0.0.1:8000/api/v1/ready` → `{"status":"ok","database":"ok"}`
- Interactive docs: `http://127.0.0.1:8000/docs`

**Signup testing tip.** Watch the backend terminal for the OTP code when
testing signup: with `APP_ENV=development` (the default) each created
verification code is logged as `OTP for <email>: <code> (expires in N minutes)`.
Production (`APP_ENV` set to anything else) never logs codes.

## 5. Run tests

```powershell
pytest
```

## 6. Run lint and format checks

```powershell
ruff check .
ruff format --check .
```

## 7. Database migrations (A2 model + A4 auth + A5 profile + A6 source seed + A7 sync + A8 analytics revisions)

```powershell
alembic upgrade head
```

Six revisions exist: `d67dc254f790` (A2 canonical domain model),
`a41c9f3d5e67` (A4 auth columns: `users.password_hash`/`verified_at`,
`verification_codes.purpose`/`attempts`), `b52d0e4f6a78` (A5 profile
demographics on `user_profiles`: `age`, `gender`, `height_value`/`height_unit`,
`weight_value`/`weight_unit`), `c73afa41d209` (A6 idempotent seed of the
three canonical `health_sources`: `manual`, `apple_health`, `google_fit` —
tests bypass it and create sources directly), `72ffbe210b19` (A7 sync
metadata: `sync_batches` table + `health_records.client_record_id` with its
unique `(user_id, client_record_id)` index), and `a8b7c6d5e4f3` (A8 readiness
snapshot metadata: `readiness_results.algorithm_version`/`.fingerprint` with a
unique `(user_id, fingerprint)` index that makes snapshot reuse idempotent).
Task A9 added no migration (conversations, messages, and insights already exist
from Task A2), and Task A10 added no migration either (reports and devices
already exist from Task A2; report status is derived, not stored). Run
`alembic current` to confirm you are at head.

## 8. Authentication configuration

Task A4 added auth settings to `app/core/config.py`, all overridable by
environment variable. In production **always** set `SECRET_KEY` (it signs
access tokens and OTP hashes) and implement a real OTP delivery provider
(`otp_delivery_backend` is `memory` by default, which only captures codes for
local development). Full list and warnings:
`docs/security/authentication.md` §7.
