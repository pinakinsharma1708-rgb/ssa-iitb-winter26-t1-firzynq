#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Builds docs/register_map_signed.pdf from docs/register_map.csv: the interface-freeze sheet with
signature blocks for both team members. Optional names as arguments: make_regmap_pdf.py "A name" "B name" (default: the two team members)."""
import csv, pathlib, sys
from reportlab.lib import colors
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib.units import mm
from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle, PageBreak, KeepTogether

R = pathlib.Path(__file__).resolve().parent.parent
a_name = sys.argv[1] if len(sys.argv) > 1 else "Pinakin Sharma"
b_name = sys.argv[2] if len(sys.argv) > 2 else "Kartikay Raina"
ss = getSampleStyleSheet()
body = ParagraphStyle("b", parent=ss["BodyText"], fontSize=8.5, leading=10)
title = ParagraphStyle("t", parent=ss["Title"], fontSize=16, leading=19)
small = ParagraphStyle("s", parent=body, fontSize=8, leading=10)
cell = ParagraphStyle("c", parent=small)
doc = SimpleDocTemplate(str(R / "docs/register_map_signed.pdf"), pagesize=A4, leftMargin=15*mm, rightMargin=15*mm,
                        topMargin=10*mm, bottomMargin=8*mm, title="T-1 register map, interface freeze",
                        author="T-1 team")
e = [Paragraph("T-1 Zynq FIR accelerator: register map and interface freeze", title),
     Paragraph("Version 1.0, end of Week 1. Source of truth: docs/register_map.csv "
               "(this table, the C header and the Verilog header are generated from it).", body), Spacer(1, 4*mm),
     Paragraph("1. Bus and kernel", ss["Heading3"]),
     Paragraph("AXI4-Lite slave, 32-bit data, 12-bit address (4 KB window), OKAY responses only, base address assigned in the "
               "block design. Kernel: y[n] = saturate16((sum h[k] x[n-k] + 0x4000) >> 15), 16 taps, Q1.15 coefficients, "
               "N = 1 to 256, state cleared at every block. The sum is exact (36-bit in hardware, int64 in software); see "
               "docs/kernel_definition.md.", body), Spacer(1, 3*mm),
     Paragraph("2. Register map", ss["Heading3"])]
data = [["Offset", "Name", "Acc", "Reset", "Meaning"]]
for r in csv.DictReader(open(R / "docs/register_map.csv")):
    off = r["offset"] if r["offset"] == r["end_offset"] else f"{r['offset']} to\n{r['end_offset']}"
    nm = r["name"] if int(r["count"]) == 1 else f"{r['name']}[0..{int(r['count'])-1}]"
    data.append([off, nm, r["access"], r["reset"], Paragraph(r["description"], cell)])
t = Table(data, colWidths=[24*mm, 28*mm, 10*mm, 25*mm, 93*mm], repeatRows=1)
t.setStyle(TableStyle([("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#2b4a7a")), ("TEXTCOLOR", (0, 0), (-1, 0), colors.white),
                       ("FONTSIZE", (0, 0), (-1, -1), 8), ("GRID", (0, 0), (-1, -1), 0.4, colors.grey),
                       ("VALIGN", (0, 0), (-1, -1), "TOP"),
                       ("ROWBACKGROUNDS", (0, 1), (-1, -1), [colors.white, colors.HexColor("#f2f5fa")])]))
e += [t, Spacer(1, 2*mm), Paragraph("3. Behaviour rules that the RTL, driver and tests all rely on", ss["Heading3"])]
for s in ["START while BUSY is ignored and sets STATUS.ERROR. SRESET wins over START in the same write.",
          "Configuration, COEF and IN_BUF writes are ignored while BUSY. N_SAMPLES outside 1 to 256 is ignored.",
          "Only the low 16 bits of sample and coefficient words are used; reads of COEF and OUT_BUF are sign-extended to 32 bits.",
          "CYCLES counts clock cycles BUSY was high for the last block (compute only). Predicted N + 7.",
          "Unmapped addresses read as 0 and writes are ignored, with an OKAY response."]:
    e.append(Paragraph("&bull; " + s, body))
e += [Spacer(1, 2*mm), Paragraph("4. Compatibility statement", ss["Heading3"]),
      Paragraph("No standard exists for this block, so the interface is project-defined over AXI4-Lite. The driver we write in "
                "Week 2 will follow the OpenTitan DIF style (header-only, explicit base address, status enum). Deviations from the "
                "handout reference map: CYCLES register added at 0x050; out-of-range N_SAMPLES writes are ignored; writes ignored "
                "while BUSY.", body),
      Spacer(1, 2*mm)]
sig = Table([["", "Member A (hardware)", "Member B (software)"],
             ["Name", a_name, b_name], ["Roll number", "25B1218", "25B1217"],
             ["Signature", "", ""], ["Date", "", ""]],
            colWidths=[25*mm, 75*mm, 75*mm], rowHeights=[6*mm, 7*mm, 7*mm, 12*mm, 7*mm])
sig.setStyle(TableStyle([("GRID", (0, 0), (-1, -1), 0.5, colors.black), ("FONTSIZE", (0, 0), (-1, -1), 9),
                         ("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#e8eef7")), ("VALIGN", (0, 0), (-1, -1), "MIDDLE")]))
e.append(KeepTogether([Paragraph("5. Agreement", ss["Heading3"]),
                       Paragraph("By signing, both members agree that the RTL, the driver and this document match exactly, and that the "
                                 "map is frozen from today. Any later change needs both signatures and a new version number.", body),
                       Spacer(1, 3*mm), sig]))
doc.build(e)
print("wrote docs/register_map_signed.pdf")
