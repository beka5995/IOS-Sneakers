@echo off
cd /d "%~dp0"
call flutter pub get
if errorlevel 1 goto failed
call flutter run -d chrome
if errorlevel 1 goto failed
exit /b 0
:failed
pause
exit /b 1
