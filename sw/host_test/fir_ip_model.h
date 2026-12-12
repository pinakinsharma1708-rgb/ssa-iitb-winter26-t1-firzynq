/* SPDX-License-Identifier: Apache-2.0 */
/* Behavioural C model of the IP, written from docs/register_map.csv and
 * docs/kernel_definition.md. It stands in for the hardware in host tests so the
 * driver and the register map semantics are exercised before any RTL exists. */
#ifndef FIR_IP_MODEL_H
#define FIR_IP_MODEL_H
#include <stdint.h>
#include <string.h>
#include "fir_regs.h"
#include "../golden/fir_ref.h"

typedef struct {
    uint32_t n, status, cycles;
    int16_t coef[16], in[256], out[256];
    unsigned busy_polls_left; /* STATUS reads that still report busy after a start */
    unsigned busy_polls_cfg;
} fir_ip_t;

static fir_ip_t ip_g;

static inline void ip_reset(void) { unsigned c = ip_g.busy_polls_cfg; memset(&ip_g, 0, sizeof ip_g); ip_g.n = 256; ip_g.busy_polls_cfg = c; }

static inline int ip_busy(void) { return ip_g.status & FIR_STATUS_BUSY; }

static inline void ip_wr(uintptr_t base, uint32_t off, uint32_t v)
{
    (void)base;
    if (off == FIR_CTRL_OFFSET) {
        if (v & FIR_CTRL_SRESET) { ip_reset(); return; }
        if (v & FIR_CTRL_START) {
            if (ip_busy()) { ip_g.status |= FIR_STATUS_ERROR; return; }
            ip_g.status = FIR_STATUS_BUSY;
            ip_g.busy_polls_left = ip_g.busy_polls_cfg;
            fir_ref_block(ip_g.coef, ip_g.in, ip_g.out, ip_g.n);
            ip_g.cycles = ip_g.n + 7;
        }
    } else if (ip_busy()) {
        return;
    } else if (off == FIR_N_SAMPLES_OFFSET) {
        uint32_t n = v & 0x1FF;
        if (n >= 1 && n <= 256) ip_g.n = n;
    } else if (off >= FIR_COEF_OFFSET && off < FIR_COEF_OFFSET + 4 * FIR_COEF_COUNT) {
        ip_g.coef[(off - FIR_COEF_OFFSET) / 4] = (int16_t)v;
    } else if (off >= FIR_IN_BUF_OFFSET && off < FIR_IN_BUF_OFFSET + 4 * FIR_IN_BUF_COUNT) {
        ip_g.in[(off - FIR_IN_BUF_OFFSET) / 4] = (int16_t)v;
    }
}

static inline uint32_t ip_rd(uintptr_t base, uint32_t off)
{
    (void)base;
    if (off == FIR_STATUS_OFFSET) {
        if (ip_busy()) {
            if (ip_g.busy_polls_left == 0) ip_g.status = (ip_g.status & ~FIR_STATUS_BUSY) | FIR_STATUS_DONE;
            else ip_g.busy_polls_left--;
        }
        return ip_g.status;
    }
    if (off == FIR_N_SAMPLES_OFFSET) return ip_g.n;
    if (off == FIR_ID_OFFSET) return FIR_ID_RESET;
    if (off == FIR_CYCLES_OFFSET) return ip_g.cycles;
    if (off >= FIR_COEF_OFFSET && off < FIR_COEF_OFFSET + 4 * FIR_COEF_COUNT)
        return (uint32_t)(int32_t)ip_g.coef[(off - FIR_COEF_OFFSET) / 4];
    if (off >= FIR_OUT_BUF_OFFSET && off < FIR_OUT_BUF_OFFSET + 4 * FIR_OUT_BUF_COUNT)
        return (uint32_t)(int32_t)ip_g.out[(off - FIR_OUT_BUF_OFFSET) / 4];
    return 0;
}
#endif /* FIR_IP_MODEL_H */
