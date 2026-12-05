@echo off
setlocal
cd /d "%~dp0"

rem Uninstalling does not need Python: Install.ps1 -Uninstall deletes the mod pak.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Install.ps1" -Uninstall
if not "%errorlevel%"=="0" goto fail

echo.
pause
exit /b 0

:fail
echo.
echo Could not uninstall automatically.
echo If you installed with the Python version:
echo   python foxhole_rank_commends.py --uninstall
echo.
echo Or delete this file by hand:
echo   War\Content\Paks\War-WindowsNoEditor_RankCommends_P.pak
echo.
pause
exit /b 1
