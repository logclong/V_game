@echo off
rem Load the compiled .sof into the FPGA over JTAG (SRAM: lost at power-off). Use for testing.
setlocal
set Q=C:\altera_lite\25.1std\quartus\bin64
if defined QUARTUS_ROOTDIR set Q=%QUARTUS_ROOTDIR%\bin64
cd /d "%~dp0.."
for %%f in (*.qpf) do set PROJ=%%~nf
set SOF=%PROJ%.sof
if not exist "%SOF%" if exist "output_files\%PROJ%.sof" set SOF=output_files\%PROJ%.sof
"%Q%\quartus_pgm" -l
"%Q%\quartus_pgm" -c "USB-Blaster [USB-0]" -m JTAG -o "p;%SOF%@1"
