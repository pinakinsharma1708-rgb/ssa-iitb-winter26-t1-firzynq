/* SPDX-License-Identifier: Apache-2.0 */
/* Software reference of the T-1 kernel (also the on-board software baseline).
 * y[n] = sat16(((sum h[k] x[n-k]) + 0x4000) >> 15), x[m] = 0 for m < 0.
 * Accumulator is int64_t: 16 products reach 2^34 and cannot be held in 32 bits. */
#ifndef FIR_REF_H
#define FIR_REF_H
#include <stddef.h>
#include <stdint.h>

#define FIR_REF_TAPS 16

static inline int16_t fir_ref_sat16(int64_t v)
{
    return (int16_t)(v < -32768 ? -32768 : (v > 32767 ? 32767 : v));
}

static inline void fir_ref_block(const int16_t h[FIR_REF_TAPS], const int16_t *x,
                                 int16_t *y, size_t n)
{
    for (size_t i = 0; i < n; i++) {
        int64_t acc = 0;
        size_t kmax = (i < FIR_REF_TAPS - 1) ? i : FIR_REF_TAPS - 1;
        for (size_t k = 0; k <= kmax; k++)
            acc += (int64_t)h[k] * (int64_t)x[i - k];
        y[i] = fir_ref_sat16((acc + 0x4000) >> 15);
    }
}
#endif /* FIR_REF_H */
