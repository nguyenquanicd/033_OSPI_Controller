# Lint and rule check of m_ospi, 2026-12-26

RTL of version 1.1 with `PARA_ASIL_TARGET`. No waiver file exists. Every remaining message is listed here with its reason.

## Verilator 5.x (`-Wall`, `VLSIT_SYNTHESIS`, `rtl/filelist.f`)

| Build | Errors | PINCONNECTEMPTY | UNUSEDSIGNAL with `PARA_ASIL_TARGET` 0 | 1 | 2 |
|---|---|---|---|---|---|
| `PARA_SPI_MODE = 2` | 0 | 43 | 40 | 34 | 29 |
| `PARA_SPI_MODE = 1` | 0 | 43 | 46 | 42 | 37 |
| `PARA_SPI_MODE = 0` | 0 | 43 | 46 | 42 | 37 |

There is no width, latch, multiple-driver or combinational-loop warning in any of the nine builds.

| Group | Reason it stays |
|---|---|
| PINCONNECTEMPTY, 43 | Unused outputs of shared modules, connected as `()` on purpose: 20 of the FIFOs, 14 of the word-code blocks, which build either the generator or the checker, and 9 of the lockstep copies, whose pad and capture outputs must not drive anything |
| UNUSEDSIGNAL, AXI, 14 | Write address, write data and attribute inputs. The AXI4 port list needs them; the window is read-only and ignores attributes |
| UNUSEDSIGNAL, generated CSR, 2 | `i_apb_pprot` bits and `w_rd_ack_fall`; the file is generated and must not be edited |
| UNUSEDSIGNAL, `m_ospi`, target 0 | Code inputs, capture controls, pad flops and safety registers; their users are not built with target 0 |
| UNUSEDSIGNAL, `m_ospi_ctrl_core` | Pad, strobe and scan inputs of the lockstep copy, which has no sampler by design; the capture inputs of the main logic when no copy exists |
| UNUSEDSIGNAL, bus slices | One-lane target inputs, bundle fields that a block does not need, shift-register bits above the output byte |

## VLSIT rule check (`vlsit_rtl_check.py check .` in `rtl/`)

**FAIL: 106 errors, all of rule HIE-02; 50 warnings.**

| Rule | Count | Where | Reason it stays |
|---|---|---|---|
| HIE-02 | 106 errors | `m_ospi.sv` | The rule allows only connections and instances in the top module. The top of version 1.0 already held glue logic (50 findings with the same checker), and the new glue follows that structure. Moving it into child modules changes the hierarchy of the whole IP and was not part of the approved change plan. It is an open item |
| PAR-03 | 29 | Six files | Small literals such as bit counts and beat indexes |
| CMT-01 | 17 | 15 in the generated CSR | Comment style of declarations |
| R-100 | 3 | `m_ospi_fault` | The three fail-stop flops are set and never cleared on purpose: fail-stop ends only with a reset (ERR-012) |
| NAM-08 | 1 | `m_ospi_controller_engine` | Abbreviation of a process label |

No rule finding was waived.
