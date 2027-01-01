@echo off
rem Run this once after downloading. It gets the compiler engine from its author.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0src\get-engine.ps1" %*
set RESULT=%errorlevel%
if not defined PINGU_NO_PAUSE pause
exit /b %RESULT%
