#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Cycle-accurate Python model of the planned FIR engine (Member A sketch, see
docs/fir_engine_sketch.md). It is NOT RTL. It exists to (1) show the sketched pipeline is
arithmetically correct against the golden model on every committed vector set, (2) check the
accumulator width needed, and (3) give a pre-build prediction of the CYCLES register value.

Pipeline (one register stage per line, one new sample per clock):
  cycle t        IN_BUF read address issued (BRAM, addr = n)
  cycle t+1      BRAM data valid, captured in x_in register
  cycle t+2      delay-line shifts, 16 products registered (DSP48E1, 16x16 -> 32 bit)
  cycle t+3..t+6 four registered adder-tree levels (16 -> 8 -> 4 -> 2 -> 1), 36-bit sums
  cycle t+7      round (+0x4000), arithmetic shift right 15, saturate16, registered
  edge ending t+7 result written to OUT_BUF (visible from t+8)
BUSY counts clock cycles from the first cycle after an accepted START until the last OUT_BUF
write completes, so CYCLES = N + 7. DONE is raised in the following cycle.
"""
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from golden import fir_block, saturate16, TAPS

V = pathlib.Path(__file__).resolve().parent.parent / "vectors"
ACC_BITS = 36
LATENCY = 7


def s16(v):
    return v - 65536 if v >= 32768 else v


def fits(v, bits):
    return -(1 << (bits - 1)) <= v < (1 << (bits - 1))


def run_block(h, x, n):
    """Returns (y, busy_cycles, max_abs_acc). Explicit register stages."""
    delay = [0] * TAPS               # cleared at every start
    stage = {}                       # pipeline registers keyed by name, hold (index, payload) or None
    ibuf = list(x)
    y = [None] * n
    widest = 0
    cycle = 0
    last_write = 0
    in_flight = []                   # list of [index, stage_number, payload]
    next_addr = 0
    while True:
        cycle += 1
        # advance existing items one stage
        for it in in_flight:
            it[1] += 1
        # issue read
        if next_addr < n:
            in_flight.append([next_addr, 0, None])
            next_addr += 1
        done = []
        for it in in_flight:
            idx, st, pay = it
            if st == 1:                      # BRAM data valid -> x_in
                it[2] = ibuf[idx]
            elif st == 2:                    # delay line shift, products registered
                delay = [it[2]] + delay[:-1]
                it[2] = [h[k] * delay[k] for k in range(TAPS)]
            elif 3 <= st <= 6:               # adder tree level
                p = it[2]
                it[2] = [p[j] + p[j + 1] for j in range(0, len(p), 2)]
                widest = max(widest, max(abs(v) for v in it[2]))
                assert all(fits(v, ACC_BITS) for v in it[2]), "accumulator overflow"
            elif st == 7:                    # round, shift, saturate, write OUT_BUF
                y[idx] = saturate16((it[2][0] + 0x4000) >> 15)
                last_write = cycle
                done.append(it)
        for it in done:
            in_flight.remove(it)
        if next_addr >= n and not in_flight:
            break
    return y, last_write, widest


def load(name):
    rd = lambda k: [int(l, 16) for l in (V / f"{name}_{k}.hex").read_text().split()]
    n, c, i, o = rd("n"), rd("coef"), rd("in"), rd("out")
    for b in range(len(n)):
        yield (n[b], [s16(v) for v in c[b*16:b*16+16]], [s16(v) for v in i[b*256:b*256+256]],
               [s16(v) for v in o[b*256:b*256+256]])


def main():
    ok, widest_all = True, 0
    for name in ("zeros", "impulse", "maxconst", "altmax", "short_n", "random_sim"):
        bad = 0
        cyc = set()
        for n, h, x, exp in load(name):
            y, busy, widest = run_block(h, x, n)
            widest_all = max(widest_all, widest)
            cyc.add((n, busy))
            if y != exp[:n] or y != fir_block(h, x, n):
                bad += 1
            assert busy == n + LATENCY, (n, busy)
        print(f"pipeline model vs golden, set {name:11s} mismatching_blocks={bad} {'FAIL' if bad else 'PASS'}")
        ok &= bad == 0
    print(f"max |partial sum| seen = {widest_all} (worst case is exactly 2^34); 32-bit signed max = 2^31; chosen accumulator = {ACC_BITS} bits")
    print(f"predicted CYCLES for N=256: {256 + LATENCY} -> {256 + LATENCY} / 100 MHz = {(256 + LATENCY) / 100:.2f} us")
    print("predicted CYCLES = N + 7 for every N tested (1, 2, 15, 16, 17, 255, 256)")
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()
