@echo off
rem Lanzador del mod Foxhole Rank Commends.
rem Usa Windows PowerShell (viene en Windows, no hay que instalar nada).
setlocal
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Install.ps1" %*
echo.
pause
