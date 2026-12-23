# SPDX-License-Identifier: Apache-2.0
# One command: `make check` regenerates headers, vectors and figures from scratch, builds the
# host programs, runs every Week 1 check and writes results/week1_check.log and results/results_table.csv.
CC      ?= gcc
CFLAGS  ?= -O2 -Wall -Wextra
SETS    := zeros impulse maxconst altmax short_n random_sim

.PHONY: check clean vectors-board
check: clean
	@mkdir -p build results
	@bash ./scripts/run_checks.sh

vectors-board:
	python3 scripts/gen_vectors.py --board

clean:
	rm -rf build
