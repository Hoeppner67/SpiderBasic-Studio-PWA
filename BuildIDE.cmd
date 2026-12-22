@echo off
setlocal

set "PUREBASIC_HOME=C:\Users\Thors\AppData\Local\Programs\PureBasic"
set "SPIDERBASIC_HOME=C:\Program Files (x86)\SpiderBasic"
set "PB_JAVASCRIPT=1"

REM Determine the directory containing this CMD file.
set "SCRIPT_DIR=%~dp0"
set "PROJECT_DIR=%SCRIPT_DIR%Source\PureBasicIDE"
set "BUILD_ROOT=%SCRIPT_DIR%Build"

REM Create the build root beside this CMD file.
if not exist "%BUILD_ROOT%\" mkdir "%BUILD_ROOT%"
if errorlevel 1 (
  echo ERROR: Could not create build directory: "%BUILD_ROOT%"
  exit /b 1
)

if not exist "%PROJECT_DIR%\MakeWindows.cmd" (
  echo ERROR: MakeWindows.cmd not found: "%PROJECT_DIR%\MakeWindows.cmd"
  exit /b 1
)

REM The second argument redirects architecture-specific output to Build\x64.
call "%PROJECT_DIR%\MakeWindows.cmd" "%PUREBASIC_HOME%" "%BUILD_ROOT%"
set "BUILD_RESULT=%ERRORLEVEL%"
if not "%BUILD_RESULT%"=="0" goto build_failed

REM Copy only the freshly built IDE executable into the Portable runtime.
set "BUILD_EXE=%BUILD_ROOT%\x64\SpiderBasic.exe"
set "PORTABLE_DIR=%SCRIPT_DIR%Portable"
set "PORTABLE_EXE=%PORTABLE_DIR%\SpiderBasic.exe"

if not exist "%BUILD_EXE%" (
  echo ERROR: Build reported success, but the executable is missing: "%BUILD_EXE%"
  set "BUILD_RESULT=1"
  goto build_finished
)
if not exist "%PORTABLE_DIR%\" (
  echo ERROR: Portable directory not found: "%PORTABLE_DIR%"
  set "BUILD_RESULT=1"
  goto build_finished
)

copy /Y "%BUILD_EXE%" "%PORTABLE_EXE%" >nul
if errorlevel 1 (
  echo ERROR: Could not update Portable\SpiderBasic.exe. Is the IDE still running?
  set "BUILD_RESULT=1"
  goto build_finished
)

echo.
echo Portable executable updated: "%PORTABLE_EXE%"
goto build_finished

:build_failed
echo.
echo ERROR: IDE build failed. Portable was not modified.

:build_finished
endlocal & exit /b %BUILD_RESULT%
