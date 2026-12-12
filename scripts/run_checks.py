#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Runs every Week 1 check from a clean tree and rewrites results/week1_check.log and
results/results_table.csv. Python only, so it works the same on Windows, Linux and macOS.

    python scripts/run_checks.py

Exit code is 0 only if every check passes."""
import datetime
import pathlib
import platform
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
PY = sys.executable

CHECKS = [
    ("G1", "generate C header, Verilog header and table from register_map.csv", ["scripts/gen_regs.py"]),
    ("G2", "generate vector sets (fixed seeds)", ["scripts/gen_vectors.py"]),
    ("R1", "register map cross-check (CSV vs C header vs Verilog header vs table)", ["scripts/crosscheck_regmap.py"]),
    ("V1", "vector sanity (saturation both ways, 32-bit wrap detectable, impulse order)", ["scripts/vector_sanity.py"]),
    ("P1", "engine pipeline model equals golden model on all vector sets, CYCLES = N + 7", ["scripts/model_pipeline.py"]),
]


def main():
    (ROOT / "results").mkdir(exist_ok=True)
    log = []
    rows = ["check,description,result"]
    ok_all = True
    stamp = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    log.append(f"T-1 Week 1 check, {stamp}")
    log.append(f"Python {platform.python_version()} on {platform.system()}")
    for cid, desc, cmd in CHECKS:
        log.append(f"== {desc}")
        p = subprocess.run([PY] + cmd, cwd=ROOT, capture_output=True, text=True)
        out = (p.stdout + p.stderr).rstrip()
        if out:
            log.append(out)
        ok = p.returncode == 0
        ok_all &= ok
        rows.append(f'{cid},"{desc}",{"PASS" if ok else "FAIL"}')
    log.append("----")
    log += rows
    log.append("ALL WEEK 1 CHECKS PASS" if ok_all else "SOME CHECKS FAILED")
    text = "\n".join(log) + "\n"
    (ROOT / "results" / "week1_check.log").write_text(text)
    (ROOT / "results" / "results_table.csv").write_text("\n".join(rows) + "\n")
    print(text)
    return 0 if ok_all else 1


if __name__ == "__main__":
    sys.exit(main())
