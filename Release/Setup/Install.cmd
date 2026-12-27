@echo off
setlocal
title sbStudioPWA Setup
echo.
echo ==========================================
echo          sbStudioPWA Setup
echo ==========================================
echo.
echo This setup adds sbStudioPWA to an existing
echo SpiderBasic installation.
echo.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Install.ps1" %*
if errorlevel 1 (
  echo.
  echo Installation failed. See the error message above.
  pause
  exit /b 1
)
echo.
echo Setup finished.
pause
exit /b 0
