# Lint and rule check of m_ospi, 2026-12-27

RTL of version 1.1 after the hierarchy change of specification 1.5: the logic of the top module moved into child modules. This report replaces [the report of 2026-12-26](LINT_REPORT_2026-12-26.md). No waiver file exists. Every remaining message is listed here with its reason.

## Result

| Check | Before (`790ae82`) | Now |
|---|---|---|
| VLSIT rule check, errors | 106, all HIE-02 | **0** |
| VLSIT rule check, warnings | 50 | 50, the same |
| Verilator, errors in nine builds | 0 | 0 |
| Verilator, warnings | 72 to 89 for each build | 71 to 89, no build has more than before |
| Equivalence of the old and the new RTL | - | **Proven in 27 of 27 builds** |

## Hierarchy change

`m_ospi` now contains only connections and instances. Its logic is in 14 new modules, one clock domain each; the target configuration flops of `m_ospi_tgt_cfg` keep their two resets.

| Group | New modules |
|---|---|
| Always built | `m_ospi_fifo_strobe`, `m_ospi_cfg_send`, `m_ospi_tgt_cfg`, `m_ospi_apb_sts`, `m_ospi_irq`, `m_ospi_csr_map`, `m_ospi_eng_route`, `m_ospi_pad_if` |
| `PARA_ASIL_TARGET` 1 and 2 | `m_ospi_code_apb`, `m_ospi_code_axi`, `m_ospi_code_serial`, `m_ospi_xip_guard` |
| `PARA_ASIL_TARGET` 2 | `m_ospi_bus_code_axi`, `m_ospi_bus_code_apb` |

Seven present modules took over small gates that stood at their ports: `m_ospi_edc_seq`, `m_ospi_fault`, `m_ospi_capture_dup`, `m_ospi_pad_mon`, `m_ospi_dcls_apb`, `m_ospi_dcls_axi`, `m_ospi_axi_xip`. The ports of `m_ospi`, the instance names and the content of the lockstep regions are unchanged.

## Equivalence proof

| Item | Value |
|---|---|
| Reference | `rtl/` of commit `790ae82` |
| Tool | Yosys with the slang plugin, `VLSIT_SYNTHESIS` defined |
| Builds | 27: `PARA_SPI_MODE` 0 to 2, `PARA_ASIL_TARGET` 0 to 2, each with three configurations (default; XIP window 16 MiB; that window with AXI 64/128/16, 16 chip selects and FIFO depth 8) |
| Matching | Each flop bit of the old RTL has one partner of the same name in the new RTL: 5157 to 13 954 bits for each build, none without a partner. The clock and reset of every pair are the same |
| Proof | The input of each flop pair and each output of `m_ospi` is the same function. Up to 17 533 compare points in a build, all proven |
| Check of the method | Three faults were put into a copy of the new RTL: a wrong reset value in `m_ospi_tgt_cfg`, a missing command hold in `m_ospi_cfg_send`, a missing role veto in `m_ospi_irq`. The proof failed for each one |

The proof covers cycle behavior. It does not cover delay (see the synthesis report) or metastability; no synchronizer changed.

## Verilator 5.x (`-Wall`, `VLSIT_SYNTHESIS`, `rtl/filelist.f`)

| Build | Errors | PINCONNECTEMPTY | UNUSEDSIGNAL with `PARA_ASIL_TARGET` 0 | 1 | 2 |
|---|---|---|---|---|---|
| `PARA_SPI_MODE = 2` | 0 | 43 | 40 | 33 | 28 |
| `PARA_SPI_MODE = 1` | 0 | 43 | 46 | 41 | 36 |
| `PARA_SPI_MODE = 0` | 0 | 43 | 46 | 41 | 36 |

There is no width, latch, multiple-driver or combinational-loop warning in any of the nine builds.

| Group | Reason it stays |
|---|---|
| PINCONNECTEMPTY, 43 | Unused outputs of shared modules, connected as `()` on purpose: 20 of the FIFOs, 14 of the word-code blocks, which build either the generator or the checker, and 9 of the lockstep copies, whose pad and capture outputs must not drive anything |
| UNUSEDSIGNAL, `m_ospi_axi_xip`, 14 | Write address, write data and attribute inputs. The AXI4 port list needs them; the window is read-only and ignores attributes |
| UNUSEDSIGNAL, generated CSR, 2 | `i_apb_pprot` bits and `w_rd_ack_fall`; the file is generated and must not be edited |
| UNUSEDSIGNAL, `m_ospi`, 18 with target 0, 6 with target 1, 0 with target 2 | Code inputs, capture controls, pad flops and safety registers; their users are not built with that target |
| UNUSEDSIGNAL, `m_ospi_ctrl_core`, 3 to 8 | Pad, strobe and scan inputs of the lockstep copy, which has no sampler by design; the capture inputs of the main logic when no copy exists |
| UNUSEDSIGNAL, `m_ospi_capture_dup`, 6 in modes 0 and 1 with target 1 or 2 | Strobe, scan and pair inputs of the second strobe capture, which only mode 2 builds |
| UNUSEDSIGNAL, `m_ospi_pad_if`, 2 in modes 0 and 1 | Lanes 4 to 7 of the engine; the build has no such pads |
| UNUSEDSIGNAL, `m_ospi_dcls_axi`, 1 with target 2 | One bit of the configuration bundle that the AXI region does not need |
| UNUSEDSIGNAL, `m_ospi_controller_engine`, `m_ospi_target_engine`, `m_ospi_xip_serial`, 1 each | One-lane target inputs, bundle fields that a block does not need, shift-register bits above the output byte |

## VLSIT rule check (`vlsit_rtl_check.py check .` in `rtl/`)

**0 errors, 50 warnings.** The warnings are those of the RTL before the change; the moved code adds none.

| Rule | Count | Where | Reason it stays |
|---|---|---|---|
| PAR-03 | 29 | Six files | Small literals such as bit counts and beat indexes |
| CMT-01 | 17 | 15 in the generated CSR | Comment style of declarations |
| R-100 | 3 | `m_ospi_fault` | The three fail-stop flops are set and never cleared on purpose: fail-stop ends only with a reset (ERR-012) |
| NAM-08 | 1 | `m_ospi_controller_engine` | Abbreviation of a process label |

No rule finding was waived.
