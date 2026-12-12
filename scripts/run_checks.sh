#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Runs every Week 1 check from a clean tree and writes results/week1_check.log and results_table.csv.
set -u
cd "$(dirname "$0")/.."
LOG=results/week1_check.log
CSV=results/results_table.csv
: > "$LOG"
fail=0
step() { # name, command...
  local name="$1"; shift
  echo "== $name" | tee -a "$LOG"
  "$@" 2>&1 | tee -a "$LOG"
  return "${PIPESTATUS[0]}"
}
run() { # id, description, command...
  local id="$1" desc="$2"; shift 2
  if step "$desc" "$@"; then echo "$id,\"$desc\",PASS" >> "$CSV.tmp"; else echo "$id,\"$desc\",FAIL" >> "$CSV.tmp"; fail=1; fi
}
echo "check,description,result" > "$CSV.tmp"
{ echo "T-1 Week 1 check, $(date -u +%Y-%m-%dT%H:%M:%SZ)"; python3 --version; gcc --version | head -1; } | tee -a "$LOG"
run G1 "generate headers and tables from register_map.csv" python3 scripts/gen_regs.py
run G2 "generate vector sets (deterministic seeds)" python3 scripts/gen_vectors.py
run R1 "register map cross-check (CSV vs C header vs Verilog header vs table)" python3 scripts/crosscheck_regmap.py
run V1 "vector sanity (saturation both ways, 32-bit wrap detectable, impulse order)" python3 scripts/vector_sanity.py
run B1 "build C reference checker" gcc -O2 -Wall -Wextra -o build/check_vectors sw/golden/check_vectors.c
run B2 "build host driver test" gcc -O2 -Wall -Wextra -Isw/driver -o build/test_driver sw/host_test/test_driver.c
for s in zeros impulse maxconst altmax short_n random_sim; do
  run "C-$s" "C reference equals Python golden: $s" build/check_vectors vectors "$s"
done
run D1 "unmodified driver vs IP behavioural model, all sets and register corner cases" build/test_driver vectors
run P1 "engine pipeline model equals golden, predicted CYCLES = N + 7" python3 scripts/model_pipeline.py
mv "$CSV.tmp" "$CSV"
echo "----"; cat "$CSV" | tee -a "$LOG"
if [ "$fail" -eq 0 ]; then echo "ALL WEEK 1 CHECKS PASS" | tee -a "$LOG"; else echo "SOME CHECKS FAILED" | tee -a "$LOG"; fi
exit "$fail"
