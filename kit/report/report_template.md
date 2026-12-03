# Final Project: Brick Breaker

Names:
Date:
ECE 5730, Reconfigurable Computing, Fall 2026

**AI-2 compliance statement:** (write your own: what AI was used for, and that the submitted
VHDL and report are your work and you can explain all of it. Dr. Phillips confirmed AI-2 for the
final project in the Nov 17 lecture.)

<!-- Rubric: Procedure 8, Results 4, Figures 4, Conclusion 2, Formatting 2 (+ 80 pass-off).
     He asked for "more substance, more meat" than a one-week lab: four weeks of work. -->

## Introduction

What the game is, the board and monitor, and the requirement list in one paragraph.

## Procedure (8 pts)

What you did, how, why, the mistakes, the troubles. Suggested subsections:

- **Architecture**: the module breakdown and why (block diagram = Figure 1); clock domains
  and PLLs (pixel clock ratio; ADC PLL and its PLL_1 placement if you used two)
- **Video**: sync timing; how each pixel's colour is chosen (brick / mortar / ball / paddle / black)
- **Brick wall**: cell geometry (16x8 with mortar on which sides), offset rows, edge half-bricks,
  where the brick map lives (registers vs RAM) and why
- **Paddle**: pot wiring, ADC channel, sample rate, scaling to 0..600, smoothing
- **Ball and game state**: state diagram (Figure), the 5-ball rule, ignoring drop while in play,
  speed in px/frame and why
- **Collisions and bounces**: how hits are detected, the paddle-angle scheme, multi-brick hits
- **Sound**: the 4 sounds (frequency / duration table), the driver circuit, simultaneous events
- **Testing**: simulation (frames from sim.cmd), Signal Tap, play-testing
- **Problems you ran into and how you fixed them**

## Results (4 pts)

| Feature (grading row) | Works? | Notes / known bugs (he asked to be shown any bugs) |
|---|---|---|
| Initial screen | | |
| Paddle movement (pot) | | |
| Drop-ball button | | |
| Bounces: paddle, top, sides | | |
| Falls off the bottom | | |
| Knocks bricks out | | |
| Four sounds | | |
| Whole game | | |

Resource use (logic elements, registers, memory bits, PLLs, ADC) and worst timing slack, from
the Quartus reports.

## Figures (4 pts)

Label every figure.

- Figure 1: block diagram
- Figure 2: state diagram
- Figure 3: monitor photo at reset (compare with the spec's Figure 1)
- Figure 4: gameplay photo / simulation frame
- Figure 5: pot + speaker wiring
- (Signal Tap capture, brick-cell geometry sketch, ...)

## Conclusion (2 pts)

## References

- FinalProjectRequirements_Fall2026.pdf; DE10-Lite User Manual; ADXL345 datasheet (if used);
  Terasic demonstrations you read (cite them)
- Your own Lab 7 / Lab 8 code you reused (say which files)

## Appendix A: VHDL source

(`python appendix.py` writes `report/appendix_vhdl.md` with every VHDL file in the project.)
