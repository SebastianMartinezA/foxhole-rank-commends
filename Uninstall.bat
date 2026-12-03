@echo off
setlocal
cd /d "%~dp0"
where python >nul 2>nul
if errorlevel 1 (
  echo Borra a mano War\Content\Paks\War-WindowsNoEditor_RankCommends_P.pak
  pause
  exit /b 1
)
python "foxhole_rank_commends.py" --uninstall
echo.
pause
