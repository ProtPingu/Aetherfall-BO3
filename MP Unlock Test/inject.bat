@echo off
rem TEST. Run this while Black Ops III is open and you are in a PRIVATE multiplayer lobby with bots.
setlocal
cd /d "%~dp0"
set "ACTS=%~dp0..\acts\bin\acts.exe"
set "TARGET=scripts/shared/duplicaterender_mgr.gsc"
if not exist "%ACTS%" goto noacts

echo Compiling...
if exist compiled.gscc del compiled.gscc
"%ACTS%" gscc -g bo3 -p pc --name %TARGET% -o compiled scripts
if not "%errorlevel%"=="0" goto badcompile
if not exist compiled.gscc goto updated

echo.
echo Injecting...
python "%~dp0inject.py"
if not "%errorlevel%"=="0" goto badinject
echo.
echo Done. Start the private match now, with bots only.
pause
exit /b 0

:noacts
echo Could not find acts at "%ACTS%"
goto failed
:badcompile
echo.
echo Compile failed. Fix the errors above and try again.
goto failed
:updated
echo.
echo Nothing was compiled. acts may have just updated itself: wait a few seconds and run this again.
goto failed
:badinject
echo.
echo Inject failed. The reason is above.
:failed
pause
exit /b 1
