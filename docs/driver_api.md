<!-- SPDX-License-Identifier: CC-BY-4.0 -->
# Driver API (Member B), planned interface

This is the interface we agreed in Week 1, before any driver code exists. Member B implements it in Week 2.

Header-only: `sw/driver/fir_driver.h` (to be written) plus the generated `sw/driver/fir_regs.h`. The same source is meant to be compiled by the host and simulation tests and by the Vitis application. Only the bus access macros `FIR_REG_WR` and `FIR_REG_RD` are redefined before the include (host test: calls into a model of the IP; simulation: calls into the AXI bus model; board: default volatile pointers).

| Function | Behaviour |
|---|---|
| `fir_init(base)` | Writes CTRL.SRESET, reads ID, returns `FIR_OK` or `FIR_ERR_ID`. |
| `fir_set_coefs(base, coefs)` | Writes 16 coefficients, one 32-bit word each (sign-extended int16). |
| `fir_set_n(base, n)` | Writes N_SAMPLES, `FIR_ERR_ARG` if n is not 1 to 256. |
| `fir_load(base, samples, n)` | Writes n input words (sign-extended int16). |
| `fir_start(base)` | Writes CTRL.START. |
| `fir_is_done(base)` | Returns non-zero when STATUS.DONE is set. |
| `fir_read(base, out, n)` | Reads n output words as int16. |
| `fir_run(base, in, out, n)` | set_n, load, start, poll with timeout, check ERROR, read. Returns a `fir_status_t`. |
| `fir_cycles(base)` | Reads the CYCLES register (hardware compute cycles of the last block). |

Transaction count of one `fir_run` at N=256, used in the end-to-end explanation: 1 write (N_SAMPLES), 256 writes (IN_BUF), 1 write (START), P reads (STATUS polls, P at least 1), 1 read (STATUS error check), 256 reads (OUT_BUF). That is 258 writes and 257 + P reads, so about 516 transactions through the AXI4-Lite port per block. The exact P is counted in simulation.
