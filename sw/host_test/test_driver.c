/* SPDX-License-Identifier: Apache-2.0 */
/* Host test: the unmodified driver header runs against the behavioural IP model
 * (bus macros overridden before the include) over every committed vector set,
 * plus register-map corner cases. Usage: test_driver <vectors dir> */
#include <stdio.h>
#include <stdlib.h>
#include "fir_ip_model.h"
#define FIR_REG_WR(base, off, val) ip_wr((uintptr_t)(base), (off), (val))
#define FIR_REG_RD(base, off) ip_rd((uintptr_t)(base), (off))
#include "../driver/fir_driver.h"

static int fails;
#define CHECK(c, msg) do { if (!(c)) { printf("  FAIL: %s\n", msg); fails++; } } while (0)

static long load(const char *dir, const char *set, const char *kind, unsigned **out)
{
    char p[512]; snprintf(p, sizeof p, "%s/%s_%s.hex", dir, set, kind);
    FILE *f = fopen(p, "r"); if (!f) { perror(p); exit(2); }
    size_t cap = 1024, n = 0; unsigned *a = malloc(cap * sizeof *a), v;
    while (fscanf(f, "%x", &v) == 1) { if (n == cap) a = realloc(a, (cap *= 2) * sizeof *a); a[n++] = v; }
    fclose(f); *out = a; return (long)n;
}

static void run_set(const char *dir, const char *set)
{
    unsigned *c, *nn, *in, *o;
    long nb = load(dir, set, "n", &nn); load(dir, set, "coef", &c); load(dir, set, "in", &in); load(dir, set, "out", &o);
    long bad = 0;
    for (long b = 0; b < nb; b++) {
        int16_t h[16], x[256], y[256];
        for (int k = 0; k < 16; k++) h[k] = (int16_t)c[b * 16 + k];
        for (int i = 0; i < 256; i++) x[i] = (int16_t)in[b * 256 + i];
        ip_g.busy_polls_cfg = (unsigned)(b % 7);
        CHECK(fir_init(0) == FIR_OK, "fir_init");
        fir_set_coefs(0, h);
        if (fir_run(0, x, y, nn[b]) != FIR_OK) { bad++; continue; }
        for (unsigned i = 0; i < nn[b]; i++) if ((uint16_t)y[i] != (uint16_t)o[b * 256 + i]) { bad++; break; }
        CHECK(fir_cycles(0) == nn[b] + 7, "CYCLES register value");
    }
    printf("driver+IP model, set %-12s blocks=%ld bad=%ld %s\n", set, nb, bad, bad ? "FAIL" : "PASS");
    fails += bad != 0;
}

int main(int argc, char **argv)
{
    if (argc != 2) return 2;
    const char *sets[] = { "zeros", "impulse", "maxconst", "altmax", "short_n", "random_sim" };
    for (unsigned i = 0; i < sizeof sets / sizeof *sets; i++) run_set(argv[1], sets[i]);

    /* register map corner cases */
    ip_reset();
    CHECK(fir_init(0) == FIR_OK, "ID check");
    CHECK(ip_rd(0, FIR_STATUS_OFFSET) == 0, "STATUS reset value");
    CHECK(ip_rd(0, FIR_N_SAMPLES_OFFSET) == 256, "N_SAMPLES reset value");
    ip_wr(0, FIR_COEF_OFFSET + 8, 0x8000);
    CHECK(ip_rd(0, FIR_COEF_OFFSET + 8) == 0xFFFF8000u, "COEF read back sign-extended");
    ip_wr(0, FIR_N_SAMPLES_OFFSET, 0);   CHECK(ip_rd(0, FIR_N_SAMPLES_OFFSET) == 256, "N=0 ignored");
    ip_wr(0, FIR_N_SAMPLES_OFFSET, 257); CHECK(ip_rd(0, FIR_N_SAMPLES_OFFSET) == 256, "N=257 ignored");
    ip_wr(0, FIR_N_SAMPLES_OFFSET, 17);  CHECK(ip_rd(0, FIR_N_SAMPLES_OFFSET) == 17, "N=17 accepted");
    ip_g.busy_polls_cfg = 5;
    fir_start(0);
    fir_start(0);
    CHECK(ip_rd(0, FIR_STATUS_OFFSET) & FIR_STATUS_ERROR, "start while busy sets ERROR");
    ip_wr(0, FIR_N_SAMPLES_OFFSET, 100);
    CHECK(ip_g.n == 17, "writes ignored while busy");
    while (!fir_is_done(0)) {}
    fir_start(0);
    CHECK(!(ip_rd(0, FIR_STATUS_OFFSET) & FIR_STATUS_ERROR) , "next accepted start clears ERROR");
    printf("register-map corner cases %s\n", fails ? "FAIL" : "PASS");
    return fails != 0;
}
