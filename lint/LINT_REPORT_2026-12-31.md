# Lint and rule check of m_ospi, 2026-12-31

RTL of specification 1.8 (REC-22 and REC-23). [The report of 2026-12-27](LINT_REPORT_2026-12-27.md) explains the older messages. No waiver file exists.

| Check | Result |
|---|---|
| VLSIT rule check, 55 files | 0 errors, 50 warnings, the same number as before |
| Verilator, nine builds | 0 errors |

| Mode | Value | Errors | Warnings, version 1.7 | Warnings now |
|---|---|---|---|---|
| 2 | 0 | 0 | 83 | 92 |
| 2 | 1 | 0 | 83 | 95 |
| 2 | 2 | 0 | 71 | 77 |
| 1 | 0 | 0 | 89 | 98 |
| 1 | 1 | 0 | 91 | 103 |
| 1 | 2 | 0 | 79 | 85 |
| 0 | 0 | 0 | 89 | 98 |
| 0 | 1 | 0 | 91 | 103 |
| 0 | 2 | 0 | 79 | 85 |

## New warnings and why they stay

| Message | Where | Reason |
|---|---|---|
| PINCONNECTEMPTY, `o_ptr_bad_wr` and `o_ptr_bad_rd`, 4 messages | The two target FIFOs in `m_ospi.sv` | The target FIFOs are built without the pointer check, so these outputs are constant 0. A net without a reader would only move the message to UNUSEDSIGNAL |
| UNUSEDSIGNAL, `i_inject_wr` and `i_inject_rd` | `m_ospi_async_fifo.sv` | Only the pointer check reads these inputs. A FIFO built without the check has the same ports, and its users drive 0 |
| UNUSEDSIGNAL, `w_ptr_bad_apb`, `w_ptr_bad_serial`, `w_ptr_bad_axi` | `m_ospi.sv`, values 0 and 1 | Only the FIFO alarm of value 2 reads them; they are constant 0 in the other builds |
| UNUSEDSIGNAL, `w_inj_pad_idle`, `w_inj_event` | `m_ospi.sv`, value 1 | Requests of the second key. The checks that use them exist with value 2 only, and value 1 refuses this key |
| UNUSEDSIGNAL, `i_inject_rd` | `m_ospi_csr_guard.sv`, value 1 | The read-path check exists with value 2 only |

None of them changes the logic: with values 0 and 1 the RTL is formally equivalent to version 1.7 in the three modes.
