@echo off
setlocal
set "HELP_FILE=%~dp0..\Source\Documentation\SpiderBasic\Deutsch\index.html"
if not exist "%HELP_FILE%" (
  echo Deutsche SpiderBasic-Hilfe nicht gefunden:
  echo "%HELP_FILE%"
  exit /b 1
)
start "" "%HELP_FILE%"
endlocal
