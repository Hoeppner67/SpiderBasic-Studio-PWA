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

endlocal & exit /b %BUILD_RESULT%
