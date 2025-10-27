# FPGA Graphics Renderer

Hardware shape rasterizers in SystemVerilog that draw on a VGA monitor from a DE1-SoC
(Cyclone V) FPGA. Each renderer is a datapath plus an FSM that writes one pixel per clock into
a 160 × 120 framebuffer: a full-screen colour fill, a **Bresenham circle**, and a **Reuleaux
triangle** built from three clipped circular arcs with fixed-point vertex placement. Every design
has RTL and post-synthesis netlist testbenches.

<p align="center">
  <img src="figures/reuleaux.svg" width="35%" alt="Reuleaux triangle">
  &nbsp;&nbsp;&nbsp;
  <img src="figures/construction.svg" width="35%" alt="Reuleaux construction">
</p>

## Contents

- [Overview](#overview)
- [VGA Interface](#vga-interface)
- [Renderers](#renderers)
- [Verification](#verification)
- [Repository Layout](#repository-layout)
- [Building and Running](#building-and-running)

## Overview

<p align="center"><img src="figures/toplevel.png" width="70%" alt="Top-level design"></p>

Each task has a top-level module (`taskN.sv`) that connects a renderer to a VGA adapter core.
The renderer drives the core's `(x, y, colour, plot)` inputs, one pixel per 50 MHz clock cycle,
and the core scans the framebuffer out to the monitor. Each top level also exposes the VGA
inputs as `VGA_X`, `VGA_Y`, `VGA_COLOUR`, and `VGA_PLOT` ports. These ports survive synthesis,
so the post-synthesis netlist can be verified at the same boundary as the RTL.

All renderers use the same handshake: hold `start` high, the module draws, `done` goes high, and
the module is ready to start again.

## VGA Interface

| Signal | Width | Description |
| --- | --- | --- |
| `x` | 8 | Column, 0-159 |
| `y` | 7 | Row, 0-119 |
| `colour` | 3 | One bit each for R, G, B |
| `plot` | 1 | Write `colour` to `(x, y)` on the next rising edge |

The adapter outputs 10-bit colour channels. The DE1-SoC DAC takes 8 bits, so the top levels
use bits `[9:2]`.

## Renderers

### Fill screen — [`task2/fillscreen.sv`](task2/fillscreen.sv)

Nested x/y counters sweep all 19,200 pixels in column-major order, with `colour = x mod 8`, to
draw vertical colour stripes. It finishes within **19,210 cycles** of reset (one per pixel plus a
small fixed overhead). Later tasks reuse this module with a fixed colour to clear the screen to
black before drawing.

### Bresenham circle — [`task3/circle.sv`](task3/circle.sv)

An integer-only midpoint circle algorithm. For each `(offset_x, offset_y)` step, the FSM spends
eight cycles plotting the eight symmetric octant points, then one cycle updating the decision
variable:

```
crit ≤ 0 :  crit += 2·offset_y + 3
crit > 0 :  crit += 2·(offset_y − offset_x) + 5,  offset_x −= 1
```

Coordinates are computed as signed values so that points falling off the screen can be detected
and skipped instead of wrapping around. The top level clears the screen, then draws a radius-40
circle centred at (80, 60). It starts in green; after the first draw, `SW[2:0]` sets the colour
and `KEY0` redraws.

### Reuleaux triangle — [`task4/reuleaux.sv`](task4/reuleaux.sv)

A Reuleaux triangle is the intersection of three circles. Each circle has a radius equal to the
triangle's side length and is centred on one vertex of an equilateral triangle. The module:

1. **Computes the vertices** from the centre and diameter *d*, using **Q12 fixed-point** constants
   for the irrational offsets:
   `√3/6 ≈ 1183 / 2^12` and `√3/3 ≈ 2366 / 2^12`.
   ```
   right : (cx + d/2, cy + d·√3/6)
   left  : (cx − d/2, cy + d·√3/6)
   top   : (cx,       cy − d·√3/3)
   ```
2. **Draws three arcs**, one per state (`DRAW_C0`, `DRAW_C1`, `DRAW_C2`). It reuses the Bresenham
   core with radius *d*, centred on each vertex in turn.
3. **Clips each arc** with a bounding test, so only the part of each circle that forms the
   triangle's outline is plotted.

The top level draws a triangle with diameter 80 centred at (80, 60). Colour selection works the
same way as in the circle task.

## Verification

Each task has four testbenches:

| Testbench | Device under test | Level |
| --- | --- | --- |
| `tb_rtl_<module>.sv` | Renderer module | RTL |
| `tb_rtl_taskN.sv` | Full top level with VGA core | RTL |
| `tb_syn_<module>.sv` | Renderer module | Post-synthesis netlist |
| `tb_syn_taskN.sv` | Full top level | Post-synthesis netlist |

The testbenches check plotted pixels against expected coordinates and colours with a scoreboard,
check that `done` is asserted within the cycle budget, and test restarting with a new colour.
Post-synthesis testbenches observe only the exported `VGA_*` ports, because internal signals do
not survive synthesis.

## Repository Layout

```
.
├── task1/       VGA adapter demo (switches → pixels)
├── task2/       fillscreen + testbenches
├── task3/       circle + top level, testbenches, Quartus settings
├── task4/       reuleaux + top level, testbenches, Quartus settings
├── vga-core/    VGA adapter IP (framebuffer, controller, PLL) and simulation GUI
├── vga-hacks/   simulation-only VGA window
├── settings/    pin assignments for DE1-SoC, DE10-Lite, DE0-CV
├── figures/     diagrams
├── bonus/       unimplemented starter stubs
└── docs/        original lab handout
```

## Building and Running

**Requirements:** Intel Quartus Prime Lite (Cyclone V), ModelSim/Questa, a DE1-SoC board, and a VGA monitor.

**Synthesis**

1. Create a Quartus project with `taskN.sv` as the top level, and add that task's `.sv` files and
   the `vga-core/*.sv` files.
2. Import the pin assignments from `settings/DE1_SoC.qsf` (or use `taskN/Quartus/taskN.qsf`).
3. Compile and program the board. Press `KEY3` to reset; the image is drawn automatically.

**Simulation**

```tcl
vlib work
vlog ../vga-core/*.sv *.sv
vsim -L altera_mf_ver work.tb_rtl_task3
run -all
```

Post-synthesis simulation also needs `cyclonev_ver`, `altera_ver`, and `altera_lnsim_ver`. To see
the framebuffer while simulating, source `vga-core/de1_vga_gui.tcl`.
