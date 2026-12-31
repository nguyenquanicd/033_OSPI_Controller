# OSPI Controller and Target IP - Design Verification Specification

| Item | Value |
|---|---|
| Document | `verification/docs/dv_spec.md` |
| IP | OSPI Controller and Target, top module `m_ospi`, folder `033_OSPI_Controller` |
| Version | 1.2 |
| Issue | as-built |
| Date | 2026-12-31 |
| Status | Draft for engineering review. No part of this document is a sign-off. |
| Author | Claude Opus 5.6 (AI agent) |
| Companion documents | [model_register.json](model_register.json), [COVERAGE_REPORT_2026-12-31.md](COVERAGE_REPORT_2026-12-31.md), the regression records `regression_m*.txt`, [the bug report](../../bug_report/vlsit_ospi_controller_verification.md) |
| Diagram source | `figures/dv_env.drawio` |

**How to read this document.** Every number comes from a file named next to it. Paths are relative to the IP root, and `path:line` gives the line on the date above. Where no file shows a fact, the text says "unknown", "not measured" or "not implemented". Sections 1 to 8 describe the environment and the method, 9 to 11 give the tests and their results, 12 and 13 list the gaps. "Target" with a number means the value of `PARA_ASIL_TARGET`; "target role" means that the IP is the SPI target.

---

## 1. Introduction

### 1.1 Purpose

This document lets an engineer who has not seen the bench judge if a passing run means a correct design. It describes the parts of the bench, the tests, the pass rule, the results and the known gaps.

### 1.2 Scope

In scope:

- RTL of `rtl/filelist.f`, top module `m_ospi`, `PARA_SPI_MODE` 0 to 2 and `PARA_ASIL_TARGET` 0 to 2, five configurations.
- Specification tests TEST-001 to TEST-032, tests of earlier defects, structure checks.
- Results of the regressions dated 2026-12-29, and of 2026-12-31 for target 2 (specification 1.8).

Out of scope:

- Gate-level and power-aware simulation: no netlist with a target library exists. See gap G3.
- Formal property proofs: not done. See gap G4.
- CDC and RDC tool runs: no tool is available. See gap G5.
- Vendor flash models and real flash. See gap G1.

### 1.3 References

| Key | Document |
|---|---|
| HDS | `spec/VLSIT_OSPI_CONTROLLER_HDS.md`; requirements in section 3, verification in section 15, trace in section 19 |
| AXI | AMBA AXI4, IHI 0022 |
| APB | AMBA APB4, IHI 0024 |
| PLAN | `verification/docs/VERIFICATION_PLAN.md` |
| SAFETY | `safety/ospi_asil_b_safety_spec.md`, `safety/ospi_asil_d_safety_spec.md` |

### 1.4 Abbreviations

| Term | Meaning |
|---|---|
| APB, AXI | Advanced Peripheral Bus, Advanced eXtensible Interface |
| BFM | Bus Functional Model |
| CDC, RDC | Clock and Reset Domain Crossing |
| CS | Chip select |
| DQS | Data strobe of the flash |
| DUT | Design under test, one `m_ospi` |
| SDR, 8D | Single data rate; eight lanes with double data rate in each phase |
| XIP | Execute in place, flash read through AXI |

### 1.5 DUT boundary (R-298)

| Item | Value | Source |
|---|---|---|
| Top module and parameters | `m_ospi`; five configurations of section 4.4 | `verification/tests/run_req_tests.sh:41` |
| Inside the DUT | All modules of the file list, including the shared cells and the shared asynchronous FIFO | `rtl/filelist.f` |
| Modelled by the environment | Flash, serial device, external SPI controller, APB and AXI masters | `verification/models`, `verification/env` |
| Clocks at the boundary | APB, AXI and serial clock in four sets: 100/125/167 MHz, three clocks near 600 MHz with drifting phases, slow APB, slow AXI | `verification/env/tb_ospi_env.svh` |
| Resets at the boundary | Three active-low resets, driven by one signal; `tb_ospi_top_bugs` also releases the serial reset later | `verification/env/tb_ospi_env.svh` |

### 1.6 Superseded documents (R-297)

| Earlier document | What it held | Replaced by section |
|---|---|---|
| `VERIFICATION_PLAN.md` | Suites, builds, bench parts | 2, 4 and 6; the plan stays as the short guide for running the suites |
| `VERIFICATION_REPORT_2026-12-24.md`, `VERIFICATION_REPORT_2026-12-26.md` | Results of versions 1.0 and 1.1 | 10; both stay as history |

---

## 2. Verification strategy

### 2.1 Goals

1. Every byte that the IP returns or programs equals the byte in an independent flash model.
2. Every command on the pins has the opcode, address, lanes, clock edges and chip select times of the HDS.
3. The AXI and APB rules hold in every cycle, including resets, stalls and errors.
4. An illegal request ends with the specified error and never reaches the flash.
5. In target role, each frame of an external controller is received and answered as specified.
6. The safety mechanisms raise no alarm without a fault and report the injected faults.
7. The result is the same for each build and configuration.

### 2.2 Levels

| Level | Scope | Location | Tool | Oracle |
|---|---|---|---|---|
| Unit | Controller engine, target engine, asynchronous FIFO | `verification/tests/tb_ospi_*_engine_bugs.sv`, `tb_ospi_afifo_contract.sv` | Icarus Verilog | Expected values from the HDS, queues |
| Block | Complete `m_ospi` | `verification/tests/tb_ospi.sv`, `tb_ospi_safety.svh`, `tb_ospi_top_bugs.sv` | Icarus Verilog | Models MDL-01 to MDL-06 |
| Structure | Netlist and constraints | `dcls_check.py`, `scan_check.py`, `sdc_check.tcl`, `syn/run_syn.sh` | Yosys, OpenSTA | Rules in the scripts |
| Fault campaign | Mapped netlist of targets 1 and 2 | `safety/FAULT_INJECTION_REPORT_2026-12-29.md` | Fault simulator written for this task | Fault-free copy of the netlist, checked against the RTL |

### 2.3 Principles

- **Independent oracles.** The models contain no RTL and read no signal inside the design. [model_register.json](model_register.json) names the source of each one.
- **The tools judge, not the author.** A run passes only on the conditions of section 8.4.
- **Fail before, pass after.** A fix is accepted with a test that fails on the old RTL.
- **Evidence is kept.** Each regression record names the tool, the commit, the bench hash and each seed.
- **Time budget.** One run ends after 30 ms of simulated time, or after 200 us without progress (`verification/tests/tb_ospi.sv:1157`).

### 2.4 Method allocation

| Feature group (specification) | Unit level | Block level | Reference model | Monitor or assertion checks | Status of the method |
|---|---|---|---|---|---|
| XIP reads (REQ-IF-002, 004, 005) | - | TEST-001, 002, 011, 012, 015, 019 | MDL-01, MDL-03 | SVA-001, SVA-003 | Measured |
| Indirect commands (REQ-IF-003, REQ-FUNC-002) | Controller engine | TEST-003, 004, 010, 013 | MDL-01, MDL-03 | SVA-003, pin timing | Measured |
| SDR formats and modes | Controller engine | TEST-005, 007, 017 | MDL-02 | SVA-003, pin timing | Measured |
| 8D-8D-8D with strobe | - | TEST-018, 019, 020 | MDL-01 | Output-eye check | Measured |
| Target role | Target engine | TEST-006, 014, 016 | MDL-04 | SVA-002 | Measured |
| Registers and events | - | TEST-009, 021 | MDL-03 | `apb_checker` | Measured |
| Role and arbitration | - | TEST-008, 011 | MDL-03 | SVA-002 | Measured |
| Clock crossings | FIFO contract | Four clock sets, `cdc_jitter_cells` | - | All checkers | Measured in simulation; no CDC tool run |
| Safety mechanisms | - | TEST-022 to 032 | MDL-05 | Alarm monitor | Measured with directed faults and with the fault campaign |

### 2.5 Goals that drive the environment

| Goal | Value | Source |
|---|---|---|
| DUT interfaces and protocols | AXI4 subordinate, APB4 completer, SPI to 8D-8D-8D controller, SPI target, alarm pins | HDS section 6 |
| Reference model | SystemVerilog, inside the simulation | `verification/models` |
| Vertical reuse | Checkers use pins only and can run in a SoC bench | Section 6.2 |
| Horizontal reuse | Checkers and models are parameterized; no other IP uses them today | Section 6.2 |
| Configurations to cover | Nine builds, five configurations | `verification/tests/run_req_tests.sh:41` |
| Expected number of testcases | 32 specification tests and 41 simulated tests of earlier defects | Section 9 |
| Tools and licenses available | Icarus Verilog, Verilator, Yosys, OpenSTA; no commercial simulator | Regression records |
| Schedule and team skill | Unknown: no file states them | - |

### 2.6 Traceability (R-305)

Made from section 19 of the HDS and the test headers. This IP has no `vplan.csv`; the HDS holds the plan.

| Requirement | Testcases | Checks | Coverage group | Latest result |
|---|---|---|---|---|
| REQ-MODE-001 | TEST-005, TC_WRITE_MODES | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-MODE-002 | TEST-006, TC_TGT_PARTIAL, TC_TGT_EVENTS, TC_TOP_TGT_EVENTS | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-MODE-003 | TEST-007 | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-MODE-004 | TEST-007, TC_WRITE_MODES | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-MODE-005 | TEST-007, TEST-008 | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-MODE-006 | TEST-005, TEST-006, TC_PHASE_EDGE, TC_WORD_LEN, TC_IDLE_CPOL | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-MODE-007 | TEST-005, TEST-006, TC_WORD_LEN | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-ARCH-001 | TEST-008, TEST-016, TC_TOP_XIP_TGTCS | SVA-002, checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-ARCH-002 | TEST-008, TC_TGT_EVENTS, TC_TOP_ROLE_VETO, TC_TOP_CTRL_CDC, TC_TOP_TGT_EVENTS | SVA-002, checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-ARCH-003 | TEST-011, TC_TOP_FLUSH, TC_TOP_CMD_ORDER | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-IF-001 | TEST-009, TC_TOP_ID, TC_TOP_IRQ_INJ, TC_TOP_APB_RST | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-IF-002 | TEST-001, TEST-002, TC_RX_STALL, TC_TOP_XIP_EVENTS, TC_TOP_XIP_STALL, TC_TOP_XIP_CFG | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-IF-003 | TEST-003, TEST-004, TEST-010, TC_TX_UNDERFLOW, TC_RX_OVERFLOW, TC_UNDERFLOW_EDGE, TC_TOP_ERR_CLASS | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-IF-004 | TEST-012, TC_TOP_AXI_RST | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-FUNC-001 | TEST-001, TEST-002, TC_INVALID_CMD | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-FUNC-002 | TEST-003, TEST-004, TC_CMD_ONLY | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-MODE-008 | TEST-013, TC_TOP_TGT_CLKSEL, TC_TOP_CMD_ORDER | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-MODE-009 | TEST-014, TC_TOP_TGT_ERR | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-MODE-010 | TEST-010, TC_PHASE_EDGE, TC_CS_GLITCH | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-MODE-011 | TEST-016, TC_TGT_TX_ORDER, TC_TGT_FALSE_TXERR, TC_TGT_PARTIAL, TC_TOP_HEAD_RACE | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-IF-005 | TEST-015 | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-CFG-001 | TEST-020, TC_INVALID_CMD, TC_ILLEGAL_ENC | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-MODE-012 | TEST-017 | checks C1 to Cn in the headers | COV-003 | PASS, 2026-12-31 |
| REQ-MODE-013 | TEST-017, TEST-018, TEST-020 | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-MODE-014 | TEST-018 | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-MODE-015 | TEST-018, TEST-019, TEST-020 | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-MODE-016 | TEST-020 | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-SAFE-001 | TEST-001 to TEST-021 | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-SAFE-002 | TEST-023, TEST-032, TC_FIFO_PTR | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-SAFE-003 | TEST-024 | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-SAFE-004 | TEST-025 | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-SAFE-005 | TEST-026 | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-SAFE-006 | TEST-027 | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-SAFE-007 | TEST-028 | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-SAFE-008 | TEST-029 | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-SAFE-009 | TEST-030 | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-SAFE-010 | TEST-023 to TEST-032 | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-SAFE-011 | TEST-031 | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |
| REQ-SAFE-012 | TEST-022 | checks C1 to Cn in the headers | - | PASS, 2026-12-31 |

These commands list the source rows of the table, from the IP root:

```sh
grep -n '^| REQ-' spec/VLSIT_OSPI_CONTROLLER_HDS.md
grep -n 'Requirement' verification/tests/tb_ospi.sv verification/tests/tb_ospi_safety.svh
```

Requirements without a row in section 19 of the HDS: none.

---

## 3. Environment options and the user's choice (R-249)

### 3.1 Option summaries

#### Option A: UVM layered environment

```text
tests -> virtual sequences -> APB agent, AXI agent, SPI agent -> m_ospi -> monitors -> scoreboard, covergroups
```

- Methodology: agents with drivers, monitors and sequencers, constrained-random sequences, functional covergroups.
- Reused: a UVM library and bus agents; none is qualified in this project.
- New testcase: one sequence and one test class, about 60 lines.

#### Option B: SystemVerilog bench with BFM tasks and models

```text
test task -> APB and AXI tasks -> m_ospi -> flash, device, host models; pin checkers and counters beside them
```

- Methodology: one task per test, random values from one seed, always-on pin checkers, coverage counters.
- Reused: the bench structure of `017_QSPI_Controller`.
- New testcase: one task that calls the bench tasks, 20 to 60 lines.

### 3.2 Comparison

| Criterion | Option A | Option B |
|---|---|---|
| Reuse across tests (environment unchanged per test) | High | High |
| Vertical reuse (block to SoC, passive monitors) | High | Medium: checkers and models, not the tasks |
| Horizontal reuse (other IPs, projects) | High | Medium |
| Effort to write one new testcase | About 60 lines | 20 to 60 lines |
| Effort to build the environment | High | Low |
| Simulation speed | Medium | High |
| Constrained-random and coverage support | Built in | Written by hand |
| Reference model integration | Through the scoreboard | Direct |
| Debug and waveform visibility | Good | Good |
| Tools and licenses needed | Commercial simulator | Open-source tools |
| Team learning curve | High | Low |
| Main risk | No simulator is available to run it | Coverage and constraints depend on hand-written code |
| Fit for this DUT | Good for a SoC project with licenses | Good for this repository |

### 3.3 Recommendation

Option B, because the available tools can run it and it is fast enough for nine builds.

### 3.4 User's choice

| Decision | Value |
|---|---|
| Chosen option | Option B is built and in use since 2026-12-24. No file records a separate choice between the options. |
| User's reason or own idea (verbatim) | Not recorded |
| Date and person | Not recorded. The engineer Nguyen Quan approved the results of this environment on 2026-12-29. |

---

## 4. Environment architecture

### 4.1 Block diagrams (R-292, R-296)

Each figure has a legend: solid border for active blocks, dashed grey for passive blocks, thick border for the DUT, `*` for access to signals inside the DUT.

![Figure 1 - Environment](figures/dv_environment.svg)

*Figure 1 - Environment: the DUT, its drivers and models, the checkers and the counters, with the direction of each connection.*

![Figure 2 - Testbench structure](figures/dv_testbench_structure.svg)

*Figure 2 - Testbench structure: the hierarchy below `tb_ospi`, the unit benches and the structure checks.*

![Figure 3 - Verdict flow](figures/dv_verdict_flow.svg)

*Figure 3 - Verdict flow: how one run and one regression get their verdict.*

One run executes one test in one configuration. The flash model and the generic device share the pads; the test selects one of them. The clock periods differ on purpose: set 1 puts the three clocks near 600 MHz with small differences, so their phases drift through each other.

### 4.2 Layers

| Layer | Contents | Changes when a new test is added? |
|---|---|---|
| Test | Tasks `test_NNN` in `tb_ospi.sv` and `tb_ospi_safety.svh` | Yes |
| Scenario library | `run_xip_profile`, `program_check`, `dev_op`, `tgt_op`, `ddr_read`, `bad_cmd` and others | Only for a new scenario |
| Environment | `tb_ospi_env.svh`, checkers, models | No |
| DUT connection | Instance in `tb_ospi_env.svh` | No |

### 4.3 File map

| File | Lines | Role |
|---|---|---|
| `verification/env/tb_ospi_env.svh` | 441 | Clocks, reset, DUT instance, pads, APB and AXI tasks, pin timing, coverage |
| `verification/env/ospi_checkers.sv` | 132 | `axi_checker`, `apb_checker`, `pad_checker` |
| `verification/env/ospi_dev_bfm.sv` | 73 | Generic serial device |
| `verification/env/ospi_bus_code.sv` | 11 | CRC-8 of the bus ports |
| `verification/models/nor_flash_model.sv` | 219 | Serial NOR flash, SDR and 8D-8D-8D |
| `verification/models/ospi_ref_model.sv` | 59 | Expected flash image, register map, pad role |
| `verification/models/ospi_host_bfm.svh` | 36 | External SPI controller |
| `verification/tests/tb_ospi.sv` | 1173 | Top module, TEST-001 to TEST-020, run control and verdict |
| `verification/tests/tb_ospi_safety.svh` | 673 | TEST-021 and TEST-023 to TEST-032 |
| `verification/tests/tb_ospi_ctrl_engine_bugs.sv` | 627 | 12 unit tests of the controller engine |
| `verification/tests/tb_ospi_tgt_engine_bugs.sv` | 276 | 4 unit tests of the target engine |
| `verification/tests/tb_ospi_top_bugs.sv` | 1036 | 23 tests of earlier defects on the full design |
| `verification/tests/tb_ospi_afifo_contract.sv` | 185 | Contract test of the shared FIFO |
| `verification/tests/tb_ospi_fifo_ptr.sv` | 91 | Unit test of the second FIFO pointers |
| `verification/tests/cdc_jitter_cells.sv` | 25 | Synchronizer model with random delay |
| `verification/tests/dcls_check.py` | 66 | Lockstep structure in the netlist |
| `verification/tests/scan_check.py` | 42 | Scan control of clocks and resets in the netlist |
| `verification/tests/sdc_check.tcl` | 100 | SDC syntax and periods |
| `verification/tests/wave_dump.sv` | 51 | Waveform windows, second top module |
| `verification/tests/run_req_tests.sh` | 94 | Runs the specification tests |
| `verification/tests/run_bug_tests.sh` | 238 | Runs the tests of earlier defects and the structure checks |
| `verification/tests/run_waves.sh` | 27 | Makes the ten waveforms |

Run targets: `run_req_tests.sh` for the specification tests, `run_bug_tests.sh` for the tests of earlier defects and the structure checks, `run_waves.sh` for the waveforms.

### 4.4 Configuration

| Field, macro or define | Type and range | Default | Where it is set | Effect |
|---|---|---|---|---|
| `SPIM` | 0 to 2 | 2 | Runner option `-m` | `PARA_SPI_MODE` |
| `ASIL` | 0 to 2 | 0 | Runner option `-a` | `PARA_ASIL_TARGET`; also defines `SAFE` and `SAFE_D` |
| Configuration `def` | AW32 DW32 ID1 CS1 DEPTH16, clock set 0, seed 1 | - | `verification/tests/run_req_tests.sh:41` | Full matrices |
| Configuration `wide` | AW40 DW64 ID4 CS4 DEPTH4, clock set 1, seed 2 | - | `verification/tests/run_req_tests.sh:41` | A quarter of the matrices |
| Configuration `max` | AW64 DW128 ID16 CS16 DEPTH64, clock set 2, seed 3 | - | `verification/tests/run_req_tests.sh:41` | A quarter of the matrices |
| Configuration `min` | Burst 1, DEPTH2, clock set 3, seed 4 | - | `verification/tests/run_req_tests.sh:41` | A quarter of the matrices |
| Configuration `noxip` | XIP window of size 0, clock set 0, seed 5 | - | `verification/tests/run_req_tests.sh:41` | Tests without XIP |
| `MITER` | define | off | Runner option `-x` | Version 1.0 runs beside the DUT |
| `+TEST`, `+SEED`, `+CLK`, `+PART`, `+LIGHT` | integers | 1, 1, 0, all, 0 | Command line | Test, random seed, clock set, part of a long test, sampling |

### 4.5 Directory layout

```text
verification/env      environment: bench include, checkers, device, bus code
verification/models   flash, reference model, external controller
verification/tests    tests, unit benches, structure checks, runners
verification/docs     this document, plan, reports, regression records
verification/waves    waveforms of the ten tests with the highest risk
verification/sim      run outputs, not in git
```

### 4.6 Interfaces and signals (R-298)

| Interface | Signals (name[width]) | Direction (from the DUT) | Clock | Reset | Protocol and revision | Driven by | Observed by |
|---|---|---|---|---|---|---|---|
| APB | `i_apb_psel`, `i_apb_penable`, `i_apb_pwrite`, `i_apb_paddr[16]`, `i_apb_pwdata[32]`, `i_apb_pstrb[4]`, `i_apb_pprot[3]`; `o_apb_pready`, `o_apb_prdata[32]`, `o_apb_pslverr` | in; out | `i_clk_apb` | `i_rst_n_apb`, active low | APB4, IHI 0024 | `apb`, `wr`, `rd` | `apb_checker`, tests |
| AXI read | `i_axi_ar*`, `o_axi_arready`, `o_axi_r*`, `i_axi_rready`; widths by parameter | in, out, out, in | `i_clk_axi` | `i_rst_n_axi`, active low | AXI4, IHI 0022 | `axi_rd`, `axi_err` | `axi_checker`, tests |
| AXI write | `i_axi_aw*`, `i_axi_w*`, `o_axi_awready`, `o_axi_wready`, `o_axi_b*`, `i_axi_bready` | in, in, out, out, out, in | `i_clk_axi` | `i_rst_n_axi`, active low | AXI4, IHI 0022 | `axi_wr` | `axi_checker`, tests |
| Flash pads | `o_clk_spi_ctrl`, `o_spi_cs_ctrl_n[NCS]`, `o_spi_io_o`, `o_spi_io_oe`; `i_spi_io_i`, `i_spi_dqs` | out; in | `i_clk_serial`; DQS for 8D reads | `i_rst_n_serial`, active low | HDS sections 6.6 and 6.7 | `nor_flash_model`, `ospi_dev_bfm` | `pad_checker`, pin timing, models |
| Target pads | `i_clk_spi_tgt`, `i_spi_cs_tgt_n`; IO0 in, IO1 out | in, in; in, out | `i_clk_spi_tgt` | Target CS and `i_rst_n_serial` | SPI modes 0 to 3 | `ospi_host_bfm` | `pad_checker`, tests |
| Interrupt | `o_int_ospi` | out | `i_clk_apb` | `i_rst_n_apb`, active low | HDS section 6.5 | DUT | Tests |
| Safety | `o_safety_alarm_p`, `o_safety_alarm_n`, `o_rst_n_*_mon`, bus code pins | out, out, out, in and out | APB and AXI clock | Domain reset, active low | HDS sections 6.8 and 18.2 | `ospi_bus_code` | Alarm monitor, code comparison, tests |

### 4.7 Build flow (R-299)

| Configuration | Filelist(s) | Simulator | Command (from a clean checkout) | Output folder |
|---|---|---|---|---|
| All five | `rtl/filelist.f` plus `verification/env`, `verification/models` and `verification/tests` | Icarus Verilog | `sh verification/tests/run_req_tests.sh -m 2 -a 0` | `verification/sim/req_m2` |
| Default, earlier defects | `rtl/filelist.f` plus the unit benches | Icarus Verilog, Yosys | `sh verification/tests/run_bug_tests.sh -m 2 -a 0` | `verification/sim/bug_m2` |

Prerequisites: `iverilog`, `vvp`, `yosys`, Python 3 and a POSIX shell in PATH, and the repositories `000_Common` and `001_AsyncGrayFIFO` beside this one, at the commit named in `rtl/filelist.f`.

---

## 5. Component description

### 5.1 tb_ospi_env: clocks, buses and counters

`verification/env/tb_ospi_env.svh`

**Purpose.** Connects the DUT and drives its two buses.

**Ports or interface.** All ports of `m_ospi`; the DUT is at `verification/env/tb_ospi_env.svh:58`.

**Behaviour.** Makes three clocks from the clock set, resets the DUT, sends APB and AXI transfers and compares each response. It also checks SCLK and CS times against section 6.6 of the design specification.

**API (tasks, functions, knobs).** See section 7.3. Knobs: `+CLK`, `+SEED`.

**Internal diagram.** Not needed: a list of tasks without internal states.

**Limitations.** One reset pin drives all three domain resets. One AXI burst is open at a time; the DUT accepts only one.

### 5.2 ospi_checkers: protocol and pad checkers

`verification/env/ospi_checkers.sv`

**Purpose.** Check the buses and the pads in every cycle of every test.

**Ports or interface.** Pins, plus the expected role from `ospi_ref_model`.

**Behaviour.** `axi_checker` checks stable payload, IDs, RLAST and order. `apb_checker` checks PREADY, X and PSLVERR. `pad_checker` checks one driver per lane, one chip select and the lanes of each phase.

**API (tasks, functions, knobs).** `describe` tells `pad_checker` which command the test may send.

**Internal diagram.** Not needed: each module is one process with counters.

**Limitations.** The lane check of SVA-003 follows the rising edge in double data rate; the second byte is judged by the flash model only.

### 5.3 ospi_dev_bfm: generic serial device

`verification/env/ospi_dev_bfm.sv`

**Purpose.** Answers any SPI mode, bit order, lane count and word length.

**Ports or interface.** SCLK, CS and eight lanes.

**Behaviour.** Records opcode, address, mode bits and words, and sends the words of `tx`.

**API (tasks, functions, knobs).** Variables `cfg_*`, `tx`, `rx`, `got_*`.

**Internal diagram.** Not needed: the phases are the same as in Figure 4, without memory.

**Limitations.** It does what the test configures and knows no command set. SDR only.

### 5.4 ospi_bus_code: code generator

`verification/env/ospi_bus_code.sv`

**Purpose.** Makes the CRC-8 of the bus ports for `PARA_ASIL_TARGET = 2`.

**Ports or interface.** Data in, code out.

**Behaviour.** A polynomial division, written from section 18 of the design specification; the RTL uses XOR equations.

**API (tasks, functions, knobs).** None.

**Internal diagram.** Not needed: one function.

**Limitations.** It has the polynomial of the specification; an error in the specification is not found.

### 5.5 nor_flash_model: serial NOR flash

`verification/models/nor_flash_model.sv`

**Purpose.** Stands for the external flash.

**Ports or interface.** SCLK, CS, eight lanes and DQS.

**Behaviour.** Decodes the opcode, collects the phases, and programs or erases when CS rises. In 8D-8D-8D it moves one byte per edge and drives the strobe.

**API (tasks, functions, knobs).** `dqs_dly`, `dqs_off`, `n_viol`, `mem`, `opi`.

**Internal diagram.** Figure 4:

![Figure 4 - nor_flash_model](figures/dv_nor_flash_model.svg)

*Figure 4 - Internal blocks and phases of `nor_flash_model`.*

**Limitations.** Not a vendor model. No setup or hold checks, one fixed output delay, no suspend, no status register writes, no wrap. The octal opcodes are choices of this model.

### 5.6 ospi_ref_model: expected state

`verification/models/ospi_ref_model.sv`

**Purpose.** Predicts the flash image, the register map and the owner of the pads.

**Ports or interface.** Clocks and pins only.

**Behaviour.** The tests apply programs and erases to the image. The role follows accepted writes of `ospi_ctrl.role`.

**API (tasks, functions, knobs).** `refm`, `reg_reset`, `reg_mask`, `role`, `sure`.

**Internal diagram.** Not needed: three independent tables and one flag.

**Limitations.** Right after an activity the pins do not show if the IP is busy. The role is then not judged until the next clear write; the log counts these cases.

### 5.7 ospi_host_bfm: external SPI controller

`verification/models/ospi_host_bfm.svh`

**Purpose.** Peer of the DUT in target role.

**Ports or interface.** Target SCLK, target CS, IO0 out, IO1 in.

**Behaviour.** Makes frames from the SPI mode definition and samples MISO before the sample edge.

**API (tasks, functions, knobs).** `tgt_setup`, `host_cs`, `host_bits`, `host_frame`.

**Internal diagram.** Not needed: one task per frame step.

**Limitations.** One controller, no contention between two controllers, one SCLK rate per frame.

### 5.8 tb_ospi: tests, control and verdict

`verification/tests/tb_ospi.sv`

**Purpose.** Holds the tests and gives the verdict of a run.

**Ports or interface.** Plusargs `TEST`, `SEED`, `CLK`, `PART`, `LIGHT`; parameters of the configuration.

**Behaviour.** Resets the DUT, runs one test task, prints the counters and the RESULT line. A watchdog ends a hung run.

**API (tasks, functions, knobs).** `run_xip_profile`, `program_check`, `erase_check`, `dev_op`, `tgt_op`, `ddr_read`, `bad_cmd`.

**Internal diagram.** Figure 3 shows the verdict.

**Limitations.** One test per run.

### 5.9 tb_ospi_safety: safety tests

`verification/tests/tb_ospi_safety.svh`

**Purpose.** Injects faults and checks alarm, reaction and recovery.

**Ports or interface.** Safety registers, alarm pins, `force` on nets and flops of the DUT.

**Behaviour.** Sets one fault, checks the alarm bits, the error response and the fail-stop, then clears or resets.

**API (tasks, functions, knobs).** `fresh`, `alarm_is`, `alarm_clear`, `stopped`, `inject`.

**Internal diagram.** Not needed: a sequence of tasks.

**Limitations.** Directed faults. The number of faults is small; the campaign of section 11 gives the statistical numbers.

### 5.10 tb_ospi_ctrl_engine_bugs: unit bench

`verification/tests/tb_ospi_ctrl_engine_bugs.sv`

**Purpose.** Finds earlier defects of the controller engine again.

**Ports or interface.** Ports of `m_ospi_controller_engine`.

**Behaviour.** Drives commands and FIFO words and records the pins.

**API (tasks, functions, knobs).** `dflt`, `push_word`, `run`, `check_bytes`, `check_words`.

**Internal diagram.** Not needed: stimulus and edge monitors.

**Limitations.** SDR formats up to four lanes. Two tests wait on a state of the engine.

### 5.11 tb_ospi_tgt_engine_bugs: unit bench

`verification/tests/tb_ospi_tgt_engine_bugs.sv`

**Purpose.** Finds earlier defects of the target engine again.

**Ports or interface.** Ports of `m_ospi_target_engine`, real TX FIFO.

**Behaviour.** Sends frames in four modes and counts events.

**API (tasks, functions, knobs).** `frame`, `frame_bits`, `apb_push`.

**Internal diagram.** Not needed: stimulus and counters.

**Limitations.** 8-bit words only.

### 5.12 tb_ospi_top_bugs: top bench of earlier defects

`verification/tests/tb_ospi_top_bugs.sv`

**Purpose.** Finds earlier integration defects again.

**Ports or interface.** All ports of `m_ospi`.

**Behaviour.** Short directed sequences with a counting pattern instead of a flash.

**API (tasks, functions, knobs).** `apb_wr`, `apb_rd`, `axi_rd`, `tgt_frame`, `reset_all`.

**Internal diagram.** Not needed: stimulus and counters.

**Limitations.** Default configuration only; no protocol checkers.

### 5.13 tb_ospi_afifo_contract: contract bench

`verification/tests/tb_ospi_afifo_contract.sv`

**Purpose.** Checks what this IP needs from the shared FIFO.

**Ports or interface.** Ports of `m_ospi_async_fifo`.

**Behaviour.** Directed cases, then 64 random words with two unrelated clocks.

**API (tasks, functions, knobs).** None.

**Internal diagram.** Not needed: two processes and a queue.

**Limitations.** One depth.

### 5.14 tb_ospi_fifo_ptr: unit bench

`verification/tests/tb_ospi_fifo_ptr.sv`

**Purpose.** Checks the second FIFO pointers: no false alarm, the self-test, and each pointer bit and flag as a fault.

**Ports or interface.** Ports of `m_ospi_async_fifo` with the pointer check.

**Behaviour.** A random writer and a random reader with two unrelated clocks. The two synchronizers of a side differ by up to one cycle at random.

**API (tasks, functions, knobs).** None.

**Internal diagram.** Not needed: two processes and a queue.

**Limitations.** Five sets of depth and threshold. The alarm path is not in this bench; TEST-032 tests it.

### 5.15 cdc_jitter_cells: synchronizer with random delay

`verification/tests/cdc_jitter_cells.sv`

**Purpose.** Shows crossings that fail when a synchronizer resolves late.

**Ports or interface.** Ports of the library cell it replaces.

**Behaviour.** Each bit passes after two or three edges, chosen at random.

**API (tasks, functions, knobs).** Used by the runner for `TC_TOP_XIP_CDC` and `TC_TOP_CTRL_CDC`.

**Internal diagram.** Not needed: one cell.

**Limitations.** Used by two tests only.

### 5.16 wave_dump: waveform windows

`verification/tests/wave_dump.sv`

**Purpose.** Dumps a short window of the ten tests with the highest risk.

**Ports or interface.** Reads bench and DUT signals; drives nothing.

**Behaviour.** The first run finds the event of the test, the second dumps a window around it.

**API (tasks, functions, knobs).** `+WFIND`, `+WS`, `+WE`, `+WF`.

**Internal diagram.** Not needed: one selector and one dump.

**Limitations.** Selected signals only, one window per test.

---

## 6. Methodology and reuse design

### 6.1 Methodology

- Stimulus layering: bus task, scenario task, test task.
- Mix: directed cases first, then random cases with values inside the legal ranges, and separate illegal cases. TEST-023 to TEST-032 inject faults.
- Reference model coupling: in the same simulation, compared during the run.
- Formal share: only the equivalence check between two RTL versions. No property is proven.
- Clocks and resets: four clock sets; resets in the middle of transfers in TEST-010, TEST-013 and TEST-020.
- End of test: 50 periods of all clocks after the last transfer, then the verdict.
- Error injection: through pins and registers where possible. The safety tests use `force` on nets and flops, because a hardware fault has no pin.

### 6.2 Reuse design (R-287)

| Mechanism | How it is used here |
|---|---|
| Parameterized checkers | Data, ID and chip select widths are parameters |
| Configuration without fixed values in tests | Tests read the bench parameters and the capability of the build |
| Scenario tasks | See section 4.2 |
| Hooks for errors | `bad_ar`, `bad_a`, `bad_w`, `dqs_off`, `alarm_ok` |
| Passive use in a SoC bench | `axi_checker`, `apb_checker` and `pad_checker` read pins only |
| Generators | Not used |

Reuse targets: a new test changes only the test layer.

| Test | Environment change needed | Reason | Moved into |
|---|---|---|---|
| none | - | - | - |

### 6.3 Coverage strategy (R-303)

| Metric | Kind | Target | Measured by | Merged over |
|---|---|---|---|---|
| Line, branch, toggle | code | No target is approved; the engineer decides at the review | Verilator, see [COVERAGE_REPORT_2026-12-31.md](COVERAGE_REPORT_2026-12-31.md) | Two configurations of one build, all specification tests |
| COV-001, COV-002, COV-003 | functional, counters | Every bin of the build hit | `cov_print` | All configurations of a build |
| Requirement coverage | requirements with a passing check | 100 percent | Section 2.6 | All builds |

- Merge: `run_req_tests.sh` adds the counters of all runs; `verilator_coverage` merges the code coverage data.
- Exclusions and waivers: none is applied. The coverage report lists candidates; the engineer decides.
- Fast closure: long matrices run in full only in `def` and are sampled in the other configurations; long tests are split into parts that run in parallel.

### 6.4 Regression and branches (R-304)

| Tier | Tests | Seeds per test | Time budget | When it runs |
|---|---|---|---|---|
| Quick | `-c def -t "1 3 8 9 21"` | 1, fixed | Minutes | After a bench or RTL edit |
| Build | All tests of one build | 1 per configuration, fixed; `-s` gives another set | Hours, no limit is set | After an RTL change of this build |
| Full | Nine builds and all tests of earlier defects | Same | About one day on a shared computer | Before a release |

| Branch | Applies? | Command | Seeds | Defects it can expose |
|---|---|---|---|---|
| RTL | Yes | `sh verification/tests/run_req_tests.sh -m 2 -a 0` | 1 to 5 | Functional defects |
| Netlist | No: no target library netlist exists | - | - | Gap G3 |
| Metastability | Yes, two tests | `sh verification/tests/run_bug_tests.sh TC_TOP_XIP_CDC TC_TOP_CTRL_CDC` | Fixed | Bundles that a late synchronizer tears |
| Fault campaign | Yes, targets 1 and 2 | See `safety/FAULT_INJECTION_REPORT_2026-12-29.md` | Seed 7 | Faults without an alarm |

---

## 7. How to write a test

### 7.1 File template

A test is a task in `tb_ospi.sv`, or in `tb_ospi_safety.svh` when it needs a safety build.

```systemverilog
// ---- TEST-032: short title
// Priority : high: what goes wrong if the defect stays
// Purpose  : behaviour that is checked
// Require  : REQ-IF-002; section of the HDS
// Config   : configurations; preconditions
// Flow     : software-visible steps
// Stimulus : ranges and cases
// Checks   : C1 first check
//            C2 second check, at least five
// Expect   : result of a good design
// Defect   : defect that the test finds
// Oracle   : model or clause that gives the expected values
// Replay   : run_req_tests.sh -m 2 -a 0 -c def -t 32
task test_032;
  begin
    set_mode(0, 0); set_div(1); set_xip(1, 8'h0B, 0, 0, 8, 0, 0);
    axi_rd(XBASE + 64, 3, 2, 1, 0, 80, 0);
    `CHK(rs[0], 0, "RRESP of the first beat");
  end
endtask
```

### 7.2 Build-time configuration

| Macro, define or plusarg | Where | Effect |
|---|---|---|
| `SAFE`, `SAFE_D` | Runner | Adds the tests of targets 1 and 2 |
| `MODE_OSPI` | Runner | Adds the octal tests |
| `NO_ASIL`, `MITER` | Runner | Builds version 1.0, or compares with it |
| `+TEST=N` | Command line | Selects the test |

### 7.3 Environment API

| Call | Purpose |
|---|---|
| `` `CHK(got, expected, text)`` | One check; prints the difference (`verification/env/tb_ospi_env.svh:187`) |
| `wr`, `rd`, `rd_chk`, `apb` | APB transfers; `apb` also sends illegal ones |
| `axi_rd`, `axi_err`, `axi_wr` | AXI bursts with stalls, expected errors, writes |
| `cmd`, `finish_op`, `read_cmd`, `write_cmd` | Indirect commands and their expected events |
| `push`, `pop_chk` | FIFO words |
| `set_mode`, `set_div`, `set_cs`, `set_wl`, `set_xip`, `set_qpi`, `set_opi` | Settings of the DUT, the models and the checkers together |
| `tgt_setup`, `host_frame` | Target role |
| `fresh`, `alarm_is`, `stopped` | Safety tests |

### 7.4 Rules for a test

1. Check every expected value with `` `CHK``. A printed value is not a check.
2. Take expected values from the HDS or a model, never from a waveform of the design.
3. Change settings with the `set_*` tasks, so that the models and checkers follow.
4. Use `force` only to inject a hardware fault, and name it in the header.
5. Set `alarm_ok` only around an injected fault.
6. Take every random value from `rnd` or `rnd32`, so that the seed repeats the run.
7. Show that the test fails on a faulty design before you rely on it.
8. Add the test to section 15.2 and the trace of the HDS.

### 7.5 Worked example

TEST-019 combines 8D-8D-8D XIP reads, RREADY stalls and indirect reads:

```systemverilog
set_opi(2); ddr_div(2);
set_xip(1, 8'hEC, 29, 1, 8, 0, 0);
fork
  xip_flash_read(40, 0);
  ddr_read(32'h200, 32);
join
```

### 7.6 Running a test

```powershell
sh verification/tests/run_req_tests.sh -m 2 -a 0 -c def -t 19
```

```powershell
sh verification/tests/run_req_tests.sh -m 2 -a 0
```

The runner writes `summary.log` and one log per run to `verification/sim`, or to the folder of `-o`. It prints the summary and returns 0 only for TOTAL PASS.

### 7.7 Review checklist for a new or changed test

| # | Question |
|---|---|
| 1 | Does the header state purpose, configuration, flow, checks, oracle, defect and replay command? |
| 2 | Does every check of the header have a check in the code? |
| 3 | Do the expected values come from the HDS or a model? |
| 4 | Does the test fail on a design with the defect? |
| 5 | Is every `force` listed and necessary? |
| 6 | Is `alarm_ok` set only around the injected fault? |
| 7 | Does the log show checks and checker activity for this test? |
| 8 | Is the test in section 15.2 and 19 of the HDS? |

### 7.8 Testcase structure, randomization and self-checking (R-300)

- Structure: reset, settings, scenarios, drain, verdict. `tb_ospi` does the reset and the verdict.
- Reusable tasks: section 7.3.
- Randomization and seeds: one seed for each run, printed in the `RUN` line and in the regression record.
- Replay a seed: use the seed offset, for example `sh verification/tests/run_req_tests.sh -m 2 -a 0 -c def -t 19 -s 4` for seed 5.
- Self-checking: every comparison happens during the run. No test passes by a later look at a log or waveform.

---

## 8. How correctness is ensured

### 8.1 Oracles

| Oracle | Source of the expected behaviour | What it reads | What it detects | What it cannot detect |
|---|---|---|---|---|
| `nor_flash_model` with the image of `ospi_ref_model` | HDS 6.6, 6.7 and 7 | Pads | Wrong bytes, addresses, phases, truncated commands | Violations of the setup, hold and timing limits of a real flash; vendor differences |
| `ospi_dev_bfm` | HDS 7 | Pads | Wrong bit order, lanes, edges and word framing | Command set errors |
| `ospi_host_bfm` | HDS 7 | Target pads | Wrong frames, MISO timing against the sample edge | Behaviour with two external controllers |
| `ospi_ref_model`, registers and role | HDS 5.5 and 8 | Pins | Wrong reset value, access type or pad owner | The role in the short time when the pins do not show busy |
| `axi_checker`, `apb_checker` | IHI 0022, IHI 0024 | Bus pins | Protocol violations | Low performance; rules that are not in the list of section 8.8 |
| `pad_checker` and pin timing | HDS 6.6 | Pads | Two drivers, wrong lanes, wrong CS and SCLK times | Analogue effects; delays after layout |
| Alarm monitor and `ospi_bus_code` | HDS 6.8 and 18.2 | Alarm, code pins | False alarms, wrong codes | A code error that is also in the HDS |

### 8.2 Qualification of the oracles

| Oracle part | Qualification | Result and date |
|---|---|---|
| Flash model, device | 7 faulty RTL copies with TEST-017 to TEST-020 | All found, 2026-12-24, `VERIFICATION_REPORT_2026-12-24.md` |
| Reference model | Role lock removed; wrong reset value | Both found, 2026-12-26, `model_register.json` |
| External controller, SVA-002 | Role ignored in the pin multiplexer; second lane driven in target role | Both found, 2026-12-26, `model_register.json` |
| Bus code | TEST-029 changes code bits | Alarm for each, `regression_m2_a2_2026-12-31.txt` |
| `axi_checker`, `apb_checker` | No fault was injected | not run |

### 8.3 Allowance rule

The safety tests set `alarm_ok` while a fault is present; the alarm check of the test then replaces the monitor. They also restore the pad checker count after a fail-stop, because the released pads end a command early. No other test may do this. Illegal requests need no allowance: the DUT must answer them without breaking a rule.

### 8.4 Pass rule

A run passes when `report` (`verification/tests/tb_ospi.sv:1159`) finds no failed check, no violation of a checker, no false alarm, no wrong bus code, no timeout and at least 10 checks. A regression passes when every run passed and no coverage bin of the build is empty (`verification/tests/run_req_tests.sh:93`).

### 8.5 Evidence and reproducibility

A regression record has the date, the tool version, the commit, a note about uncommitted RTL files, the hash of the bench, the seed of each run and the merged counters. The logs stay in `verification/sim` and are not in git. The records have no hash of the RTL files.

### 8.6 Fail-before / pass-after for bug fixes

BUG-051 to BUG-054 and the change for the held APB address (REC-16) have a test that fails on the RTL before the fix and passes after it. The bug report and section 10 name the runs. The tests of the inherited defects BUG-001 to BUG-046 were qualified on the RTL of `017_QSPI_Controller`; this was not repeated here.

### 8.7 Residual risk of the method

- The models and the RTL come from the same HDS. An error in the HDS is not found.
- One author wrote the RTL changes and the bench.
- The flash model is not a vendor model.
- Simulation cannot show all clock phase relations.

### 8.8 Assertions and checkers (R-301)

| Checker (file) | Protocol or interface | Bind target | Parameters | Assertion IDs | Requirements | Reset and disable | Hit count method |
|---|---|---|---|---|---|---|---|
| `axi_checker` (`verification/env/ospi_checkers.sv`) | AXI4 | Instance `sva1` on the DUT pins | DW, IDW | SVA-001 | REQ-IF-002, REQ-IF-004 | Counters clear while the reset is low | `r_beats` and `b` in the SVA line of each log |
| `apb_checker` (same file) | APB4 | Instance `sva_apb` on the DUT pins | none | APB protocol | REQ-IF-001, REQ-IF-003 | Off while the reset is low | `apb` in the SVA line |
| `pad_checker` (same file) | Pads | Instance `sva23` on the DUT pins | NCS | SVA-002, SVA-003 | REQ-ARCH-001, REQ-ARCH-002, REQ-MODE-003 to 005 | Off while the reset is low | `commands` and `edges` in the SVA line |

The checkers are clocked immediate assertions, because Icarus Verilog does not run concurrent assertions. Unexercised checkers: the regression record prints the total activity of each checker; a total of 0 is a gap and must be reported. The runner does not fail on it, see gap G7.

### 8.9 Scoreboard and reference model (R-302)

| Scoreboard or model | Transactions compared | Expected side (source) | Actual side (sample point) | Matching rule | End-of-test check | Error count read by the pass rule |
|---|---|---|---|---|---|---|
| XIP data | Bytes of each beat | `refm` or `dev.tx` | AXI R channel | In order, by address | Beat count equals ARLEN + 1 | `errors` |
| Indirect data | FIFO words | `refm` or `dev.tx` | APB reads of the RX FIFO | In order | FIFO empty after the last word | `errors` |
| Flash content | Bytes after program and erase | `refm` | `flash.mem` | By address, with neighbours | Range and neighbours compared | `errors` |
| Target frames | Words | `h_tx` and the pushed words | APB reads, MISO | In order | RX FIFO empty | `errors` |

### 8.10 Independent verification model (R-320 to R-322)

| Interface or function | Peer of the DUT | Verification model (file) | Derived from | Compared, sample point | Shares code with a design |
|---|---|---|---|---|---|
| XIP read | `nor_flash_model` | MDL-01, MDL-03 (`verification/models/`) | HDS 5.5, 6.6, 6.7, 7 | Bytes, response, order at the AXI R channel | no |
| Indirect commands | `nor_flash_model`, `ospi_dev_bfm` | MDL-01, MDL-02, MDL-03 | HDS 6.6, 6.7, 7 | Phases and data at the pads and APB | no |
| Target role | `ospi_host_bfm` | MDL-04 (`verification/models/ospi_host_bfm.svh`) | HDS 7 | Words at the pads and APB | no |
| Registers and events | APB and AXI tasks of the bench (`tb_ospi_env`) | MDL-03, MDL-06 | HDS 8 | Values at the APB pins | no |
| Bus rules and pad owner | APB and AXI tasks of the bench (`tb_ospi_env`) | MDL-03, MDL-06 (`verification/env/ospi_checkers.sv`) | IHI 0022, IHI 0024, HDS 6 | Every cycle at the pins | no |
| Bus codes of target 2 | APB and AXI tasks of the bench (`tb_ospi_env`) | MDL-05 (`verification/env/ospi_bus_code.sv`) | HDS 18 | Code pins of each transfer | no |

Differences between model and RTL: none is open in `model_register.json`.

### 8.11 External device models (R-323 to R-325)

| External device (part number) | Model used (file or location) | Origin | Version, license, redistribution | Configuration, timing checks | Reason when not the official model |
|---|---|---|---|---|---|
| Serial NOR flash, no part number | `verification/models/nor_flash_model.sv` | self-written | Part of this repository, same license | Output delay 1 ns; no timing checks | No part number is specified. No search for a vendor model is recorded, see section 13 |

---

## 9. Test inventory

"Defect IDs" lists the defect that a regression test finds again. The headers are in the sources.

| Test (build options) | Defect IDs | Purpose | Checks listed in the header | Requirements | Oracle | Disturbance or injection | Waveform | Result and date |
|---|---|---|---|---|---|---|---|---|
| TEST-001 (def, wide, max, min) | - | XIP bursts return the flash bytes in every format, SPI mode and bit order, also when the master stalls | C1 to C7 | REQ-IF-002, REQ-FUNC-001 | independent flash model (MDL-01) and reference image (MDL-03), independent serial device (MDL-02), SVA-001, SVA-002, SVA-003 | none | `waves/TEST-001.vcd.gz` | PASS, 2026-12-31 |
| TEST-002 (def, wide, max, min) | - | each illegal burst gets SLVERR on every beat and starts no flash command | C1 to C6 | REQ-IF-002, REQ-FUNC-001 | independent flash model (MDL-01) and reference image (MDL-03), chip select counter, SVA-001 | illegal requests | no | PASS, 2026-12-31 |
| TEST-003 (all) | - | program commands store exactly the pushed bytes at the programmed address | C1 to C7 | REQ-IF-003, REQ-FUNC-002 | independent flash model (MDL-01) and reference image (MDL-03) | none | `waves/TEST-003.vcd.gz` | PASS, 2026-12-31 |
| TEST-004 (all) | - | erase commands clear exactly the addressed block and busy polling works | C1 to C6 | REQ-IF-003, REQ-FUNC-002 | independent flash model (MDL-01) and reference image (MDL-03) | none | no | PASS, 2026-12-31 |
| TEST-005 (all) | - | word lengths 4 to 32, four SPI modes and both bit orders give the specified pins and data | C1 to C7 | REQ-MODE-001, REQ-MODE-006, REQ-MODE-007 | independent serial device (MDL-02), pin timing checker | none | no | PASS, 2026-12-31 |
| TEST-006 (all) | - | the target receives and sends every word length in all modes and bit orders | C1 to C7 | REQ-MODE-002, REQ-MODE-006, REQ-MODE-007 | external controller model (MDL-04) | none | no | PASS, 2026-12-31 |
| TEST-007 (all) | - | formats 1-1-2, 1-2-2, 1-1-4, 1-4-4 and 4-4-4 use the right lanes in each phase | C1 to C7 | REQ-MODE-003, REQ-MODE-004, REQ-MODE-005 | independent serial device (MDL-02), independent flash model (MDL-01) and reference image (MDL-03), SVA-003 | none | no | PASS, 2026-12-31 |
| TEST-008 (all) | - | the role changes only while idle and the two engines never drive together | C1 to C8 | REQ-ARCH-001, REQ-ARCH-002, REQ-MODE-005 | independent flash model (MDL-01) and reference image (MDL-03), external controller model (MDL-04), role prediction of MDL-03, SVA-002 | none | `waves/TEST-008.vcd.gz` | PASS, 2026-12-31 |
| TEST-009 (all) | - | every register resets, reads and writes as the workbook says and bad accesses change nothing | C1 to C8 | REQ-IF-001 | register map of MDL-03, APB checker of MDL-06 | illegal requests | no | PASS, 2026-12-31 |
| TEST-010 (all depths) | - | no word is lost, repeated or accepted beyond the depth; reset leaves the pins safe | C1 to C7 | REQ-IF-003 | independent serial device (MDL-02), external controller model (MDL-04) | none | no | PASS, 2026-12-31 |
| TEST-011 (all with XIP) | - | XIP bursts and commands are served in turn and stay separate | C1 to C7 | REQ-ARCH-003 | independent flash model (MDL-01) and reference image (MDL-03), grant rule from the specification, pin-only grant count | none | `waves/TEST-011.vcd.gz` | PASS, 2026-12-31 |
| TEST-012 (all, noxip included) | - | each AXI write ends with SLVERR and never reaches the flash | C1 to C7 | REQ-IF-004 | independent flash model (MDL-01) and reference image (MDL-03), SVA-001 | illegal requests | no | PASS, 2026-12-31 |
| TEST-013 (all) | - | settings written during a command apply to the next one only | C1 to C6 | REQ-MODE-008 | independent serial device (MDL-02), external controller model (MDL-04), pin timing checker | none | no | PASS, 2026-12-31 |
| TEST-014 (all) | - | a word that finds the RX FIFO full is dropped, reported, and sampling goes on | C1 to C6 | REQ-MODE-009 | external controller model (MDL-04) | none | no | PASS, 2026-12-31 |
| TEST-015 (all with XIP) | - | a misaligned halfword or word read gives SLVERR without a flash command | C1 to C6 | REQ-IF-002, REQ-IF-005 | independent flash model (MDL-01) and reference image (MDL-03), SVA-001 | illegal requests | no | PASS, 2026-12-31 |
| TEST-016 (all) | - | the target needs exactly the edges of the frame, also when CS rises at once | C1 to C6 | REQ-MODE-011, REQ-MODE-010 | external controller model (MDL-04), edge counters on the two target clocks | none | no | PASS, 2026-12-31 |
| TEST-017 (all) | - | 1-1-8, 1-8-8 and 8-8-8 work for commands, programs, erase and XIP | C1 to C7 | REQ-MODE-012, REQ-MODE-013 | independent serial device (MDL-02), independent flash model (MDL-01) and reference image (MDL-03), SVA-003 | none | no | PASS, 2026-12-31 |
| TEST-018 (all) | - | 8D reads and programs are right for each divider, start and end parity | C1 to C7 | REQ-MODE-013, REQ-MODE-014, REQ-MODE-015 | independent flash model (MDL-01) and reference image (MDL-03), transmit eye checker | none | `waves/TEST-018.vcd.gz` | PASS, 2026-12-31 |
| TEST-019 (all with XIP) | - | 8D XIP bursts survive stalls and parallel commands | C1 to C7 | REQ-MODE-015 | independent flash model (MDL-01) and reference image (MDL-03), transmit eye checker, SVA-001 | none | `waves/TEST-019.vcd.gz` | PASS, 2026-12-31 |
| TEST-020 (all) | - | a build refuses the formats it lacks, and 8D errors are reported and recovered | C1 to C8 | REQ-CFG-001, REQ-MODE-013, REQ-MODE-015, REQ-MODE-016 | independent flash model (MDL-01) and reference image (MDL-03), chip select counter | illegal requests | `waves/TEST-020.vcd.gz` | PASS, 2026-12-31 |
| TEST-021 (all) | - | PARA_ASIL_TARGET builds the registers and pins of its set | C1 to C7 | REQ-SAFE-001 | constants from the specification | none | no | PASS, 2026-12-31 |
| TEST-023 (all) | - | a damaged, lost, repeated or swapped FIFO word is never used as good data | C1 to C6 | REQ-SAFE-002 | code rule of section 18 and independent flash model (MDL-01) and reference image (MDL-03) | force on nets or flops | `waves/TEST-023.vcd.gz` | PASS, 2026-12-31 |
| TEST-024 (all) | - | a changed bit in a crossing bundle or configuration copy stops the command before the pads | C1 to C6 | REQ-SAFE-003 | chip select counter and independent flash model (MDL-01) and reference image (MDL-03) | force on nets or flops | no | PASS, 2026-12-31 |
| TEST-025 (all) | - | each compared output and state faults in both copies raise the alarm and stop the IP | C1 to C6 | REQ-SAFE-004 | constants from section 18 and independent flash model (MDL-01) and reference image (MDL-03) | force on nets or flops | `waves/TEST-025.vcd.gz` | PASS, 2026-12-31 |
| TEST-026 (all) | - | a fault in one of the two captures is reported and strobe delays give no false alarm | C1 to C6 | REQ-SAFE-005 | independent flash model (MDL-01) and reference image (MDL-03) | force on nets or flops | no | PASS, 2026-12-31 |
| TEST-027 (all) | - | a lost request ends with an error at the programmed limit and not before | C1 to C6 | REQ-SAFE-006 | time measured by the bench | force on nets or flops | no | PASS, 2026-12-31 |
| TEST-028 (all) | - | a flip of any writable register bit is found | C1 to C6 | REQ-SAFE-007 | constant expected alarm | force on nets or flops | no | PASS, 2026-12-31 |
| TEST-029 (all) | - | wrong codes and an upset of the held address are reported, and read codes are right | C1 to C7 | REQ-SAFE-008 | independent CRC (MDL-05) | force on nets or flops | `waves/TEST-029.vcd.gz` | PASS, 2026-12-31 |
| TEST-030 (all) | - | stuck pads behind the pin multiplexer are found | C1 to C6 | REQ-SAFE-009 | constant expected alarm and independent flash model (MDL-01) and reference image (MDL-03) | force on nets or flops | no | PASS, 2026-12-31 |
| TEST-031 (all) | - | each checker can be tested once by software and nothing else changes | C1 to C8 | REQ-SAFE-010, REQ-SAFE-011 | constants from the specification and independent flash model (MDL-01) and reference image (MDL-03) | own injection logic | no | PASS, 2026-12-31 |
| TEST-032 (all with XIP) | - | a fault of a pointer or of a flag of a controller FIFO is reported, also when no word moves | C1 to C5 | REQ-SAFE-002 | constants from section 18 and independent flash model (MDL-01) and reference image (MDL-03) | force on nets or flops | no | PASS, 2026-12-31 |
| TEST-022 (targets 1 and 2) | - | TEST-001 to TEST-020 give the same results and no alarm | false alarm check in every run | REQ-SAFE-012 | alarm monitor | none | no | PASS, 2026-12-31 |
| TC_INVALID_CMD (def) | BUG-001 | a rejected command after a valid one has no effect on the pins | C1 to C6 | REQ-FUNC-001, REQ-CFG-001 | expected values written from the specification | none | no | PASS, 9 of 9 builds |
| TC_CMD_ONLY (def) | BUG-002 | a command without data ends once and keeps the CS hold time | C1 to C6 | REQ-FUNC-002 | serial stream taken from the pins, expected bytes from the specification | none | no | PASS, 9 of 9 builds |
| TC_WRITE_MODES (def) | BUG-003 | the serial stream of a write equals the FIFO bytes | C1 to C6 | REQ-MODE-001, REQ-MODE-004 | serial stream taken from the pins, expected bytes from the specification | none | no | PASS, 9 of 9 builds |
| TC_TX_UNDERFLOW (def) | BUG-004 | a write longer than its data reports tx_err, an exact one does not | C1 to C5 | REQ-IF-003 | serial stream taken from the pins, expected bytes from the specification | none | no | PASS, 9 of 9 builds |
| TC_PHASE_EDGE (def) | BUG-009, BUG-021 | data and enables are stable at each sample edge | C1 to C6 | REQ-MODE-006, REQ-MODE-010 | pin monitor of the bench | none | no | PASS, 9 of 9 builds |
| TC_WORD_LEN (def) | BUG-010 | words of 4, 12 and 32 bits are framed and stored right-aligned | C1 to C7 | REQ-MODE-006, REQ-MODE-007 | serial stream taken from the pins, expected bytes from the specification | none | no | PASS, 9 of 9 builds |
| TC_RX_OVERFLOW (def) | BUG-011 | overflow is reported only when a word is lost and ends the transfer | C1 to C5 | REQ-IF-003 | event counters of the bench | none | no | PASS, 9 of 9 builds |
| TC_UNDERFLOW_EDGE (def) | BUG-012 | no partial byte is sent on an underflow | C1 to C5 | REQ-IF-003 | serial stream taken from the pins, expected bytes from the specification | none | no | PASS, 9 of 9 builds |
| TC_RX_STALL (def) | BUG-020 | back pressure pauses SCLK and no word is lost | C1 to C5 | REQ-IF-002 | words driven by the bench | none | no | PASS, 9 of 9 builds |
| TC_CS_GLITCH (def) | BUG-032 | CS changes exactly twice for each command | C1 to C6 | REQ-MODE-010 | edge counter on CS | none | no | PASS, 9 of 9 builds |
| TC_IDLE_CPOL (def) | BUG-023 | SCLK has the level of CPOL before CS falls | C1 to C4 | REQ-MODE-006 | pin monitor of the bench | none | no | PASS, 9 of 9 builds |
| TC_ILLEGAL_ENC (def) | BUG-030 | illegal mode-bit counts and word lengths are refused | C1 to C4 | REQ-CFG-001 | event counters of the bench | none | no | PASS, 9 of 9 builds |
| TC_TGT_TX_ORDER (def) | BUG-005, BUG-006, BUG-018 | queued words are sent in order over two frames | C1 to C6 | REQ-MODE-011 | external controller of the bench | none | no | PASS, 9 of 9 builds |
| TC_TGT_FALSE_TXERR (def) | BUG-018 | a frame that ends with the last word is no underflow | C1 to C5 | REQ-MODE-011 | external controller of the bench | none | no | PASS, 9 of 9 builds |
| TC_TGT_PARTIAL (def) | BUG-019 | rx_partial is reported only for a cut word | C1 to C5 | REQ-MODE-002, REQ-MODE-011 | external controller of the bench | none | no | PASS, 9 of 9 builds |
| TC_TGT_EVENTS (def) | BUG-027, BUG-030 | frame events belong to an enabled target with a legal word length | C1 to C5 | REQ-MODE-002, REQ-ARCH-002 | external controller of the bench | none | no | PASS, 9 of 9 builds |
| TC_TOP_FLUSH (def) | BUG-007 | a command that waits when CTRL.en is cleared is flushed | C1 to C5 | REQ-ARCH-003 | expected values written from the specification | none | no | PASS, 9 of 9 builds |
| TC_TOP_ERR_CLASS (def) | BUG-014 | an RX overflow raises rx_err only | C1 to C3 | REQ-IF-003 | expected values written from the specification | none | no | PASS, 9 of 9 builds |
| TC_TOP_ROLE_VETO (def) | BUG-008 | the role cannot change while busy | C1 to C5 | REQ-ARCH-002 | expected values written from the specification | none | no | PASS, 9 of 9 builds |
| TC_TOP_XIP_EVENTS (def) | BUG-013, BUG-026 | XIP reads raise no event and done is not seen while busy | C1 to C3 | REQ-IF-002, REQ-IF-003 | expected values written from the specification | none | no | PASS, 9 of 9 builds |
| TC_TOP_XIP_STALL (def) | BUG-020 | a burst larger than the response FIFO survives a long RREADY stall | C1 to C3 | REQ-IF-002 | counting pattern driven on the pins | none | no | PASS, 9 of 9 builds |
| TC_TOP_XIP_CFG (def) | BUG-015 | a new XIP profile is used from the next read on | C1 to C3 | REQ-IF-002 | opcode taken from the pins | none | no | PASS, 9 of 9 builds |
| TC_TOP_XIP_CDC (def) | BUG-015 | a profile crosses as one bundle | C1 to C4 | REQ-IF-002 | the two programmed profiles | none | no | PASS, 9 of 9 builds |
| TC_TOP_CTRL_CDC (def) | BUG-034 | the serial copy of CTRL is always a programmed value | C1 to C3 | REQ-ARCH-002 | the two programmed values; the serial copy is read inside the design | none | no | PASS, 9 of 9 builds |
| TC_TOP_XIP_TGTCS (def) | BUG-025 | XIP is refused while an external controller holds the target CS | C1 to C3 | REQ-ARCH-001 | expected values written from the specification | none | no | PASS, 9 of 9 builds |
| TC_TOP_STATUS (def) | BUG-022 | the status follows a push and the target CS at once | C1 to C4 | REQ-IF-003 | expected values written from the specification | none | no | PASS, 9 of 9 builds |
| TC_TOP_TGT_ERR (def) | BUG-017 | a drop on the last word is reported without further SCLK edges | C1 to C1 | REQ-MODE-009 | expected values written from the specification | none | no | PASS, 9 of 9 builds |
| TC_TOP_TGT_EVENTS (def) | BUG-027, BUG-030 | foreign frames raise no event in controller role and an illegal length raises fl_err only | C1 to C4 | REQ-ARCH-002, REQ-MODE-002 | expected values written from the specification | none | no | PASS, 9 of 9 builds |
| TC_TOP_TGT_CLKSEL (def) | BUG-024 | a CPHA write does not change a live target | C1 to C1 | REQ-MODE-008 | expected values written from the specification | none | no | PASS, 9 of 9 builds |
| TC_TOP_HEAD_RACE (def) | BUG-028 | a head word written just after CS falls belongs to the next frame | C1 to C3 | REQ-MODE-011 | external controller of the bench | none | no | PASS, 9 of 9 builds |
| TC_TOP_SCAN (def) | BUG-043 | scan mode gives every target clock and reset to the scan pins | C1 to C6 | DFT rules | clock and reset nets are counted inside the design | none | no | PASS, 9 of 9 builds |
| TC_TOP_ID (def) | BUG-044 | the identification register is read-only | C1 to C3 | REQ-IF-001 | expected values written from the specification | none | no | PASS, 9 of 9 builds |
| TC_TOP_BUSY (def) | BUG-044 | busy has the right source in each role | C1 to C5 | REQ-IF-003, REQ-ARCH-002 | expected values written from the specification | none | no | PASS, 9 of 9 builds |
| TC_TOP_XIP_ABYTES (def) | BUG-045 | XIP uses three or four address bytes and refuses the reserved codes | C1 to C6 | REQ-IF-002 | bits taken from IO0 | none | no | PASS, 9 of 9 builds |
| TC_TOP_IRQ_INJ (def) | BUG-046 | a 0 to 1 change of an injection bit sets its cause once | C1 to C6 | REQ-IF-001 | expected values written from the specification | none | no | PASS, 9 of 9 builds |
| TC_TOP_TGT_LATE_RST (def) | BUG-051 | a frame that runs at the reset release is ignored and the next one is received | C1 to C5 | REQ-MODE-011 | external controller of the bench | none | no | PASS, 9 of 9 builds |
| TC_TOP_CMD_ORDER (def) | BUG-052 | a command uses the newest CTRL value | C1 to C5 | REQ-MODE-008, REQ-ARCH-003 | expected values written from the specification | none | no | PASS, 9 of 9 builds |
| TC_TOP_AXI_RST (def) | OBUG-001 (BUG-053) | AXI requests right after the reset are answered | C1 to C5 | REQ-IF-002, REQ-IF-004 | expected values written from the specification | none | no | PASS, 9 of 9 builds |
| TC_TOP_APB_RST (def) | OBUG-002 (BUG-054) | APB transfers right after the reset end and take effect | C1 to C6 | REQ-IF-001, REQ-IF-003 | expected values written from the specification | none | no | PASS, 9 of 9 builds |
| TC_AFIFO_CONTRACT (def) | BUG-037 | the shared FIFO behaves as each user of it expects | C1 to C6 | REQ-IF-003 | queue in the bench | none | no | PASS, 9 of 9 builds |
| TC_FIFO_PTR (def) | - | a pointer or flag fault is reported, and traffic of any kind is not | C1 to C6 | REQ-SAFE-002 | queue in the bench | none | no | PASS, 15 of 15 builds |
| TC_TOP_PARAM (structure) | - | illegal parameter values stop the elaboration | script verdict | DFT, CDC or timing rules | rule in `run_bug_tests.sh` | none | no | PASS, 9 of 9 builds |
| TC_CDC_SYNC_CELLS (structure) | - | only library synchronizers | script verdict | DFT, CDC or timing rules | rule in `run_bug_tests.sh` | none | no | PASS, 9 of 9 builds |
| TC_NO_LATCH (structure) | - | no latch | script verdict | DFT, CDC or timing rules | rule in `run_bug_tests.sh` | none | no | PASS, 9 of 9 builds |
| TC_SDC_PERIODS (structure) | - | clock periods and syntax of the SDC | script verdict | DFT, CDC or timing rules | rule in `run_bug_tests.sh` | none | no | PASS, 9 of 9 builds |
| TC_AFIFO_PIN (structure) | - | pinned commit of the shared FIFO | script verdict | DFT, CDC or timing rules | rule in `run_bug_tests.sh` | none | no | PASS, 9 of 9 builds |
| TC_FILELIST (structure) | - | the file list elaborates alone | script verdict | DFT, CDC or timing rules | rule in `run_bug_tests.sh` | none | no | PASS, 9 of 9 builds |
| TC_SCAN_CONTROL (structure) | - | scan control of each flop | script verdict | DFT, CDC or timing rules | rule in `run_bug_tests.sh` | none | no | PASS, 9 of 9 builds |
| TC_TIMING_600 (structure) | - | 600 MHz and at most 17 cells per path | script verdict | DFT, CDC or timing rules | rule in `run_bug_tests.sh` | none | no | PASS, 27 of 27 builds, run apart with `syn/run_syn.sh` |
| TC_DCLS_STRUCT (structure) | - | one clock domain in each lockstep region | script verdict | DFT, CDC or timing rules | rule in `run_bug_tests.sh` | none | no | PASS, 6 of 6 builds |

---

## 10. Results

### 10.1 Summary

| Build | Result | Runs | Failed | Checks | Bins hit | Date | Log |
|---|---|---|---|---|---|---|---|
| mode 2, target 0 | PASS | 141 | 0 | 951171 | 949 of 949 | 2026-12-28 | `regression_m2_2026-12-29.txt` |
| mode 2, target 1 | PASS | 185 | 0 | 1048458 | 949 of 949 | 2026-12-28 | `regression_m2_a1_2026-12-29.txt` |
| mode 2, target 2 | PASS | 193 | 0 | 1022287 | 949 of 949 | 2026-12-31 | `regression_m2_a2_2026-12-31.txt` |
| mode 1, target 0 | PASS | 127 | 0 | 722344 | 875 of 875 | 2026-12-28 | `regression_m1_2026-12-29.txt` |
| mode 1, target 1 | PASS | 171 | 0 | 805586 | 875 of 875 | 2026-12-28 | `regression_m1_a1_2026-12-29.txt` |
| mode 1, target 2 | PASS | 179 | 0 | 799007 | 875 of 875 | 2026-12-31 | `regression_m1_a2_2026-12-31.txt` |
| mode 0, target 0 | PASS | 122 | 0 | 654347 | 755 of 755 | 2026-12-29 | `regression_m0_2026-12-29.txt` |
| mode 0, target 1 | PASS | 166 | 0 | 737991 | 755 of 755 | 2026-12-29 | `regression_m0_a1_2026-12-29.txt` |
| mode 0, target 2 | PASS | 174 | 0 | 734934 | 755 of 755 | 2026-12-31 | `regression_m0_a2_2026-12-31.txt` |

Tests of earlier defects and structure checks: 432 of 432 passed over the nine builds. Runs not evidenced: 0.

### 10.2 Failing tests

None: no test failed in the last regression.

---

## 11. Coverage and assertion status

| Item | Status | Source |
|---|---|---|
| Functional coverage | Every bin of every build is hit | regression logs |
| Line coverage | 98.8 %, by module | `COVERAGE_REPORT_2026-12-31.md` |
| Expression coverage | 92.7 %, by module | same |
| Toggle coverage | 83.0 %, by module | same |
| Assertions and checkers | No violation in the final regression | regression logs |
| Fault injection | Value 1: 94.4 % of permanent faults are safe or seen; value 2: 0.11 % of permanent faults are residual in the logic with the mechanisms | `safety/FAULT_INJECTION_REPORT_2026-12-29.md`, `safety/RTL_CHANGE_REC22_REC23_2026-12-31.md` |

Code coverage is measured for mode 2, target 2 and two configurations only, on the RTL of specification 1.8. The decision on this level is open: no engineer has recorded one.

---

## 12. Known gaps and inconsistencies

### 12.1 Inconsistencies between files

None found in the documents that changed on 2026-12-29 and 2026-12-31. A comparison of all files was not made

### 12.2 Gaps of the method

| # | Gap | Effect |
|---|---|---|
| G1 | No vendor flash model and no real flash | A wrong reading of the flash protocol can stay hidden |
| G2 | Code coverage was measured for one build (mode 2, target 2) and two configurations | Untested lines of the other builds are not listed |
| G3 | No gate-level simulation | Differences between RTL and netlist stay hidden |
| G4 | No property proof | Rare cases outside the random tests stay hidden |
| G5 | No CDC or RDC tool run | A crossing that the manual review missed stays hidden |
| G6 | `axi_checker` and `apb_checker` were not qualified with a fault | A dead rule in them would not be noticed |
| G7 | The runner does not fail when a checker was never active | It must be read from the summary |
| G8 | Some tests of earlier defects (15 of 40) have fewer than five checks, because each looks at one defect only | The wider behaviour depends on the TEST-0xx suite |

---

## 13. Risks, open questions and recommendations

| Item | Risk, question or recommendation | Options | Owner |
|---|---|---|---|
| Vendor flash model | Highest risk: the flash model is self-written | Choose a part number and use the vendor model, or accept the risk until SoC integration | Engineer |
| Code coverage | Decide the target and the candidate exclusions | Approve, or ask for more tests | Engineer |
| Fault campaign | Decide if the measured coverage replaces the assumed values of the FMEDA | Accept, or repeat with a gate-level tool and foundry rates | Safety engineer |
| CDC and RDC | Run a tool before tape-out | - | SoC project |
| Formal | Prove the FIFO pointers, AXI ordering and role exclusion | - | Verification engineer |
| Checker qualification | Inject faults for each rule of the two bus checkers | - | Verification engineer |

---

## 14. Approval

| Issue | Version | Reviewer (name, role) | Date | Disposition | Comments |
|---|---|---|---|---|---|
| as-built | 1.2 | Open | Open | Open | The approval of 2026-12-29 is for the earlier test results, not for this document. Test sources and waveforms are not reviewed yet. |

---

## Appendix A - Reproduction

```powershell
sh verification/tests/run_req_tests.sh -m 2 -a 2
```

```powershell
sh verification/tests/run_bug_tests.sh -m 2 -a 2
```

```powershell
sh verification/tests/run_waves.sh
```

Repeat the first two commands with `-m` 0 to 2 and `-a` 0 to 2 for all nine builds.
