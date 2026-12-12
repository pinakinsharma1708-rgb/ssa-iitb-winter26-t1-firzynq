# SPDX-License-Identifier: Apache-2.0
# `make check` is a shortcut for the Python runner, which works without make:
#     python scripts/run_checks.py
PYTHON ?= python3

.PHONY: check vectors-board
check:
	$(PYTHON) scripts/run_checks.py

# 1000-block set for the board test (Week 3), not committed
vectors-board:
	$(PYTHON) scripts/gen_vectors.py --board
