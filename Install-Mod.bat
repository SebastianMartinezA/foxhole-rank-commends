@echo off
rem Launcher for the Foxhole Rank Commends mod.
rem Uses Windows PowerShell (ships with Windows, nothing to install).
setlocal
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Install.ps1" %*
echo.
pause
