@echo off
setlocal EnableExtensions DisableDelayedExpansion
rem Phase 0.1.0: native Windows baseline with guarded patch in fresh copy only.
rem All four arguments are directory paths. The fourth must NOT exist.
if "%~1"=="" goto usage
if "%~2"=="" goto usage
if "%~3"=="" goto usage
if "%~4"=="" goto usage
if not "%~5"=="" goto usage

set "SBSTUDIO_SOURCE=%~f1"
set "SBSTUDIO_PB_INPUT=%~f2"
set "SBSTUDIO_SB_INPUT=%~f3"
set "SBSTUDIO_RUN=%~f4"
set "PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
set "ROBO=%SystemRoot%\System32\robocopy.exe"
echo [PRECHECK] Source:       "%SBSTUDIO_SOURCE%"
echo [PRECHECK] PureBasic:    "%SBSTUDIO_PB_INPUT%"
echo [PRECHECK] SpiderBasic:  "%SBSTUDIO_SB_INPUT%"
echo [PRECHECK] New build:    "%SBSTUDIO_RUN%"
set "ENTERED="
set "RUN_CREATED="
set "STEP=Preflight - Windows tools"
set "REQUIRED=%PS%"
if not exist "%REQUIRED%" goto missing
set "REQUIRED=%ROBO%"
if not exist "%REQUIRED%" goto missing
set "STEP=Preflight - directory and isolation checks"
echo [PRECHECK] Checking directory existence, overlap and reparse points...

rem Use literal paths, reject overlaps, existing destinations and reparse points.
rem The destination parent must already exist. Do not run as administrator.
"%PS%" -NoProfile -NonInteractive -Command "$ErrorActionPreference='Stop'; $p=@($env:SBSTUDIO_SOURCE,$env:SBSTUDIO_PB_INPUT,$env:SBSTUDIO_SB_INPUT,$env:SBSTUDIO_RUN); for($i=0;$i -lt 4;$i++){if($p[$i] -notmatch '^[A-Za-z]:\\.+'){throw 'Only local non-root drive paths are supported.'}; $p[$i]=[IO.Path]::GetFullPath($p[$i]).TrimEnd('\'); if($i -lt 3){$item=Get-Item -LiteralPath $p[$i] -Force; if(!$item.PSIsContainer){throw 'Input is not a directory.'}; $p[$i]=$item.FullName.TrimEnd('\')} }; if(Test-Path -LiteralPath $p[3]){throw 'Build destination already exists.'}; $parent=Get-Item -LiteralPath ([IO.Path]::GetDirectoryName($p[3])) -Force; if(!$parent.PSIsContainer){throw 'Destination parent is not a directory.'}; $p[3]=[IO.Path]::Combine($parent.FullName,[IO.Path]::GetFileName($p[3])); for($i=0;$i -lt 4;$i++){for($j=$i+1;$j -lt 4;$j++){if($p[$i] -ieq $p[$j] -or $p[$i].StartsWith($p[$j]+'\',[StringComparison]::OrdinalIgnoreCase) -or $p[$j].StartsWith($p[$i]+'\',[StringComparison]::OrdinalIgnoreCase)){throw 'Input and destination directories must be disjoint.'}}; $d=if($i -eq 3){$parent}else{Get-Item -LiteralPath $p[$i] -Force}; while($d){if($d.Attributes -band [IO.FileAttributes]::ReparsePoint){throw ('Reparse point: '+$d.FullName)}; $d=$d.Parent}; if($i -lt 3){$dirs=New-Object 'System.Collections.Generic.Stack[string]'; $dirs.Push($p[$i]); while($dirs.Count){foreach($f in (Get-ChildItem -LiteralPath ($dirs.Pop()) -Force)){if($f.Attributes -band [IO.FileAttributes]::ReparsePoint){throw ('Reparse point: '+$f.FullName)}; if($f.PSIsContainer){$dirs.Push($f.FullName)}}}} }; Write-Host 'Directory preflight OK'"
if errorlevel 1 goto fail

set "STEP=Preflight - required source and compiler files"
echo [PRECHECK] Checking required files...
set "REQUIRED=%SBSTUDIO_SOURCE%\PureBasicIDE\PureBasic.pb"
if not exist "%REQUIRED%" goto missing
set "REQUIRED=%SBSTUDIO_SOURCE%\PureBasicIDE\tools\makebuildinfo.pb"
if not exist "%REQUIRED%" goto missing
set "REQUIRED=%SBSTUDIO_SOURCE%\PureBasicIDE\tools\makeversion.pb"
if not exist "%REQUIRED%" goto missing
set "REQUIRED=%SBSTUDIO_SOURCE%\PureBasicIDE\tools\maketheme.pb"
if not exist "%REQUIRED%" goto missing
set "REQUIRED=%SBSTUDIO_SOURCE%\PureBasicIDE\data\SpiderBasic\Logo.ico"
if not exist "%REQUIRED%" goto missing
set "REQUIRED=%SBSTUDIO_PB_INPUT%\Compilers\pbcompiler.exe"
if not exist "%REQUIRED%" goto missing
set "REQUIRED=%SBSTUDIO_SB_INPUT%\Compilers\sbcompiler.exe"
if not exist "%REQUIRED%" goto missing
set "REQUIRED=%SBSTUDIO_SB_INPUT%\SpiderBasic.exe"
if not exist "%REQUIRED%" goto missing
echo [PRECHECK] All required files found.

set "STEP=Create fresh build directory"
mkdir "%SBSTUDIO_RUN%"
if errorlevel 1 goto fail
set "RUN_CREATED=1"
set "PUREBASIC_HOME=%SBSTUDIO_RUN%\PureBasic-Test"
set "SPIDERBASIC_HOME=%SBSTUDIO_RUN%\SpiderBasic-Test"
set "SRC=%SBSTUDIO_RUN%\Source"
set "IDE=%SRC%\PureBasicIDE"

set "STEP=Copy source baseline"
"%ROBO%" "%SBSTUDIO_SOURCE%" "%SRC%" /E /COPY:DAT /DCOPY:DA /R:0 /W:0 /XJ /XD Build .git /XF .git /NFL /NDL /NJH /NJS /NP
if errorlevel 8 goto fail
set "STEP=Apply or verify RunOnce compatibility patch in copied source"
"%PS%" -NoProfile -NonInteractive -Command "$ErrorActionPreference='Stop'; $path=Join-Path $env:SRC 'PureBasicIDE\WindowsMisc.pb'; $enc=[Text.Encoding]::GetEncoding(28591); $source=$enc.GetString([IO.File]::ReadAllBytes($path)); $matches=[regex]::Matches($source,'(?ms)^  Procedure RunOnce_Startup\(InitialSourceLine\)\r?\n.*?^  EndProcedure(?=\r?$)'); if($matches.Count -ne 1){throw 'RunOnce_Startup context not unique; no patch applied.'}; $m=$matches[0]; $lf=[string][char]10; $crlf=[string][char]13+$lf; $old=$m.Value.Replace($crlf,$lf); $sha=[Security.Cryptography.SHA256]::Create(); try{$hash=[BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($old))).Replace('-','').ToLowerInvariant(); if($hash -eq 'c052ba2238956f310e752e0e3d51d9fc9435ccbc58e10b24b76fc73c64a837b7'){Write-Host 'RunOnce compatibility patch already present; no change.'} elseif($hash -eq 'e64876790ffac6798b940e701cd34bb0545b2555dfa6de18dc49d1c8f1614cce'){$new=$old.Replace('    Protected copydata.COPYDATASTRUCT','    Protected copydata.COPYDATASTRUCT'+$lf+'    Protected InstallationID.i, Done.i, GiveUp.q, NoAnswer.q').Replace('GiveUp.q = ElapsedMilliseconds() + 20000','GiveUp = ElapsedMilliseconds() + 20000').Replace('NoAnswer.q = ElapsedMilliseconds() + 1500','NoAnswer = ElapsedMilliseconds() + 1500'); $check=[BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($new))).Replace('-','').ToLowerInvariant(); if($check -ne 'c052ba2238956f310e752e0e3d51d9fc9435ccbc58e10b24b76fc73c64a837b7'){throw 'Patch output verification failed.'}; if($m.Value.Contains($crlf)){$new=$new.Replace($lf,$crlf)}; $result=$source.Substring(0,$m.Index)+$new+$source.Substring($m.Index+$m.Length); [IO.File]::WriteAllBytes($path,$enc.GetBytes($result)); Write-Host 'Applied verified RunOnce compatibility patch to build copy.'}else{throw ('Unknown RunOnce_Startup revision: '+$hash+'; no patch applied. Use original ZIP or the documented corrected source (b9fc15d).')}}finally{$sha.Dispose()}"
if errorlevel 1 goto fail
set "STEP=Copy PureBasic"
"%ROBO%" "%SBSTUDIO_PB_INPUT%" "%PUREBASIC_HOME%" /E /COPY:DAT /DCOPY:DA /R:0 /W:0 /XJ /NFL /NDL /NJH /NJS /NP
if errorlevel 8 goto fail
set "STEP=Copy SpiderBasic"
"%ROBO%" "%SBSTUDIO_SB_INPUT%" "%SPIDERBASIC_HOME%" /E /COPY:DAT /DCOPY:DA /R:0 /W:0 /XJ /XF SpiderBasic.prefs Tools.prefs Templates.prefs History.db UpdateCheck.xml /NFL /NDL /NJH /NJS /NP
if errorlevel 8 goto fail

set "STEP=Configure isolated environment"
set "PB=%PUREBASIC_HOME%\Compilers\pbcompiler.exe"
set "SB=%SPIDERBASIC_HOME%\Compilers\sbcompiler.exe"
set "PB_WINDOWS=1"
set "PB_PROCESSOR=X86"
set "PB_JAVASCRIPT=1"
set "PB_SUBSYSTEM=purelibraries/"
set "PATH=%PUREBASIC_HOME%\Compilers;%PUREBASIC_HOME%;%SPIDERBASIC_HOME%\Compilers;%SPIDERBASIC_HOME%;%PATH%"
rem Do not attribute a parent Git repository's commit to the extracted ZIP.
set "GIT_DIR="
set "GIT_WORK_TREE="
set "GIT_COMMON_DIR="
set "GIT_CEILING_DIRECTORIES=%SBSTUDIO_RUN%"
pushd "%IDE%"
if errorlevel 1 goto fail
set "ENTERED=1"
set "BUILD=Build\x86"
mkdir "%BUILD%"
if errorlevel 1 goto fail
type nul > "%BUILD%\dummy"
if errorlevel 1 goto fail

set "STEP=Verify compiler versions"
"%PB%" /VERSION > "%BUILD%\PureBasic-version.txt" 2>&1
type "%BUILD%\PureBasic-version.txt"
"%SB%" /VERSION > "%BUILD%\SpiderBasic-version.txt" 2>&1
type "%BUILD%\SpiderBasic-version.txt"
rem The SB /VERSION exit code may be nonzero even on valid output.
"%PS%" -NoProfile -NonInteractive -Command "$ErrorActionPreference='Stop'; $pb=Get-Content -LiteralPath 'Build\x86\PureBasic-version.txt' -Raw; $sb=Get-Content -LiteralPath 'Build\x86\SpiderBasic-version.txt' -Raw; if($pb -notmatch '(?im)^PureBasic\s+6[.]5(?:0)?\s+\(Windows\s+-\s+x86\)'){throw 'Expected PureBasic 6.50 x86.'}; if($sb -notmatch '(?im)^SpiderBasic\s+4[.]00\s+\(Windows\s+-\s+x86\)'){throw 'Expected SpiderBasic 4.00 x86.'}; Write-Host 'Compiler version output OK'"
if errorlevel 1 goto fail

set "STEP=Compile upstream theme generator"
"%PB%" /QUIET /CONSOLE "tools\maketheme.pb" /EXE "%BUILD%\maketheme.exe"
if errorlevel 1 goto fail
if not exist "%BUILD%\maketheme.exe" goto fail
set "STEP=Generate theme archives"
"%BUILD%\maketheme.exe" "%BUILD%\DefaultTheme.zip" "data\DefaultTheme"
if errorlevel 1 goto fail
"%BUILD%\maketheme.exe" "%BUILD%\SilkTheme.zip" "data\SilkTheme"
if errorlevel 1 goto fail

set "STEP=Compile upstream build-info generator"
"%PB%" /QUIET /LINENUMBERING /CONSOLE "tools\makebuildinfo.pb" /EXE "%BUILD%\makebuildinfo.exe"
if errorlevel 1 goto fail
if not exist "%BUILD%\makebuildinfo.exe" goto fail
set "STEP=Generate BuildInfo.pb"
"%BUILD%\makebuildinfo.exe" "%BUILD%"
if errorlevel 1 goto fail

set "STEP=Compile upstream version-resource generator"
"%PB%" /QUIET /CONSOLE "tools\makeversion.pb" /EXE "%BUILD%\makeversion.exe"
if errorlevel 1 goto fail
if not exist "%BUILD%\makeversion.exe" goto fail
set "STEP=Generate VersionInfo.rc (SpiderBasic)"
"%BUILD%\makeversion.exe" ide "%BUILD%\VersionInfo.rc" "%IDE%\data\SpiderBasic\Logo.ico"
if errorlevel 1 goto fail

set "STEP=Verify generated build inputs"
"%PS%" -NoProfile -NonInteractive -Command "$ErrorActionPreference='Stop'; $b='Build\x86'; foreach($n in 'BuildInfo.pb','VersionInfo.rc','DefaultTheme.zip','SilkTheme.zip'){if((Get-Item -LiteralPath (Join-Path $b $n)).Length -le 0){throw ('Empty generated file: '+$n)}}; $bi=Get-Content -LiteralPath (Join-Path $b 'BuildInfo.pb') -Raw; foreach($k in 'Branch','Revision','Compiler','Version','User'){if($bi -notmatch ('(?m)^#BUILDINFO_'+$k+'\s*=')){throw ('Missing build-info key: '+$k)}}; if($bi -notmatch 'PureBasic\s+6[.]5(?:0)?\s+\(Windows\s+-\s+x86\)'){throw 'BuildInfo compiler/version not recognized.'}; $rc=Get-Content -LiteralPath (Join-Path $b 'VersionInfo.rc') -Raw; $quote=[char]34; if($rc -notmatch '(?im)^\s*PRODUCTVERSION\s+4\s*,\s*0{1,2}\s*,\s*0\s*,\s*0\s*$' -or $rc -notmatch '(?im)^\s*FILEVERSION\s+4\s*,\s*0{1,2}\s*,\s*0\s*,\s*0\s*$' -or $rc -notmatch ('(?im)^\s*VALUE\s+'+$quote+'ProductName'+$quote+'\s*,\s*'+$quote+'SpiderBasic\\0'+$quote+'\s*$')){throw 'Version resource is not for SpiderBasic 4.00.'}; Add-Type -AssemblyName System.IO.Compression.FileSystem; foreach($n in 'DefaultTheme.zip','SilkTheme.zip'){$z=[IO.Compression.ZipFile]::OpenRead((Join-Path (Get-Location).Path (Join-Path $b $n))); try{if($z.Entries.Count -eq 0){throw ('Empty theme: '+$n)}}finally{$z.Dispose()}}"
if errorlevel 1 goto fail

set "STEP=Compile baseline SpiderBasic IDE (x86) with verified RunOnce fix"
"%PB%" /QUIET "PureBasic.pb" /EXE "%BUILD%\SpiderBasic.exe" /THREAD /UNICODE /XP /USER /ICON "data\SpiderBasic\Logo.ico" /DPIAWARE /OPTIMIZER /RESOURCE "%BUILD%\VersionInfo.rc" /CONSTANT SpiderBasic=1
if errorlevel 1 goto fail
set "STEP=Check output PE and version resource"
"%PS%" -NoProfile -NonInteractive -Command "$ErrorActionPreference='Stop'; $f=Get-Item -LiteralPath 'Build\x86\SpiderBasic.exe'; $r=[IO.BinaryReader]::new([IO.File]::OpenRead($f.FullName)); try{if($r.ReadUInt16() -ne 0x5a4d){throw 'Not an MZ executable.'}; $r.BaseStream.Position=0x3c; $r.BaseStream.Position=$r.ReadInt32(); if($r.ReadUInt32() -ne 0x4550 -or $r.ReadUInt16() -ne 0x014c){throw 'Not a Windows x86 PE (I386).'}; $r.BaseStream.Position+=18; if($r.ReadUInt16() -ne 0x10b){throw 'Not a PE32 optional header.'}}finally{$r.Dispose()}; $v=$f.VersionInfo; foreach($prefix in 'Product','File'){foreach($part in 'Major','Minor','Build','Private'){$expected=0; if($part -eq 'Major'){$expected=4}; $key=$prefix+$part+'Part'; if($v.$key -ne $expected){throw ('Unexpected '+$key+': '+$v.$key+' (expected '+$expected+')')}}}; $versionPattern='^(?:SpiderBasic\s+)?4\.0{1,2}(?:\.0){0,2}(?:\s+\(Windows\s+-\s+x86\))?$'; $rules=@{ProductName='^SpiderBasic$'; ProductVersion=$versionPattern; FileVersion=$versionPattern; OriginalFilename='^SpiderBasic\.exe$'}; foreach($key in 'ProductName','ProductVersion','FileVersion','OriginalFilename'){$value=[string]$v.$key; if([string]::IsNullOrWhiteSpace($value)){Write-Warning ('Missing version text: '+$key+' (also reported for original SB 4.00).')} elseif($value.Trim() -notmatch $rules[$key]){throw ('Contradictory '+$key+': '+$value)}}; Write-Host 'Built x86 SpiderBasic executable verified (file only)'"
if errorlevel 1 goto fail

set "STEP=Deploy resources to new SpiderBasic test copy"
if not exist "%SPIDERBASIC_HOME%\Catalogs\." mkdir "%SPIDERBASIC_HOME%\Catalogs"
if not exist "%SPIDERBASIC_HOME%\Catalogs\." goto fail
if not exist "%SPIDERBASIC_HOME%\Themes\." mkdir "%SPIDERBASIC_HOME%\Themes"
if not exist "%SPIDERBASIC_HOME%\Themes\." goto fail
if not exist "%SPIDERBASIC_HOME%\ColorSchemes\." mkdir "%SPIDERBASIC_HOME%\ColorSchemes"
if not exist "%SPIDERBASIC_HOME%\ColorSchemes\." goto fail
copy /y "data\ColorTable.xml" "%SPIDERBASIC_HOME%\Catalogs\ColorTable.xml" >nul
if errorlevel 1 goto fail
copy /y "data\DefaultColorSchemes\*" "%SPIDERBASIC_HOME%\ColorSchemes\" >nul
if errorlevel 1 goto fail
copy /y "%BUILD%\SilkTheme.zip" "%SPIDERBASIC_HOME%\Themes\SilkTheme.zip" >nul
if errorlevel 1 goto fail

set "STEP=Deploy verified executable to new SpiderBasic test copy"
copy /y "%SPIDERBASIC_HOME%\SpiderBasic.exe" "%BUILD%\SpiderBasic-original.exe" >nul
if errorlevel 1 goto fail
copy /y "%BUILD%\SpiderBasic.exe" "%SPIDERBASIC_HOME%\SpiderBasic.exe" >nul
if errorlevel 1 goto fail
"%SystemRoot%\System32\fc.exe" /b "%BUILD%\SpiderBasic.exe" "%SPIDERBASIC_HOME%\SpiderBasic.exe" >nul
if errorlevel 1 goto fail

popd
echo.
echo BUILD OK - file checks only. Runtime verification still required.
echo Start manually after closing all original IDE instances:
echo   "%SPIDERBASIC_HOME%\SpiderBasic.exe" /PORTABLE
exit /b 0

:missing
echo [ERROR] Required file not found: "%REQUIRED%"
goto fail

:fail
if defined ENTERED popd
echo.
echo BUILD FAILED at: %STEP%
echo Do not launch an incomplete test installation.
if defined RUN_CREATED echo The new run directory is kept for diagnosis.
if not defined RUN_CREATED echo No new build directory was successfully created by this run.
echo No automatic cleanup or retry is performed.
exit /b 1

:usage
echo Usage: BuildSpiderBasic.cmd "source root" "PureBasic input" "SpiderBasic input" "new build directory"
echo The last directory must not exist; its parent must exist.
exit /b 2
