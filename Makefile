VCS ?= vcs
VERDI ?= verdi
PYTHON ?= python3
TOP := axi_interconnect
FILELIST := verification/directed/filelist.f

.PHONY: compile simulate wave uvm-compile uvm-run generator demo clean

compile:
	$(VCS) -full64 -sverilog -f $(FILELIST) +v2k -debug_access+all \
		-timescale=1ns/1ps -fsdb +define+FSDB -l compile.log \
		+lint=TFIPC-L +lint=PCWM

simulate:
	./simv -l sim.log

wave:
	$(VERDI) -f $(FILELIST) -ssf $(TOP).fsdb -nologo &

uvm-compile:
	$(MAKE) -C verification/uvm compile

uvm-run:
	$(MAKE) -C verification/uvm run-test TEST=axi_smoke_test

generator:
	$(MAKE) -C generators/axi run

demo:
	$(PYTHON) -m http.server 8000 --directory demo

clean:
	rm -rf csrc simv simv.daidir *.fsdb *.log *.key verdiLog
	$(MAKE) -C verification/uvm clean

