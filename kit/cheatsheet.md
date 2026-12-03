# Brick Breaker cheatsheet: numbers, interfaces, tool tricks

Reference for writing the design yourselves (AI-2). It covers numbers worked out from the spec,
board facts, and options with their trade-offs. There's no game logic here.

## 1. VGA 640x480 @ 60 Hz (same as Lab 7)

| | visible | front porch | sync | back porch | total |
|---|---|---|---|---|---|
| horizontal (pixels) | 640 | 16 | 96 | 48 | **800** |
| vertical (lines) | 480 | 10 | 2 | 33 | **525** |

- Both syncs are active-low. Pixel clock 25.175 MHz nominal. Your `pll_1` gives 50 × 145/288 =
  **25.1736 MHz** → 59.94 frames/s. (Plain 25.0 MHz also works; Dr. Phillips confirmed there's tolerance.)
- One frame = 800 × 525 = 420,000 pixel clocks = 16.68 ms.
- **Vertical blanking** = 45 lines × 800 = 36,000 clocks (1.43 ms) per frame when nothing is
  drawn. It's the natural moment to move the ball, check collisions and update the brick map.
  If positions change in the middle of a frame, the top and bottom of the ball can be drawn
  in different places (tearing).
- RGB must be 0 outside the visible area.
- 4 bits per colour (resistor DAC). The game needs only **four colours** (Phillips: "I only need
  to support four colours"):

| colour | R G B (4-bit) |
|---|---|
| black | 0 0 0 |
| red brick | F 0 0 |
| white mortar / ball | F F F |
| brown paddle | roughly 9 4 1 (pick by eye; the spec photo's paddle is orange-brown) |

## 2. Brick wall geometry (spec item 4)

Phillips' hint: think of each brick as **brick + mortar on its top + mortar on one side**:

- cell = **16 × 8 px** (15 + 1 by 7 + 1). Both are powers of two, so the row is `y / 8` = `y(8 downto 3)`,
  the line inside the cell is `y mod 8` = `y(2 downto 0)`, and the same goes for x with 16.
- 240 lines / 8 = **30 rows**, exactly.
- 640 / 16 = **40 bricks** per un-offset row.
- Offset rows shift by **8 px** (half of 16). With the shift they hold 39 whole bricks plus a
  **partial piece at each screen edge** (7 px and 8 px wide when the mortar is on the right).
  Indexing offset rows by `(x + 8) / 16` gives columns 0..40 → **41 slots**.
- Total = 15 × 40 + 15 × 41 = **1,215 bricks**. A uniform map of 30 × 41 = 1,230 bits covers it,
  or a 30 × 64 power-of-two map (1,920 bits) if you want the address to be just bit concatenation.
- Your decisions, to write up in the report: mortar on top or bottom of the cell, left or right
  side; whether the line under row 29 (y = 239/240) is mortar; and how the edge half-bricks
  behave. The spec says whole bricks disappear, so an edge piece disappears as a unit too.

### Where to keep the brick map

| | registers (signal array / vector) | inferred RAM (M9K) |
|---|---|---|
| size | 1,230 flip-flops (2.5% of the chip) | 1 of 182 M9K blocks |
| reset "all bricks back" | one clock | needs a clearing sweep (1,230 clocks = 49 µs, fine during blanking) or a flag trick |
| reads per clock | as many as you want (each is a big mux) | 2 ports (true dual-port): e.g. display + game logic |
| read latency | 0 (combinational) | **1 clock**: address one pixel early, or note the column only changes every 16 px |

Both work at 25 MHz. The Sep 24 lecture (synthesis) showed what happens when RAM gets built from
LUTs ("2048×64 never finished"), so let Quartus infer RAM if you go that way. Quartus has a
template: in the text editor, **Edit → Insert Template → VHDL → Full Designs → RAMs and ROMs**.
Check the fitter report's "RAM Summary" to confirm it really became an M9K.

A full 2-bit framebuffer (640 × 480 × 2 = 614,400 bits, 37% of on-chip RAM) also fits. Erasing a
brick then means rewriting 15 × 7 pixels, though. Computing each pixel on the fly from the brick
map + ball and paddle coordinates is the usual approach for this game.

## 3. Motion, collisions, bounces (concepts only)

- **Speed in pixels per frame.** Phillips: 1 px/frame = 8 s to cross the screen (boring);
  ~8 px/frame ≈ 1 s is "a good starting point". Velocity = (dx, dy) per frame; a bounce off a
  horizontal surface negates dy, off a vertical one dx, off a corner both.
- **No tunnelling at 8 px/frame:** the ball is 10 px tall, so consecutive positions overlap and
  can't skip a 7-px brick. That stops being true above roughly 10 px/frame in either axis.
- **How many bricks can one ball touch?** 10 px across a 16-px pitch → up to 2 per row; 10 px down
  an 8-px pitch → up to 3 rows. "Probably knock both of them out" (Nov 17 [29:12]). Mortar-only
  contact is your call. "Our eyes are good low-pass filters", so near-misses that count as hits
  won't be noticed.
- Two common ways to detect brick hits:
  1. **Arithmetic, once per frame:** from the ball's next position, work out which cells its edges
     or corners fall in (shifts, since the pitch is 16 × 8), look those up in the map, clear them,
     and reflect.
  2. **During the raster scan:** while drawing, a pixel that is both "ball" and "live brick" marks
     that brick as hit (the display is already computing its row/column). Clear and reflect during
     blanking. The response is one frame late, about 17 ms, which nobody sees.
- **Paddle angle scheme** (spec item 9, describe it in the report): Phillips' example splits the
  paddle into sections. Centre sends it straight up; further out gives a steeper sideways component.
  Make sure no section can produce dx = 0 and dy = 0, or a ball that never comes back down.
- **Things a player (Dr. Phillips) will try at pass-off:** mashing drop during play (ignore it),
  holding drop, pressing reset mid-flight, parking the paddle at either edge, the ball hitting the
  paddle's very end or side, the ball hitting a wall and a brick on the same frame, clearing the
  last brick, losing the 5th ball and then pressing drop again.

## 4. Paddle from the pot (ADC, Lab 8)

- Your Lab 8 system `unsaved` reads **channel 1 = header A0**, 12 bits, 0..4095. The header's full
  scale is 5 V (the board divides it down to the 2.5 V reference). **Wire the pot across 5 V and GND**
  for the full range; on 3.3 V it tops out around 2,700.
- Paddle left edge range 0..600 (640 − 40). 600/4096 = **75/512** exactly, so scaling is a ×75
  multiply (one embedded multiplier) and a 9-bit shift.
- The last bit or two jitter, which makes the paddle shimmer. Averaging a few samples (sum of 4, then
  shift right 2) or ignoring changes of 1-2 px smooths it.
- Lab 8 sampled at 1 Hz. The paddle needs every frame or faster; the core converts in about a microsecond.
- **Clocking:** see the README (PLL constraint section). The ADC system builds fine clocked from the pixel clock, which keeps
  the whole design in one domain. If you keep it on 50 MHz, the 12-bit reading crosses into the
  pixel domain, which is what your Lab 6 dcfifo is for.
- **Two PLLs + ADC → Error 170084** unless the ADC's PLL is on PLL_1 or PLL_3. Add one line,
  using your instance path from the fitter's "PLL Usage Summary":
  `set_location_assignment PLL_1 -to "<pll instance path>|pll1"`.
  Another option is a single PLL with c0 = 10 MHz for the ADC and c1 = 25.0 MHz for pixels
  (VCO 600 MHz / 60 and / 24); that gives a 59.5 Hz frame.

### Accelerometer instead (+10 extra credit for 5730)

- ADXL345 on SPI: `GSENSOR_CS_N`, `GSENSOR_SCLK`, `GSENSOR_SDI` (MOSI), `GSENSOR_SDO` (MISO).
  The pins are already in Logan's `.qsf`.
- Datasheet: `DE10-Lite_SystemCD/Datasheet/G-Sensor/ADXL345.pdf`. Lecture slides: `Accelerometers.pdf` on Canvas.
  Registers you'd touch: `POWER_CTL` 0x2D (measure bit), `DATA_FORMAT` 0x31, `DATAX0/1` 0x32/0x33.
  SPI clock ≤ 5 MHz, mode 3 (CPOL = 1, CPHA = 1).
- Terasic's `Demonstrations/GSensor/v/spi_controller.v` is **Verilog**: read it to understand the
  sequence and cite it. Don't paste it, because the design must be VHDL.

## 5. Sound

- A square wave on one ARDUINO_IO pin. Half-period count = f_clk / (2 × f_tone):

| tone | at 25.1736 MHz | at 50 MHz |
|---|---|---|
| 262 Hz (C4) | 48,041 | 95,420 |
| 440 Hz (A4) | 28,606 | 56,818 |
| 880 Hz (A5) | 14,303 | 28,409 |
| 1,000 Hz | 12,587 | 25,000 |
| 2,000 Hz | 6,293 | 12,500 |

- Durations are easiest in frames: 6 frames ≈ 100 ms, 18 frames ≈ 300 ms.
- "Unique" can mean pitch, length, or a two-note or falling sweep (a falling sweep is the classic "ball died").
- Decide what happens when two events land on the same frame (brick + wall): a priority, or the newer one wins.
- **Wiring** (3.3 V LVTTL pin, a few mA; not meant to drive a speaker coil directly):
  - **passive piezo**: pin → 100-470 Ω → piezo → GND. Simplest; it's what Phillips suggested.
  - **8 Ω speaker**: pin → 1 kΩ → base of an NPN (2N3904/2N2222); speaker from 5 V to the
    collector; emitter to GND. Louder.
  - **powered PC speakers**: pin → 10 kΩ → jack tip, with 1 kΩ from tip to GND (≈0.3 V line level).
    Add a 1-10 µF series capacitor to block DC.
- Arduino header digital pins D0..D15 = `ARDUINO_IO[0..15]`; GND is on the power header next to it.

## 6. Buttons

- **KEY0/KEY1 are already debounced in hardware** (Schmitt triggers; DE10-Lite manual §3.3,
  pin I/O standard "3.3 V Schmitt Trigger"). They're active-low: pressed = '0'.
- Still needed: a **2-flip-flop synchronizer** (the press is asynchronous to your clock) and an
  **edge detector** for drop, so one press = one ball however long it's held.
- If you reuse your Lab 7 `counter.vhd` debouncer: its release state exits on the first high
  sample (known from Lab 7). The hardware debounce makes that mostly harmless.

## 7. VHDL traps you've already hit this semester

| Error | Cause | Lab |
|---|---|---|
| 10327 "can't determine definition of operator +" | `std_logic_vector + integer`; use `unsigned` | 6, 7 |
| 10500 near `||` / `|` | Verilog syntax: VHDL uses `or` | 6 |
| 10028 multiple drivers | the same signal assigned in two processes | 6 |
| 10465 / name clash | VHDL is case-insensitive: port `SUM` and signal `sum` are the same name | 6 |
| inferred latch | a combinational process that doesn't assign every output on every path | 6 |
| 125048 .qsf line error | text appended to a .qsf that had no final newline | 8 |
| 640 * (2/3) = 0 | integer division happens first | 7 |
| 10-bit wrap | `x + 426` in a 10-bit unsigned overflows past 1023 | 7 |

- Two-process FSM style (clocked "present ← next" + combinational "next/outputs"), as taught.
- `entity work.name port map (...)` instantiation, as in your Lab 6/8 tops.
- Give every counter a width that holds its largest value: 1-s durations at 25 MHz need 25 bits.

## 8. Quartus tools worth using here

- **RTL Viewer** (Tools → Netlist Viewers) checks that your blocks connect the way you meant.
- **Signal Tap**: watch ball x/y, state and hit flags live on the board. Remove it before the final
  build so it doesn't affect timing.
- **Resource / RAM Summary** in the fitter report shows whether the brick map became an M9K or registers.
- The **Timing Analyzer** summary (or `check.py`) should show no negative slack at any corner.
- `sim.cmd` (this kit): Questa run of the whole design, frames as PNG, no monitor needed.
