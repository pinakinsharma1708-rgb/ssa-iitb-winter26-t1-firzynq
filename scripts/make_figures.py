#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Draws docs/figures/engine_pipeline.png and docs/figures/system_overview.png."""
import pathlib
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch

OUT = pathlib.Path(__file__).resolve().parent.parent / "docs/figures"
OUT.mkdir(parents=True, exist_ok=True)


def box(ax, x, y, w, h, text, fc="#e8eef7", ec="#2b4a7a", fs=8):
    ax.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08", fc=fc, ec=ec, lw=1.2))
    ax.text(x + w / 2, y + h / 2, text, ha="center", va="center", fontsize=fs)


def arrow(ax, x1, y1, x2, y2):
    ax.annotate("", xy=(x2, y2), xytext=(x1, y1), arrowprops=dict(arrowstyle="->", lw=1.2, color="#333"))


# system overview
fig, ax = plt.subplots(figsize=(9, 3.2))
ax.set_xlim(0, 12); ax.set_ylim(0, 4); ax.axis("off")
box(ax, 0.2, 1.4, 2.0, 1.2, "Zynq PS\nARM Cortex-A9\nVitis bare metal\n(driver, harness)", "#fdeed9", "#a56a1f")
box(ax, 3.2, 1.4, 1.8, 1.2, "AXI4-Lite\nM_AXI_GP0\nSmartConnect", "#eeeeee", "#555")
box(ax, 5.8, 2.5, 2.6, 0.9, "AXI4-Lite slave\nCTRL, STATUS, COEF", fc="#e8f4ea", ec="#2d6a3a")
box(ax, 5.8, 1.3, 2.6, 0.9, "IN_BUF\n256 x 16 BRAM", fc="#e8f4ea", ec="#2d6a3a")
box(ax, 5.8, 0.1, 2.6, 0.9, "OUT_BUF\n256 x 16 BRAM", fc="#e8f4ea", ec="#2d6a3a")
box(ax, 9.2, 0.9, 2.5, 1.9, "FIR engine\n16 DSP48E1, 1 sample/clk\nlatency 7, CYCLES counter\n100 MHz FCLK0", fc="#e8f4ea", ec="#2d6a3a")
arrow(ax, 2.2, 2.0, 3.2, 2.0); arrow(ax, 5.0, 2.0, 5.8, 2.9); arrow(ax, 5.0, 1.8, 5.8, 1.7); arrow(ax, 5.8, 0.8, 5.0, 1.6)
arrow(ax, 8.4, 1.75, 9.2, 1.75); arrow(ax, 9.2, 1.2, 8.4, 0.55); arrow(ax, 8.4, 2.9, 9.2, 2.4)
ax.set_title("T-1 system overview (planned)", fontsize=10)
fig.savefig(OUT / "system_overview.png", dpi=170, bbox_inches="tight"); plt.close(fig)

# engine pipeline
fig, ax = plt.subplots(figsize=(10, 3.6))
ax.set_xlim(0, 15.2); ax.set_ylim(0, 4.2); ax.axis("off")
stages = [("t\nIN_BUF\naddr", 0.1), ("t+1\nBRAM\ndata\nx_in", 1.9), ("t+2\ndelay line\n16 x DSP\nproducts", 3.7),
          ("t+3\nadd\n16 to 8", 5.5), ("t+4\nadd\n8 to 4", 7.0), ("t+5\nadd\n4 to 2", 8.5), ("t+6\nadd\n2 to 1", 10.0),
          ("t+7\n+0x4000\n>>15\nsat16", 11.5)]
for i, (txt, x) in enumerate(stages):
    box(ax, x, 1.4, 1.35, 1.6, txt, fc="#e8f4ea" if i else "#fdeed9", ec="#2d6a3a" if i else "#a56a1f", fs=7.5)
    if i:
        arrow(ax, stages[i - 1][1] + 1.35, 2.2, x, 2.2)
ax.text(14.2, 2.2, "write\nOUT_BUF\n(visible\nt+8)", ha="center", va="center", fontsize=7.5)
arrow(ax, 12.85, 2.2, 13.4, 2.2)
ax.text(7.6, 0.8, "widths: product 32 bit, sums grow to 36 bit signed, output 16 bit;  BUSY cycles = N + 7", ha="center", fontsize=8.5)
ax.set_title("FIR engine pipeline (sketch), one new sample per clock", fontsize=10)
fig.savefig(OUT / "engine_pipeline.png", dpi=170, bbox_inches="tight"); plt.close(fig)
print("figures written")
