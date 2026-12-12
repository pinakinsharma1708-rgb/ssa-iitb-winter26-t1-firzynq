#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Generate test vector sets for T-1 (Member B). Deterministic: fixed seeds.

Per set, four text files in vectors/ (one hex word per line, $readmemh compatible):
  <set>_coef.hex  16 lines per block   h[0..15], 16-bit two's complement
  <set>_n.hex     1 line per block     N (3 hex digits)
  <set>_in.hex    256 lines per block  x[0..255], zero padded beyond N
  <set>_out.hex   256 lines per block  y[0..255], zero padded beyond N

Usage: gen_vectors.py [--board]   (--board writes the 1000-block on-board set)
"""
import hashlib, pathlib, random, sys
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from golden import fir_block, TAPS, MAX_N

OUT = pathlib.Path(__file__).resolve().parent.parent / "vectors"
MAXV, MINV = 32767, -32768


def blk(h, x, n=None):
    n = len(x) if n is None else n
    xp = list(x[:n]) + [0] * (MAX_N - n)
    y = fir_block(h, xp, n)
    return dict(h=list(h), n=n, x=xp, y=y + [0] * (MAX_N - n))


def sets():
    s = {}
    s["zeros"] = [blk([random.Random(1).randint(MINV, MAXV) for _ in range(TAPS)], [0] * MAX_N)]
    # Impulse: x[0] = 32767 (closest int16 to 1.0). Distinct coefficients expose tap ordering.
    hd = [(k + 1) * 1500 * (1 if k % 2 == 0 else -1) for k in range(TAPS)]
    imp = [0] * MAX_N
    imp[0] = MAXV
    b = blk(hd, imp)
    assert all(abs(b["y"][k] - hd[k]) <= 1 for k in range(TAPS)), "impulse must reproduce h within 1 LSB"
    assert all(v == 0 for v in b["y"][TAPS:MAX_N]), "impulse response must end after 16 taps"
    s["impulse"] = [b]
    s["maxconst"] = [blk([MAXV] * TAPS, [MAXV] * MAX_N),
                     blk([MINV] * TAPS, [MINV] * MAX_N),
                     blk([MINV] * TAPS, [MAXV] * MAX_N)]
    alt = [MAXV if i % 2 == 0 else MINV for i in range(MAX_N)]
    s["altmax"] = [blk([MAXV] * TAPS, alt),
                   blk([MAXV if k % 2 == 0 else MINV for k in range(TAPS)], alt),
                   blk([MINV if k % 2 == 0 else MAXV for k in range(TAPS)], alt)]
    r = random.Random(20261212)
    s["short_n"] = [blk([r.randint(MINV, MAXV) for _ in range(TAPS)],
                        [r.randint(MINV, MAXV) for _ in range(MAX_N)], n)
                    for n in (1, 2, 15, 16, 17, 255, 256)]
    return s


def random_set(count, seed):
    """Even blocks: coefficients scaled so sum|h| <= 1.0 (no saturation, exercises rounding and
    low bits). Odd blocks: full-range coefficients (heavy saturation). Inputs always full range."""
    r = random.Random(seed)
    out = []
    for b in range(count):
        lim = 2048 if b % 2 == 0 else 32768
        h = [r.randint(-lim, lim - 1) for _ in range(TAPS)]
        out.append(blk(h, [r.randint(MINV, MAXV) for _ in range(MAX_N)]))
    return out


def h16(v):
    return f"{v & 0xFFFF:04X}"


def write(name, blocks):
    files = {
        "coef": [h16(v) for b in blocks for v in b["h"]],
        "n": [f"{b['n']:03X}" for b in blocks],
        "in": [h16(v) for b in blocks for v in b["x"]],
        "out": [h16(v) for b in blocks for v in b["y"]],
    }
    for k, lines in files.items():
        with open(OUT / f"{name}_{k}.hex", "w", newline="\n") as f:   # LF on every OS
            f.write("\n".join(lines) + "\n")
    digest = hashlib.sha256("".join(files["coef"] + files["in"] + files["out"]).encode()).hexdigest()[:16]
    print(f"{name:12s} blocks={len(blocks):5d} sha256[:16]={digest}")


def main():
    OUT.mkdir(exist_ok=True)
    if "--board" in sys.argv:
        write("random_board", random_set(1000, 20261213))
        return
    for name, b in sets().items():
        write(name, b)
    write("random_sim", random_set(100, 20261212 + 1))


if __name__ == "__main__":
    main()
