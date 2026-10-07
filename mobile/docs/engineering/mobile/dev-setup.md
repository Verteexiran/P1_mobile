# Development setup: showing the verification code during local testing

> Applies to **F03** (authentication flow) and every later task that exercises
> sign-up / verify / resend.

## How OTP codes are delivered in dev

The backend ships an **in-memory** OTP delivery backend. Development providers
(`app/services/otp_providers.py`) capture every code in a process-local list —
nothing is written to disk, email or SMS, and the code is never logged or
returned in an HTTP response (ADR-0007).

The whole app reads the same backend entry point through
`app.core.config.settings.otp_delivery_backend` (default `"memory"`). No
configuration change is needed for local testing.

```
user types 6-digit code   ->   backend  InMemoryOTPProvider  (memory buffer)
```

## Two ways to read the code

### 1. In a test (no server started)

Tests hold the backend in the same process. The OTP provider is accessible as
`app.services.otp_providers.get_otp_provider(channel)`, where `channel` is
`"email"` or `"sms"`. Read the most recent code for the sign-up target with
`provider.last_code(target)`.

The pytest fixture `tests/conftest.py` calls
`clear_dev_providers()` before each test so the in-memory capture buffer never
leaks between tests.

### 2. Against a live server (the verified recipe)

Start the backend in a **daemon thread inside the same Python process**, then
read the code at the `>>>` prompt in that same process. Because the provider
is module-level (imported once per process), the `send()` calls from the
running uvicorn server land in the same `InMemoryOTPProvider` buffers the
interactive interpreter can read.

**Step-by-step** (verified end to end):

```powershell
# 1. Start the server inside a thread, without blocking the prompt.
>>> import threading, time, json, urllib.request, os
>>> os.chdir(r"C:\Users\Salar_vljd\Desktop\1\Test-P1\backend")
>>> from app.core.config import settings
>>> from starlette.config import SettingsError
>>> try:
...     from app.main import app
... except SettingsError as e:
...     print("SETTINGS:", e)
...     raise SystemExit(1)
>>>
>>> # The backend uses uvicorn.run(); start it in a daemon thread.
>>> def _run():
...     import uvicorn
...     uvicorn.run(app, host="127.0.0.1", port=8000, log_level="warning")
>>> threading.Thread(target=_run, daemon=True).start()
>>> time.sleep(1.5)   # wait for "Uvicorn running" on stdout

# 2. Sign up. Capture the OTP and read it back from the in-memory buffer.
>>> payload = {"email": "sara@example.com", "password": "SuperSecret1"}
>>> req = urllib.request.Request(
...     "http://127.0.0.1:8000/api/v1/auth/signup",
...     data=json.dumps(payload).encode(),
...     headers={"Content-Type": "application/json"},
... )
>>> resp = json.load(urllib.request.urlopen(req))
>>> print(resp["status"], resp["user"]["email"])
pending_verification sara@example.com

# 3. The code is in the email provider's buffer. Read it with the same
>>> # channel the app uses ("email") from the same process:
>>> from app.services import otp_providers
>>> otp_providers.get_otp_provider("email").last_code("sara@example.com")
'123456'   # whatever the backend generated for you
```

The window: the code is valid for 5 minutes (`otp_ttl_seconds`) and is
**single-use**. Once verified, the in-memory buffer for that code is consumed.

## Limits and rules

- The code is kept in the process that owns the provider (the server). It is
  **never** exposed over HTTP or in logs. If you attach a debugger to the
  server, you can inspect `InMemoryOTPProvider.sent` directly, but do not
  commit that habit.
- Restarting the server **clears** every code. Re-sign-up sends a new one.
- Only one backend can bind `:8000` at a time. Stop any existing `uvicorn`
  first (`Get-Process -Id <pid>` / Task Manager → `uwsgi`/`python`).
- For drivers, forward the host:port with **local** forwarding only:
  `adb reverse tcp:8000 tcp:8000` (AVD/emulator) or `adb connect` into the
  emulator; add no other proxy.
- Do not use `"memory"` in CI or production (there is no CI configuration
  today; it is the only value this repo ships).

## What to do when the code is not there

1. Confirm `settings.otp_delivery_backend == "memory"`.
2. Restart the server; the buffer is process-local.
3. Re-sign-up; a sign-up is required before a code exists.
4. If the backend raised `unknown OTP delivery backend`, an environment
   variable (`OTPDELIVERYBACKEND`) is overriding the default.
