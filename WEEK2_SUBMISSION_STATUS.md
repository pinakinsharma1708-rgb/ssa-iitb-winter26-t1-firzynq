# T-1 Week 2 submission status

## Week 2 hardware deliverables

- FIR engine RTL: `rtl/fir_core.v`.
- AXI4-Lite slave and buffer/control logic: `rtl/fir_axi_lite.v`, `rtl/fir_regs.vh`.
- Self-checking RTL testbenches: `tb/fir_core_vectors_tb.v` and `tb/fir_axi_lite_tb.v`.
- Six vector sets: `vectors/` (`zeros`, `impulse`, `maxconst`, `altmax`, `random_sim`, plus `short_n`).
- Full AXI wrapper XSIM log: `results/week2/axi_wrapper_xsim.log`. It records all 11 tests passing, including the four-sample FIR result, N=256 completion, invalid sample counts, byte strobes, reset and writes-while-busy.
- Core vector simulation summary: `results/week2/fir_core_vector_run_summary.txt`. The prior run summary reports 115 blocks and zero errors, but the raw core-vector XSIM transcript was not present in the uploaded archive and must still be captured.

## Week 2 software deliverables

- C reference: `sw/golden/fir_ref.h` and `sw/golden/check_vectors.c`.
- Header-only driver: `sw/driver/fir_driver.h`.
- Host behavioural IP model and test: `sw/host_test/fir_ip_model.h`, `sw/host_test/test_driver.c`.
- Recompiled host test evidence: `results/week2/host_driver_tests.log`. The same unmodified `fir_driver.h` is included by the test; only its bus access macros are overridden to call the behavioural model. All six vector sets and register-map corner cases pass.

## Important scope and limitations

- This is a Week 2 source-and-evidence package. Generated Vivado project files, IP-packager output, caches, simulator working directories and `.git` metadata are intentionally excluded.
- No claim is made that the Vitis application has run on a Zynq board. The board/hardware flow and performance measurements belong to later project stages.
- The core-vector raw XSIM log is missing from the uploaded archive; the summary note is not a substitute for that raw log.
- `docs/kernel_definition.md` records the 36-bit exact accumulator decision and explicitly flags the booklet's 32-bit wording for mentor confirmation. Resolve this compatibility point with the mentor; do not silently change the arithmetic.
- This ZIP does not push commits to GitHub. Push the verified source and logs to the team's repository separately.

## Reproduction

- Compile and run the host-side C checks using the commands recorded in `results/week2/host_driver_tests.log`.
- RTL simulations use AMD Vivado Simulator (XSIM) and the testbenches under `tb/`; use the Vivado commands documented by the project workflow. Capture the raw core-vector XSIM log and add it under `results/week2/` before final hand-in.
