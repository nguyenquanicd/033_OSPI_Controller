# RTL change for REC-22 and REC-23 and repeated fault injection, 2026-12-31

Status: the RTL change is complete. Specification 1.8 and the safety analysis 0.6 describe this RTL. The specification regression passed with 546 of 546 runs on 2026-12-31; Nguyen Quan approved the result on 2027-01-01. This note is not a safety verdict and not a sign-off.

The change exists only in builds with `PARA_ASIL_TARGET = 2`. Values 0 and 1 are formally equivalent to version 1.7.

## What changed

| Item | Change | Alarm bit | Reaction |
| --- | --- | --- | --- |
| REC-23 | Each side of the controller TX, controller RX and XIP response FIFO has a second pointer in `m_ospi_fifo_ptr_chk`. It compares the Gray pointer, the stop flag and the level flag. `m_ospi_fifo_alarm` collects the results of one clock domain. | 0, 1, 2, shared with the word check of the FIFO | alarm, no fail-stop |
| REC-22 | A second key, `0x5AA3`, starts the self-test of the checks that share an alarm bit with another check: FIFO pointers, event crossings, register read path and pads in idle. | 0, 1, 2, 10, 13, 17 | alarm, no fail-stop |

Properties and limits of the integration:

- Each pointer check works in one clock. The pointer of the other side comes through a second library synchronizer that stands outside the check, in the FIFO wrapper. The lockstep regions did not change.
- The pointer check needs a rule inside the IP: no side of these FIFOs is used in two consecutive cycles. The bench checks it in every run with value 2.
- The target FIFOs have no pointer check. The target role is outside the safety goals.
- The self-test of the event crossings answers after at most 260 cycles of the APB clock.
- The synthesis must keep each `u_ptr_chk_wr` and `u_ptr_chk_rd`; `syn/run_syn.sh` shows the constraint.

## Fault injection, value 2, mode 2

The method is that of `FAULT_INJECTION_REPORT_2026-12-29.md`: recorded stimulus, single stuck-at faults, single flips in flops, a generic library and no layout. All 174 batches are valid. With no fault, the netlist gives the same outputs as the RTL in all six workloads. The mapped netlist has 14 804 flops; it had 14 681 before the change.

The table counts the controller role. It leaves out the target role and the reset synchronizers, which need the reset monitor of the SoC. "Residual" is the share of faults that reach the pins with no alarm and no error response. The ranges are 95 % intervals of the sample.

| Scope | Fault type | Residual, version 1.7 | Residual now |
| --- | --- | --- | --- |
| All logic with the mechanisms | permanent | 0.44 % +- 0.19 | 0.11 % +- 0.09 |
| All logic with the mechanisms | transient | 0.09 % +- 0.08 | 0.06 % +- 0.05 |
| Functional logic alone | permanent | 0.78 % +- 0.37 | 0.18 % +- 0.18 |
| Functional logic alone | transient | 0.10 % +- 0.13 | 0.05 % +- 0.09 |

Residual permanent faults of sampled faults in the blocks of this change:

| Block | Version 1.7 | Now |
| --- | --- | --- |
| XIP response FIFO | 8 of 308 | 1 of 306 |
| RX FIFO | 6 of 281 | 0 of 279 |
| TX FIFO | 2 of 281 | 0 of 279 |
| Pointer checks | not present | 0 of 60 |

Each campaign draws a new random sample, so other blocks change too, although their RTL is the same: alarm collector 2 of 60 before and 4 of 60 now, mailboxes 1 of 268 and 3 of 266, code generators 2 of 535 and 0 of 531. For flips, the alarm collector had 1 of 100 and has 6 of 100, and the bus code check had none and has 2 of 100. Only the lower numbers of the three FIFOs are an effect of this change. In the target-role workload 6 of 60 permanent faults of the pin mux are still residual.

## Result for ASIL D

This is an FMEDA estimate, not a proof and not a certification.

| Case | Permanent | Transient | Limit 99 % |
| --- | --- | --- | --- |
| Version 1.7, with the SoC part | 99.04 % | 99.58 % | met, margin 0.04 points |
| This RTL, with the SoC part | 99.43 % | 99.71 % | met, margin 0.43 points |
| The same, with the worse of the last two campaigns for blocks that did not change | 99.28 % | 99.54 % | met, margin 0.28 points |
| This RTL, without the SoC part | 99.07 % | 99.71 % | met by this sample only |
| The same, with the worse of the two campaigns | 98.92 % | 99.54 % | **not met** |

- The SoC part is the clock monitor, the reset monitor and the LBIST of section 18.3 of the specification. The last two rows show that the SoC part stays mandatory.
- Counted over the functional logic alone, the permanent value is 98.81 %, below the limit. With 97 % coverage of the lockstep in place of 99 % the value over all goals is 99.13 %; with 95 % it is 98.88 %, below the limit.
- The failure rates are assumptions with a source, because no foundry data will come: the die model of IEC TR 62380 for permanent faults and published 45 nm measurements of AMD for transient faults. The safety specification lists the values. The metric for single-point faults did not move by more than its rounding when the rates were changed by a factor of 5.
- The largest rows left are the glue logic of the top module and the alarm collector with the synchronizers of the fail-stop.

## Checks run on this RTL

| Check | Result |
| --- | --- |
| Lint, nine builds, and rule check | 0 errors, see `lint/LINT_REPORT_2026-12-31.md` |
| Equivalence with version 1.7, values 0 and 1, modes 0, 1 and 2 | 6 of 6 builds proven |
| `TC_FIFO_PTR`: second pointers with two unrelated clocks and random synchronizer delay | pass in five sets of depth and threshold |
| Mutants: one dead pointer check, level check, event check, read-path check or pad check, or one dead check among several behind a bit | 6 of 6 found by TEST-031 or TEST-032 |
| Specification tests, value 2, modes 0, 1 and 2 | 546 of 546 runs pass, no empty coverage bin, no false alarm |
| Tests of earlier defects and structure checks, value 2, modes 0, 1 and 2 | 49 of 49 pass in each mode |
| Code coverage, mode 2, two configurations | line 98.8 %, expression 92.7 %, toggle 83.0 %, see `verification/docs/COVERAGE_REPORT_2026-12-31.md` |
| Timing, value 2, modes 0, 1 and 2, three configurations each | 9 of 9 builds pass: at most 1418 ps of 1667 ps and 17 cells for each path, see `syn/SYN_REPORT_2026-12-31.md` |
