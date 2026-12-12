<!-- SPDX-License-Identifier: CC-BY-4.0 -->
# FIR engine sketch (Member A, Week 1)

This is a sketch, not RTL. Its purpose is to show the interface freeze is implementable and to fix the numbers we will compare against after the RTL exists. `scripts/model_pipeline.py` is a register-stage-accurate Python model of exactly this pipeline, and it matches the golden model bit for bit on all six committed vector sets.

![System overview](figures/system_overview.png)

![Engine pipeline](figures/engine_pipeline.png)

## Architecture

- **Choice: fully parallel, 16 multipliers, one output per clock once filled.** Our target part, the xc7z010, has 80 DSP48E1 slices (a Zynq-7020 has 220), so 16 multipliers are affordable on either. If the part turns out to be too small, the fallback in the handout applies (a sequential design with fewer multipliers, cycle count reported).
- **Buffers.** IN_BUF and OUT_BUF are 256 x 16 simple dual-port block RAMs (one BRAM18 each). The AXI4-Lite slave writes IN_BUF and reads OUT_BUF on one port, the engine uses the other port. Block RAM read latency is one clock, so the AXI read path inserts a wait state (the pitfall named in the handout).
- **Delay line.** A 16-deep shift register of int16 values, cleared when START is accepted. This gives `x[m] = 0` for `m < 0` with no special casing.
- **Multiply.** 16 DSP48E1 slices, each 16 x 16 signed, product registered (32 bit).
- **Adder tree.** Four registered levels (16 to 8 to 4 to 2 to 1). Sum width grows to 36 bit signed. Registering every level is what should let 100 MHz close comfortably; the DSP48E1 can also chain adders internally, which we may use if the fabric adders are tight.
- **Output stage.** Add 0x4000, arithmetic shift right 15, saturate to int16, write OUT_BUF.
- **Control FSM.** IDLE, RUN, DRAIN, DONE. RUN issues N read addresses. DRAIN waits 7 cycles for the pipeline to empty. The BUSY cycle counter feeds `CYCLES`.
- **Write handling.** Sample and coefficient words use only WSTRB[1:0]. The driver always writes full 32-bit words, so partial strobes are a don't-care for the tests, but the slave honours the low half-word consistently.
- **AXI4-Lite slave.** One outstanding transaction, OKAY responses, AWREADY/WREADY held until both address and data are seen, read data held until RREADY. Tested against a bus model before the board.

## Latency table (used by the model and the prediction)

| Stage | Cycle for sample n | Register |
|---|---|---|
| IN_BUF address | t | BRAM address |
| BRAM data | t+1 | x_in |
| Delay line shift, products | t+2 | 16 x P (32 bit) |
| Adder levels 1 to 4 | t+3 to t+6 | 36 bit sums |
| Round, shift, saturate, write | t+7 | OUT_BUF |

With the first address issued in the first BUSY cycle and the last sample at cycle N, the last write completes at cycle N+7. **Predicted CYCLES = N + 7 = 263 for N = 256**, which is 2.63 us at 100 MHz. The RTL simulation in Week 2 either confirms 263 or we explain the difference.

## Verification plan for Week 2 (simulation)

- Self-checking testbench reads `vectors/<set>_{coef,n,in,out}.hex` with `$readmemh`, drives the AXI4-Lite slave through bus tasks, compares every output word, and prints one PASS or FAIL line per set.
- All five required vector sets (zeros, impulse, maxconst, altmax, random) plus the `short_n` set.
- Corner cases beyond random (at least 3 required, plan has 7): N=1, N=256, N=17 (not a multiple of the tree width); back-to-back starts; START while BUSY sets ERROR; SRESET in the middle of a block; COEF read back sign-extended; IN_BUF write while BUSY ignored; both saturation directions.
