# Verification report of m_ospi, 2026-12-24

Icarus Verilog, RTL after the fixes of BUG-051 and BUG-052. The plan is in [VERIFICATION_PLAN.md](VERIFICATION_PLAN.md).

## Results

| `PARA_SPI_MODE` | Runs | Failed | Checks | Coverage bins hit | AXI read beats | APB transfers | SPI commands | Tests of inherited fixes |
|---|---|---|---|---|---|---|---|---|
| 2 (OSPI) | 136 | 0 | 948548 | 949 of 949 | 18195 | 401011 | 8290 | 46 of 46 |
| 1 (QSPI) | 122 | 0 | 722462 | 875 of 875 | 14170 | 286707 | 5362 | 46 of 46 |
| 0 (SPI) | 117 | 0 | 653842 | 755 of 755 | 11222 | 253681 | 4223 | 46 of 46 |

The protocol and output-eye checkers reported no violation. The line of every run with its seed is in [regression_m2](regression_m2_2026-12-24.txt), [regression_m1](regression_m1_2026-12-24.txt) and [regression_m0](regression_m0_2026-12-24.txt).

## Rerun after the rule-check fixes

The COM-13, R-019, P14 and NAM-TBL fixes changed eight RTL files. All runs were repeated on the changed RTL. Every run line, with its number of checks, is the same as for the first version (commit `ff412b2`), and an equivalence proof covers the changed modules ([lint report](../../lint/LINT_REPORT_2026-12-24.md)). `TC_TOP_PARAM` now expects the unknown-module error that names the illegal parameter instead of the `$error` text.

In the first repeat of `TC_TIMING_600` for mode 2 the ABC program stopped with an error in the XIP configuration while the computer was overloaded, so no result was produced. The complete test passed when it was run again.

The fault detection and strobe delay runs below were made on the first version and were not repeated.

## Rerun after the fixes of BUG-051 and BUG-052

The two reset-domain defects that the QSPI IP had fixed were also in this IP ([RDC report](../../rdc/RDC_REPORT_2026-12-24.md)). The two new tests failed in all three builds before the fix and pass after it:

| Test | Checks |
|---|---|
| `TC_TOP_TGT_LATE_RST` | The target is enabled before the serial reset is released at 48 points of an external frame: no output drive, no RX word, and the next frame is complete |
| `TC_TOP_CMD_ORDER` | A command right after CTRL writes, with a serial period of 2 to 16 times the APB period, and before the serial reset release: always done, never flushed |

`TC_SDC_PERIODS` now also checks the CS-rise margin and the reset false paths. The table above is the full rerun on the fixed RTL. Every run line of the specification tests is the same as before the fix.

## Fault detection of the new blocks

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

TEST-018 and TEST-019 also passed with 7, 15 and 30 ns between SCLK and 8D read data, in the default configuration. The SCLK period there is as short as 6.7 ns. This was a separate run with a changed flash model; it is not part of the regression.

## Changes made to the bench during this round

- TEST-001 had a part with no comparison in the SPI build and light configurations. The bench failed those four runs; the test now runs both of its cases there.
- `TC_WRITE_MODES`, `TC_PHASE_EDGE` and `TC_CS_GLITCH` sent multi-lane commands to the SPI build, which refuses them. They now run only the formats of the build.
- The first summary of the OSPI build counted six coverage bins as empty, because the script cut bin names at a space. The script was corrected and the summary rebuilt from the same logs; all 15 bins of 8D-8D-8D were hit.

## Not covered

Commercial simulator, code coverage, gate-level simulation, formal property proofs, CDC and RDC tools, sign-off STA, and a vendor flash model or real flash. The flash model was written for this bench from the format rules of the specification, so a wrong reading of a vendor datasheet would not be found.
