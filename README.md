# T-1: Zynq FIR accelerator with a Vitis driver

Project T-1 of the SSA IIT Bombay Winter Semiconductor School 2026 (with Silicon Setu). This branch is our **Week 1 submission**: the specification, the register map we are freezing, the golden model and test vectors, a sketch of the FIR engine, and our predictions written before the build. The RTL, driver and board work come in the later weeks and are not part of this branch.

## Team

| | Name | Roll number | Role |
|---|---|---|---|
| Member A | Pinakin Sharma | 25B1218 | Hardware: FIR engine, AXI4-Lite slave |
| Member B | Kartikay Raina | 25B1217 | Software: golden model, vectors, driver |

Both of us are B.Tech Electrical Engineering students at IIT Bombay.

## What we are building

A 16-tap fixed-point FIR filter (Q1.15 coefficients, 16-bit samples, blocks of up to 256 samples) as an AXI4-Lite IP in the programmable logic of a Zynq-7000, with a C driver that we reuse unchanged in simulation and, later, on a board. The aim is to measure what the accelerator actually gains us: the compute-only speed-up and the end-to-end speed-up once the cost of moving data through registers is included.

The kernel is defined in `docs/kernel_definition.md`. In short:

```
y[n] = saturate16( ( sum over k = 0..15 of h[k] * x[n-k]  +  0x4000 ) >> 15 )
```

## What is in Week 1

- `docs/kernel_definition.md`: the kernel, fixed-point rules, and the open points we want to settle with the mentor.
- `docs/register_map.csv`: the register map. This is the single source of truth. The table, the C header and the Verilog header are generated from it. `docs/register_map_signed.pdf` is the one-page freeze sheet for both of us to sign.
- `docs/fir_engine_sketch.md`: the planned engine (16 multipliers, one sample per clock, latency 7) with two figures.
- `docs/driver_api.md`: the driver interface we agreed, before any driver code exists.
- `docs/expected_outcomes.md`: what we expect to measure, written before building anything.
- `docs/day0_log.md` and `docs/no_board_plan.md`: what we could check on Day 0, and how we work without a board.
- `vectors/`: six test vector sets, made by `scripts/gen_vectors.py` (the Python golden model is `scripts/golden.py`).
- `scripts/model_pipeline.py`: a cycle-by-cycle Python model of the planned engine. It is not RTL. It gives us a predicted `CYCLES` value to compare with the RTL later.

One thing we want the mentor to look at: the handout says the sum is held in 32 bits, but sixteen products of two 16-bit values can reach 2^34. We used an exact sum (36 bits in hardware) so the saturation tests mean something. The reasoning is in `docs/kernel_definition.md`, and we will flip it if the mentors expect a wrapping 32-bit sum.

## No board

We do not have a Zynq board during the project weeks. We follow the handout's fallback: AXI verification IP in simulation, cycle counts instead of wall-clock speed-up. `docs/no_board_plan.md` lists what changes, and what we will not claim.

## Running the checks

```
python scripts/run_checks.py
```

(`make check` does the same.) It needs Python 3.10 or newer and nothing else. It regenerates the headers and vector sets from scratch, then runs the register map cross-check, the vector sanity checks, and the pipeline model against the golden model on every vector set. It rewrites `results/week1_check.log` and `results/results_table.csv`. The logs in `results/` were produced with Python 3.13 on Linux.

The matplotlib and reportlab packages are only needed to redraw the figures and the freeze sheet.

## Where we stand against the acceptance criteria

| Criterion | Target | State at the end of Week 1 |
|---|---|---|
| Specification and interface freeze | Kernel definition and register map agreed in writing | Written. Register map frozen in `docs/register_map.csv`; freeze sheet ready for both signatures |
| Simulation | All five vector sets pass, at least three corner cases | Vector sets and golden model done. Engine model matches on all six sets. RTL testbench is Week 2 |
| Register map | RTL, driver and document agree | Document, C header and Verilog header agree (scripted check). RTL and driver are Week 2 |
| Correctness on board | 1000 of 1000 blocks match | Needs a board. Fallback: 1000 blocks in simulation, Week 3 |
| Timing | Setup and hold slack at or above 0 at 100 MHz | Week 3 |
| Driver reuse | Same driver in simulation and on board | Interface written down. Code is Week 2 |
| Speed-up measurement | 100 repeats, compute at least 3x | Week 4. Predictions are in `docs/expected_outcomes.md` |
| Speed-up explanation | End-to-end reported honestly | Week 4 |
| Resources and power | Utilization and power discussed | Week 4 |
| Rebuild | Tcl script builds the platform from a fresh clone | Week 3 |

## Tools

Vivado 2025.2 and Vitis 2025.2. Target part for implementation: xc7z010clg400-1.

## Layout

```
docs/       specification, register map, engine sketch, predictions, Day-0 log, figures
vectors/    test vector sets, one hex word per line ($readmemh compatible)
scripts/    golden model, vector generator, header generator, checks, figure and PDF builders
sw/driver/  fir_regs.h, the register definitions generated from the map
rtl/        fir_regs.vh, generated from the map. The RTL itself starts in Week 2
tb/         testbenches start in Week 2
results/    check logs and the Day-0 evidence
report/     written in Week 4
```

## Licence

Code and scripts: Apache License 2.0 (`LICENSE`). Documents and figures: CC BY 4.0. We use no third-party code; see `THIRD_PARTY.md`.

## Use of AI assistance

We used Claude (Anthropic) to help draft the Week 1 documents and the Python scripts, and to review them. We went through the result before submitting it. The accumulator width choice above is ours to defend, so it is flagged for the mentor rather than hidden.
