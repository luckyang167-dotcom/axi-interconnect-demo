VCS ?= vcs
VERDI ?= verdi
PYTHON ?= python3
IVERILOG ?= iverilog
VVP ?= vvp
VERILATOR ?= verilator
TOP := axi_interconnect
FILELIST := verification/directed/filelist.f
SELFCHECK_FILELIST := verification/selfcheck/filelist.f
BUILD_DIR := build

.PHONY: compile simulate wave selfcheck directed-open lint check uvm-compile uvm-run generator demo clean

compile:
	$(VCS) -full64 -sverilog -f $(FILELIST) +v2k -debug_access+all \
		-timescale=1ns/1ps +define+FSDB -l compile.log \
		+lint=TFIPC-L +lint=PCWM

simulate:
	./simv -l sim.log

wave:
	$(VERDI) -f $(FILELIST) -ssf $(TOP).fsdb -nologo &

$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

selfcheck: | $(BUILD_DIR)
	$(IVERILOG) -g2012 -s core_selfcheck_tb \
		-o $(BUILD_DIR)/core_selfcheck -f $(SELFCHECK_FILELIST)
	$(VVP) $(BUILD_DIR)/core_selfcheck

directed-open: | $(BUILD_DIR)
	$(IVERILOG) -g2012 -s axi_interconnect_tb \
		-o $(BUILD_DIR)/axi_interconnect_tb -f $(FILELIST)
	$(VVP) $(BUILD_DIR)/axi_interconnect_tb

lint:
	$(VERILATOR) --lint-only --timing -Wall -Wno-fatal \
		-Wno-TIMESCALEMOD -Wno-EOFNEWLINE -Wno-UNUSEDSIGNAL \
		-Wno-UNUSEDPARAM -Wno-DECLFILENAME -Wno-INITIALDLY -Wno-BLKSEQ \
		-f $(FILELIST) --top-module axi_interconnect_tb

check: selfcheck directed-open lint

uvm-compile:
	$(MAKE) -C verification/uvm compile

uvm-run:
	$(MAKE) -C verification/uvm run-test TEST=axi_smoke_test

generator:
	$(MAKE) -C generators/axi run

demo:
	$(PYTHON) -m http.server 8000 --directory demo

clean:
	rm -rf $(BUILD_DIR) csrc simv simv.daidir *.fsdb *.log *.key verdiLog
	$(MAKE) -C verification/uvm clean
