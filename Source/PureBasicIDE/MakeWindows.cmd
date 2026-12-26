@echo off
setlocal

:: ************************************************************************
:: *       Windows IDE build (PureBasic or SpiderBasic configuration)     *
:: ************************************************************************
::
:: PureBasic (unchanged default):
::   MakeWindows.cmd <PureBasic installation directory>
::
:: SpiderBasic:
::   set "PUREBASIC_HOME=C:\PureBasic"
::   set "SPIDERBASIC_HOME=C:\SpiderBasic"
::   set "PB_JAVASCRIPT=1"
::   MakeWindows.cmd "%PUREBASIC_HOME%"
::
:: The IDE itself is always compiled with the native PureBasic compiler.
:: PB_JAVASCRIPT=1 selects the SpiderBasic IDE configuration, target files,
:: resources and SpiderBasic compiler version metadata.
::
:: ************************************************************************

if "%~1"=="" goto usage

set "PUREBASIC_HOME=%~1"
if not exist "%PUREBASIC_HOME%\Compilers\PBCompiler.exe" (
  echo ERROR: PureBasic compiler not found: "%PUREBASIC_HOME%\Compilers\PBCompiler.exe"
  exit /b 1
)

set "PATH=%PUREBASIC_HOME%\Compilers;%PUREBASIC_HOME%;%PATH%"
cd /d "%~dp0"
if errorlevel 1 exit /b 1

:: Default configuration remains PureBasic.
if not "%PB_JAVASCRIPT%"=="1" goto purebasic_mode

:spiderbasic_mode
if "%SPIDERBASIC_HOME%"=="" (
  echo ERROR: Set SPIDERBASIC_HOME to the SpiderBasic installation directory.
  exit /b 1
)
if not exist "%SPIDERBASIC_HOME%\Compilers\sbcompiler.exe" (
  echo ERROR: SpiderBasic compiler not found: "%SPIDERBASIC_HOME%\Compilers\sbcompiler.exe"
  exit /b 1
)
PBCompiler /VERSION | findstr /C:"PureBasic 6.50" >nul
if errorlevel 1 (
  echo ERROR: The SpiderBasic IDE must be built with PureBasic 6.50.
  exit /b 1
)
PBCompiler /VERSION | findstr /C:" - x64)" >nul
if errorlevel 1 (
  echo ERROR: The SpiderBasic IDE must be built with the PureBasic x64 compiler.
  exit /b 1
)
"%SPIDERBASIC_HOME%\Compilers\sbcompiler.exe" /VERSION | findstr /C:"SpiderBasic 4.00" >nul
if errorlevel 1 (
  echo ERROR: SpiderBasic 4.10 beta 1 compiler is required for this build.
  exit /b 1
)
:: SpiderBasic 4.10 beta 1 sbcompiler.exe may be a 32-bit Windows process.
:: It is used for version metadata; the native IDE is built as x64 by PBCompiler.
if not exist "data\SpiderBasic\Logo.ico" (
  echo ERROR: SpiderBasic IDE icon is missing: data\SpiderBasic\Logo.ico
  exit /b 1
)
set "TARGET_HOME=%SPIDERBASIC_HOME%"
set "TARGET_NAME=SpiderBasic"
set "IDE_ICON=data\SpiderBasic\Logo.ico"
set "SOURCE_ICON=data\SpiderBasic\Logo.ico"
set "IDE_CONSTANTS=/CONSTANT SpiderBasic=1"
goto configuration_ready

:purebasic_mode
set "PB_JAVASCRIPT=0"
set "TARGET_HOME=%PUREBASIC_HOME%"
set "TARGET_NAME=PureBasic"
set "IDE_ICON=data\PBLogoBig.ico"
set "SOURCE_ICON=data\PBSourceFile.ico"
set "IDE_CONSTANTS="

:configuration_ready
@echo on

:: Match the processor-specific directory used by CompilerFlags.pb.
:: Optional second argument selects the build root. Without it, keep the
:: historical Source/PureBasicIDE\Build location.
set "BUILD_ROOT=%~2"
if "%BUILD_ROOT%"=="" set "BUILD_ROOT=Build"
set "BUILD=%BUILD_ROOT%\x86"
PBCompiler /VERSION | findstr /C:" - x64)" >nul && set "BUILD=%BUILD_ROOT%\x64"
PBCompiler /VERSION | findstr /C:" - arm64)" >nul && set "BUILD=%BUILD_ROOT%\arm64"

:: Reset generated files for this build. Windows may briefly keep handles
:: open after a previous compiler/tool process exits, so verify deletion
:: by checking the directory itself and retry instead of trusting ERRORLEVEL.
set "CLEANUP_ATTEMPT=0"
:cleanup_build_dir
if not exist "%BUILD%\" goto build_dir_clean
set /A CLEANUP_ATTEMPT+=1
rmdir /Q /S "%BUILD%"
if not exist "%BUILD%\" goto build_dir_clean
if %CLEANUP_ATTEMPT% GEQ 5 goto build_cleanup_failed
timeout /T 1 /NOBREAK >nul
goto cleanup_build_dir

:build_dir_clean
mkdir "%BUILD%"
if errorlevel 1 goto build_failed
if not exist "%BUILD%\" goto build_failed
type NUL > "%BUILD%\dummy"

:: Generate all build artifacts locally. Do not write into the installed product.
PBCompiler /QUIET /CONSOLE tools\maketheme.pb /EXE "%BUILD%\maketheme.exe"
if errorlevel 1 goto build_failed
"%BUILD%\maketheme.exe" "%BUILD%\DefaultTheme.zip" data\DefaultTheme
if errorlevel 1 goto build_failed
"%BUILD%\maketheme.exe" "%BUILD%\SilkTheme.zip" data\SilkTheme
if errorlevel 1 goto build_failed

:: BuildInfo records the native PureBasic compiler used to build the IDE.
PBCompiler /QUIET /CONSOLE tools\makebuildinfo.pb /EXE "%BUILD%\makebuildinfo.exe"
if errorlevel 1 goto build_failed
"%BUILD%\makebuildinfo.exe" "%BUILD%"
if errorlevel 1 goto build_failed

:: makeversion.pb selects SpiderBasic metadata when PB_JAVASCRIPT=1.
PBCompiler /QUIET /CONSOLE tools\makeversion.pb /EXE "%BUILD%\makeversion.exe"
if errorlevel 1 goto build_failed
"%BUILD%\makeversion.exe" ide "%BUILD%\VersionInfo.rc" "%SOURCE_ICON%"
if errorlevel 1 goto build_failed

:: Compile the native IDE. SpiderBasic mode is selected at compile time only.
:: SpiderBasic output stays in the local build directory; PureBasic keeps its legacy target.
if "%PB_JAVASCRIPT%"=="1" (
  set "OUTPUT_EXE=%BUILD%\SpiderBasic.exe"
) else (
  set "OUTPUT_EXE=%TARGET_HOME%\%TARGET_NAME%.exe"
)
PBCompiler /QUIET PureBasic.pb /EXE "%OUTPUT_EXE%" /THREAD /UNICODE /XP /USER /ICON "%IDE_ICON%" /DPIAWARE /RESOURCE "%BUILD%\VersionInfo.rc" %IDE_CONSTANTS%
if errorlevel 1 goto build_failed

@echo off
echo.
echo BUILD OK: %TARGET_NAME%.exe
echo Output: "%OUTPUT_EXE%"
exit /b 0

:usage
echo Usage:
echo   MakeWindows.cmd ^<PureBasic installation directory^>
echo.
echo PureBasic is the default build. For SpiderBasic, set PUREBASIC_HOME,
echo SPIDERBASIC_HOME and PB_JAVASCRIPT=1 before running this script.
exit /b 2

:build_cleanup_failed
@echo off
echo.
echo ERROR: Build directory could not be removed after 5 attempts: "%BUILD%"
echo Close processes using files in this directory and retry.
exit /b 1

:build_failed
@echo off
echo.
echo BUILD FAILED. Review the first command that reported an error.
exit /b 1
