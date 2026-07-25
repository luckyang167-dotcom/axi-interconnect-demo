# AXI Interconnect — 3×3 Crossbar

[![RTL](https://img.shields.io/badge/RTL-Verilog-8A2BE2)](#rtl-architecture)
[![Verification](https://img.shields.io/badge/Verification-UVM%201.2-0B8F6A)](#verification)
[![Process](https://img.shields.io/badge/PDK-Nangate45-E67E22)](#physical-implementation)
[![Demo](https://img.shields.io/badge/Demo-Interactive-2563EB)](https://luckyang167-dotcom.github.io/axi-interconnect-demo/)

A configurable AXI interconnect developed for the CICC digital IC design challenge. The reference configuration connects **3 AXI masters to 3 AXI slaves**, supports independent read/write channels, outstanding transactions, interleaving, out-of-order responses, 4-KB boundary handling, APB runtime configuration, and an AXI-to-AHB bridge.

这是一个面向 CICC 数字集成电路设计赛题的可配置 AXI 互连。参考配置连接 **3 个 AXI Master 与 3 个 AXI Slave**，支持独立读写通道、Outstanding、交织与乱序响应、4-KB 边界处理、APB 动态配置以及 AXI-to-AHB 桥接。

## Project Overview / 项目总览

<p align="center">
  <img src="demo/assets/system-overview.png" alt="AXI interconnect system overview from the project presentation" width="100%">
</p>

<p align="center"><sub>System-level architecture and supported AXI features / 系统级架构与 AXI 功能概览</sub></p>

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

### Detailed Data Flow / 详细数据流

<p align="center">
  <img src="demo/assets/data-flow.png" alt="Detailed AXI interconnect transaction data flow" width="100%">
</p>

The top level places 4-KB boundary processing and four-entry elastic FIFOs around the crossbar, while the SID buffer and reorder logic control outstanding and out-of-order transactions.

顶层在 Crossbar 两侧布置 4-KB 边界处理和四深度弹性 FIFO，并通过 SID Buffer 与 Reorder 逻辑管理 Outstanding 和乱序事务。

### Exceptional Transactions / 异常事务处理

<p align="center">
  <img src="demo/assets/exception-handling.png" alt="4-KB crossing and illegal address handling" width="100%">
</p>

Bursts crossing a 4-KB boundary are split before routing, while unmapped or disabled regions are terminated by the internal default slave with an AXI error response.

跨越 4-KB 边界的 Burst 会在路由前被拆分；未映射地址或被关闭的地址窗口由内部 Default Slave 返回 AXI 错误响应。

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

### Coverage Results / 覆盖率结果

<p align="center">
  <img src="demo/assets/coverage-results.png" alt="UVM code and functional coverage results" width="100%">
</p>

The reported regression reaches **97.72% code coverage** and **97.59% functional coverage**, covering arbitration, bursts, outstanding depth, interleaving, out-of-order responses, and protocol assertions.

汇报中的回归结果达到 **97.72% 代码覆盖率**和 **97.59% 功能覆盖率**，覆盖仲裁、Burst、Outstanding 深度、交织、乱序响应和协议断言。

## Physical Implementation

The backend flow targets the open **Nangate45/FreePDK45** educational platform and includes Yosys synthesis, floorplanning, placement, CTS, routing, extraction, DRC, and LVS stages. The project presentation reports a post-layout area of **0.11 mm²**, maximum clock frequency of **464.68 MHz**, and average power of **50.4 mW** at a 0.1 toggle rate.

### Post-layout Result / 后端版图

<p align="center">
  <img src="demo/assets/layout-result.png" alt="Nangate45 post-layout result" width="100%">
</p>

### PPA Summary / PPA 结果

<p align="center">
  <img src="demo/assets/ppa-results.png" alt="Reported area, frequency and power results" width="100%">
</p>

> Reported coverage and PPA values are reproduced from the project presentation and depend on its original tool setup, constraints, and workload.

## Notes

Generated simulator databases, waveforms, logs, full PDK data, and prior physical results are intentionally excluded. The UVM directory retains its matching RTL snapshot because that environment uses legacy generated module names. No open-source license has been selected; review ownership and licensing before redistribution or reuse.
