# VHDL simulator
GHDL = ghdl
GHDLFLAGS = --workdir=$(WORKDIR)
GHDLXOPTS = --ieee-asserts=disable --stop-time=10ms

WORKDIR  = work
WAVESDIR = waves
SYNDIR   = syn

# RTL files in dependency order
RTL_SRC = \
	./rtl/uart_pkg.vhd \
	./rtl/uart_sync.vhd \
	./rtl/uart_fifo.vhd \
	./rtl/uart_tx.vhd \
	./rtl/uart_rx.vhd \
	./rtl/uart_csrs.vhd \
	./rtl/uart.vhd \
	./rtl/wb_uart.vhd

TBS_SRC = \
	./tbs/uart_tb_pkg.vhd \
	./tbs/uart_tb.vhd

TOP_TB    = uart_tb
TOP_SYNTH = wb_uart

# Testbench data width, e.g. make simulation DATA_WIDTH=7
DATA_WIDTH ?= 8

$(WORKDIR) $(WAVESDIR) $(SYNDIR):
	@mkdir -p $@

.analyze: $(RTL_SRC) $(TBS_SRC) | $(WORKDIR)
	@$(GHDL) -a $(GHDLFLAGS) $(RTL_SRC) $(TBS_SRC)
	@touch $@

.make: .analyze
	@$(GHDL) -m $(GHDLFLAGS) $(TOP_TB)
	@touch $@

$(WAVESDIR)/$(TOP_TB).ghw: .make | $(WAVESDIR)
	@$(GHDL) -r $(GHDLFLAGS) $(TOP_TB) $(GHDLXOPTS) --wave=$@

.PHONY: simulation clean synthesis
simulation: .make
	@echo "Running simulation ($(DATA_WIDTH)-bit data)..."
	@$(GHDL) -r $(GHDLFLAGS) $(TOP_TB) $(GHDLXOPTS) -gDATA_WIDTH=$(DATA_WIDTH)

synthesis: .analyze | $(SYNDIR)
	@$(GHDL) --synth $(GHDLFLAGS) --out=verilog $(TOP_SYNTH) > $(SYNDIR)/$(TOP_SYNTH).v

clean:
	@$(GHDL) clean --workdir=$(WORKDIR)
	@rm -rf .analyze .make $(WORKDIR) $(WAVESDIR) $(SYNDIR)
