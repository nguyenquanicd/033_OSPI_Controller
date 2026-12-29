# Fault injection report, OSPI controller

| Field | Value |
|---|---|
| Date | 2026-12-29 |
| RTL | version of commit 06a7d34, with the held address check of target 2 (REC-16) |
| Builds | `PARA_SPI_MODE` 2, `PARA_ASIL_TARGET` 1 and 2, configuration of the test bench |
| Status | engineering result, not sign-off evidence; not reviewed by an engineer |

## 1. Result

| | Target 1 (ASIL B set) | Target 2 (ASIL D set) |
|---|---|---|
| Valid batches | 162 of 189 | 162 of 189 |
| Permanent faults not seen by a check, average over the blocks of the FMEDA | 5.56 % +- 0.50 | 2.05 % +- 0.40 |
| The same for flips in flops | 0.68 % +- 0.20 | 0.17 % +- 0.11 |
| Alarm after the first wrong pin | median 8 ns, 99 % within 66 ns, longest 20.1 us | median 6 ns before it, 99 % within 72 ns, longest 16.8 us |
| Permanent SPFM after the correction, weakest goal | 91.5 %, limit 90 %: met | **97.4 %, limit 99 %: not met** |
| Transient SPFM after the correction, weakest goal | 95.4 %, limit 90 %: met | 99.4 %, limit 99 %: met |

**Target 2 does not reach the ASIL D limit for permanent faults.** Version 0.3 of the analysis gave 99.2 %, because it assumed coverages that this campaign disproves. The averages use the failure rates of the FMEDA, which are placeholders. The clock and reset monitors of the SoC are not in the netlist, so the first rows give them no credit.

## 2. Weak points

| Block | Instances | Cause | Recommendation |
|---|---|---|---|
| CSR | `u_csr_ospi` | The code of the APB read data is made after the register read mux. A fault in the mux or in the address path gives wrong data with a correct code | REC-17 |
| TOPGLUE | `u_fifo_strobe` | The code of a TX word is made after this module | REC-18 |
| TOPGLUE, EVT | `u_apb_sts`, `u_irq`, `u_cfg_send`, `u_ctrl_event_sync` | Status, interrupt and event logic has no copy and no check | REC-19 |
| PINMUX | `u_pin_mux` | The pad monitor does not see every fault of the mux | REC-20 |
| IND, target 1 only | `u_indirect` | The command code is made from the output of this module. Target 2 has a lockstep copy here and shows no unseen fault | REC-21 |
| RSTSYNC | `u_rst_sync` | A stuck reset stops the IP. The reset monitor of the SoC (SM-16) has to find it | integration duty |

With REC-17 to REC-20 at 99 % coverage the permanent SPFM of target 2 is about 99.3 % over all goals, and 98.9 % without the SoC part. This is an estimate. It needs an RTL change and a new campaign.

## 3. Method

1. The RTL was mapped to a 45 nm library with the hierarchy kept, then flattened. Each cell and flop belongs to a block of the FMEDA by its instance path. Target 2 has 45 547 gates and 13 724 flops.
2. Six tests of the bench ran on the RTL, and their pin values were recorded: TEST-001, 003, 006, 009, 018 and 019. The netlist gets these inputs, at most 40 000 recorded steps of each test.
3. Permanent faults: a random sample of cell outputs, stuck at 0 or 1, with at least 60 faults for each block, or all of a small block. Each fault runs with all six tests. Transient faults: one flip in a random flop at a random time, with at least 20 for each block and test.
4. A fault is **unseen** when a pin differs from the fault-free netlist in a test and that test shows no alarm, no wrong bus code and no error response.
5. The fault-free netlist gave the recorded pins of the RTL without a difference in every valid batch.

A seventh test, TEST-007, was rejected: the fault-free netlist differs from the recording in 39 of 2.4 million output bits. The first difference comes when an input pin becomes unknown in the recording. The handling of unknown values is the likely cause, but this is not proven. All its 27 batches are left out, for each target.

## 4. Limits

- The stimulus is recorded. A faulty IP does not change the answers of the bus or the flash.
- Every pin difference counts as a failure, also one that does no harm. This makes the unseen share too high rather than too low.
- A fault that shows no effect in these windows can show one with other tests.
- Flips were made in flops only, not in combinational cells.
- One fault at a time. Latent faults and pairs of faults were not measured.
- Generic library, no layout, no foundry failure rates.
- The target role is not safety related and is left out of the averages.
- The simulator was written for this campaign. It was checked with the fault-free comparison only.


## 5. Target 1, permanent faults

The modelled share is that of version 0.3, without the SoC part.

| Block | Sites | Faults | Unseen | Detected | Error response | Alarm only | No effect | Unseen share, 95 % interval | Modelled share |
|---|---|---|---|---|---|---|---|---|---|
| APBDEC | 125 | 60 | 47 | 2 | 7 | 0 | 4 | 78.3 % (66.4 to 86.9) | 100.0 % |
| ARB | 696 | 67 | 0 | 49 | 0 | 0 | 18 | 0.0 % (0.0 to 5.4) | 1.0 % |
| AXI | 1030 | 99 | 49 | 1 | 0 | 0 | 49 | 49.5 % (39.9 to 59.2) | 79.1 % |
| CAP2 | 1798 | 173 | 0 | 149 | 0 | 1 | 23 | 0.0 % (0.0 to 2.2) | 0.0 % |
| CODES | 6647 | 640 | 4 | 506 | 0 | 25 | 105 | **0.6 % (0.2 to 1.6)** | 0.0 % |
| COREMUX | 103 | 60 | 13 | 45 | 0 | 0 | 2 | 21.7 % (13.1 to 33.6) | 100.0 % |
| CSR | 1746 | 168 | 39 | 85 | 0 | 2 | 42 | 23.2 % (17.5 to 30.2) | 56.8 % |
| CSRGUARD | 677 | 65 | 0 | 45 | 0 | 5 | 15 | 0.0 % (0.0 to 5.6) | 0.0 % |
| DDR | 1879 | 181 | 0 | 120 | 0 | 0 | 61 | 0.0 % (0.0 to 2.1) | 1.0 % |
| DQS | 1261 | 121 | 2 | 116 | 0 | 0 | 3 | 1.7 % (0.5 to 5.8) | 1.0 % |
| ERRINJ | 236 | 60 | 0 | 6 | 0 | 4 | 50 | 0.0 % (0.0 to 6.0) | 0.0 % |
| EVT | 48 | 60 | 19 | 0 | 0 | 0 | 41 | **31.7 % (21.3 to 44.2)** | 5.0 % |
| FAULT | 142 | 60 | 4 | 5 | 0 | 23 | 28 | **6.7 % (2.6 to 15.9)** | 0.0 % |
| IND | 420 | 60 | 50 | 0 | 0 | 0 | 10 | **83.3 % (72.0 to 90.7)** | 1.9 % |
| INDRSP | 10 | 20 | 0 | 13 | 0 | 0 | 7 | 0.0 % (0.0 to 16.1) | 1.0 % |
| LSS_CMP | 1405 | 135 | 0 | 88 | 0 | 0 | 47 | 0.0 % (0.0 to 2.8) | 0.0 % |
| LSS_COPY | 6314 | 608 | 0 | 381 | 0 | 0 | 227 | 0.0 % (0.0 to 0.6) | 0.0 % |
| MBX | 3337 | 321 | 3 | 232 | 0 | 23 | 63 | 0.9 % (0.3 to 2.7) | 1.0 % |
| PACK | 552 | 60 | 53 | 0 | 0 | 0 | 7 | 88.3 % (77.8 to 94.2) | 80.2 % |
| PINMUX | 32 | 60 | 60 | 0 | 0 | 0 | 0 | 100.0 % (94.0 to 100.0) | 100.0 % |
| RSTSYNC | 17 | 34 | 23 | 6 | 0 | 0 | 5 | **67.6 % (50.8 to 80.9)** | 37.0 % |
| RXF | 3501 | 337 | 2 | 271 | 0 | 49 | 15 | 0.6 % (0.2 to 2.1) | 1.0 % |
| SAMP | 405 | 60 | 0 | 41 | 0 | 0 | 19 | 0.0 % (0.0 to 6.0) | 1.0 % |
| SDR | 3329 | 321 | 0 | 195 | 0 | 0 | 126 | 0.0 % (0.0 to 1.2) | 1.0 % |
| TOPGLUE | 978 | 94 | 22 | 0 | 3 | 0 | 69 | **23.4 % (16.0 to 32.9)** | 2.9 % |
| TXF | 3501 | 337 | 6 | 212 | 0 | 49 | 70 | 1.8 % (0.8 to 3.8) | 1.0 % |
| WDT | 602 | 60 | 0 | 9 | 0 | 0 | 51 | 0.0 % (0.0 to 6.0) | 0.0 % |
| XF | 3843 | 370 | 7 | 286 | 0 | 54 | 23 | 1.9 % (0.9 to 3.9) | 1.0 % |
| XIPSER | 323 | 60 | 0 | 46 | 0 | 0 | 14 | 0.0 % (0.0 to 6.0) | 1.0 % |

## 6. Target 1, transient faults

The modelled share is that of version 0.3, without the SoC part.

| Block | Sites | Faults | Unseen | Detected | Error response | Alarm only | No effect | Unseen share, 95 % interval | Modelled share |
|---|---|---|---|---|---|---|---|---|---|
| APBDEC | 1 | 120 | 1 | 3 | 0 | 3 | 113 | 0.8 % (0.1 to 4.6) | 100.0 % |
| ARB | 168 | 120 | 0 | 2 | 0 | 0 | 118 | 0.0 % (0.0 to 3.1) | 1.0 % |
| AXI | 239 | 132 | 3 | 0 | 1 | 0 | 128 | 2.3 % (0.8 to 6.5) | 79.2 % |
| CAP2 | 355 | 198 | 3 | 15 | 0 | 5 | 175 | **1.5 % (0.5 to 4.4)** | 0.0 % |
| CODES | 171 | 120 | 0 | 3 | 0 | 7 | 110 | 0.0 % (0.0 to 3.1) | 0.0 % |
| CSR | 383 | 216 | 6 | 98 | 1 | 18 | 93 | 2.8 % (1.3 to 5.9) | 28.7 % |
| CSRGUARD | 50 | 120 | 0 | 91 | 0 | 16 | 13 | 0.0 % (0.0 to 3.1) | 0.0 % |
| DDR | 458 | 258 | 0 | 23 | 0 | 1 | 234 | 0.0 % (0.0 to 1.5) | 1.0 % |
| DQS | 308 | 174 | 0 | 1 | 0 | 0 | 173 | 0.0 % (0.0 to 2.2) | 1.0 % |
| ERRINJ | 54 | 120 | 0 | 3 | 0 | 21 | 96 | 0.0 % (0.0 to 3.1) | 0.0 % |
| EVT | 24 | 120 | 31 | 0 | 10 | 0 | 79 | **25.8 % (18.8 to 34.3)** | 5.0 % |
| FAULT | 78 | 120 | 9 | 4 | 0 | 53 | 54 | **7.5 % (4.0 to 13.6)** | 0.0 % |
| IND | 137 | 120 | 1 | 0 | 0 | 0 | 119 | 0.8 % (0.1 to 4.6) | 1.1 % |
| INDRSP | 3 | 120 | 0 | 102 | 0 | 15 | 3 | 0.0 % (0.0 to 3.1) | 1.0 % |
| LSS_CMP | 1155 | 642 | 0 | 108 | 0 | 27 | 507 | 0.0 % (0.0 to 0.6) | 0.0 % |
| LSS_COPY | 1169 | 654 | 0 | 52 | 0 | 8 | 594 | 0.0 % (0.0 to 0.6) | 0.0 % |
| MBX | 1119 | 624 | 0 | 23 | 0 | 47 | 554 | 0.0 % (0.0 to 0.6) | 0.2 % |
| PACK | 126 | 120 | 15 | 0 | 1 | 0 | 104 | 12.5 % (7.7 to 19.6) | 80.2 % |
| RSTSYNC | 8 | 120 | 19 | 46 | 2 | 0 | 53 | 15.8 % (10.4 to 23.4) | 37.0 % |
| RXF | 769 | 426 | 0 | 3 | 0 | 12 | 411 | 0.0 % (0.0 to 0.9) | 0.2 % |
| SAMP | 32 | 120 | 0 | 64 | 0 | 21 | 35 | 0.0 % (0.0 to 3.1) | 1.0 % |
| SDR | 498 | 276 | 0 | 30 | 0 | 3 | 243 | 0.0 % (0.0 to 1.4) | 1.0 % |
| TOPGLUE | 172 | 120 | 2 | 0 | 1 | 0 | 117 | 1.7 % (0.5 to 5.9) | 0.6 % |
| TXF | 769 | 426 | 1 | 38 | 0 | 9 | 378 | 0.2 % (0.0 to 1.3) | 0.2 % |
| WDT | 114 | 120 | 0 | 2 | 0 | 0 | 118 | 0.0 % (0.0 to 3.1) | 0.0 % |
| XF | 853 | 474 | 2 | 9 | 0 | 16 | 447 | 0.4 % (0.1 to 1.5) | 0.2 % |
| XIPSER | 58 | 120 | 0 | 71 | 0 | 11 | 38 | 0.0 % (0.0 to 3.1) | 1.0 % |

## 7. Target 2, permanent faults

The modelled share is that of version 0.3, without the SoC part.

| Block | Sites | Faults | Unseen | Detected | Error response | Alarm only | No effect | Unseen share, 95 % interval | Modelled share |
|---|---|---|---|---|---|---|---|---|---|
| APBDEC | 125 | 60 | 0 | 56 | 0 | 0 | 4 | 0.0 % (0.0 to 6.0) | 1.0 % |
| ARB | 696 | 60 | 0 | 43 | 0 | 0 | 17 | 0.0 % (0.0 to 6.0) | 1.0 % |
| AXI | 1033 | 87 | 0 | 49 | 0 | 0 | 38 | 0.0 % (0.0 to 4.2) | 1.0 % |
| BUSEDC | 939 | 79 | 0 | 30 | 0 | 35 | 14 | 0.0 % (0.0 to 4.6) | 0.0 % |
| CAP2 | 1795 | 151 | 0 | 132 | 1 | 0 | 18 | 0.0 % (0.0 to 2.5) | 0.0 % |
| CODES | 6670 | 563 | 0 | 437 | 0 | 26 | 100 | 0.0 % (0.0 to 0.7) | 0.0 % |
| COREMUX | 103 | 60 | 2 | 57 | 0 | 0 | 1 | 3.3 % (0.9 to 11.4) | 10.0 % |
| CSR | 1746 | 147 | 45 | 74 | 0 | 1 | 27 | **30.6 % (23.7 to 38.5)** | 1.0 % |
| CSRGUARD | 1441 | 122 | 0 | 80 | 0 | 11 | 31 | 0.0 % (0.0 to 3.1) | 0.0 % |
| DDR | 1864 | 157 | 0 | 104 | 0 | 0 | 53 | 0.0 % (0.0 to 2.4) | 1.0 % |
| DQS | 1259 | 106 | 1 | 104 | 0 | 0 | 1 | 0.9 % (0.2 to 5.2) | 1.0 % |
| ERRINJ | 267 | 60 | 0 | 6 | 0 | 8 | 46 | 0.0 % (0.0 to 6.0) | 0.0 % |
| EVT | 48 | 60 | 17 | 0 | 0 | 0 | 43 | **28.3 % (18.5 to 40.8)** | 5.0 % |
| FAULT | 142 | 60 | 2 | 5 | 0 | 22 | 31 | **3.3 % (0.9 to 11.4)** | 0.0 % |
| IND | 420 | 60 | 0 | 47 | 0 | 0 | 13 | 0.0 % (0.0 to 6.0) | 1.0 % |
| INDRSP | 10 | 20 | 0 | 13 | 0 | 0 | 7 | 0.0 % (0.0 to 16.1) | 1.0 % |
| LSA_CMP | 1401 | 118 | 0 | 70 | 0 | 0 | 48 | 0.0 % (0.0 to 3.2) | 0.0 % |
| LSA_COPY | 1588 | 134 | 0 | 89 | 0 | 0 | 45 | 0.0 % (0.0 to 2.8) | 0.0 % |
| LSP_CMP | 1851 | 156 | 0 | 104 | 0 | 5 | 47 | 0.0 % (0.0 to 2.4) | 0.0 % |
| LSP_COPY | 611 | 60 | 0 | 52 | 0 | 0 | 8 | 0.0 % (0.0 to 6.0) | 0.0 % |
| LSS_CMP | 1405 | 119 | 0 | 76 | 0 | 0 | 43 | 0.0 % (0.0 to 3.1) | 0.0 % |
| LSS_COPY | 6355 | 536 | 0 | 330 | 0 | 0 | 206 | 0.0 % (0.0 to 0.7) | 0.0 % |
| MBX | 3337 | 282 | 4 | 201 | 0 | 19 | 58 | 1.4 % (0.6 to 3.6) | 1.0 % |
| PACK | 552 | 60 | 0 | 55 | 0 | 0 | 5 | 0.0 % (0.0 to 6.0) | 1.0 % |
| PADMON | 116 | 60 | 0 | 47 | 0 | 0 | 13 | 0.0 % (0.0 to 6.0) | 0.0 % |
| PINMUX | 32 | 60 | 20 | 40 | 0 | 0 | 0 | **33.3 % (22.7 to 45.9)** | 10.0 % |
| RSTSYNC | 17 | 34 | 20 | 9 | 0 | 0 | 5 | **58.8 % (42.2 to 73.6)** | 37.0 % |
| RXF | 3501 | 295 | 5 | 227 | 0 | 51 | 12 | 1.7 % (0.7 to 3.9) | 1.0 % |
| SAMP | 405 | 60 | 0 | 34 | 0 | 0 | 26 | 0.0 % (0.0 to 6.0) | 1.0 % |
| SDR | 3361 | 284 | 0 | 173 | 0 | 0 | 111 | 0.0 % (0.0 to 1.3) | 1.0 % |
| TOPGLUE | 978 | 83 | 20 | 1 | 1 | 0 | 61 | **24.1 % (16.2 to 34.3)** | 7.8 % |
| TXF | 3501 | 295 | 2 | 191 | 0 | 51 | 51 | 0.7 % (0.2 to 2.4) | 1.0 % |
| WDT | 592 | 60 | 0 | 4 | 0 | 0 | 56 | 0.0 % (0.0 to 6.0) | 0.0 % |
| XF | 3843 | 324 | 3 | 250 | 0 | 49 | 22 | 0.9 % (0.3 to 2.7) | 1.0 % |
| XIPSER | 323 | 60 | 0 | 46 | 0 | 0 | 14 | 0.0 % (0.0 to 6.0) | 1.0 % |

## 8. Target 2, transient faults

The modelled share is that of version 0.3, without the SoC part.

| Block | Sites | Faults | Unseen | Detected | Error response | Alarm only | No effect | Unseen share, 95 % interval | Modelled share |
|---|---|---|---|---|---|---|---|---|---|
| APBDEC | 1 | 120 | 0 | 22 | 0 | 6 | 92 | 0.0 % (0.0 to 3.1) | 1.0 % |
| ARB | 168 | 120 | 0 | 4 | 0 | 0 | 116 | 0.0 % (0.0 to 3.1) | 1.0 % |
| AXI | 239 | 120 | 0 | 65 | 0 | 8 | 47 | 0.0 % (0.0 to 3.1) | 1.0 % |
| BUSEDC | 21 | 120 | 0 | 23 | 0 | 17 | 80 | 0.0 % (0.0 to 3.1) | no row |
| CAP2 | 355 | 156 | 0 | 10 | 1 | 2 | 143 | 0.0 % (0.0 to 2.4) | 0.0 % |
| CODES | 171 | 120 | 0 | 8 | 0 | 11 | 101 | 0.0 % (0.0 to 3.1) | 0.0 % |
| CSR | 383 | 168 | 1 | 80 | 0 | 15 | 72 | 0.6 % (0.1 to 3.3) | 1.0 % |
| CSRGUARD | 253 | 120 | 0 | 81 | 0 | 17 | 22 | 0.0 % (0.0 to 3.1) | 0.0 % |
| DDR | 458 | 198 | 0 | 17 | 0 | 1 | 180 | 0.0 % (0.0 to 1.9) | 1.0 % |
| DQS | 308 | 132 | 0 | 2 | 0 | 0 | 130 | 0.0 % (0.0 to 2.8) | 1.0 % |
| ERRINJ | 61 | 120 | 0 | 7 | 0 | 24 | 89 | 0.0 % (0.0 to 3.1) | 0.0 % |
| EVT | 24 | 120 | 22 | 0 | 14 | 0 | 84 | **18.3 % (12.4 to 26.2)** | 5.0 % |
| FAULT | 78 | 120 | 5 | 2 | 0 | 56 | 57 | **4.2 % (1.8 to 9.4)** | 0.0 % |
| IND | 137 | 120 | 0 | 95 | 0 | 18 | 7 | 0.0 % (0.0 to 3.1) | 0.2 % |
| INDRSP | 3 | 120 | 0 | 106 | 0 | 12 | 2 | 0.0 % (0.0 to 3.1) | 1.0 % |
| LSA_CMP | 939 | 408 | 0 | 177 | 0 | 33 | 198 | 0.0 % (0.0 to 0.9) | 0.0 % |
| LSA_COPY | 365 | 162 | 0 | 60 | 0 | 7 | 95 | 0.0 % (0.0 to 2.3) | 0.0 % |
| LSP_CMP | 1251 | 546 | 0 | 274 | 0 | 63 | 209 | 0.0 % (0.0 to 0.7) | 0.0 % |
| LSP_COPY | 138 | 120 | 0 | 79 | 0 | 19 | 22 | 0.0 % (0.0 to 3.1) | 0.0 % |
| LSS_CMP | 1155 | 504 | 0 | 101 | 0 | 27 | 376 | 0.0 % (0.0 to 0.8) | 0.0 % |
| LSS_COPY | 1169 | 510 | 0 | 50 | 0 | 11 | 449 | 0.0 % (0.0 to 0.7) | 0.0 % |
| MBX | 1119 | 492 | 3 | 14 | 1 | 23 | 451 | **0.6 % (0.2 to 1.8)** | 0.2 % |
| PACK | 126 | 120 | 0 | 16 | 0 | 0 | 104 | 0.0 % (0.0 to 3.1) | 1.0 % |
| PADMON | 39 | 120 | 0 | 28 | 0 | 0 | 92 | 0.0 % (0.0 to 3.1) | 0.0 % |
| RSTSYNC | 8 | 120 | 22 | 35 | 1 | 0 | 62 | 18.3 % (12.4 to 26.2) | 37.0 % |
| RXF | 769 | 336 | 0 | 6 | 1 | 14 | 315 | 0.0 % (0.0 to 1.1) | 0.2 % |
| SAMP | 32 | 120 | 0 | 64 | 0 | 18 | 38 | 0.0 % (0.0 to 3.1) | 1.0 % |
| SDR | 498 | 216 | 0 | 21 | 0 | 1 | 194 | 0.0 % (0.0 to 1.7) | 1.0 % |
| TOPGLUE | 172 | 120 | 1 | 0 | 1 | 0 | 118 | 0.8 % (0.1 to 4.6) | 1.1 % |
| TXF | 769 | 336 | 0 | 30 | 0 | 10 | 296 | 0.0 % (0.0 to 1.1) | 0.2 % |
| WDT | 114 | 120 | 0 | 2 | 0 | 0 | 118 | 0.0 % (0.0 to 3.1) | 0.0 % |
| XF | 853 | 372 | 0 | 10 | 0 | 3 | 359 | 0.0 % (0.0 to 1.0) | 0.2 % |
| XIPSER | 58 | 120 | 0 | 72 | 0 | 11 | 37 | 0.0 % (0.0 to 3.1) | 1.0 % |

Bold: worse than modelled, also at the lower end of the interval.
