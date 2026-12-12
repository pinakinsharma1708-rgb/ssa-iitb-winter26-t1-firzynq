<!-- SPDX-License-Identifier: CC-BY-4.0 -->
# Day-0 log (Week 1, days 1 to 2)

**This log must be filled from the real board. Nothing in it is pre-filled on purpose.** If a step fails, tell the mentor and write the failure here, that counts as a valid log.

| Field | Value |
|---|---|
| Date | |
| Member | |
| Board (exact name) | |
| Zynq device (7z010 / 7z020 / other) | |
| Vivado version | |
| Vitis version | |
| Host OS | |
| Serial port and baud (Zynq console is normally 115200 8N1) | |

## Checks

| # | Check | Result (pass, fail, not yet) | Evidence (screenshot or log filename in `results/day0/`) |
|---|---|---|---|
| 1 | Vivado sees the board over JTAG as a programmable device | | |
| 2 | Board enumerates as a serial port | | |
| 3 | I-2 Day-0 check on a Zynq board: blink-LED design builds and runs | | |
| 4 | Vitis creates a hello-world, runs it on the processor, text appears on the serial console | | |
| 5 | A Vivado catalogue AXI IP connects in a block design and the processor reads one of its registers | | |
| 6 | Timer frequency read from the board support package (value) | | |
| 7 | DSP slice count of the device (for the 16-multiplier decision) | | |

## Notes and problems
