@echo off
rem EXE1: double-click this to make Borgo as a program of its own, from the version that is here now. It says what it does. (tools\program\make_program.ps1)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\program\make_program.ps1"
echo.
pause
