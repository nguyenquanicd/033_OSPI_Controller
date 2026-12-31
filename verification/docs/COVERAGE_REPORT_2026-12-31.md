# OSPI Controller - Code coverage report, 2026-12-31

| Field | Value |
|---|---|
| Design and revision | `m_ospi`, RTL of REC-22 and REC-23; digest of the RTL file hashes `d60ea25106d59864`; design specification 1.8 |
| Campaign and scope | Verilator 5.055; `PARA_SPI_MODE = 2`, `PARA_ASIL_TARGET = 2`; configurations `def` and `wide`; TEST-001 to TEST-021 and TEST-023 to TEST-032, 43 runs for each configuration |
| Decision | Pending. No coverage target is approved, and no exclusion is approved. |

The shared cells, the shared FIFO of `001_AsyncGrayFIFO` and the bench are not measured. The other eight builds and the tests of earlier defects are not in this measurement.

## Calculation method

- A point is one line block, one term of an expression or one direction of one signal bit. Its identity is type, module, file, line, column and text.
- "Module" counts a point once and it is hit when any instance hits it. "Instance" counts it in each instance.
- The hits of the two configurations are merged. A signal of another width adds its own bits.
- Rate = hit / total. A point is hit after one event. No exclusion is applied, so the rates before and after exclusions are the same.

**Start values of the flops.** The rates use runs in which every flop starts at 0. With this start value all runs of `wide` report one checker message at time 0: four chip selects look active before the first reset. The same 43 runs with start value 1 all pass, and they have no other failed check. They are the evidence for the function, but not for the rates: the first reset then toggles each flop once, and this alone raises the toggle rate to 91.1 % and the line rate to 99.2 %. The lower rates below are the meaningful ones. The 43 runs of `def` pass with start value 0.

## Coverage before and after exclusions

| Metric | Scope | Raw hit / raw total | Raw % | Approved excluded hit / total | Adjusted hit / adjusted total | Adjusted % | Target and status | Evidence |
|---|---|---:|---:|---:|---:|---:|---|---|
| Line | Module | 1014 / 1026 | 98.8 | 0 / 0 | 1014 / 1026 | same as raw | No approved target | [Uncovered points](coverage_uncovered_2026-12-31.csv.gz) |
| Expression | Module | 2699 / 2911 | 92.7 | 0 / 0 | 2699 / 2911 | same as raw | No approved target | Same file |
| Toggle | Module | 48245 / 58152 | 83.0 | 0 / 0 | 48245 / 58152 | same as raw | No approved target | Same file |
| Line | Instance | 1195 / 1209 | 98.8 | 0 / 0 | same as raw | same as raw | No approved target | - |
| Expression | Instance | 3048 / 3290 | 92.6 | 0 / 0 | same as raw | same as raw | No approved target | - |
| Toggle | Instance | 57810 / 70064 | 82.5 | 0 / 0 | same as raw | same as raw | No approved target | - |
| Branch, state machine | - | not measured | - | - | - | - | - | This Verilator run reports branches as line points; it has no state machine metric |

Functional coverage is separate. The regression records list the bins of COV-001 to COV-003.

### By module

| Module | Line | Expression | Toggle |
|---|---|---|---|
| `m_ospi` | N/A (0 measured points) | N/A (0 measured points) | 9407 / 10998 (85.5) |
| `m_ospi_apb_decode` | 27 / 27 (100.0) | 27 / 28 (96.4) | 590 / 590 (100.0) |
| `m_ospi_apb_sts` | N/A (0 measured points) | 30 / 32 (93.8) | 272 / 272 (100.0) |
| `m_ospi_arbiter` | 26 / 26 (100.0) | 65 / 65 (100.0) | 1062 / 1366 (77.7) |
| `m_ospi_async_fifo` | 5 / 5 (100.0) | 85 / 85 (100.0) | 490 / 502 (97.6) |
| `m_ospi_axi_xip` | 55 / 55 (100.0) | 90 / 91 (98.9) | 1665 / 2286 (72.8) |
| `m_ospi_bus_code_apb` | 8 / 8 (100.0) | 44 / 46 (95.7) | 474 / 504 (94.0) |
| `m_ospi_bus_code_axi` | 3 / 3 (100.0) | 6 / 6 (100.0) | 322 / 338 (95.3) |
| `m_ospi_capture_dup` | 16 / 17 (94.1) | 44 / 48 (91.7) | 268 / 278 (96.4) |
| `m_ospi_cdc` | N/A (0 measured points) | N/A (0 measured points) | 1418 / 1858 (76.3) |
| `m_ospi_cfg_send` | 8 / 8 (100.0) | 27 / 27 (100.0) | 518 / 518 (100.0) |
| `m_ospi_code_apb` | 9 / 9 (100.0) | 42 / 42 (100.0) | 613 / 718 (85.4) |
| `m_ospi_code_axi` | 3 / 3 (100.0) | 28 / 28 (100.0) | 1038 / 1248 (83.2) |
| `m_ospi_code_serial` | 5 / 5 (100.0) | 65 / 65 (100.0) | 787 / 1002 (78.5) |
| `m_ospi_controller_engine` | 188 / 190 (98.9) | 293 / 296 (99.0) | 1675 / 1858 (90.2) |
| `m_ospi_crc` | 3 / 3 (100.0) | 45 / 204 (22.1) | 614 / 1160 (52.9) |
| `m_ospi_csr_guard` | 22 / 22 (100.0) | 114 / 114 (100.0) | 1553 / 3956 (39.3) |
| `m_ospi_csr_map` | 2 / 3 (66.7) | 3 / 4 (75.0) | 64 / 64 (100.0) |
| `m_ospi_ctrl_core` | N/A (0 measured points) | 39 / 39 (100.0) | 1369 / 1482 (92.4) |
| `m_ospi_dcls_apb` | 1 / 1 (100.0) | 3 / 3 (100.0) | 1870 / 1976 (94.6) |
| `m_ospi_dcls_axi` | N/A (0 measured points) | N/A (0 measured points) | 2574 / 2986 (86.2) |
| `m_ospi_dcls_cmp` | 8 / 8 (100.0) | 23 / 24 (95.8) | 4235 / 4320 (98.0) |
| `m_ospi_dcls_serial` | N/A (0 measured points) | 6 / 6 (100.0) | 1905 / 2318 (82.2) |
| `m_ospi_ddr_engine` | 159 / 164 (97.0) | 285 / 296 (96.3) | 1299 / 1592 (81.6) |
| `m_ospi_dqs_capture` | 14 / 14 (100.0) | 8 / 8 (100.0) | 698 / 704 (99.1) |
| `m_ospi_edc_seq` | 5 / 5 (100.0) | 17 / 17 (100.0) | 144 / 144 (100.0) |
| `m_ospi_eng_route` | 3 / 3 (100.0) | 21 / 21 (100.0) | 46 / 46 (100.0) |
| `m_ospi_err_inj` | 28 / 28 (100.0) | 103 / 104 (99.0) | 369 / 370 (99.7) |
| `m_ospi_event_chk` | 8 / 8 (100.0) | 18 / 18 (100.0) | 96 / 96 (100.0) |
| `m_ospi_event_sync` | N/A (0 measured points) | N/A (0 measured points) | 20 / 20 (100.0) |
| `m_ospi_fault` | 20 / 20 (100.0) | 56 / 56 (100.0) | 218 / 218 (100.0) |
| `m_ospi_fifo_alarm` | 3 / 3 (100.0) | 7 / 7 (100.0) | 20 / 20 (100.0) |
| `m_ospi_fifo_mem` | 10 / 10 (100.0) | 4 / 4 (100.0) | 842 / 842 (100.0) |
| `m_ospi_fifo_ptr_chk` | 11 / 11 (100.0) | 112 / 115 (97.4) | 156 / 162 (96.3) |
| `m_ospi_fifo_strobe` | 5 / 5 (100.0) | 14 / 14 (100.0) | 226 / 226 (100.0) |
| `m_ospi_indirect` | 13 / 13 (100.0) | 35 / 37 (94.6) | 703 / 902 (77.9) |
| `m_ospi_indirect_rsp` | 6 / 6 (100.0) | 9 / 9 (100.0) | 24 / 24 (100.0) |
| `m_ospi_irq` | 3 / 3 (100.0) | 24 / 25 (96.0) | 96 / 100 (96.0) |
| `m_ospi_mailbox` | 12 / 12 (100.0) | 15 / 15 (100.0) | 1802 / 1898 (94.9) |
| `m_ospi_pad_if` | 1 / 1 (100.0) | 5 / 5 (100.0) | 118 / 118 (100.0) |
| `m_ospi_pad_mon` | 6 / 6 (100.0) | 44 / 46 (95.7) | 289 / 290 (99.7) |
| `m_ospi_pin_mux` | 3 / 3 (100.0) | N/A (0 measured points) | 70 / 98 (71.4) |
| `m_ospi_reset_sync` | N/A (0 measured points) | N/A (0 measured points) | 28 / 32 (87.5) |
| `m_ospi_sdr_sampler` | 14 / 14 (100.0) | 10 / 10 (100.0) | 242 / 242 (100.0) |
| `m_ospi_sync_bus` | N/A (0 measured points) | N/A (0 measured points) | 32 / 32 (100.0) |
| `m_ospi_target_engine` | 73 / 75 (97.3) | 156 / 164 (95.1) | 672 / 700 (96.0) |
| `m_ospi_target_tx_head` | 11 / 11 (100.0) | 9 / 9 (100.0) | 218 / 218 (100.0) |
| `m_ospi_tgt_cfg` | 8 / 8 (100.0) | 12 / 12 (100.0) | 68 / 68 (100.0) |
| `m_ospi_tgt_fifo_clock` | N/A (0 measured points) | N/A (0 measured points) | 32 / 36 (88.9) |
| `m_ospi_watchdog` | 12 / 13 (92.3) | 27 / 30 (90.0) | 150 / 174 (86.2) |
| `m_ospi_xip_guard` | 13 / 13 (100.0) | 41 / 41 (100.0) | 90 / 104 (86.5) |
| `m_ospi_xip_rsp_pack` | 32 / 32 (100.0) | 68 / 68 (100.0) | 768 / 784 (98.0) |
| `m_ospi_xip_serial` | 22 / 22 (100.0) | 46 / 47 (97.9) | 822 / 1128 (72.9) |
| `m_vlsit_csr_ospi` | 130 / 130 (100.0) | 474 / 480 (98.8) | 3104 / 4166 (74.5) |

## Uncovered points and exclusion decisions

[coverage_uncovered_2026-12-31.csv.gz](coverage_uncovered_2026-12-31.csv.gz) lists every uncovered point.

### Lines, all 12 points

| Point | Metric | Requirement or clause | Disposition and reason | Evidence and proof limits | Planned test or alternative coverage | Owner | Expiry | Approver, date and decision |
|---|---|---|---|---|---|---|---|---|
| `m_ospi_controller_engine.sv:481`, `m_ospi_ddr_engine.sv:344`, `m_ospi_target_engine.sv:316` | Line | Safe recovery | Candidate exclusion: `default` branches for state values that the design never makes | Read in the RTL; not proven | Lockstep and TEST-025 flip state flops of both engines | Engineer | - | Pending |
| `m_ospi_csr_map.sv:29` | Line | REQ-SAFE-012 | Candidate exclusion: works only with `PARA_ASIL_TARGET = 0` | The condition has this parameter | TEST-009 on the builds of target 0 | Engineer | - | Pending |
| `m_ospi_controller_engine.sv:522`, `m_ospi_ddr_engine.sv:448` | Line | REQ-MODE clock divider | Reachable: a divider above 256 | No test of the suite uses such a divider. A trial run was right, see below | Add one transfer with divider 257 for SDR and 8D | Verification engineer | - | Open |
| `m_ospi_ddr_engine.sv:282`, `:284` (both branches) | Line | 8D transfers | Reachable: carry of the SCLK cycle count, 8D reads or writes of about 255 bytes or more | No 8D test of the suite reaches the carry. A trial run was right, see below | Add 8D commands of 254, 255, 256, 4095 and 4096 bytes. First priority: a wrong carry gives a wrong transfer length | Verification engineer | - | Open |
| `m_ospi_watchdog.sv:80` | Line | REQ-SAFE-006 | Reachable: a limit above 65 536 cycles | The tests use short limits | Add one long limit | Verification engineer | - | Open |
| `m_ospi_target_engine.sv:287` | Line | Target role | Reachable: a prefetched word starts the next frame | - | `TC_TGT_TX_ORDER` does this in the tests of earlier defects | Verification engineer | - | Open, covered outside this measurement |
| `m_ospi_capture_dup.sv:119` | Line | REQ-SAFE-003 | Reachable only with a fault: the second capture is late or missing | - | Add a fault that stops the second capture; the fault campaign injects faults into this block | Verification engineer | - | Open |

**Trial run for the divider and the 8D length.** A copy of TEST-018 ran on 2026-12-29 on the RTL of version 1.6 with target 0; the engines have not changed since, configuration `def`. These cases had no wrong byte: 8D reads of 253 to 258 and 4094 to 4096 bytes from even and odd addresses, 8D programs of 252, 254 and 256 bytes, and divider 257 for an 8D read and an SDR read. The trial as a whole ended with FAIL, because of two mistakes in its stimulus. It first used an odd 8D program, which the design refuses as specified. It then programmed 258 bytes, and the flash model wraps at its page of 256 bytes. The trial is not part of the test suite and is not in the rates above.

The two new modules `m_ospi_fifo_ptr_chk` and `m_ospi_fifo_alarm` have no uncovered line.

### Expressions, 212 points

| Group | Points | Disposition and reason |
|---|---:|---|
| `m_ospi_crc` | 159 | Open. The matrix terms are fixed by the polynomial, so most of them look constant. This is not proven point by point |
| `m_ospi_ddr_engine`, `m_ospi_controller_engine`, `m_ospi_target_engine` | 22 | Reachable, except terms with build parameters. Main cases: illegal settings that arrive together, and the prefetched word |
| `m_vlsit_csr_ospi`, `m_ospi_csr_map`, `m_ospi_apb_sts`, `m_ospi_axi_xip`, `m_ospi_err_inj` | 11 | Candidate exclusion: parameters or tied inputs of this build |
| `m_ospi_bus_code_apb.sv:162` | 2 | Open: a wrong held address in the SETUP cycle |
| `m_ospi_fifo_ptr_chk`, `m_ospi_pad_mon` | 5 | New. Reachable only with a real fault during a self-test of the same check. Open |
| Other modules | 13 | Open |

### Toggles

In `m_ospi_fifo_ptr_chk` the 6 uncovered toggles are bits of a constant, the threshold.

| Group | Disposition and reason |
|---|---|
| `m_ospi_csr_guard` `gen_guard`, unused register bits and read values in `m_vlsit_csr_ospi` | Candidate exclusion: bits without a register behind them |
| Upper address bits in the XIP and command path, lockstep copies of the same bits | Reachable in part: the XIP window is 128 KiB, so the upper bits of an XIP address are fixed. A test with another window would toggle them |
| `m_ospi_crc` `w_sel`, `w_fb` | Open, see expressions |
| Other signals | Open. They were grouped by name, not reviewed one by one |

## Conclusion

The specification tests run nearly all lines of this build. The most important hole of the suite is the 8D transfer of about 255 bytes or more. A trial run found no error there, but the suite still needs a test for it. The rates say nothing about the other builds.

## Related files

| File or path | Purpose |
|---|---|
| [VERIFICATION_REPORT_2026-12-29.md](VERIFICATION_REPORT_2026-12-29.md) | Regression results |
| [coverage_uncovered_2026-12-31.csv.gz](coverage_uncovered_2026-12-31.csv.gz) | Every uncovered point |
| Raw coverage data | Not in the repository because of its size |
