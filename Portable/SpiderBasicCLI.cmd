@echo off
echo. 
echo SpiderBasic enviromnent for commandline (CLI)
echo Enter 'sbcompiler -h' for more info
echo. 
set SPIDERBASIC_HOME=%CD%
set PATH=%SPIDERBASIC_HOME%\Compilers;%PATH%
cmd /k
