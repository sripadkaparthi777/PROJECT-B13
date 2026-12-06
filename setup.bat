@echo off
setlocal
cd /d "%~dp0"

echo ============================================
echo  APISentry setup
echo ============================================

where python.exe >nul 2>nul
if errorlevel 1 (
  echo Python was not found. Install Python 3.11 or newer and add it to PATH.
  exit /b 1
)
where npm.cmd >nul 2>nul
if errorlevel 1 (
  echo npm was not found. Install Node.js LTS, then run setup.bat again.
  exit /b 1
)

if not exist ".env" (
  if not exist ".env.example" (
    echo .env.example is missing; cannot create the app configuration.
    exit /b 1
  )
  echo Creating .env from .env.example ...
  copy /y ".env.example" ".env" >nul
  if errorlevel 1 (
    echo Failed to create .env.
    exit /b 1
  )
  echo   -^> Edit .env to add your GEMINI_API_KEY ^(optional; a built-in generator is used otherwise^).
)

echo.
echo [1/3] Creating Python virtual environment ...
if not exist "venv" (
  python -m venv venv
  if errorlevel 1 (
    echo Failed to create the Python virtual environment.
    exit /b 1
  )
)
if not exist "venv\Scripts\python.exe" (
  echo The virtual environment is incomplete. Remove only the broken venv folder and rerun setup.bat.
  exit /b 1
)
"venv\Scripts\python.exe" -c "import sys; print('Using Python', sys.version.split()[0]); raise SystemExit(0 if sys.version_info >= (3, 11) else 1)"
if errorlevel 1 (
  echo Python 3.11 or newer is required inside venv.
  exit /b 1
)

echo.
echo [2/3] Installing backend dependencies ...
call "venv\Scripts\python.exe" -m pip install -r backend\requirements.txt
if errorlevel 1 (
  echo Backend dependency installation failed.
  exit /b 1
)

echo.
echo [3/3] Installing frontend dependencies ...
pushd frontend
if exist "package-lock.json" (
  call npm.cmd ci
) else (
  call npm.cmd install
)
if errorlevel 1 (
  popd
  echo Frontend dependency installation failed.
  exit /b 1
)
if exist "src\main.jsx" (
  call npm.cmd run build
  if errorlevel 1 (
    popd
    echo Frontend production build failed.
    exit /b 1
  )
)
popd

if not exist "frontend\dist\index.html" (
  echo No frontend build was found. Restore frontend\src or frontend\dist before running APISentry.
  exit /b 1
)

echo.
echo ============================================
echo  Setup complete. Run run.bat to start APISentry.
echo ============================================
endlocal
exit /b 0
