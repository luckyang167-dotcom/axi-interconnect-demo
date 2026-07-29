# Architecture Guide

## 1. System Context

The reference design is a 3-master × 3-slave AXI interconnect with 32-bit addresses, 32-bit data, 4-bit master IDs, and 8-bit internal slave-side IDs. `rtl/core/axi_interconnect.v` is the integration top. It adds buffering, 4-KB handling, ordering control, and APB configuration around `axi_crossbar.v`.

```mermaid
flowchart LR
    M[3 AXI Masters] --> K[4-KB Protocol Guard]
    K --> FI[Input FIFOs]
    FI --> X[3×3 Crossbar]
    X --> FO[Output FIFOs]
    FO --> S[3 AXI Slaves]
    S --> FR[Response FIFOs]
    FR --> O[SID Buffer + Reorder]
    O --> M
    APB[APB Configuration] --> X
    APB --> O
```

## 2. Core Module Hierarchy

- `axi_interconnect`: external AXI arrays, per-channel FIFOs, 4-KB processing, outstanding tracking, and APB registers.
- `axi_crossbar`: structural request/response switch and default-slave integration.
- `axi_m2s_m3`: one instance per slave; decodes and arbitrates `AW`, `W`, and `AR` requests from three masters.
- `axi_s2m_s3`: one instance per master; merges `B` and `R` responses from three slaves.
- `axi_arbiter_*`: channel grant state machines using round-robin or fixed priority.
- `sid_buffer` and `reorder`: record outstanding composite IDs with independent valid bits and admit only responses for live transactions.
- `axi_default_slave`: terminates illegal transactions with an AXI error response.
- `axi_fifo_sync`: four-entry elastic buffering around each request and response path.

## 3. Address and ID Routing

| Destination | Address range | Size |
| --- | --- | --- |
| Slave 0 | `0x0000_1000–0x0000_1FFF` | 4 KB |
| Slave 1 | `0x0000_2000–0x0000_2FFF` | 4 KB |
| Slave 2 | `0x0000_3000–0x0000_3FFF` | 4 KB |
| Default slave | Other/disabled ranges | — |

The internal 8-bit SID combines route metadata, a two-bit master identifier, and the original four-bit AXI ID. This lets response logic select the original master while returning the externally visible ID.

## 4. Transaction Paths

Read requests travel through `cross_4k_if`, an `AR` input FIFO, slave address decoding, arbitration, and an `AR` output FIFO. Read data returns through an `R` FIFO, response selection, ordering checks, and a master-side `R` FIFO.

Writes use separate `AW` and `W` paths. The SID buffer associates write data with accepted addresses, while `B` responses are routed back using the composite ID. A request whose calculated last byte crosses a 4-KB boundary is redirected to the default-slave address and completed with `DECERR`; it is not partially split at the address channel.

## 5. APB Register Map

| Address | Register | Purpose |
| --- | --- | --- |
| `0x5000_0000` | `DECODE_ERR_REG` | Read/write decode-error flags |
| `0x5000_0004` | `AW_SID_BUFFER` | Outstanding write-address SIDs |
| `0x5000_0008` | `AR_SID_BUFFER` | Outstanding read-address SIDs |
| `0x5000_000C` | `AW_TRANSACTION_COUNT` | Write outstanding count |
| `0x5000_0010` | `AR_TRANSACTION_COUNT` | Read outstanding count |
| `0x5000_0014` | `ARBITER_TYPE` | `0`: round-robin, `1`: fixed priority |
| `0x5000_0018` | `SLAVE_EN` | Per-slave enable bits |

## 6. Verification and Implementation

The portable self-check provides executable checks for arbitration, 4-KB guarding, SID tracking/reordering, APB configuration, and integration compilation. Directed VCS tests provide waveform-oriented smoke checks. The legacy UVM tree preserves the original constrained sequences, agents, monitors, assertions, subscriber, scoreboard scaffold, and historical RTL snapshot for reference.

The backend scripts form a staged Nangate45 flow: Yosys synthesis → floorplan/PDN → global and detailed placement → CTS → global and detailed routing → fill, extraction, reporting, GDS, DRC, and LVS. PDK binaries and generated results are excluded from this public-oriented source tree.
