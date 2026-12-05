@echo off
setlocal
cd /d "%~dp0"

rem "python -c" instead of "where python": on Windows 10/11 the Microsoft Store
rem alias sits in PATH even when Python is not installed, and "where" accepts it
rem (it then opens the Store instead of running the script). This check also
rem rejects Python 2 and 3.0-3.7, which fail later with a misleading message.
python -c "import sys; sys.exit(0 if sys.version_info >= (3, 8) else 1)" >nul 2>nul
if not "%errorlevel%"=="0" goto nopython

python "foxhole_rank_commends.py" %*
set "RC=%errorlevel%"
echo.
pause
exit /b %RC%

:nopython
echo Python 3.8 or newer is not installed (or not in PATH).
echo.
echo You do not need it: close this window and run Install-Mod.bat,
echo which uses the PowerShell that ships with Windows.
echo.
echo If you still want the Python version:
echo 1) Install it from https://python.org  (check "Add python.exe to PATH")
echo 2) Run this file again.
echo.
pause
exit /b 1
