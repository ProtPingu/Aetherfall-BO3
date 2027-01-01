@echo off
rem For changing Pingu's Compiler itself: rebuilds both programs with the C# compiler that comes with Windows.
cd /d "%~dp0.."
set CSC="%WINDIR%\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /platform:x64 /optimize
%CSC% /out:bin\pingu.exe /r:bin\TreyarchCompiler.dll /r:Microsoft.CSharp.dll src\*.cs || exit /b 1
rem The window keeps the hash of pingu.exe, so that it notices when that file was changed.
certutil -hashfile bin\pingu.exe SHA256 > "%TEMP%\pingu.sha256" || exit /b 1
%CSC% /target:winexe "/res:%TEMP%\pingu.sha256,pingu.sha256" /win32icon:src\menu\icon.ico "/out:Pingu's Compiler.exe" src\menu\*.cs src\About.cs src\Project.cs src\Source.cs src\Game.cs src\Guard.cs || exit /b 1
