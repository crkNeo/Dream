@echo off
setlocal
cd /d "%~dp0"
if "%GODOT%"=="" set "GODOT=D:\Godot_v4.7.2\Godot_v4.7.2-stable_win64.exe"
"%GODOT%" --headless --path "%CD%" --import --log-file "%CD%\tests\output\import.log"
"%GODOT%" --path "%CD%" --fixed-fps 60 --write-movie "%CD%\tests\output\show.avi" --log-file "%CD%\tests\output\show.log" res://tests/show.tscn -- %*
exit /b 0
