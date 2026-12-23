# T-1 — Zynq FIR Accelerator (Week 2 package)

**Project:** SSA IIT Bombay Winter Projects 2026 — T-1  
**Track:** Zynq FIR Accelerator — team of two

This package contains the Week 2 FIR engine, AXI4-Lite control interface, vector testbenches, C reference, header-only driver, host behavioural-IP model, and available verification evidence.

## Kernel and interface

- 16-tap FIR; signed 16-bit samples and signed Q1.15 coefficients.
- Block length: 1–256 samples; filter history is cleared at each accepted start.
- Register map and implementation deviations are documented in `docs/kernel_definition.md`, `docs/register_map_table.md`, and `docs/driver_api.md`.
- The implementation uses a 36-bit exact accumulator; the rationale and the booklet's 32-bit wording are explicitly flagged for mentor confirmation in `docs/kernel_definition.md`.

## Requirements

- Python 3
- GCC (or another C compiler supporting C11)
- AMD Vivado / XSIM 2025.2 (or compatible version) for RTL simulation

## Repository map

| Path | Contents |
|---|---|
| `rtl/` | FIR core, AXI4-Lite slave and register definitions |
| `tb/` | Core vector testbench and AXI wrapper testbench |
| `vectors/` | Zeros, impulse, maxconst, altmax, random_sim and short_n vectors |
| `sw/golden/` | C reference and vector checker |
| `sw/driver/` | Header-only FIR driver and register definitions |
| `sw/host_test/` | Behavioural IP model and tests using the unchanged driver header |
| `scripts/` | Vector generation, register generation, golden model and checks |
| `docs/` | Kernel, register map, interface and driver documentation |
| `results/week2/` | Available XSIM and host-driver verification evidence |

## Week 2 verification status

- AXI4-Lite wrapper XSIM log: **PASS** — all 11 test sections in the archived log.
- C reference: **PASS** — all six vector sets.
- Unmodified header-only driver against the host behavioural IP model: **PASS** — all six sets and register-map corner cases.
- FIR core vector RTL simulation: prior run summary reports **115 blocks, 0 errors**. The raw core-vector XSIM log was not present in the uploaded archive; see `results/week2/fir_core_vector_run_summary.txt`.

See `WEEK2_SUBMISSION_STATUS.md` for the precise evidence boundary and remaining item.

## Licence

RTL, scripts, driver and testbenches are licensed under Apache-2.0 (`LICENSE`). Documentation is licensed under CC BY 4.0 as described in the project documentation. Third-party material is listed in `THIRD_PARTY.md`.

## AI-use disclosure

AI assistants were used during specification drafting, code development/debugging and test/document preparation. The project owner remains responsible for reviewing and verifying the submitted implementation and evidence.
