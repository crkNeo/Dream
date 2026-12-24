@echo off
setlocal
cd /d "%~dp0"
if "%GODOT%"=="" set "GODOT=D:\Godot_v4.7.2\Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (
  echo Godot not found: %GODOT%
  pause
  exit /b 1
)
if exist "tests\output\result.txt" del "tests\output\result.txt"
if exist "tests\output\result_topdown.txt" del "tests\output\result_topdown.txt"
if exist "tests\output\result_story.txt" del "tests\output\result_story.txt"
"%GODOT%" --headless --path "%CD%" --import --log-file "%CD%\tests\output\import_first.log"
rem The very first import of a fresh copy may exit with an error, so import twice.
"%GODOT%" --headless --path "%CD%" --import --log-file "%CD%\tests\output\import.log"
if not "%ERRORLEVEL%"=="0" goto failed
"%GODOT%" --path "%CD%" --quit-after 7200 --log-file "%CD%\tests\output\run.log" res://tests/test_runner.tscn
if not "%ERRORLEVEL%"=="0" goto failed
if not exist "tests\output\result.txt" goto failed
"%GODOT%" --path "%CD%" --quit-after 14400 --log-file "%CD%\tests\output\run_story.log" res://tests/story_runner.tscn
if not "%ERRORLEVEL%"=="0" goto failed
if not exist "tests\output\result_story.txt" goto failed
"%GODOT%" --path "%CD%" --quit-after 7200 --log-file "%CD%\tests\output\run_topdown.log" res://tests/topdown_runner.tscn
if not "%ERRORLEVEL%"=="0" goto failed
if not exist "tests\output\result_topdown.txt" goto failed
findstr /c:"SHADER ERROR" /c:"SCRIPT ERROR" /c:"ERROR:" "tests\output\run.log" "tests\output\run_topdown.log" "tests\output\run_story.log"
if not errorlevel 1 goto failed
echo PASSED
exit /b 0
:failed
echo FAILED
echo See tests\output\result.txt and run.log
if not defined NO_PAUSE pause
exit /b 1
