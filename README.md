# AXI Interconnect — 3×3 Crossbar

[![RTL](https://img.shields.io/badge/RTL-Verilog-8A2BE2)](#rtl-architecture)
[![Verification](https://img.shields.io/badge/Verification-UVM%201.2-0B8F6A)](#verification)
[![Process](https://img.shields.io/badge/PDK-Nangate45-E67E22)](#physical-implementation)
[![Demo](https://img.shields.io/badge/Demo-Interactive-2563EB)](https://luckyang167-dotcom.github.io/axi-interconnect-demo/)

A configurable AXI interconnect developed for the CICC digital IC design challenge. The reference configuration connects **3 AXI masters to 3 AXI slaves**, supports independent read/write channels, outstanding transactions, interleaving, out-of-order responses, 4-KB boundary handling, APB runtime configuration, and an AXI-to-AHB bridge.

这是一个面向 CICC 数字集成电路设计赛题的可配置 AXI 互连。参考配置连接 **3 个 AXI Master 与 3 个 AXI Slave**，支持独立读写通道、Outstanding、交织与乱序响应、4-KB 边界处理、APB 动态配置以及 AXI-to-AHB 桥接。

![System architecture](demo/assets/system-overview.png)

## Highlights

- Five independent AXI channels: `AW`, `W`, `B`, `AR`, and `R`.
- 3×3 crossbar with selectable round-robin or fixed-priority arbitration.
- Four-entry synchronous FIFOs on request and response paths.
- Composite internal IDs for master/slave routing and response ordering.
- Default-slave error responses for unmapped or disabled address regions.
- APB registers for status, transaction count, arbitration mode, and slave enable control.
- Directed VCS tests, a UVM 1.2 environment, assertions, scoreboarding, and functional coverage.
- Nangate45/FreePDK45 synthesis and physical implementation scripts.

## Repository Layout

```text
rtl/
  core/                 AXI interconnect RTL
  bridges/axi2ahb/      Optional AXI-to-AHB bridge
verification/
  directed/             VCS testbench and focused block tests
  uvm/                  UVM environment and verification RTL snapshot
generators/
  axi/                  M-master/N-slave C generator
  apb/                  Spreadsheet-driven APB register generator
backend/
  constraints/          Timing and flow configuration
  scripts/              Synthesis-to-GDS Tcl stages
docs/                   Architecture documentation
demo/                   Interactive static project demo
```

## RTL Architecture

The top-level data path is:

```text
AXI Masters → 4-KB handling → input FIFOs → crossbar
            → output FIFOs → AXI Slaves

AXI Slaves  → response FIFOs → SID/reorder control → AXI Masters
```

The default 4-KB address regions are `0x1000–0x1FFF`, `0x2000–0x2FFF`, and `0x3000–0x3FFF`. Other addresses are routed to the internal default slave. See [Architecture](docs/ARCHITECTURE.md) for the module hierarchy, transaction paths, APB register map, and implementation flow.

## Build and Simulation

The simulation flows require Synopsys VCS and Verdi.

```bash
make compile                # Compile directed RTL testbench
make simulate               # Run the compiled simulation
make wave                   # Open the FSDB waveform
make uvm-compile            # Compile the UVM 1.2 environment
make uvm-run                # Run axi_smoke_test
make generator              # Build and run the 3×4 generator example
```

Open the [live interactive demo](https://luckyang167-dotcom.github.io/axi-interconnect-demo/), or run it locally with:

```bash
make demo
# Open http://localhost:8000
```

## Verification

The UVM suite covers smoke traffic, INCR bursts, arbitration contention, maximum outstanding depth, interleaving, out-of-order responses, illegal addresses, and cross-slave traffic. The presentation reports **97.72% code coverage** and **97.59% functional coverage** for the completed regression.

![UVM verification architecture](demo/assets/uvm-architecture.png)

## Physical Implementation

The backend flow targets the open **Nangate45/FreePDK45** educational platform and includes Yosys synthesis, floorplanning, placement, CTS, routing, extraction, DRC, and LVS stages. The project presentation reports a post-layout area of **0.11 mm²**, maximum clock frequency of **464.68 MHz**, and average power of **50.4 mW** at a 0.1 toggle rate.

![Post-layout result](demo/assets/layout-result.png)

> Reported coverage and PPA values are reproduced from the project presentation and depend on its original tool setup, constraints, and workload.

## Notes

Generated simulator databases, waveforms, logs, full PDK data, and prior physical results are intentionally excluded. The UVM directory retains its matching RTL snapshot because that environment uses legacy generated module names. No open-source license has been selected; review ownership and licensing before redistribution or reuse.
