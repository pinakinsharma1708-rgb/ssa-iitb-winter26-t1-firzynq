<!-- SPDX-License-Identifier: CC-BY-4.0 -->
# Third-party material

Week 1 contains no third-party source code, RTL or IP cores. Everything under `scripts/`, `sw/`, `rtl/` and `docs/` was written for this project.

| Item | Source | Licence | Use |
|---|---|---|---|
| `LICENSE` text | Apache Software Foundation, Apache License 2.0 | Apache-2.0 | Licence of this repository's code |
| Python packages `matplotlib`, `reportlab` | PyPI | PSF-based and BSD | Used only by `scripts/make_figures.py` and `scripts/make_regmap_pdf.py` to draw figures and the signable PDF; not redistributed |

Referenced but not copied (links only, per the submission rules, no vendor PDFs are committed):

- AMBA AXI and ACE Protocol Specification (Arm), for AXI4-Lite behaviour
- Zynq-7000 SoC Technical Reference Manual, UG585 (AMD), for the global timer and the PS-PL interfaces
- UG892, UG901, UG903, UG949, UG1400 (AMD), design flow and constraints
- OpenTitan DIF library (lowRISC), for the driver structure convention only; no code copied

Later weeks: Vivado-generated IP (AXI interconnect, Processing System) is used from the Vivado catalogue and rebuilt by the Tcl script, never committed.
