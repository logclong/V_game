@echo off
rem Full Quartus compile of the project one folder up. Log goes to kit\build.log (git-ignored).
rem Run as .\build.cmd from PowerShell, or double-click.
setlocal
set Q=C:\altera_lite\25.1std\quartus\bin64
if defined QUARTUS_ROOTDIR set Q=%QUARTUS_ROOTDIR%\bin64
cd /d "%~dp0.."
for %%f in (*.qpf) do set PROJ=%%~nf
echo Compiling %PROJ% ...
"%Q%\quartus_sh" --flow compile %PROJ% > "%~dp0build.log" 2>&1
findstr /B /C:"Error" "%~dp0build.log"
findstr /C:"Full Compilation was" "%~dp0build.log"
python "%~dp0check.py" --after-build
