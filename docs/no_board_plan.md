<!-- SPDX-License-Identifier: CC-BY-4.0 -->
# Plan without a board

Boards are handed out after the four project weeks, so we will not have hardware while we build. The handout covers this case: use AXI verification IP in simulation and report cycle counts instead of wall-clock speed-up. This file says what that changes for us.

| Item | With a board | Our plan without one |
|---|---|---|
| Processor | ARM Cortex-A9 runs the driver | An AXI verification IP master plays the processor in simulation. The same driver source runs under it through the `FIR_REG_WR` and `FIR_REG_RD` macros |
| Correctness | 1000 random blocks on the board | The same 1000 blocks in simulation (`make vectors-board` generates the set) |
| Timing, utilization | After implementation on the part | The same. Implementation needs no board. Target part xc7z010clg400-1 |
| Hardware compute time | `CYCLES` register and the timer | `CYCLES` from simulation. Predicted 263 for N = 256, which is 2.63 us at 100 MHz |
| Software time | Zynq global timer, 100 repeats | Cannot be measured. We will give a cycle estimate for the C reference and label it as an estimate |
| End-to-end | Timer around one block | Transaction count (about 516 per block) times a per-transaction cost taken from the Zynq-7000 TRM, labelled as modelled |

## What we will not claim

No measured wall-clock speed-up, no on-board correctness, and no board power measurement (only the Vivado power estimate). If a board arrives later, the same repository should run on it unchanged, because the register map and the driver do not change.

## Question for the mentor

Can board measurements be added after the submission date if hardware arrives later?
