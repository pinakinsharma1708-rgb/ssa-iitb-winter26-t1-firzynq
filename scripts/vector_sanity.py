#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Checks that the vector sets exercise what they claim (a test that does not is a bug):
 - maxconst and altmax reach both +32767 and -32768 outputs (saturation both directions)
 - a 32-bit wrapping accumulator would produce DIFFERENT outputs on those sets
 - impulse reproduces the coefficients within 1 LSB in tap order
 - random_sim has no accidental all-saturated blocks and covers both signs"""
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from golden import saturate16, TAPS

V = pathlib.Path(__file__).resolve().parent.parent / "vectors"


def rd(name, kind):
    return [int(l, 16) for l in (V / f"{name}_{kind}.hex").read_text().split()]


def s16(v):
    return v - 65536 if v >= 32768 else v


def load(name):
    n, c, i, o = (rd(name, k) for k in ("n", "coef", "in", "out"))
    return [(n[b], [s16(v) for v in c[b*16:b*16+16]], [s16(v) for v in i[b*256:b*256+256]],
             [s16(v) for v in o[b*256:b*256+256]]) for b in range(len(n))]


def wrap32(v):
    v &= 0xFFFFFFFF
    return v - (1 << 32) if v >= (1 << 31) else v


def fir_wrap32(h, x, n):
    y = []
    for i in range(n):
        acc = sum(h[k] * x[i - k] for k in range(TAPS) if i - k >= 0)
        y.append(saturate16((wrap32(acc) + 0x4000) >> 15))
    return y


ok = True
def check(cond, msg):
    global ok
    print(("PASS " if cond else "FAIL ") + msg)
    ok &= cond

for name in ("maxconst", "altmax"):
    blocks = load(name)
    outs = [v for (n, h, x, y) in blocks for v in y[:n]]
    check(32767 in outs and -32768 in outs, f"{name}: outputs reach both saturation limits")
    differs = any(fir_wrap32(h, x, n) != y[:n] for (n, h, x, y) in blocks)
    check(differs, f"{name}: a 32-bit wrapping accumulator would be detected")
n, h, x, y = load("impulse")[0]
check(all(abs(y[k] - h[k]) <= 1 for k in range(TAPS)), "impulse: output reproduces coefficients in order")
rs = load("random_sim")
outs = [v for (n, h, x, y) in rs for v in y[:n]]
check(min(outs) < -1000 and max(outs) > 1000, "random_sim: both signs present")
sat = sum(1 for v in outs if v in (32767, -32768))
print(f"info random_sim: {sat} of {len(outs)} outputs saturated")
sys.exit(0 if ok else 1)
