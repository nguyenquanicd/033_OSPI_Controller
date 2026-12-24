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

**PASS: 0 errors, 48 warnings.** The first version had 58 errors. All of them were fixed in the RTL; none was waived.

| Rule | Errors before | Fix |
|---|---|---|
| COM-13 | 44 | Each register now has one selection with its priority written out, in `arbiter`, `axi_xip`, `controller_engine`, `indirect`, `xip_rsp_pack` and `xip_serial` |
| R-019 | 5 | Chains of three conditions in `controller_engine` became `casez` with a `default` |
| P14 | 8 | `$error` in the parameter checks of `m_ospi.sv` was replaced: an illegal value instantiates a module that does not exist, `m_ospi_illegal_para_<name>`, so elaboration stops with an unknown-module error that names the parameter |
| NAM-TBL | 1 | False finding: the checker read a `<=` comparison in `target_engine` as an assignment. The comparison is now written with `>=` |

The checker does not see a default assignment that a later `if` of the same `always_ff` overrides. A separate scan found six such registers (COM-13 as well) in `arbiter`, `controller_engine`, `indirect` and `target_engine`; they are fixed too.

### Proof that the function did not change

The seven changed modules below the top were compared with the first version (commit `ff412b2`) in yosys (`equiv_make`, `equiv_simple`, `equiv_induct`): every compare point is proven.

| Module | Configurations |
|---|---|
| `m_ospi_arbiter`, `m_ospi_indirect`, `m_ospi_xip_serial`, `m_ospi_target_engine` | Default |
| `m_ospi_controller_engine` | `PARA_SPI_MODE` 0, 1 (16 CS) and 2 |
| `m_ospi_axi_xip` | Default; 64-bit address, 128-bit data, 16-bit ID, 16 MiB window |
| `m_ospi_xip_rsp_pack` | 32-bit and 128-bit data |

The proofs of two modules use an invariant, itself proven by induction from reset: in `m_ospi_axi_xip` at most one of `reg_ar_ready`, the three check steps, `reg_err_active` and `reg_rd_active` is high; in `m_ospi_xip_rsp_pack` a valid response implies `reg_active`. `m_ospi.sv` changed only in the parameter checks, which `TC_TOP_PARAM` tests.

### Remaining warnings

| Rule | Count | Where | Reason it stays |
|---|---|---|---|
| PAR-03 | 29 | Six files | Small literals such as bit counts and beat indexes |
| CMT-01 | 18 | 15 in the generated CSR | Comment style of declarations |
| NAM-08 | 1 | `controller_engine` | Abbreviation of a process label |
