@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Setup-IndexOnFrame.ps1" -Revert
pause
