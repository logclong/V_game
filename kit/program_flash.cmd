@echo off
rem Write the design into the MAX 10's on-chip flash (.pof), so the board boots straight into
rem the game on power-up - handy for the pass-off and for showing it at interviews.
rem Takes ~30 s. Re-run after every rebuild you want to keep.
setlocal
set Q=C:\altera_lite\25.1std\quartus\bin64
if defined QUARTUS_ROOTDIR set Q=%QUARTUS_ROOTDIR%\bin64
cd /d "%~dp0.."
for %%f in (*.qpf) do set PROJ=%%~nf
set POF=%PROJ%.pof
if not exist "%POF%" if exist "output_files\%PROJ%.pof" set POF=output_files\%PROJ%.pof
"%Q%\quartus_pgm" -c "USB-Blaster [USB-0]" -m JTAG -o "p;%POF%"
