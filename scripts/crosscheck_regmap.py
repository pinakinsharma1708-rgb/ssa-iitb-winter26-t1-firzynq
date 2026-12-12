#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Table cross-check (acceptance criterion 'Register map'): the CSV, the generated C header,
the generated Verilog header and the Markdown table must agree on every offset and reset
value. Parses the generated files independently with regexes, so a hand edit is caught.
Week 2 and 3 extension point: also parse the RTL slave once it exists."""
import csv, pathlib, re, sys

R = pathlib.Path(__file__).resolve().parent.parent
rows = list(csv.DictReader(open(R / "docs/register_map.csv")))
ch = (R / "sw/driver/fir_regs.h").read_text()
vh = (R / "rtl/fir_regs.vh").read_text()
md = (R / "docs/register_map_table.md").read_text()
bad = 0


def chk(cond, msg):
    global bad
    if not cond:
        print("MISMATCH:", msg)
        bad += 1


# overlap and window sanity on the CSV itself
spans = []
for r in rows:
    lo, hi = int(r["offset"], 16), int(r["end_offset"], 16)
    cnt = int(r["count"])
    chk(lo % 4 == 0 and hi % 4 == 0, f"{r['name']} not word aligned")
    chk(hi == lo + 4 * (cnt - 1), f"{r['name']} span does not match count")
    chk(hi < 0x1000, f"{r['name']} outside the 4 KB AXI window")
    spans.append((lo, hi, r["name"]))
spans.sort()
for a, b in zip(spans, spans[1:]):
    chk(a[1] < b[0], f"{a[2]} overlaps {b[2]}")

for r in rows:
    n, off, rst = r["name"], int(r["offset"], 16), int(r["reset"], 16)
    m = re.search(rf"FIR_{n}_OFFSET\s+0x([0-9A-Fa-f]+)u", ch)
    chk(m and int(m.group(1), 16) == off, f"C header offset {n}")
    m = re.search(rf"FIR_{n}_RESET\s+0x([0-9A-Fa-f]+)u", ch)
    chk(m and int(m.group(1), 16) == rst, f"C header reset {n}")
    m = re.search(rf"FIR_{n}_OFFSET = 12'h([0-9A-Fa-f]+);", vh)
    chk(m and int(m.group(1), 16) == off, f"Verilog header offset {n}")
    m = re.search(rf"FIR_{n}_RESET = 32'h([0-9A-Fa-f]+);", vh)
    chk(m and int(m.group(1), 16) == rst, f"Verilog header reset {n}")
    chk(f"| {r['offset']}" in md and r["reset"] in md, f"Markdown table row {n}")
print("register map cross-check:", "PASS" if not bad else f"FAIL ({bad} mismatches)", f"({len(rows)} register groups)")
sys.exit(1 if bad else 0)
