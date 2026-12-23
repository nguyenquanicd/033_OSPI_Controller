# Lint and rule check of m_ospi, 2026-12-24

No waiver file exists. Every remaining message is listed here with its reason.

## Verilator 5.x (`-Wall`, `VLSIT_SYNTHESIS`, `rtl/filelist.f`)

| Build | Errors | PINCONNECTEMPTY | UNUSEDSIGNAL |
|---|---|---|---|
| `PARA_SPI_MODE = 2` | 0 | 22 | 20 |
| `PARA_SPI_MODE = 1` | 0 | 22 | 25 |
| `PARA_SPI_MODE = 0` | 0 | 22 | 25 |

There is no width, latch, multiple-driver or combinational-loop warning.

| Group | Reason it stays |
|---|---|
| PINCONNECTEMPTY, 22 | Unused outputs of the shared FIFO, event and mailbox modules, connected as `()` on purpose |
| UNUSEDSIGNAL, AXI, 14 | Write address, write data and attribute inputs. The AXI4 port list needs them; the window is read-only and ignores attributes |
| UNUSEDSIGNAL, generated CSR, 2 | `i_apb_pprot` bits and `w_rd_ack_fall`; the file is generated and must not be edited |
| UNUSEDSIGNAL, bus slices, 4 | Target data inputs 1 to 3 (one-lane target), fields of the XIP bundle that the serial side does not need, shift-register bits above the output byte, bit 0 of the rounded 8D byte span |
| UNUSEDSIGNAL, builds 0 and 1 only | Scan and strobe inputs of the controller core and upper lanes, whose logic is not built |

## VLSIT rule check (`vlsit_rtl_check.py check .` in `rtl/`)

**Not clean: 58 errors, 48 warnings.** The QSPI origin gives 84 errors with the same checker. The new blocks `m_ospi_ctrl_core`, `m_ospi_ddr_engine` and `m_ospi_dqs_capture` have no error.

| Rule | Count | Where | Reason it is still open |
|---|---|---|---|
| COM-13 | 44 | `xip_rsp_pack` 19, `axi_xip` 11, `xip_serial` 5, `arbiter`, `controller_engine`, `indirect` 3 each | One register is written by separate `if` statements of one process. Inherited code on the 600 MHz paths; merging the statements changes the logic depth and needs a new timing and regression round |
| P14 | 8 | `m_ospi.sv` | `$error` in the parameter range checks at elaboration. It creates no logic. Without it an illegal parameter would build silently |
| R-019 | 5 | `controller_engine` | Three-way `if`/`else if` chains, inherited; same reason as COM-13 |
| NAM-TBL | 1 | `target_engine:139` | The checker takes an input port used as an index for a register; false finding |
| PAR-03 | 29 warnings | Six files | Small literals such as bit counts and beat indexes |
| CMT-01 | 18 warnings | 15 in the generated CSR | Comment style of declarations |
| NAM-08 | 1 warning | `controller_engine` | Abbreviation of a signal name |

COM-13 and R-019 can be fixed; they are open work, not accepted exceptions.
