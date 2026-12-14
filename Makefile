# Stochastic vs binary Sobel edge detection.
#   make test        model unit tests + full RTL-vs-model regression (Icarus)
#   make quick       short regression (CI)
#   make lint        Verilator -Wall on the SC and binary pipelines
#   make accuracy    accuracy study -> results/accuracy.csv, docs/img/*.png
#   make diagrams    architecture figures
#   make ppa-report  tables and plots from ppa/results/*.csv
#   make paper       paper/paper.pdf (needs pdflatex and bibtex)
PY ?= python3
SRC_SC  := rtl/common/line_buffer_3x3.v rtl/common/parallel_lfsr.v rtl/sc/sc_core3x3.v rtl/sc/sc_filter3x3.v rtl/sc/sc_pipeline.v
SRC_BIN := rtl/common/line_buffer_3x3.v rtl/binary/median3x3_core.v rtl/binary/median3x3.v rtl/binary/gaussian3x3_core.v \
           rtl/binary/gaussian3x3.v rtl/binary/sobel3x3_core.v rtl/binary/sobel3x3.v rtl/binary/filter_pipeline.v
SRC_SRAM := rtl/common/row_memory_sram.v tb/sram22_64x32m4w8.v

.PHONY: test quick lint accuracy diagrams ppa-report paper clean
test:
	$(PY) -m pytest -q tests
	$(PY) scripts/run_sim.py

quick:
	$(PY) -m pytest -q tests
	$(PY) scripts/run_sim.py --quick

lint:
	verilator --lint-only -Wall -GT=64 -GP=8 -GRNG=0 $(SRC_SC) --top-module sc_pipeline
	verilator --lint-only -Wall -GT=256 -GP=1 -GRNG=1 -GTHRESH=16 $(SRC_SC) --top-module sc_pipeline
	verilator --lint-only -Wall -GT=16 -GP=16 -GRNG=2 $(SRC_SC) --top-module sc_pipeline
	verilator --lint-only -Wall $(SRC_BIN) --top-module filter_pipeline
	verilator --lint-only -Wall -DLINE_BUFFER_SRAM $(SRC_SRAM) $(SRC_SC) --top-module sc_pipeline
	verilator --lint-only -Wall -DLINE_BUFFER_SRAM $(SRC_SRAM) $(SRC_BIN) --top-module filter_pipeline

accuracy:
	$(PY) scripts/accuracy.py

diagrams:
	$(PY) scripts/make_diagrams.py

ppa-report:
	$(PY) scripts/ppa_report.py
	$(PY) scripts/ppa_sc.py
	$(PY) scripts/ppa_sky130.py

paper:
	bash paper/build.sh

clean:
	rm -rf build paper/*.aux paper/*.log paper/*.bbl paper/*.blg paper/*.fls paper/*.fdb_latexmk paper/*.out
