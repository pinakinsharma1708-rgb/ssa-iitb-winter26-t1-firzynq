/* SPDX-License-Identifier: Apache-2.0 */
/* Host program: runs the C reference over a vector set and compares with the
 * expected output written by the Python golden model. Usage: check_vectors <vectors dir> <set> */
#include <stdio.h>
#include <stdlib.h>
#include "fir_ref.h"

static long load(const char *dir, const char *set, const char *kind, unsigned **out)
{
    char path[512];
    snprintf(path, sizeof path, "%s/%s_%s.hex", dir, set, kind);
    FILE *f = fopen(path, "r");
    if (!f) { perror(path); exit(2); }
    size_t cap = 1024, n = 0;
    unsigned *a = malloc(cap * sizeof *a), v;
    while (fscanf(f, "%x", &v) == 1) {
        if (n == cap) a = realloc(a, (cap *= 2) * sizeof *a);
        a[n++] = v;
    }
    fclose(f);
    *out = a;
    return (long)n;
}

int main(int argc, char **argv)
{
    if (argc != 3) { fprintf(stderr, "usage: %s dir set\n", argv[0]); return 2; }
    unsigned *c, *nn, *in, *out;
    long nb = load(argv[1], argv[2], "n", &nn);
    load(argv[1], argv[2], "coef", &c);
    load(argv[1], argv[2], "in", &in);
    load(argv[1], argv[2], "out", &out);
    long bad = 0;
    for (long b = 0; b < nb; b++) {
        int16_t h[16], x[256], y[256];
        for (int k = 0; k < 16; k++) h[k] = (int16_t)c[b * 16 + k];
        for (int i = 0; i < 256; i++) x[i] = (int16_t)in[b * 256 + i];
        fir_ref_block(h, x, y, nn[b]);
        for (unsigned i = 0; i < nn[b]; i++)
            if ((uint16_t)y[i] != (uint16_t)out[b * 256 + i]) { bad++; break; }
    }
    printf("C reference vs Python golden, set %-12s blocks=%ld mismatching_blocks=%ld %s\n",
           argv[2], nb, bad, bad ? "FAIL" : "PASS");
    return bad != 0;
}
