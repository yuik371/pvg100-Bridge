@echo off
setlocal
cd /d "%~dp0"
py -3 -m venv .venv
if errorlevel 1 goto :error
.venv\Scripts\python.exe -c "import sys; sys.exit(0 if sys.version_info >= (3, 11) else 1)"
if errorlevel 1 (
  echo [ERROR] Python 3.11 or later is required. Install it and retry.
  goto :error
)
.venv\Scripts\python.exe -m pip install --upgrade pip
.venv\Scripts\python.exe -m pip install -r requirements.txt
if not exist ".env" copy .env.example .env
if errorlevel 1 goto :error
echo.
echo Setup finished. Edit .env and place serviceAccountKey.json in this folder.
pause
exit /b 0
:error
echo Setup failed. Check that Python 3.11 or later is installed and available as py -3.
pause
exit /b 1
