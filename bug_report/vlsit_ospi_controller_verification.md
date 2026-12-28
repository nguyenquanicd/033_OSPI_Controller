# OSPI Controller - Bug Report - verification

| Item | Value |
|---|---|
| Document | `bug_report/vlsit_ospi_controller_verification.md` |
| IP | OSPI Controller |
| Top module and RTL baseline | `m_ospi`, commit `e1cf4f7` with the uncommitted change for `PARA_ASIL_TARGET` |
| Version | 1 |
| Date | 2026-12-26 |
| Author | AI agent, Claude Opus 5.6 |
| Evidence documents | `verification/docs/VERIFICATION_REPORT_2026-12-24.md`, `rdc/RDC_REPORT_2026-12-24.md`, `verification/docs/model_register.json`, `spec/VLSIT_OSPI_CONTROLLER_HDS.md` |

**How to read this report.** It holds the bugs found by the step `verification`. Each bug has one table and appears in no other step report. The overall report in the `spec/` folder lists the bugs of all steps with their history. The author fills the analysis rows, writes `Pending` in `Engineer Confirmation` and leaves `Engineer`, `Date` and `Resolution` empty; only the engineer who decides fills them.

Allowed `Engineer Confirmation` values: `Pending` (author), `Fix RTL`, `Fix SDC`, `Fix setup`, `Update document`, `Waive`, `Need more info`.

Allowed `Classification` values: `RTL defect`, `Specification defect`, `Specification ambiguity`, `Constraint defect`, `Testbench defect`, `Tool or flow issue`, `Not a defect`.

Allowed `Status` values: `Open`, `Fixed - awaiting regression`, `Closed`.

## 1. Index

| Bug ID | Title | Severity | Classification | Proposed action | Engineer Confirmation | Status |
|---|---|---|---|---|---|---|
| BUG-051 | Target joins an external frame that is already running when the serial reset ends | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-052 | A command overtakes the CTRL value it depends on and is flushed | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-053 | AXI request accepted during the internal reset is never answered (OBUG-001) | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-054 | APB transfer that starts during the internal reset hangs or loses a FIFO word (OBUG-002) | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-055 | TEST-031 checks an injected error before the request has reached its checker | Low | Testbench defect | Fix setup | Fix setup | Closed |
| BUG-056 | Pad checker and target host used signals inside the design | Medium | Testbench defect | Fix setup | Fix setup | Closed |
| BUG-057 | TEST-025 expects a cleared lockstep alarm to stay 0 while the two copies still differ | Low | Testbench defect | Fix setup | Fix setup | Closed |
| BUG-058 | TEST-027 sets a watchdog limit that is shorter than a legal XIP read | Low | Testbench defect | Fix setup | Fix setup | Closed |

## 2. Summary

| Item | Count |
|---|---|
| Bugs | 8 |
| Critical | 0 |
| High | 2 |
| Medium | 3 |
| Low | 3 |
| Pending confirmation | 0 |
| Engineer confirmed | 8 |
| Closed | 8 |

## 3. Bugs

BUG-001 to BUG-050 are the numbers of the bugs of 017_QSPI_Controller, whose fixes are part of the inherited RTL. The first number of this IP is therefore BUG-051.

### BUG-051 Target joins an external frame that is already running when the serial reset ends

| Field | Value |
|---|---|
| ID | BUG-051 |
| Title | Target joins an external frame that is already running when the serial reset ends |
| Source ID | `rdc/RDC_REPORT_2026-12-24.md#G-01` |
| Found on | 2026-12-24 |
| Level | block |
| Found by | RDC review, then TC_TOP_TGT_LATE_RST |
| Testcase | TC_TOP_TGT_LATE_RST, all three builds |
| Seed | not random |
| Log | not kept |
| Reproduction | `verification/tests/run_bug_tests.sh -m 2 TC_TOP_TGT_LATE_RST` with the RTL of commit `e4f3878` |
| Symptom | With the target enabled before the serial reset is released inside an external frame, the target drives IO1 and stores a word of a partial frame. |
| Expected | A frame that is running when the reset is released is ignored (specification 7.3, REQ-MODE-011). |
| Root-cause analysis | The enable and frame settings of the target used the APB reset, so the enable was already 1 when the target flops left reset: process `p_ff_tgt_frame_cfg`, `rtl/m_ospi.sv:1030` of commit `e4f3878`. |
| Evidence | `verification/docs/VERIFICATION_REPORT_2026-12-24.md` lines 25 to 30; the test fails before and passes after the fix in all three builds |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | Medium: a corrupt RX word and a driven pad after a late reset release |
| Proposed action | Fix RTL: the target settings use the target reset (`rtl/m_ospi.sv`, commit `e86f1b6`). Test: TC_TOP_TGT_LATE_RST |
| Conclusion | Inherited from 017_QSPI_Controller, where it has the same number. The fix is in the RTL and its test passes. |
| Engineer Confirmation | Fix RTL |
| Engineer | Nguyen Quan |
| Date | 2026-12-29 |
| Resolution | Commit `e86f1b6`. Before: TC_TOP_TGT_LATE_RST fails in all three builds, `verification/docs/VERIFICATION_REPORT_2026-12-24.md`. After: TC_TOP_TGT_LATE_RST passes in all nine builds on commit `0830774`, `verification/docs/VERIFICATION_REPORT_2026-12-29.md`. |
| Status | Closed |

### BUG-052 A command overtakes the CTRL value it depends on and is flushed

| Field | Value |
|---|---|
| ID | BUG-052 |
| Title | A command overtakes the CTRL value it depends on and is flushed |
| Source ID | `rdc/RDC_REPORT_2026-12-24.md#G-02` |
| Found on | 2026-12-24 |
| Level | block |
| Found by | RDC review, then TC_TOP_CMD_ORDER |
| Testcase | TC_TOP_CMD_ORDER, all three builds |
| Seed | not random |
| Log | not kept |
| Reproduction | `verification/tests/run_bug_tests.sh -m 2 TC_TOP_CMD_ORDER` with the RTL of commit `e4f3878` |
| Symptom | A command started right after a write of `ospi_ctrl` ends with `fl_err` instead of `done` when the serial clock is slow or its reset ends late. |
| Expected | A command uses the newest CTRL value (specification 7.3). |
| Root-cause analysis | CTRL and the command cross in two mailboxes without an order between them; the command valid went directly to its mailbox: `rtl/m_ospi.sv:1281` of commit `e4f3878`. |
| Evidence | `verification/docs/VERIFICATION_REPORT_2026-12-24.md` lines 25 to 30; the test fails before and passes after the fix in all three builds |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | Medium: a legal command is refused; software can repeat it |
| Proposed action | Fix RTL: the command waits until the serial domain has acknowledged the newest CTRL value (`rtl/m_ospi.sv`, commit `e86f1b6`). Test: TC_TOP_CMD_ORDER |
| Conclusion | Inherited from 017_QSPI_Controller, where it has the same number. The fix is in the RTL and its test passes. |
| Engineer Confirmation | Fix RTL |
| Engineer | Nguyen Quan |
| Date | 2026-12-29 |
| Resolution | Commit `e86f1b6`. Before: TC_TOP_CMD_ORDER fails in all three builds, `verification/docs/VERIFICATION_REPORT_2026-12-24.md`. After: TC_TOP_CMD_ORDER passes in all nine builds on commit `0830774`, `verification/docs/VERIFICATION_REPORT_2026-12-29.md`. |
| Status | Closed |

### BUG-053 AXI request accepted during the internal reset is never answered (OBUG-001)

| Field | Value |
|---|---|
| ID | BUG-053 |
| Title | AXI request accepted during the internal reset is never answered (OBUG-001) |
| Source ID | `VERIFICATION_REPORT_2026-12-24.md#OBUG-001` |
| Found on | 2026-12-25 |
| Level | block |
| Found by | TC_TOP_AXI_RST |
| Testcase | TC_TOP_AXI_RST, all three builds |
| Seed | not random |
| Log | not kept |
| Reproduction | `verification/tests/run_bug_tests.sh -m 2 TC_TOP_AXI_RST` with the RTL of commit `e86f1b6` |
| Symptom | A read or write request in the first cycles after the reset pin rises gets its handshake but no response. 22 errors in each build. |
| Expected | Every accepted AXI request is answered (AXI4; specification 7.3). |
| Root-cause analysis | Both READY outputs were 1 while the internal reset, which ends some cycles after the pin, was still active: `rtl/m_ospi_axi_xip.sv:256` and `rtl/m_ospi_axi_xip.sv:261` of commit `e86f1b6`. |
| Evidence | `verification/docs/VERIFICATION_REPORT_2026-12-24.md` lines 32 to 46 |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | High: the bus manager hangs |
| Proposed action | Fix RTL: both READY outputs are flops with reset value 0 (`rtl/m_ospi_axi_xip.sv`, commit `81563a8`). Test: TC_TOP_AXI_RST |
| Conclusion | The fix is in the RTL and its test passes in all three builds. |
| Engineer Confirmation | Fix RTL |
| Engineer | Nguyen Quan |
| Date | 2026-12-29 |
| Resolution | Commit `81563a8`. Before: TC_TOP_AXI_RST reports 22 errors in each build, `verification/docs/VERIFICATION_REPORT_2026-12-24.md`. After: TC_TOP_AXI_RST passes in all nine builds on commit `0830774`, `verification/docs/VERIFICATION_REPORT_2026-12-29.md`. |
| Status | Closed |

### BUG-054 APB transfer that starts during the internal reset hangs or loses a FIFO word (OBUG-002)

| Field | Value |
|---|---|
| ID | BUG-054 |
| Title | APB transfer that starts during the internal reset hangs or loses a FIFO word (OBUG-002) |
| Source ID | `VERIFICATION_REPORT_2026-12-24.md#OBUG-002` |
| Found on | 2026-12-25 |
| Level | block |
| Found by | TC_TOP_APB_RST |
| Testcase | TC_TOP_APB_RST, OSPI build |
| Seed | not random |
| Log | not kept |
| Reproduction | `verification/tests/run_bug_tests.sh -m 2 TC_TOP_APB_RST` with the RTL of commit `e86f1b6` |
| Symptom | A register access whose SETUP phase falls into the internal reset never gets PREADY; a FIFO write completes but its word is lost. 9 errors. |
| Expected | Every APB transfer completes and takes effect (APB4; specification 7.3). |
| Root-cause analysis | The CSR block needs a SETUP phase out of reset, and PENABLE was passed on without checking that it was seen: `rtl/m_ospi_apb_decode.sv:67` of commit `e86f1b6`. |
| Evidence | `verification/docs/VERIFICATION_REPORT_2026-12-24.md` lines 32 to 46 |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | High: the bus manager hangs, or data is lost without an error |
| Proposed action | Fix RTL: a flop records the SETUP phase and the access waits for it (`rtl/m_ospi_apb_decode.sv`, commit `81563a8`). Test: TC_TOP_APB_RST |
| Conclusion | The fix is in the RTL and its test passes in all three builds. |
| Engineer Confirmation | Fix RTL |
| Engineer | Nguyen Quan |
| Date | 2026-12-29 |
| Resolution | Commit `81563a8`. Before: TC_TOP_APB_RST reports 9 errors in the OSPI build, `verification/docs/VERIFICATION_REPORT_2026-12-24.md`. After: TC_TOP_APB_RST passes in all nine builds on commit `0830774`, `verification/docs/VERIFICATION_REPORT_2026-12-29.md`. |
| Status | Closed |

### BUG-055 TEST-031 checks an injected error before the request has reached its checker

| Field | Value |
|---|---|
| ID | BUG-055 |
| Title | TEST-031 checks an injected error before the request has reached its checker |
| Source ID | none |
| Found on | 2026-12-26 |
| Level | block |
| Found by | TEST-031 |
| Testcase | TEST-031, configuration min, PARA_ASIL_TARGET 2 |
| Seed | 4 (configuration min) |
| Log | not kept |
| Reproduction | `verification/tests/run_req_tests.sh -m 2 -a 2 -c min -t 31` with the bench before this change |
| Symptom | The test reports a missing alarm for an injected error when the clocks of configuration min are used. |
| Expected | The request crosses into the clock of the checker first (specification 6.8); the test has to wait for that. |
| Root-cause analysis | The bench task read the state right after its APB write and did not wait for the two-stage synchronizer: task `inject`, `verification/tests/tb_ospi_safety.svh:260`. |
| Evidence | The same RTL passes TEST-031 in configuration min with the added wait |
| Classification | Testbench defect |
| Confidence | FACT |
| Severity | Low: false failure, no effect on the design |
| Proposed action | Fix setup: wait 6 cycles of each clock after the request, and state the software wait in the specification. Test: TEST-031 in configuration min |
| Conclusion | The bench was wrong, not the RTL. The wait is in place and the test passes. |
| Engineer Confirmation | Fix setup |
| Engineer | Nguyen Quan |
| Date | 2026-12-29 |
| Resolution | Commit `790ae82`. Clean run: TEST-031 passes in 24 of 24 runs, `verification/docs/regression_m<mode>[_a<value>]_2026-12-29.txt`. |
| Status | Closed |

### BUG-056 Pad checker and target host used signals inside the design

| Field | Value |
|---|---|
| ID | BUG-056 |
| Title | Pad checker and target host used signals inside the design |
| Source ID | none |
| Found on | 2026-12-26 |
| Level | review |
| Found by | Rule check R-321 |
| Testcase | not applicable |
| Seed | not applicable |
| Log | not kept |
| Reproduction | Read the connections of `pad_checker` in the bench of commit `e1cf4f7` |
| Symptom | The expected role and the driver of the pads came from the design itself, so an error of the role logic could move the expectation with it. |
| Expected | A verification model does not read signals inside the design to form an expected value (rule R-321). |
| Root-cause analysis | `pad_checker` was connected to `u_pin_mux.i_role_target` and the two engine output enables: `verification/env/tb_ospi_env.svh:147`. The host task used the internal target clocks: `verification/env/tb_ospi_env.svh:446`. |
| Evidence | With the corrected checker TEST-008 passes on the design in five configurations; a copy that drives a second lane in the target role is reported by SVA-002 in TEST-008 and TEST-016 |
| Classification | Testbench defect |
| Confidence | FACT |
| Severity | Medium: a role defect could stay hidden; none was found with the corrected checker |
| Proposed action | Fix setup: `verification/models/ospi_ref_model.sv` predicts the role from the bus and chip select pins, and the pad checker uses pins only. Test: TEST-008 with faulty copies of the RTL |
| Conclusion | The models are now separate files without RTL and without internal signals. |
| Engineer Confirmation | Fix setup |
| Engineer | Nguyen Quan |
| Date | 2026-12-29 |
| Resolution | Commit `790ae82`. Clean run: TEST-008 passes in 45 of 45 runs, `verification/docs/regression_m<mode>[_a<value>]_2026-12-29.txt`. |
| Status | Closed |

### BUG-057 TEST-025 expects a cleared lockstep alarm to stay 0 while the two copies still differ

| Field | Value |
|---|---|
| ID | BUG-057 |
| Title | TEST-025 expects a cleared lockstep alarm to stay 0 while the two copies still differ |
| Source ID | none |
| Found on | 2026-12-26 |
| Level | block |
| Found by | TEST-025 |
| Testcase | TEST-025, configurations wide and min, PARA_ASIL_TARGET 1 and 2 |
| Seed | 2 (wide), 4 (min) |
| Log | `min.t25.p-1.log:65` of the build with mode 0 and value 1: status after clear = 0x80000100, expected 0x80000000; this log is not in the repository. `verification/docs/regression_m2_a2_2026-12-26.txt` holds the rerun |
| Reproduction | `verification/tests/run_req_tests.sh -m 0 -a 2 -c "wide min" -t 25` with the bench before this change |
| Symptom | After an injected flip of the arbiter state and a clear of `ospi_alm`, the register reads 0x80000100 in place of 0x80000000: bit `dcls_ser` is 1 again. |
| Expected | The bit is set again while the error is present: a hardware set wins over a clear (specification 11.3), and only the reset ends fail-stop (ERR-012). |
| Root-cause analysis | The flip put the main arbiter to idle and its copy stayed active. Fail-stop does not end this difference, so the compare raises the alarm in every cycle until the reset. The test expected the bit to stay 0: task `alarm_clear`, `verification/tests/tb_ospi_safety.svh:49`. |
| Evidence | Probe in configuration wide: alarm of the serial region high from 5089 ns to the reset at 6481 ns, main `reg_active` 0, copy `reg_active` 1 |
| Classification | Testbench defect |
| Confidence | FACT |
| Severity | Low: false failure, no effect on the design |
| Proposed action | Fix setup: after a clear in fail-stop the bit of the region with the injected fault may be 1; every other bit must be 0. State this in the specification. Test: TEST-025 in all configurations |
| Conclusion | The RTL follows the specification. The bench was too strict; the clear itself is still checked by the cases whose fault is removed. |
| Engineer Confirmation | Fix setup |
| Engineer | Nguyen Quan |
| Date | 2026-12-29 |
| Resolution | Commit `790ae82`. Clean run: TEST-025 passes in 24 of 24 runs, `verification/docs/regression_m<mode>[_a<value>]_2026-12-29.txt`. |
| Status | Closed |

### BUG-058 TEST-027 sets a watchdog limit that is shorter than a legal XIP read

| Field | Value |
|---|---|
| ID | BUG-058 |
| Title | TEST-027 sets a watchdog limit that is shorter than a legal XIP read |
| Source ID | none |
| Found on | 2026-12-26 |
| Level | block |
| Found by | TEST-027 |
| Testcase | TEST-027, configuration max, PARA_ASIL_TARGET 1 and 2 |
| Seed | 3 (configuration max) |
| Log | `max.t27.p-1.log:164` of the build with mode 0 and value 1: XIP read inside the limit = 0x2, expected 0x0; this log is not in the repository. `verification/docs/regression_m2_a2_2026-12-26.txt` holds the rerun |
| Reproduction | `verification/tests/run_req_tests.sh -m 0 -a 2 -c max -t 27` with the bench before this change |
| Symptom | An XIP read that should end inside the limit gets SLVERR, and the IP enters fail-stop. |
| Expected | The limit is longer than the longest legal transfer (specification 11.2, step 2). |
| Root-cause analysis | The first limit was fixed at 700 `i_clk_axi` cycles. In this configuration the read takes 168 SCLK cycles of 12 ns, about 1200 `i_clk_axi` cycles of 1.668 ns. The watchdog ended it correctly: task `test_027`, `verification/tests/tb_ospi_safety.svh:190`. |
| Evidence | Probe in configuration max: the burst ended with SLVERR 713 `i_clk_axi` cycles after the request, with the limit at 700 |
| Classification | Testbench defect |
| Confidence | FACT |
| Severity | Low: false failure, no effect on the design |
| Proposed action | Fix setup: calculate the limit from the length of the read and the clock periods. Test: TEST-027 in all configurations |
| Conclusion | The watchdog works as specified. The limit of the bench was too short for this clock set. |
| Engineer Confirmation | Fix setup |
| Engineer | Nguyen Quan |
| Date | 2026-12-29 |
| Resolution | Commit `790ae82`. Clean run: TEST-027 passes in 24 of 24 runs, `verification/docs/regression_m<mode>[_a<value>]_2026-12-29.txt`. |
| Status | Closed |

## 4. Closing rules

- `Fix RTL`: the bug closes when the Resolution names the commit and the run IDs of the test failing before and passing after the fix.
- `Fix SDC`, `Fix setup`: the bug closes when the Resolution names the commit and the run or report that is clean after the change.
- `Update document`: the bug closes when the Resolution names the document and its new revision.
- `Waive`: the bug closes when the Resolution names the waiver ID with its reason, risk and the condition that would reopen it.
- `Need more info`: the bug stays open; the Resolution states the question and to whom it was asked.
