# toolchain_check: THROWAWAY, not part of the final project

Written by Claude on 2026-12-03 to answer one question before any game code exists: do the
Lab 7 pixel PLL, the Lab 8 ADC PLL, the Lab 8 ADC system and the real DE10-Lite pins
(VGA, KEY, LEDR, ARDUINO_IO) fit together on the 10M50?

`kit_check.vhd` only instantiates those blocks and keeps them alive with counters. It draws
nothing and plays nothing. Don't copy it into the repo (`check.py` fails if you do).

Result: **yes, with one constraint line.** Without it the fitter fails with Error 170084, because
the ADC can only be clocked from PLL_1 or PLL_3. See the last line of `kit_check.qsf`.

Built with Quartus 25.1std Lite: 114 LEs, 2/4 PLLs, 1/2 ADC blocks, 145/288 = 25.17 MHz and
1/5 = 10.0 MHz confirmed in the fit report, all slacks positive.
A second variant (scratch only) clocking the ADC system from the pixel clock also passed.

Rebuild: `C:\altera_lite\25.1std\quartus\bin64\quartus_sh --flow compile kit_check`
