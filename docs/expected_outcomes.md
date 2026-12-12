<!-- SPDX-License-Identifier: CC-BY-4.0 -->
# Expected outcomes, written before the build

Written in Week 1, committed before any RTL or board measurement exists. Git history timestamps this file. We will compare each prediction with the measured value in the final report and explain every miss.

Note on the board: we do not have a Zynq board during the project weeks (see `no_board_plan.md`). The cycle-count rows will be measured in simulation. The wall-clock rows will be reported as modelled values and labelled that way, not as measurements.

## Predictions

| Quantity | Prediction | Basis |
|---|---|---|
| Simulation, all vector sets | Pass first time on the golden-model side; RTL bugs expected in the AXI slave (BRAM wait state, WSTRB), not in the datapath | The pipeline model in `scripts/model_pipeline.py` already matches the golden model bit for bit |
| Hardware compute, `CYCLES` at N=256 | 263 (= N + 7), exactly | Latency table in `fir_engine_sketch.md` |
| Hardware compute time at 100 MHz | 2.63 us | 263 cycles x 10 ns |
| Software time, one block, C reference, caches on, -O2, int64 accumulator | about 40 us, plausible range 25 to 80 us | 4096 multiply-accumulates (16 x 256, slightly fewer at the start); an A9 at roughly 667 MHz, around 5 to 8 CPU cycles per int64 MAC |
| Compute-only speed-up | about 15x, plausible range 8x to 30x. Clears the 3x target by a wide margin | 40 us / 2.63 us |
| AXI4-Lite transactions per `fir_run` at N=256 | about 516 (258 writes, 257 + P reads, P = number of STATUS polls) | `driver_api.md` |
| Hardware end-to-end time per block | about 60 to 120 us | A read from the PL over M_AXI_GP0 takes on the order of 0.15 to 0.3 us each, a write is posted and cheaper; 256 reads dominate |
| End-to-end speed-up | about 0.3x to 0.8x, so the accelerator is probably slower than software once data movement is counted | Moving 512 words through a register window costs more than the 4096 MACs the processor saves |
| Timing at 100 MHz | Setup and hold WNS above 0 with margin; the AXI slave, not the DSP pipeline, is the likely critical path | Four registered adder levels |
| DSP slices | 16 | One multiplier per tap |
| Block RAM | 2 x BRAM18 for IN_BUF and OUT_BUF (maybe 1 BRAM36 equivalent) | 256 x 16 bit each |
| Dynamic power estimate | tens of mW above the PS baseline, small compared to the PS | 16 DSPs at 100 MHz |

## Why we expect the end-to-end number to be poor

The processor does about 4096 MACs of real work per block. The accelerator replaces that with 263 cycles but only after the processor has written 256 samples one 32-bit word at a time and read 256 results back, each a separate AXI4-Lite transaction with a latency of tens of CPU cycles. The data movement cost is roughly proportional to N and the software cost is roughly 16 N, so the ceiling on end-to-end speed-up is set by the ratio of per-MAC CPU cost to per-word bus cost, and we expect it to be near or below 1. A DMA or an AXI4-Stream interface would change that and is out of scope, but we will say so in the report.

## What would make us wrong

- The compiler vectorises or unrolls the C reference far better than we assume (software closer to 15 us).
- Caches are off or the timer is mis-scaled (we will read the timer frequency from the board support package instead of assuming it).
- The int64 accumulator inflates the software time versus an int32 version. We will also time an int32-accumulate variant for the realistic coefficient range and report both, so the 3x claim cannot hinge on that choice.
