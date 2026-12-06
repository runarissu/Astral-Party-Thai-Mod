@echo off
rem Opens the launcher window without a console. Command-line options are passed through.
start "" powershell -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0launcher.ps1" %*
