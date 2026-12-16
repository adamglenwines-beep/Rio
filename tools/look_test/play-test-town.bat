@echo off
rem Opens the Cala del Ceppo test town. Asks once where Godot 4.7.2 is.
setlocal
cd /d "%~dp0"
if not exist godot_path.txt (
  echo Drag your Godot 4.7.2 program file onto this window, then press Enter.
  set /p G=Godot: 
  call :save
)
set /p G=<godot_path.txt
set G=%G:"=%
set ASSET=1
set CALA=3
if "%1"=="houses" set CALA=1
if "%1"=="harbour" set CALA=2
rem SEA1 and SEA2 test (test/cala-sea): "sea" starts with the wider shallows round Cala, the new sea colour and light, and the modelled floor
set SEAFT=
if "%1"=="sea" set SEA1=1
if "%1"=="sea" set SEA2=1
if "%1"=="sea" set SEAFT=--frametime
if exist "new_look.txt" set LIGHT=1
if not exist "..\..\godot\.godot\imported" (
  echo Preparing pictures and models. This takes some minutes the first time.
  "%G%" --headless --path "..\..\godot" --import
)
"%G%" --path "..\..\godot" -- --play --island --playtest=arrived --sitesdone --alllevels=2 --fixedsun --time=10 %SEAFT%
if errorlevel 1 pause
exit /b
:save
>godot_path.txt echo %G%
exit /b
