@echo off
rem Run this while Black Ops III is open in the multiplayer lobby, not in a match.
cd /d "%~dp0"
python fix_clantag.py
echo.
pause
