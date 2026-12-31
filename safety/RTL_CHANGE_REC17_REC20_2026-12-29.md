# RTL change for REC-17 to REC-20 and repeated fault injection, 2026-12-29

Status: the RTL change is complete. Specification 1.7 and the safety analysis 0.5 describe this RTL. The full specification regression passed on 2026-12-31; code coverage on this RTL is still open. Specification 1.8 changed value 2 again: see `RTL_CHANGE_REC22_REC23_2026-12-31.md`. This note is not a safety verdict and not a sign-off.

The change exists only in builds with `PARA_ASIL_TARGET = 2`. `FAULT_INJECTION_REPORT_2026-12-29.md` and the verification and coverage reports describe the RTL before this change.

## What changed

| Item | Change | Alarm bit | Reaction |
| --- | --- | --- | --- |
| REC-17 | `m_ospi_csr_guard` decodes each APB access a second time, builds the expected read data from the register outputs, and compares read data, ready and error. It also holds inverted copies of the command start and of the raw interrupt bits. | 13 | fatal |
| REC-18 | The FIFO strobe module, the status module, the interrupt module and the configuration send module now have a lockstep copy in `m_ospi_dcls_apb`. This replaces the first proposal, which was to move the generator of the TX word code. | 10 | fatal, as before |
| REC-19 | The controller events cross into the APB domain a second time in `u_ctrl_event_sync_dup`. The new module `m_ospi_event_chk` asks that each event has a partner in the other crossing. | 10, shared with the lockstep of the APB domain | not fatal |
| REC-20 | `m_ospi_pad_mon` also checks SCLK, chip select and output enables while the controller is idle. | 17 | fatal |

Limits of the integration:

- The event check needs an APB clock that is not faster than 64 times the serial clock.
- `m_ospi_tgt_cfg` has no lockstep copy.
- The synchronizers are outside the lockstep regions. Each region has one clock.
- The synthesis must keep `u_ctrl_event_sync_dup`; `syn/run_syn.sh` shows the constraint.

## Fault injection, target 2, mode 2

The stimulus set, the fault model and the sample rules are those of `FAULT_INJECTION_REPORT_2026-12-29.md`: recorded stimulus, single stuck-at faults, single flips in flops, a generic library and no layout. All 174 batches are valid. With no fault, the netlist gives the same outputs as the RTL in all six workloads. The mapped netlist has 14 681 flops; it had 13 724 before the change.

The table counts the controller role. It leaves out the target role, which has no mechanism, and the reset synchronizers, which need the reset monitor of the SoC. "Residual" is the share of faults that reach the pins with no alarm and no error response. The ranges are 95 % intervals of the sample.

| Scope | Fault type | Residual before | Residual after |
| --- | --- | --- | --- |
| All logic with the mechanisms | permanent | 1.78 % +- 0.34 | 0.44 % +- 0.19 |
| All logic with the mechanisms | transient | 0.15 % +- 0.09 | 0.09 % +- 0.08 |
| Functional logic alone | permanent | 3.41 % +- 0.66 | 0.78 % +- 0.37 |
| Functional logic alone | transient | 0.26 % +- 0.18 | 0.10 % +- 0.13 |

Permanent faults in the blocks of the four recommendations, residual faults of sampled faults:

| Block | Before | After |
| --- | --- | --- |
| Register block (REC-17) | 44 of 147 | 0 of 140 |
| Top-level glue logic (REC-18, REC-19) | 17 of 83 | 0 of 78 |
| Event crossing (REC-19) | 17 of 60 | 0 of 60 |
| Pin mux (REC-20) | 14 of 60 | 0 of 60 |

In the target-role workload, 6 of 60 permanent faults of the pin mux are still residual, because the target role is not covered.

Residual permanent faults that remain in the controller role: XIP response FIFO 8 of 308, RX FIFO 6 of 281, TX FIFO 2 of 281, code generators 2 of 535, alarm collector 2 of 60, mailboxes 1 of 268. The faults of the FIFOs are mostly in the pointer logic and its synchronizers.

What the result means for ASIL D: the limit of the single-point fault metric is 99 %. The measured share without residual faults is 99.56 % for all logic and 99.22 % for the functional logic alone. The lower end of the second interval is 98.85 %. This sample treats every cell as equal and does not replace the FMEDA. The FMEDA of version 0.4 describes the RTL before the change and does not pass. The FMEDA of version 0.5 describes this RTL: 99.04 % for permanent and 99.58 % for transient faults, counted with the clock monitor, the reset monitor and the LBIST of the SoC. Without them it is 98.68 % for permanent faults and does not pass. Counted over the functional logic alone it is 98.3 %. The failure rates are placeholders, so the result is an estimate.

## Checks run on this RTL

| Check | Result |
| --- | --- |
| Lint, nine builds | 0 errors. Target 1 has 7 more unused-signal warnings, see below |
| Rule check | 0 errors, 50 warnings, the same as before |
| Equivalence with the RTL before the change, targets 0 and 1, modes 0, 1 and 2, with and without XIP | 12 of 12 builds proven |
| Safety tests TEST-008, 025, 028 and 030, target 2, mode 2, two configurations | 8 of 8 runs pass. The three changed tests fail on the RTL before the change |
| Lockstep structure, target 2, modes 0, 1 and 2 | pass: one clock for each region, no synchronizer and no latch inside |
| Specification tests, target 2, modes 0, 1 and 2 | 534 of 534 runs pass, no empty coverage bin, no false alarm |
| Tests of earlier defects, target 2, modes 0, 1 and 2 | 48 of 48 pass in each mode; `TC_AFIFO_PIN` passed after the commit of the shared FIFO was updated, see `verification/docs/VERIFICATION_REPORT_2026-12-29.md` |
| Timing, target 2, modes 0, 1 and 2, three configurations each | 9 of 9 builds pass: at most 1463 ps of 1667 ps and 17 cells for each path |

The 7 new warnings are inputs of `m_ospi_csr_guard` that only the target 2 check uses: `i_pstrb`, `i_prdata`, `i_sts_regs`, `i_cmd_start`, `i_start_we`, `i_start_data`, `i_irq_set`. The port list is the same for both targets, so the inputs stay open inside a target 1 build. They have no effect on the logic.

Not run on this RTL: code coverage.
