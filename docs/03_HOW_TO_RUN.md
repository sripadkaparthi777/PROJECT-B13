# APISentry — How to run

## Prerequisites
- **Python 3.11+**
- **Node.js LTS** (18+) and npm
- Windows (scripts are `.bat`); the commands also work cross-platform if you run
  the equivalent shell commands.

## 1. Setup (one time)
From this folder (`8.ProjectCode`):

```bat
setup.bat
```

This creates a Python virtual environment, installs backend and frontend
dependencies, and creates `.env` from `.env.example` if it is missing. Setup
uses the checked-in npm lockfile when available, builds the frontend when its
source is present, and stops with an error if a required install or build fails.
It preserves `data\app.db`; do not delete that file if you want to keep local
accounts, targets, and scan history.

**Optional — enable Gemini for AI tests (F4):** get a free key at
https://aistudio.google.com/apikey and set `GEMINI_API_KEY` in `.env`.
Without a key, APISentry uses a built-in test generator, so everything still works.

## 2. Run everything

```bat
run.bat
```

This starts, in separate windows:
- Backend API — http://localhost:8213
- Frontend — http://localhost:5213 (opens in your browser)

The launcher uses the Vite development server when `frontend\src\main.jsx`
exists; otherwise, it serves the existing production build from `frontend\dist`.
In either mode, `/api` requests are proxied to the backend. Before opening the
browser, it checks that the backend accepts the demo login and has both demo
target profiles, and that the frontend serves the expected build. It reuses
healthy services already running on the configured ports and reports a clear
error if an incompatible service is occupying either port.

**Demo login:** `demo@apisentry.local` / `demo12345`

Close only the service windows opened by `run.bat` to stop those processes.
Already-running healthy services are reused.

## 3. Demonstrate the saved results
1. Sign in with the demo login.
2. Open **Targets** and select DemoPay or VulnBank.
3. Open an existing completed scan to review its findings, score, validation,
   and report tabs.
4. Do not start a new scan unless the target API is running on the configured
   local port. This folder contains target profiles and saved scan history, but
   does not include the practice-target server files.

## 4. CLI (for CI/CD, F7)
```bat
venv\Scripts\python.exe apisentry.py scan --help
```
The CLI needs an OpenAPI/Swagger or Postman spec file and a running,
authorised target. No demo spec or target server is included in this folder.

## 5. Verify the app
After `run.bat` reports both services ready, the API health response can be
checked with:
```bat
venv\Scripts\python.exe -c "from urllib.request import urlopen; print(urlopen('http://127.0.0.1:8213/api/health').read().decode())"
```
The frontend is already built in `frontend\dist`. This folder does not include
the frontend source or the optional smoke-test/evaluation scripts.

## Troubleshooting
- **Port already in use** — change `BACKEND_PORT` / `FRONTEND_PORT` in `.env`,
  then re-run `run.bat`.
- **"Out of scope" / scan blocked** — the target host must be in
  `SCOPE_ALLOWLIST` in `.env` (localhost is allowed by default).
- **AI tests say generator "builtin"** — set `GEMINI_API_KEY` in `.env` to use
  Gemini; the built-in generator is the intended fallback.
