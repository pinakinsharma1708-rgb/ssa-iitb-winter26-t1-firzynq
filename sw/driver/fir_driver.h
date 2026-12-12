/* SPDX-License-Identifier: Apache-2.0 */
/* Header-only driver for the T-1 FIR accelerator.
 * The SAME source is used in the simulation/host tests and in the Vitis application.
 * Only the two bus access macros differ, and they are overridden BEFORE including this
 * header (never by editing it):
 *   FIR_REG_WR(base, off, val)  32-bit write
 *   FIR_REG_RD(base, off)       32-bit read
 * The default maps them to volatile pointer accesses (bare metal on the Zynq). */
#ifndef FIR_DRIVER_H
#define FIR_DRIVER_H
#include <stddef.h>
#include <stdint.h>
#include "fir_regs.h"

#ifndef FIR_REG_WR
#define FIR_REG_WR(base, off, val) (*(volatile uint32_t *)((uintptr_t)(base) + (off)) = (uint32_t)(val))
#endif
#ifndef FIR_REG_RD
#define FIR_REG_RD(base, off) (*(volatile uint32_t *)((uintptr_t)(base) + (off)))
#endif
#ifndef FIR_TIMEOUT_POLLS
#define FIR_TIMEOUT_POLLS 100000u
#endif

typedef enum { FIR_OK = 0, FIR_ERR_ID = -1, FIR_ERR_ARG = -2, FIR_ERR_TIMEOUT = -3, FIR_ERR_HW = -4 } fir_status_t;

/* Records nothing global: base is passed to every call. Soft-resets the IP, checks ID. */
static inline fir_status_t fir_init(uintptr_t base)
{
    FIR_REG_WR(base, FIR_CTRL_OFFSET, FIR_CTRL_SRESET);
    return FIR_REG_RD(base, FIR_ID_OFFSET) == FIR_ID_RESET ? FIR_OK : FIR_ERR_ID;
}

static inline fir_status_t fir_set_n(uintptr_t base, unsigned n)
{
    if (n < 1u || n > FIR_MAX_SAMPLES) return FIR_ERR_ARG;
    FIR_REG_WR(base, FIR_N_SAMPLES_OFFSET, n);
    return FIR_OK;
}

static inline void fir_set_coefs(uintptr_t base, const int16_t coefs[FIR_NUM_TAPS])
{
    for (unsigned k = 0; k < FIR_NUM_TAPS; k++)
        FIR_REG_WR(base, FIR_COEF_OFFSET + 4u * k, (uint32_t)(int32_t)coefs[k]);
}

static inline fir_status_t fir_load(uintptr_t base, const int16_t *samples, unsigned n)
{
    if (n < 1u || n > FIR_MAX_SAMPLES) return FIR_ERR_ARG;
    for (unsigned i = 0; i < n; i++)
        FIR_REG_WR(base, FIR_IN_BUF_OFFSET + 4u * i, (uint32_t)(int32_t)samples[i]);
    return FIR_OK;
}

static inline void fir_start(uintptr_t base) { FIR_REG_WR(base, FIR_CTRL_OFFSET, FIR_CTRL_START); }

static inline int fir_is_done(uintptr_t base)
{
    return (FIR_REG_RD(base, FIR_STATUS_OFFSET) & FIR_STATUS_DONE) != 0u;
}

static inline fir_status_t fir_read(uintptr_t base, int16_t *out, unsigned n)
{
    if (n < 1u || n > FIR_MAX_SAMPLES) return FIR_ERR_ARG;
    for (unsigned i = 0; i < n; i++)
        out[i] = (int16_t)FIR_REG_RD(base, FIR_OUT_BUF_OFFSET + 4u * i);
    return FIR_OK;
}

static inline uint32_t fir_cycles(uintptr_t base) { return FIR_REG_RD(base, FIR_CYCLES_OFFSET); }

/* load, start, wait (with timeout), read. Sets N first. */
static inline fir_status_t fir_run(uintptr_t base, const int16_t *in, int16_t *out, unsigned n)
{
    fir_status_t s = fir_set_n(base, n);
    if (s != FIR_OK) return s;
    if ((s = fir_load(base, in, n)) != FIR_OK) return s;
    fir_start(base);
    unsigned polls = 0;
    while (!fir_is_done(base))
        if (++polls >= FIR_TIMEOUT_POLLS) return FIR_ERR_TIMEOUT;
    if (FIR_REG_RD(base, FIR_STATUS_OFFSET) & FIR_STATUS_ERROR) return FIR_ERR_HW;
    return fir_read(base, out, n);
}
#endif /* FIR_DRIVER_H */
