# Verification report of m_ospi, 2026-12-26

RTL version 1.1 with `PARA_ASIL_TARGET`, Icarus Verilog. The plan is in [VERIFICATION_PLAN.md](VERIFICATION_PLAN.md), the independent models are in [model_register.json](model_register.json). The report of version 1.0 is [VERIFICATION_REPORT_2026-12-24.md](VERIFICATION_REPORT_2026-12-24.md).

## Verdict

- **Specification tests: PASS.** 1446 runs in nine builds, 0 failed, 0 empty coverage bins, no checker violation, no false alarm.
- **Tests of the inherited fixes: PASS.** 429 of 429. `TC_TIMING_600` is not in this count.
- **`TC_TIMING_600`: FAIL in 10 of 27 builds, because of the 15-cell limit; the 600 MHz delay is met in all.** See [the synthesis report](../../syn/SYN_REPORT_2026-12-26.md).
- **Value 0 behaves like version 1.0.** Both ran side by side in 390 runs; all outputs were equal in each of 34 830 932 compared cycles. The version register is the only intended difference.

This is not a sign-off, and no engineer has reviewed the tests yet.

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

The line of every run with its seed is in `regression_m<mode>[_a<value>]_2026-12-26.txt`.

## Tests of the safety mechanisms

| Test | Result it proves |
|---|---|
| TEST-001 to TEST-020 with value 1 and 2 | The functions work as with value 0, and no mechanism raises an alarm without a fault (TEST-022) |
| TEST-021 | Capability, reset values and access of the safety registers |
| TEST-023, 024 | A wrong FIFO word, command, request, configuration copy or completion is refused and reported |
| TEST-025 | Each lockstep region detects a fault in the main logic and in the copy. The pads are released within 12 `i_clk_serial`, 6 `i_clk_apb` and 6 `i_clk_axi` cycles |
| TEST-026 | A fault in one capture or sampler is found; no false alarm over strobe phase and clock ratio |
| TEST-027 | A stalled burst or command ends with an error at its limit |
| TEST-028 | A flip of each writable register bit is found |
| TEST-029 | Wrong bus codes are refused; every read code agrees with an independent model |
| TEST-030 | Pad faults on SCLK, chip select, data and output enable are found |
| TEST-031 | The software self-test reaches each checker, acts once and changes no data |
| TC_DCLS_STRUCT | In the netlist, each lockstep region has one clock and no synchronizer, and each input comes from a flop or a port of that clock |

These tests force single faults at chosen places. They show that each mechanism works. They do not measure the diagnostic coverage used in the FMEDA.

## Before and after

The same bench ran on version 1.0 and on the present RTL. Basic tests must pass on both. Feature tests must fail on version 1.0, which has no such parameter and does not build with it. The random part is reduced, and TEST-023 runs one of its three rounds, because the tool stops a run after 600 s. TEST-009 is not in this list: it reads the version register, which differs on purpose.

| Test | Kind | Baseline | Modified | Expected | Met |
|---|---|---|---|---|---|
| TEST-002_v0 | basic | pass (1 PASS line(s)) | pass (1 PASS line(s)) | baseline pass, modified pass | yes |
| TEST-003_v0 | basic | pass (1 PASS line(s)) | pass (1 PASS line(s)) | baseline pass, modified pass | yes |
| TEST-004_v0 | basic | pass (1 PASS line(s)) | pass (1 PASS line(s)) | baseline pass, modified pass | yes |
| TEST-008_v0 | basic | pass (1 PASS line(s)) | pass (1 PASS line(s)) | baseline pass, modified pass | yes |
| TEST-011_v0 | basic | pass (1 PASS line(s)) | pass (1 PASS line(s)) | baseline pass, modified pass | yes |
| TEST-012_v0 | basic | pass (1 PASS line(s)) | pass (1 PASS line(s)) | baseline pass, modified pass | yes |
| TEST-013_v0 | basic | pass (1 PASS line(s)) | pass (1 PASS line(s)) | baseline pass, modified pass | yes |
| TEST-016_v0 | basic | pass (1 PASS line(s)) | pass (1 PASS line(s)) | baseline pass, modified pass | yes |
| TEST-018_v0 | basic | pass (1 PASS line(s)) | pass (1 PASS line(s)) | baseline pass, modified pass | yes |
| TEST-020_v0 | basic | pass (1 PASS line(s)) | pass (1 PASS line(s)) | baseline pass, modified pass | yes |
| TEST-021_v0 | feature | fail (compile error (exit 2)) | pass (1 PASS line(s)) | baseline fail, modified pass | yes |
| TEST-021_v1 | feature | fail (compile error (exit 2)) | pass (1 PASS line(s)) | baseline fail, modified pass | yes |
| TEST-023_v1 | feature | fail (compile error (exit 2)) | pass (1 PASS line(s)) | baseline fail, modified pass | yes |
| TEST-024_v1 | feature | fail (compile error (exit 2)) | pass (1 PASS line(s)) | baseline fail, modified pass | yes |
| TEST-025_v1 | feature | fail (compile error (exit 2)) | pass (1 PASS line(s)) | baseline fail, modified pass | yes |
| TEST-026_v1 | feature | fail (compile error (exit 2)) | pass (1 PASS line(s)) | baseline fail, modified pass | yes |
| TEST-027_v1 | feature | fail (compile error (exit 2)) | pass (1 PASS line(s)) | baseline fail, modified pass | yes |
| TEST-028_v1 | feature | fail (compile error (exit 2)) | pass (1 PASS line(s)) | baseline fail, modified pass | yes |
| TEST-031_v1 | feature | fail (compile error (exit 2)) | pass (1 PASS line(s)) | baseline fail, modified pass | yes |
| TEST-029_v2 | feature | fail (compile error (exit 2)) | pass (1 PASS line(s)) | baseline fail, modified pass | yes |
| TEST-030_v2 | feature | fail (compile error (exit 2)) | pass (1 PASS line(s)) | baseline fail, modified pass | yes |
RESULT: PASS (21 test(s), 0 expectation(s) not met, simulator iverilog)

## Fault detection of the bench

Five RTL copies, each with one fault, were run before the final regression to test the checkers. Every fault was found:

| Fault | Area |
|---|---|
| XIP always has priority in the arbiter | White-box check of TEST-011 |
| One extra output lane in the target role | Pad role |
| The role select is ignored | Pad role |
| A role change is accepted while busy | Register model |
| Wrong reset value of the clock divider | Register model |

Before the final regression the bench got its own reference model of the register map, the flash content and the pad role, written from the specification. It no longer reads expected values from inside the design. BUG-055 to BUG-058, all in the bench, were found in this round. The last two came from the final regression: TEST-025 failed in two configurations and TEST-027 in one, in each of the three builds that ran with the old version (mode 0 with values 1 and 2, mode 2 with value 2). The RTL followed the specification in all of them. Both tests were corrected and repeated in every build that had used the old version; the regression files show the repeated runs. Modes 0 and 2 with value 0 also ran before that correction. They do not run TEST-025 or TEST-027; TEST-021, their only test in the corrected file, was repeated in all ten runs and passed. The two bugs and BUG-051 to BUG-054 of version 1.0 wait for the decision of an engineer in [the bug report](../../bug_report/vlsit_ospi_controller_verification.md).

## Not covered

- Commercial simulator, code coverage, gate-level simulation, formal property proofs, commercial CDC and RDC tools, sign-off STA.
- Vendor flash model or real flash. The flash model was written for this bench from the format rules of the specification.
- Large-scale fault injection for the diagnostic coverage.
- The clock monitor, the reset monitor and the LBIST: they are outside the IP and belong to the SoC.
- The held APB address of value 2 (`reg_apb_paddr`) has no mechanism; see REC-16 of the safety analysis.
- A design verification specification, test headers with five checks each, and waveforms of the ten priority tests are not written yet.
