@echo off
rem Builds and runs the tests. They use a stand-in process, never the game.
cd /d "%~dp0"
if not exist padding.bin fsutil file createnew padding.bin 4194304 >nul
certutil -hashfile ..\bin\pingu.exe SHA256 > "%TEMP%\pingu-tests.sha256" || exit /b 1
"%WINDIR%\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /platform:x64 /nowarn:649 /main:Tests /out:tests.exe /res:padding.bin "/res:%TEMP%\pingu-tests.sha256,pingu.sha256" Tests.cs WindowTests.cs ..\src\Source.cs ..\src\Game.cs ..\src\Guard.cs ..\src\Project.cs ..\src\menu\*.cs || exit /b 1
.\tests.exe
