@echo off
setlocal
cd /d "%~dp0"

rem Desinstalar no necesita Python: Install.ps1 -Uninstall borra el pak del mod.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Install.ps1" -Uninstall
if not "%errorlevel%"=="0" goto fallo

echo.
pause
exit /b 0

:fallo
echo.
echo No pude desinstalar automaticamente.
echo Si instalaste con la version Python:
echo   python foxhole_rank_commends.py --uninstall
echo.
echo O borra a mano este archivo:
echo   War\Content\Paks\War-WindowsNoEditor_RankCommends_P.pak
echo.
pause
exit /b 1
