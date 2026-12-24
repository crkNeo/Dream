@echo off
setlocal
cd /d "%~dp0"
if "%GODOT%"=="" set "GODOT=D:\Godot_v4.7.2\Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (
  echo Godot not found: %GODOT%
  pause
  exit /b 1
)
"%GODOT%" --headless --path "%CD%" --import
start "" "%GODOT%" --path "%CD%" res://scenes/topdown_test.tscn
