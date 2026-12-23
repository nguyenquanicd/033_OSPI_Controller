# 033_OSPI_Controller: lint, rule check, regression, synthesis estimate.
# Run with GNU make from this folder (Git Bash or MSYS2 on Windows).
# Put the bin and lib folders of OSS CAD Suite in PATH first. Set SKILL for `make rule`.
PY    ?= python
SKILL ?=
MODE  ?= 2
JOBS  ?= 4
CFG   ?= def

.PHONY: help lint rule verify bugs syn

help:
	@echo "make lint   [MODE=0|1|2]          Verilator lint of rtl/filelist.f"
	@echo "make rule   SKILL=<scripts dir>   VLSIT RTL rule check"
	@echo "make verify [MODE=.] [JOBS=n]     TEST-001..TEST-020 in five configurations"
	@echo "make bugs   [MODE=.]              testcases of the inherited bug fixes"
	@echo "make syn    [MODE=.] [CFG=def|xip|max]  600 MHz estimate"

lint:
	cd rtl && verilator --lint-only -Wall -Wno-fatal -DVLSIT_SYNTHESIS -GPARA_SPI_MODE=$(MODE) -f filelist.f --top-module m_ospi

rule:
	cd rtl && $(PY) $(SKILL)/vlsit_rtl_check.py check .

verify:
	sh verification/tests/run_req_tests.sh -m $(MODE) -j $(JOBS)

bugs:
	sh verification/tests/run_bug_tests.sh -m $(MODE)

syn:
	PYTHON=$(PY) sh syn/run_syn.sh $(CFG) syn/work/m$(MODE)_$(CFG) -m $(MODE)
