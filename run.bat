@echo off
setlocal
cd /d "%~dp0"

set "BACKEND_PORT=8213"
set "FRONTEND_PORT=5213"
if exist ".env" (
  for /f "usebackq tokens=1,2 delims==" %%A in (".env") do (
    if /i "%%A"=="BACKEND_PORT" set "BACKEND_PORT=%%B"
    if /i "%%A"=="FRONTEND_PORT" set "FRONTEND_PORT=%%B"
  )
)

if not exist "venv\Scripts\python.exe" (
  echo Python virtual environment not found. Run setup.bat first.
  exit /b 1
)
if not exist "frontend\node_modules\vite\bin\vite.js" (
  echo Frontend dependencies not found. Run setup.bat first.
  exit /b 1
)
where npm.cmd >nul 2>nul
if errorlevel 1 (
  echo npm was not found. Install Node.js LTS, then run setup.bat.
  exit /b 1
)

set "PYTHON=%~dp0venv\Scripts\python.exe"
if exist "frontend\src\main.jsx" (
  set "FRONTEND_SCRIPT=dev"
) else if exist "frontend\dist\index.html" (
  set "FRONTEND_SCRIPT=preview"
) else (
  echo Frontend source and production build are both missing.
  echo Restore frontend\src or build the frontend, then run this script again.
  exit /b 1
)

call :check_backend
if errorlevel 1 (
  call :port_in_use %BACKEND_PORT%
  if not errorlevel 1 (
    echo Port %BACKEND_PORT% is already in use by an incompatible service.
    echo Stop that service or change BACKEND_PORT in .env, then retry.
    exit /b 1
  )
  echo Starting backend on port %BACKEND_PORT% ...
  start "APISentry Backend" /D "%~dp0backend" "%PYTHON%" -m uvicorn app.main:app --host 127.0.0.1 --port %BACKEND_PORT%
  for /L %%I in (1,1,30) do (
    timeout /t 1 /nobreak >nul
    call :check_backend
    if not errorlevel 1 goto backend_ready
  )
  echo Backend did not become healthy at http://127.0.0.1:%BACKEND_PORT%/api/health.
  echo Check the backend window and confirm the port is available.
  exit /b 1
)
echo Backend is already healthy on port %BACKEND_PORT%.

:backend_ready
echo Backend is ready on port %BACKEND_PORT%.

call :check_frontend
if errorlevel 1 (
  call :port_in_use %FRONTEND_PORT%
  if not errorlevel 1 (
    echo Port %FRONTEND_PORT% is already in use by an incompatible service.
    echo Stop that service or change FRONTEND_PORT in .env, then retry.
    exit /b 1
  )
  echo Starting frontend using npm run %FRONTEND_SCRIPT% on port %FRONTEND_PORT% ...
  start "APISentry Frontend" /D "%~dp0frontend" "%ComSpec%" /d /c npm.cmd run %FRONTEND_SCRIPT% -- --host 127.0.0.1
  for /L %%I in (1,1,30) do (
    timeout /t 1 /nobreak >nul
    call :check_frontend
    if not errorlevel 1 goto frontend_ready
  )
  echo Frontend did not serve a healthy APISentry page at http://127.0.0.1:%FRONTEND_PORT%.
  echo Check the frontend window and confirm the port is available.
  exit /b 1
)
echo Frontend is already healthy on port %FRONTEND_PORT%.

:frontend_ready
echo Frontend is ready on port %FRONTEND_PORT%.
start "" "http://127.0.0.1:%FRONTEND_PORT%"

echo.
echo APISentry is ready at http://127.0.0.1:%FRONTEND_PORT%
echo Backend API: http://127.0.0.1:%BACKEND_PORT%
echo Close the backend and frontend windows to stop services started by this script.
endlocal
exit /b 0

:check_backend
"%PYTHON%" -c "import json,sys,urllib.request; sys.path.insert(0,r'%~dp0backend'); from app.config import settings; base='http://127.0.0.1:%BACKEND_PORT%'; body=json.dumps({'email':settings.demo_email,'password':settings.demo_password}).encode(); req=urllib.request.Request(base+'/api/auth/login',data=body,headers={'Content-Type':'application/json'}); token=json.load(urllib.request.urlopen(req,timeout=3))['token']; req=urllib.request.Request(base+'/api/targets',headers={'Authorization':'Bearer '+token}); names={item['name'] for item in json.load(urllib.request.urlopen(req,timeout=3))}; sys.exit(0 if {'DemoPay','VulnBank'} <= names else 1)" >nul 2>nul
exit /b %errorlevel%

:check_frontend
"%PYTHON%" -c "import json,sys,urllib.request; base='http://127.0.0.1:%FRONTEND_PORT%'; r=urllib.request.urlopen(base+'/',timeout=2); page=r.read().decode('utf-8','replace'); expected='/src/main.jsx' if '%FRONTEND_SCRIPT%'=='dev' else '/assets/'; sys.path.insert(0,r'%~dp0backend'); from app.config import settings; payload=json.dumps({'email':settings.demo_email,'password':settings.demo_password}).encode(); req=urllib.request.Request(base+'/api/auth/login',data=payload,headers={'Content-Type':'application/json'}); token=json.load(urllib.request.urlopen(req,timeout=3))['token']; req=urllib.request.Request(base+'/api/targets',headers={'Authorization':'Bearer '+token}); names={item['name'] for item in json.load(urllib.request.urlopen(req,timeout=3))}; sys.exit(0 if r.status==200 and 'APISentry' in page and expected in page and {'DemoPay','VulnBank'} <= names else 1)" >nul 2>nul
exit /b %errorlevel%

:port_in_use
"%PYTHON%" -c "import socket,sys; s=socket.socket(); s.settimeout(1); used=s.connect_ex(('127.0.0.1',int('%~1'))); s.close(); sys.exit(0 if used==0 else 1)" >nul 2>nul
exit /b %errorlevel%
