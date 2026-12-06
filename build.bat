@echo off
setlocal
rem Compiles MacKeysForWindows.ahk into a standalone MacKeysForWindows.exe (no AutoHotkey needed to run it).
set "AHK=%ProgramFiles%\AutoHotkey"
set "COMPILER=%AHK%\Compiler\Ahk2Exe.exe"
if not exist "%COMPILER%" (
  echo Ahk2Exe was not found at "%COMPILER%".
  echo Open AutoHotkey Dash, click "Compile" once to install it, then run build.bat again.
  exit /b 1
)
"%COMPILER%" /in "%~dp0MacKeysForWindows.ahk" /out "%~dp0MacKeysForWindows.exe" /base "%AHK%\v2\AutoHotkey64.exe"
if errorlevel 1 exit /b 1
echo Built %~dp0MacKeysForWindows.exe
