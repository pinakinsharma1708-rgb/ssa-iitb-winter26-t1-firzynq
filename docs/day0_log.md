<!-- SPDX-License-Identifier: CC-BY-4.0 -->
# Day-0 log

We do not have a Zynq board during the project weeks, so the board checks in the handout cannot be done. This log records what we could check and what we could not. The plan for the missing part is in `no_board_plan.md`.

| Field | Value |
|---|---|
| Members | Pinakin Sharma (25B1218), Kartikay Raina (25B1217) |
| Board | none available during the project weeks |
| Target part | xc7z010clg400-1 (80 DSP48E1 slices, enough for 16 multipliers) |
| Vivado | 2025.2, SW build 6299465 |
| Vitis | 2025.2 installed (Vitis Unified IDE) |
| Host | Windows laptop |

## Checks

| # | Check | Result | Evidence |
|---|---|---|---|
| 1 | Vivado 2025.2 installed and starts | done | `results/day0/vivado_session_header.txt` |
| 2 | Vivado RTL project created for the target part xc7z010clg400-1 | done | same file, last line |
| 3 | Vitis 2025.2 installed | done, not yet run | installed, nothing built yet |
| 4 | Board shows up over JTAG, serial console works | not possible, no board | |
| 5 | Vitis hello-world on the processor | not possible, no board | |
| 6 | Processor reads a register of a catalogue AXI IP | not possible on hardware. The simulation substitute (AXI verification IP in the Vivado simulator) is not done yet | |
| 7 | DSP slice count of the part | 80, from the Zynq-7000 product table for the xc7z010 | |
| 8 | Zynq timer frequency from the board support package | not possible, needs a platform | |

## Notes

- Checks 4, 5 and 8 need a board. Check 6 has a simulation substitute that we have not done yet.
- Nothing in this table is pre-filled. A row marked done has a file behind it.
