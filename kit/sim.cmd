@echo off
rem Simulate ..\FinalProject in Questa and save VGA frames as PNG/GIF in sim\out\.
rem Examples:  .\sim.cmd --frames 6 --drop 20      .\sim.cmd --adc 0:4095 --frames 10
python "%~dp0sim\sim.py" %*
