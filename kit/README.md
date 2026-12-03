# ECE-5730 Final Project: Brick Breaker (kit)

Everything in `kit/` is **tooling around** the project: scripts, checks, a simulator and
reference notes. It was written with Claude (AI) on 2026-12-03 and contains no game logic.
The game's VHDL lives in the repo root, one folder up. Mention the kit in the report's AI-2 statement.

## Dates and rules

| What | When | Points |
|---|---|---|
| Pass-off: Dr. Phillips plays the game himself, in person | any time up to **Tue Dec 15, 1:20 pm** (Canvas locks then) | 80 |
| Report PDF upload | **Tue Dec 15, 11:59 pm** | 20 |

- **AI level: AI-2 (Tutor)**, as in every other lab. It isn't in the PDF; Dr. Phillips gave it
  in the Nov 17 lecture at [32:54] ("Is it AI level 2, like all the other labs?" "Yep.").
  Put the AI-2 compliance statement at the top of the report. The VHDL must be yours.
- Pass-off times: his office hours (MTWRF 9:30-10:20, ENLAB 260), or invite him to the lab at
  the old class time (TTh 10:30). "There's nothing that says you have to wait until Tuesday."
- He plays it himself: "Entire game operational" (15 pts) means no glitches, freezes or
  rules you have to explain ("don't put your paddle over there") (Nov 17, [22:06]).
- Spec: Canvas → Final Project Report → `FinalProjectRequirements_Fall2026.pdf`.

## Grading checklist (from the spec, p. 3)

| Pts | Feature | Spec items you will be checked on |
|---|---|---|
| 10 | Initial screen: bricks, mortar, paddle | 640x480; top 240 lines are red 15x7 bricks with 1-px white mortar around every brick, alternate rows offset half a brick; brown 40x5 paddle at the bottom; everything else black |
| 10 | Paddle moves side to side | **pot on the ADC (required for 5730)**; across the whole width. Accelerometer instead = **+10 extra credit** for 5730 |
| 5 | Drop-ball button | one KEY resets, the other drops; ball appears at screen centre (x and y) and falls **straight down**; **5 balls max**, then game over until reset; ignore drop while a ball is in play |
| 10 | Bounces | off the paddle, the top, both sides; you choose the angle scheme and describe it in the report |
| 10 | Falls off the bottom | missed ball leaves the screen and "dies"; a new one must be requested |
| 10 | Knocks bricks out | whole bricks only, only bricks actually hit; if the ball touches two, both go |
| 10 | Sound | **4 different sounds** on an external speaker or piezo: paddle hit, wall/top hit, brick broken, ball died |
| 15 | Entire game operational | he sits down and plays; no freezes, no glitches, no special instructions |
| 20 | Report | rubric: Procedure 8, Results 4, Figures 4, Conclusion 2, Formatting 2 |

Ball: white 10x10 square (or octagon). Speed is your choice. Dr. Phillips suggested about
**8 px per frame** (about 1 s to cross the screen) and possibly speeding up as bricks
disappear. A win screen is optional; "you can just let the ball keep bouncing" (Nov 17, [31:08]).

## What's in the repo now (2026-12-03)

The project compiles (0 errors, 217 LEs, timing met). It shows nothing yet: the screen is black
and the HEX displays show the pot reading. All design code so far is **your own, imported from
earlier labs**, moved into the files you created:

| File | Holds | Imported from / changes |
|---|---|---|
| `top.vhd` | top entity `top`, wires everything | port list = VHDL version of System Builder's `V_game.v` + SW, LEDR, ARDUINO_IO; body = your Lab 7 and Lab 8 top-level instances |
| `screen.vhd` | VGA sync counters, HS/VS, x/y | Lab 7 `flags.vhd`; entity renamed, KEY/flag ports and the flag `case` removed. The visible-area colours go where marked |
| `control.vhd` | ADC sampling (still once per second) | Lab 8 `in_adc.vhd`; entity renamed only |
| `segment.vhd` | hex 7-segment decoder | Lab 5/8, unchanged |
| `pll_1.*` | 25.17 MHz pixel clock (145/288) | Lab 7 wizard files, unchanged |
| `pll_10.*` | 10 MHz ADC clock | Lab 8 wizard files, unchanged |
| `unsaved.qsys`, `adc_config/` | ADC system, channel 1 = header A0 | Lab 8 Platform Designer system + its generated output, unchanged |
| `ball.vhd`, `brick.vhd`, `Bounce.vhd`, `sound.vhd` | empty | add each to `V_game.qsf` once it holds code (`check.py` reminds you) |

Other changes: `V_game.v` (Verilog) was removed and `TOP_LEVEL_ENTITY` is now `top`; ARDUINO_IO,
SW and LEDR pins were added to `V_game.qsf` (from Terasic's golden pin file); a `.gitignore` keeps
Quartus build output out of git.

### The PLL constraint in V_game.qsf (keep it)

With both PLLs in the design, the fitter put `pll_10` on PLL_4 and failed with **Error 170084**,
because the MAX 10 ADC can only be clocked from PLL_1 or PLL_3. The last line of `V_game.qsf` pins it:
`set_location_assignment PLL_1 -to "pll_10:pll_10_inst|altpll:altpll_component|pll_10_altpll:auto_generated|pll1"`.
If you rename `pll_10_inst` in `top.vhd`, change the path to match. `check.py` prints the exact
line if the error comes back.

The ADC system also builds when clocked from the 25.17 MHz pixel clock (tested in a scratch copy of
`toolchain_check/`; not tried on the board). Then the whole game is one clock domain.

## The scripts

Run them from PowerShell as `.\kit\build.cmd` (a bare `build.cmd` gives "not recognized"), or double-click.
They find Quartus through `QUARTUS_ROOTDIR`, which the installer sets.

| Script | Does |
|---|---|
| `build.cmd` | full Quartus compile, log in `kit\build.log`, then runs `check.py` |
| `program.cmd` | loads the `.sof` over JTAG (lost at power-off) |
| `program_flash.cmd` | writes the `.pof` to the MAX 10's flash: the board boots into the game, good for pass-off |
| `sim.cmd [options]` | simulates the design in Questa and saves **what the monitor would show** as PNGs + a GIF |
| `python check.py [--report report.pdf]` | preflight: VHDL-only top, every port pinned, speaker pin, PLL/ADC trap, timing, latches, pixel clock, kit files leaking into the design; with `--report`, AI-2 line, rubric headings, appendix |
| `python appendix.py` | collects your VHDL into `kit/report/appendix_vhdl.md` |
| `python setup_repo.py` | the pin/.gitignore setup above (already applied; re-running changes nothing) |

### The simulator (sim/sim.py)

No monitor needed. It reads `V_game.qsf`, compiles your VHDL in Questa, drives the clocks, KEYs
and pot, and turns VGA_R/G/B/HS/VS into images in `kit\sim\out\V_game\`:

    .\kit\sim.cmd --frames 3                       # reset, then 3 frames: is the wall right?
    .\kit\sim.cmd --frames 10 --drop 20            # press drop at 20 ms, watch the ball fall (frames.gif)
    .\kit\sim.cmd --frames 12 --adc 0:4095         # sweep the pot: does the paddle cross the screen?
    .\kit\sim.cmd --reset-key 1 --drop-key 0       # if your buttons are the other way round

- About 20 s per frame. Frames are ~16.7 ms, so `--drop 20` lands in frame 1.
- In simulation the PLLs become ideal clocks at the same frequencies (the real ALTPLL model
  ran about 100x slower), and the ADC system becomes a stub that returns the `--adc` value.
  `control.vhd` still runs against it. Note that it samples once per second, so the pot only
  shows up after 1 s of simulated time until you speed that up.
- Magenta pixels mean an undriven ('X'/'U') colour bit.
- Needs Questa (installed with Quartus) and its free license file. It looks for
  `LM_LICENSE_FILE`, or `questa_lic.dat` in your user folder.

## Hardware to have on hand

- **Pot** (knob type, not a trimmer: "probably not the kind you need a screwdriver to turn"):
  ECE Store. Wiper to A0, ends to 5 V and GND (see cheatsheet §4).
- **Speaker:** a passive piezo buzzer with a series resistor is fine ("drive that directly from an
  output pin ... through a resistor maybe", Nov 17 [19:46]). It has to be *passive*: an active
  buzzer plays one fixed tone. See cheatsheet §5.
- VGA monitor + cable for the pass-off (same setup as Lab 7).

## Suggested order (he said: design first, modular, build piece by piece)

Each step is something you can see in `sim.cmd` before you touch the board, and each one lines up
with a grading row:

1. Static screen: bricks, mortar, paddle → 10 pts
2. Pot → paddle position → 10 pts
3. Drop button + 5-ball counter + ball falling → 5 + 10 pts
4. Wall/top/paddle bounces, then bricks → 10 + 10 pts
5. Sounds → 10 pts
6. Play-test for glitches (he'll try to break it at pass-off) → 15 pts, then the report
