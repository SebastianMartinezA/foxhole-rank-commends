@echo off
setlocal
cd /d "%~dp0"
where python >nul 2>nul
if errorlevel 1 goto nopython
python "foxhole_rank_commends.py" %*
echo.
pause
exit /b 0

:nopython
echo Python 3 no esta instalado (o no esta en el PATH).
echo.
echo No hace falta: cerra esta ventana y usa Instalar-Mod.bat,
echo que corre con el PowerShell que ya trae Windows.
echo.
echo Si igual queres la version Python:
echo 1) Instalalo desde https://python.org  (tildar "Add python.exe to PATH")
echo 2) Volve a correr este archivo.
echo.
pause
exit /b 1
