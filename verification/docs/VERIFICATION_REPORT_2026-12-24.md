# Verification report of m_ospi, 2026-12-24

Icarus Verilog, RTL after the fixes of BUG-051, BUG-052, OBUG-001 and OBUG-002 (2026-12-25). The plan is in [VERIFICATION_PLAN.md](VERIFICATION_PLAN.md).

## Results

| `PARA_SPI_MODE` | Runs | Failed | Checks | Coverage bins hit | AXI read beats | APB transfers | SPI commands | Tests of inherited fixes |
|---|---|---|---|---|---|---|---|---|
| 2 (OSPI) | 136 | 0 | 948548 | 949 of 949 | 18195 | 401011 | 8290 | 48 of 48 |
| 1 (QSPI) | 122 | 0 | 722462 | 875 of 875 | 14170 | 286707 | 5362 | 48 of 48 |
| 0 (SPI) | 117 | 0 | 653842 | 755 of 755 | 11222 | 253681 | 4223 | 48 of 48 |

The protocol and output-eye checkers reported no violation. The line of every run with its seed is in [regression_m2](regression_m2_2026-12-24.txt), [regression_m1](regression_m1_2026-12-24.txt) and [regression_m0](regression_m0_2026-12-24.txt).

## Rerun after the rule-check fixes

The COM-13, R-019, P14 and NAM-TBL fixes changed eight RTL files. All runs were repeated on the changed RTL. Every run line, with its number of checks, is the same as for the first version (commit `ff412b2`), and an equivalence proof covers the changed modules ([lint report](../../lint/LINT_REPORT_2026-12-24.md)). `TC_TOP_PARAM` now expects the unknown-module error that names the illegal parameter instead of the `$error` text.

In the first repeat of `TC_TIMING_600` for mode 2 the ABC program stopped with an error in the XIP configuration while the computer was overloaded, so no result was produced. The complete test passed when it was run again.

## Rerun after the fixes of BUG-051 and BUG-052

The two reset-domain defects that the QSPI IP had fixed were also in this IP ([RDC report](../../rdc/RDC_REPORT_2026-12-24.md)). The two new tests failed in all three builds before the fix and pass after it:

| Test | Checks |
|---|---|
| `TC_TOP_TGT_LATE_RST` | The target is enabled before the serial reset is released at 48 points of an external frame: no output drive, no RX word, and the next frame is complete |
| `TC_TOP_CMD_ORDER` | A command right after CTRL writes, with a serial period of 2 to 16 times the APB period, and before the serial reset release: always done, never flushed |

`TC_SDC_PERIODS` now also checks the CS-rise margin and the reset false paths. Every run line of the specification tests is the same as before the fix.

## OBUG-001 and OBUG-002: bus access right after reset

Found and fixed on 2026-12-25. The internal reset of each domain ends some clock cycles after its reset pin rises, and the buses were not held in that time. Commit `e86f1b6` and older have both defects.

| ID | Defect | Fix |
|---|---|---|
| OBUG-001 | `o_axi_arready` and `o_axi_awready` were 1 in reset. A request in that time got a handshake but never a response | Both are flops with reset value 0 and rise when the channel is idle (`m_ospi_axi_xip`) |
| OBUG-002 | An APB transfer whose SETUP phase fell in that time never got PREADY (registers), or completed but a FIFO word was lost | A flop records that SETUP was seen out of reset; if it was missed, the CSR gets it again and PREADY waits (`m_ospi_apb_decode`) |

| Test | Checks | RTL before the fix |
|---|---|---|
| `TC_TOP_AXI_RST` | Reads and writes at clock edges 0 to 7 after the reset release are all answered; both READY outputs are 0 in reset | 22 errors in each build |
| `TC_TOP_APB_RST` | CSR write and read, FIFO write and an unmapped read at edges 0 to 7 complete and take effect; at edge 7 there is no extra wait state | 9 errors in the OSPI build |

Both tests pass in all three builds after the fix. The table at the top is the full rerun. Every run line of the specification tests, with its number of checks, is the same as before the fix. In the SPI build one run (TEST-010, largest configuration) was stopped by the 600 s limit of the script while the computer was overloaded. The same simulation was run again with a longer limit and passed with the same 16512 checks.

## XIP settling time

Measured on 2026-12-25 with the OSPI build, eight clock sets (periods 3.3 to 80 ns) and a synchronizer model that adds up to one cycle. Each value is the smallest tested wait N, in N `i_clk_apb` cycles plus N cycles of the slower of `i_clk_axi` and `i_clk_serial`, from which all 192 reads per point used the new settings.

| Read after | N |
|---|---|
| One write of the XIP profile | 4 |
| Two writes of the XIP profile in a row | 6 |
| One write that enables the controller | 4 |
| Two writes of `ospi_ctrl` in a row | 6 |
| Serial reset released last | 7 |
| AXI reset released last | 10 |

The 12 cycles of specification section 11.2 cover all cases. Tested values of N were 2, 4 to 10 and 12. This was a separate bench; it is not part of the regression.

## Fault detection of the new blocks

Repeated on 2026-12-25 on commit `e86f1b6`, with the same result as on the first version.

Seven RTL copies, each with one fault, ran TEST-017 to TEST-020 in two configurations (the last one TEST-020 only, in the QSPI build). Every fault was found.

| Fault | Found by |
|---|---|
| The two bytes of a strobe pair are swapped | TEST-018, 019, 020 |
| SCLK toggles at the edge of the byte slot | TEST-018 (output eye) |
| No limit on read cycles in flight | TEST-020, in one of two configurations |
| No strobe timeout | TEST-020 |
| First byte of an odd read is kept | TEST-018, 019, 020 |
| Opcode extension accepted with any format | TEST-020 |
| Octal command accepted in the QSPI build | TEST-020 |

## Strobe delay

TEST-018 and TEST-019 also passed with 7, 15 and 30 ns between SCLK and 8D read data, in the default configuration. The SCLK period there is as short as 6.7 ns. This was a separate run with a changed flash model; it is not part of the regression. It was repeated on 2026-12-25 on commit `e86f1b6` and passed again, also with 1 ns.

## Changes made to the bench during this round

- TEST-001 had a part with no comparison in the SPI build and light configurations. The bench failed those four runs; the test now runs both of its cases there.
- `TC_WRITE_MODES`, `TC_PHASE_EDGE` and `TC_CS_GLITCH` sent multi-lane commands to the SPI build, which refuses them. They now run only the formats of the build.
- The first summary of the OSPI build counted six coverage bins as empty, because the script cut bin names at a space. The script was corrected and the summary rebuilt from the same logs; all 15 bins of 8D-8D-8D were hit.

## Not covered

Commercial simulator, code coverage, gate-level simulation, formal property proofs, CDC and RDC tools, sign-off STA, and a vendor flash model or real flash. The flash model was written for this bench from the format rules of the specification, so a wrong reading of a vendor datasheet would not be found.
