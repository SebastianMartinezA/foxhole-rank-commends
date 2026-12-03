@echo off
setlocal
cd /d "%~dp0"

rem "python -c" y no "where python": en Windows 10/11 el alias de la Microsoft
rem Store esta en el PATH aunque Python no este instalado, y "where" lo da por
rem bueno (despues abre la Store en vez de correr el script).
python -c "import sys" >nul 2>nul
if errorlevel 1 goto nopython

python "foxhole_rank_commends.py" %*
set "RC=%errorlevel%"
echo.
pause
exit /b %RC%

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
