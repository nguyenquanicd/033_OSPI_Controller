# Verification report of m_ospi, 2026-12-29

RTL of specification version 1.5 (commit `0830774`): the logic of the top module is in child modules, the function is the same as before. Icarus Verilog. The plan is in [VERIFICATION_PLAN.md](VERIFICATION_PLAN.md), the independent models are in [model_register.json](model_register.json). The report of the RTL before the hierarchy change is [VERIFICATION_REPORT_2026-12-26.md](VERIFICATION_REPORT_2026-12-26.md).

## Verdict

- **Specification tests: PASS.** 1446 runs in nine builds, 0 failed, 0 empty coverage bins, no checker violation, no false alarm.
- **Tests of the inherited fixes: PASS.** 429 of 429. `TC_TIMING_600` is not in this count.
- **`TC_TIMING_600`: PASS in 27 of 27 builds**, with 600 MHz and the limit of 17 cells per path. See [the synthesis report](../../syn/SYN_REPORT_2026-12-27.md).
- **Value 0 behaves like version 1.0.** Both ran side by side in 390 runs; all outputs were equal in each of 34 830 932 compared cycles. The version register is the only intended difference.
- **The hierarchy change did not change the function.** The RTL is formally equivalent to commit `790ae82` in 27 of 27 builds, and every count in the table below equals the count of the earlier regression.

This is not a sign-off; see [Engineer review](#engineer-review) and [Not covered](#not-covered).

## Results

| Mode | Value | Runs | Failed | Checks | Coverage bins hit | AXI read beats | APB transfers | SPI commands | Tests of inherited fixes |
|---|---|---|---|---|---|---|---|---|---|
| 2 | 0 | 141 | 0 | 951 171 | 949 of 949 | 17 901 | 403 069 | 8 265 | 47 of 47 |
| 2 | 1 | 185 | 0 | 1 048 458 | 949 of 949 | 20 913 | 475 156 | 10 141 | 48 of 48 |
| 2 | 2 | 189 | 0 | 992 807 | 949 of 949 | 21 767 | 412 375 | 10 259 | 48 of 48 |
| 1 | 0 | 127 | 0 | 722 344 | 875 of 875 | 13 866 | 287 181 | 5 350 | 47 of 47 |
| 1 | 1 | 171 | 0 | 805 586 | 875 of 875 | 16 966 | 349 474 | 6 806 | 48 of 48 |
| 1 | 2 | 175 | 0 | 769 527 | 875 of 875 | 17 789 | 306 256 | 6 876 | 48 of 48 |
| 0 | 0 | 122 | 0 | 654 347 | 755 of 755 | 11 054 | 254 109 | 4 211 | 47 of 47 |
| 0 | 1 | 166 | 0 | 737 991 | 755 of 755 | 14 284 | 316 572 | 5 671 | 48 of 48 |
| 0 | 2 | 170 | 0 | 705 454 | 755 of 755 | 14 821 | 277 830 | 5 771 | 48 of 48 |

The builds ran from 2026-12-28 to 2026-12-29. The line of every run with its seed is in `regression_m<mode>[_a<value>]_2026-12-29.txt`. The commit in these files is `0830774` or `3618289`; the second changed documents only.

## Unchanged from the earlier report

The bench is the same as in [VERIFICATION_REPORT_2026-12-26.md](VERIFICATION_REPORT_2026-12-26.md) (same sha256 in the regression files). The description of the safety tests, the before and after comparison with version 1.0, and the fault detection of the bench are in that report. The before and after comparison and the fault detection were not repeated on this RTL.

## Update: comparison of the held APB address

After the results above, one module of value 2 changed (`m_ospi_bus_code_apb`, commit `06a7d34`). Values 0 and 1 do not contain this module, so their results stay valid. The builds of value 2 were run again:

| Mode | Value | Runs | Failed | Checks | Coverage bins hit | AXI read beats | APB transfers | SPI commands |
|---|---|---|---|---|---|---|---|---|
| 2 | 2 | 189 | 0 | 997 383 | 949 of 949 | 21 767 | 415 303 | 10 259 |
| 1 | 2 | 175 | 0 | 774 103 | 875 of 875 | 17 789 | 309 184 | 6 876 |
| 0 | 2 | 170 | 0 | 710 030 | 755 of 755 | 14 821 | 280 758 | 5 771 |

- Specification tests: PASS, 534 runs, 0 failed, no empty coverage bin, no checker violation, no false alarm. Logs: `regression_m<mode>_a2_2026-12-29_rec16.txt`.
- Tests of the inherited fixes: PASS, 48 of 48 in each mode.
- TEST-029 has new checks for this function. They fail on the RTL before the change and pass on the present RTL.
- Timing: PASS in the nine builds of value 2, see [the synthesis report](../../syn/SYN_REPORT_2026-12-29.md).

Nguyen Quan approved the results of this update on 2026-12-31.

## Update: specification 1.7

Value 2 changed again for REC-17 to REC-20 (commit `532a142`, [description](../../safety/RTL_CHANGE_REC17_REC20_2026-12-29.md)). Values 0 and 1 are formally equivalent to version 1.6, so their results stay valid. The builds of value 2 were run again:

| Mode | Value | Runs | Failed | Checks | Coverage bins hit | AXI read beats | APB transfers | SPI commands |
|---|---|---|---|---|---|---|---|---|
| 2 | 2 | 189 | 0 | 1 008 705 | 949 of 949 | 22 209 | 423 118 | 10 423 |
| 1 | 2 | 175 | 0 | 785 425 | 875 of 875 | 18 231 | 316 999 | 7 040 |
| 0 | 2 | 170 | 0 | 721 352 | 755 of 755 | 15 263 | 288 573 | 5 935 |

- Specification tests: PASS, 534 runs, 0 failed, no empty coverage bin, no checker violation, no false alarm. Logs: `regression_m<mode>_a2_2026-12-30.txt`. The computer restarted during the run of mode 2; the 89 finished runs were kept and the other 100 were run after it, with the same RTL, bench and seeds.
- Tests of the inherited fixes: PASS, 48 of 48 in each mode. In the regression run `TC_AFIFO_PIN` failed, because `001_AsyncGrayFIFO` had moved from commit `68f6a48` to `2bac439` with identical RTL files. The pin in `rtl/filelist.f` was updated on 2026-12-31 after `TC_AFIFO_CONTRACT` and the regression had passed; the test then passed in the three modes.
- Timing: PASS in the nine builds of value 2, see [the synthesis report](../../syn/SYN_REPORT_2026-12-30.md).
- Code coverage was not measured on this RTL.

Nguyen Quan approved the results of this update on 2026-12-31.

## Update: specification 1.8

Value 2 changed for REC-22 and REC-23 ([description](../../safety/RTL_CHANGE_REC22_REC23_2026-12-31.md)). Values 0 and 1 are formally equivalent to version 1.7, so their results stay valid. The builds of value 2 were run again with one new test, TEST-032, and more checks in TEST-031:

| Mode | Value | Runs | Failed | Checks | Coverage bins hit | AXI read beats | APB transfers | SPI commands |
|---|---|---|---|---|---|---|---|---|
| 2 | 2 | 193 | 0 | 1 022 287 | 949 of 949 | 22 822 | 433 274 | 10 747 |
| 1 | 2 | 179 | 0 | 799 007 | 875 of 875 | 18 844 | 327 155 | 7 364 |
| 0 | 2 | 174 | 0 | 734 934 | 755 of 755 | 15 876 | 298 729 | 6 259 |

- Specification tests: PASS, 546 runs, 0 failed, no empty coverage bin, no checker violation, no false alarm. Logs: `regression_m<mode>_a2_2026-12-31.txt`.
- Tests of the inherited fixes and structure checks: PASS, 49 of 49 in each mode. New: `TC_FIFO_PTR`.
- Six RTL copies with one dead check or one dead self-test each are found by TEST-031 or TEST-032.
- Timing: PASS in the nine builds of value 2, see [the synthesis report](../../syn/SYN_REPORT_2026-12-31.md).
- Code coverage of mode 2 with value 2 was measured on this RTL: line 98.8 %, expression 92.7 %, toggle 83.0 %, see [the coverage report](COVERAGE_REPORT_2026-12-31.md).

Nguyen Quan approved the results of this update on 2027-01-01.

## Engineer review

| Item | Decision | Engineer | Date |
|---|---|---|---|
| Test results of this report | Approved | Nguyen Quan | 2026-12-29 |
| BUG-051 to BUG-054, RTL defects | Confirmed, `Fix RTL`, closed | Nguyen Quan | 2026-12-29 |
| BUG-055 to BUG-058, bench defects | Confirmed, `Fix setup`, closed | Nguyen Quan | 2026-12-29 |
| Test results of the update for specification 1.6 | Approved | Nguyen Quan | 2026-12-31 |
| Test results of the update for specification 1.7 | Approved | Nguyen Quan | 2026-12-31 |
| Test results of the update for specification 1.8 | Approved | Nguyen Quan | 2027-01-01 |

The approvals are for the results of the four tables. They do not set a code coverage target. A review of each test source is not recorded. The ten [waveforms](../waves/README.md) were made after the approval and have no engineer review. The bugs are in [the bug report](../../bug_report/vlsit_ospi_controller_verification.md).

## Not covered

- Commercial simulator, code coverage of the builds other than mode 2 with value 2 ([report](COVERAGE_REPORT_2026-12-31.md)), gate-level simulation with delays, formal property proofs, commercial CDC and RDC tools, sign-off STA.
- Vendor flash model or real flash. The flash model was written for this bench from the format rules of the specification.
- Fault injection for the diagnostic coverage was done on the netlist, outside this bench: [report](../../safety/FAULT_INJECTION_REPORT_2026-12-29.md).
- The clock monitor, the reset monitor and the LBIST: they are outside the IP and belong to the SoC.
- 8D transfers of 255 bytes and more and a clock divider of 257 have no test in the suite. A trial outside the suite found no error.
- An engineer review of [dv_spec.md](dv_spec.md), of the test sources and of the waveforms.
