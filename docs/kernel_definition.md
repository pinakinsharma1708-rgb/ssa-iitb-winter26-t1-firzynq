<!-- SPDX-License-Identifier: CC-BY-4.0 -->
# T-1 kernel definition

Project T-1, Zynq FIR accelerator. Status: Week 1 specification. The register map is frozen once both of us have signed `register_map_signed.pdf`.

## Kernel

16-tap fixed-point FIR filter on 16-bit signed samples.

- Input samples x[n]: signed 16 bit.
- Coefficients h[k], k = 0 to 15: signed 16 bit, Q1.15.
- Output: `y[n] = saturate16( ( sum_{k=0..15} h[k] * x[n-k] + 0x4000 ) >> 15 )`
- `x[m] = 0` for `m < 0`. The filter state is cleared at the start of every block, so blocks are independent.
- Block length N is 1 to 256 (default 256). Only y[0] to y[N-1] are produced; there is no tail of N+15 outputs.
- `>> 15` is an arithmetic (sign preserving) shift, so it rounds half up. `saturate16` clamps to -32768 to 32767.
- Tap order: h[0] multiplies the newest sample x[n], h[15] multiplies x[n-15]. The impulse vector set checks this directly.

## Accumulator width (decision that needs mentor confirmation)

The problem statement says the sum is held in 32 bits. With int16 inputs and coefficients, one product reaches 2^30 and 16 of them reach 2^34 (for example h = x = -32768 on all taps, or h = x = 32767 giving 17,178,820,624). That does not fit in 32 bits. A literal 32-bit wrapping sum would turn the required "maximum constant input with maximum coefficients" test into wrapped garbage instead of a saturation test.

Our decision: the sum is mathematically exact. The hardware uses a 36-bit signed accumulator (a DSP48E1 has 48 bits, so this costs nothing) and the C and Python references use `int64_t` and Python integers. For realistic filters (sum of |h[k]| at most 1.0) the sum stays within 32 bits and the result is identical under either reading. `scripts/vector_sanity.py` proves that the saturation vector sets would detect a 32-bit wrapping implementation. We will raise this at mentor checkpoint 1 and flip to wrap-around only if the mentors say their reference expects it.

## Fixed-point notes

- Product of two int16 values: signed 32 bit (the largest magnitude is 2^30).
- Four adder levels widen the sum to at most 2^34, so 36 bits signed are used.
- Rounding constant 0x4000 is added to the sum before the shift.

## Block behaviour

1. Software loads COEF (once is enough, they persist) and IN_BUF, sets N_SAMPLES.
2. START accepted when not BUSY: BUSY=1, DONE=0, delay line cleared.
3. The engine reads IN_BUF[0..N-1], writes OUT_BUF[0..N-1].
4. When the last output is written: BUSY=0, DONE=1. `CYCLES` holds the number of cycles BUSY was high.
5. START while BUSY: ignored, ERROR set. SRESET clears everything except COEF and the buffers.

## Compatibility statement

No standard register map or driver convention exists for a custom FIR block, so the interface is project-defined: AXI4-Lite (AMBA AXI and ACE Protocol Specification, 32-bit data, 12-bit address, OKAY responses only) with the register map in `register_map_table.md`. The driver we write in Week 2 will follow the shape of the OpenTitan DIF library: header-only, explicit base address, no global state, a status enum. Deviations from the reference map in the project handout: (1) an added `CYCLES` register at 0x050 for the hardware cycle counter the handout requires; (2) `N_SAMPLES` writes outside 1 to 256 are ignored rather than clamped; (3) configuration, coefficient and input writes are ignored while BUSY. Everything else matches the reference offsets, widths and access types.

## Open points to confirm with the mentor

1. 36-bit exact accumulator versus a literal 32-bit sum (above).
2. Whether the reference timing for CYCLES may exclude the AXI-Lite transfers (our plan: yes, CYCLES is compute only, end-to-end is timed by software around `fir_run`).
