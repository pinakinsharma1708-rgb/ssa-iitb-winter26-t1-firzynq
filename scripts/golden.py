# SPDX-License-Identifier: Apache-2.0
"""Python golden model of the T-1 kernel.

y[n] = saturate16((sum_{k=0..15} h[k] * x[n-k] + 0x4000) >> 15), x[m] = 0 for m < 0.

Accumulator width: exact (Python integers). 16 products of two int16 values reach 2**34,
which does not fit in 32 bits, so the hardware uses a 36-bit accumulator and the C
reference uses int64_t. See docs/kernel_definition.md, section "Accumulator width".
"""
TAPS = 16
MAX_N = 256


def saturate16(v):
    return -32768 if v < -32768 else 32767 if v > 32767 else v


def fir_block(h, x, n=None):
    n = len(x) if n is None else n
    assert len(h) == TAPS and 1 <= n <= MAX_N
    y = []
    for i in range(n):
        acc = 0
        for k in range(TAPS):
            if i - k >= 0:
                acc += h[k] * x[i - k]
        y.append(saturate16((acc + 0x4000) >> 15))
    return y
