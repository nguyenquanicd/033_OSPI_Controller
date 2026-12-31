# OSPI_ASIL_D Safety Manual

For the integrator of this element. The analysis behind it is in the safety specification and the FMEDA workbook.

| Item | Value |
|---|---|
| Version / date | 0.6 / 2026-12-31 |
| Capability | ASIL D |
| Development | Safety Element out of Context (SEooC) |
| Configuration | CFG-4 ASIL D set |
| Result | PASS (estimate, not for sign-off) |
| PMHF of the weakest goal | 0.0187 FIT |
| Share of the item target used as budget | 10.00 % |
| Operating hours | 10000 |
| Multiple-point fault detection interval | NOT STATED |

## 1. Safety goals and safe states

| Goal | Text | ASIL | Status | Safe state | FTTI (ms) |
|---|---|---|---|---|---|
| SG-01 | The IP shall not deliver wrong read data without an indication. | D | assumed | SLVERR or PSLVERR for the transfer, and the alarm active | 10 |
| SG-02 | The IP shall not send an unrequested or altered program or erase command to the flash without an indication. | D | assumed | chip select inactive, outputs off, alarm active | 10 |
| SG-03 | The IP shall not block a bus or a command without an indication. | D | assumed | the transfer ends with an error, alarm active | 10 |

## 2. What the integrator must do

The capability above is valid only when every row is confirmed for the target system.

| ID | Topic | Assumption of Use | How to confirm it | Status |
|---|---|---|---|---|
| AOU-01 | Goals | The integrator confirms SG-01, SG-02 and SG-03, their ASIL and the FTTI of 10 ms against the hazard analysis of the item. | NOT STATED | open |
| AOU-02 | Target role | The SPI target role is not used for a safety function. The role is set before the first transfer and is not changed while the IP is used. | NOT STATED | open |
| AOU-03 | Flash content | Faults of the flash and the board are outside the IP. The SoC or the software checks the image with a CRC or ECC before it uses the data. | NOT STATED | open |
| AOU-04 | SoC MUST BUILD: clock monitor (SM-15) | The IP has no clock monitor. The SoC monitors i_clk_apb, i_clk_axi and i_clk_serial at the clock pins of the IP for stop and for a frequency outside the allowed range. The reference clock is independent of the three clocks. The alarm is raised within 1 ms and goes straight to the SoC fault manager, never through the IP. It covers at least 90 % of the clock faults, and the SoC tests it at each power-up. Without this monitor the integrator must use the score of CFG-3N or CFG-4N. | NOT STATED | open |
| AOU-05 | SoC MUST BUILD: reset monitor (SM-16) | The IP has no reset monitor. The SoC monitors i_rst_n_apb, i_rst_n_axi and i_rst_n_serial and the three synchronised resets, which the IP brings out as observation outputs when PARA_ASIL_TARGET is 1 or 2. A reset that is active without a request, or stays inactive after a request, raises an alarm within 1 ms that does not pass through the IP. It covers at least 90 % of the reset faults, and the SoC tests it at each power-up. Without this monitor the integrator must use the score of CFG-3N or CFG-4N. | NOT STATED | open |
| AOU-06 | SoC MUST BUILD: start-up test (SM-17) | The SoC runs LBIST on the IP at each power-up before the first access, with a stuck-at coverage of at least 90 % and within 100 ms. The software then injects one error into each checker and reads the alarm back (HSR-16). | NOT STATED | open |
| AOU-07 | SoC MUST BUILD: supply and temperature | The SoC monitors the supply and the temperature of the IP. This is not counted in the score, but the lockstep depends on it (DFI-03). | NOT STATED | open |
| AOU-08 | Software | The software reads back the configuration and command registers before it sets the start bit, and it verifies the flash after each program or erase command. | NOT STATED | open |
| AOU-09 | Command time | The software splits long indirect commands and holds RREADY and the clock divider in a range where each command and burst ends before the watchdog limit of 5 ms at most. The largest length with a slow divider takes longer than that. | NOT STATED | open |
| AOU-10 | Bus codes | For PARA_ASIL_TARGET 2 the bus managers generate the codes of address and write data and check the code of the read data (SM-11). | NOT STATED | open |
| AOU-11 | Alarm | The SoC connects both rails of the alarm, treats equal rails as an alarm, and reaches the safe state within the FTTI. | NOT STATED | open |
| AOU-12 | Scan | i_scan_mode is tied to 0 in the mission mode by logic that a single fault cannot switch without an alarm. | NOT STATED | open |
| AOU-13 | Budget | The IP may use 10 % of the item target, and the lifetime is 10 000 operating hours. | NOT STATED | open |

These mechanisms are outside the element, but the result counts them. Without them the element has the result PASS.

| ID | Mechanism to provide | Coverage needed | Detection and reaction (ms) | Assumption of Use |
|---|---|---|---|---|
| SM-15 | External clock monitor | 90.00 % | 2 | AOU-04 |
| SM-16 | External reset monitor | 90.00 % | 2 | AOU-05 |
| SM-17 | External start-up LBIST | 0.00 % | 101 | AOU-06 |

## 3. Alarms and reaction

Collector: u_fault in the IP; SoC fault manager for SM-15 to SM-17. Output: o_safety_alarm_p/n. Reaction: u_fault latches the alarms of SM-01 to SM-14, ends the transfer with an error and releases chip select. The alarms of SM-15, SM-16 and SM-17 go straight to the SoC fault manager and do not pass through the IP.

| ID | Mechanism | Alarm | Detection (ms) | Reaction (ms) | Corrected error visible through |
|---|---|---|---|---|---|
| SM-01 | DQS timeout | SLVERR for XIP, sticky rx_err for indirect reads | 0.001 | 0.01 | - |
| SM-02 | XIP short read check | SLVERR | 0.001 | 0.01 | - |
| SM-03 | Command legality check | sticky fl_err, SLVERR for XIP | 0.001 | 0.01 | - |
| SM-04 | Word EDC with sequence | alm_edc_*, SLVERR or PSLVERR | 0.001 | 0.01 | - |
| SM-05 | Command and configuration CRC | alm_crc_*, command refused | 1.1 | 0.01 | - |
| SM-06 | Serial domain lockstep (DCLS) | alm_dcls_ser, fail-stop: chip select high, outputs off | 0.001 | 0.01 | - |
| SM-07 | Transaction watchdogs | alm_wdt_*, SLVERR | 5 | 0.1 | - |
| SM-09 | CSR shadow copy | alm_csr | 0.001 | 0.01 | - |
| SM-10A | AXI domain lockstep (DCLS) | alm_dcls_axi, SLVERR | 0.001 | 0.01 | - |
| SM-10B | APB domain lockstep (DCLS) | alm_dcls_apb, PSLVERR | 0.001 | 0.01 | - |
| SM-11 | Bus EDC | alm_bus_edc | 0.001 | 0.01 | - |
| SM-12 | Alarm collector with self-test | o_safety_alarm_p/n | 50 | 1 | - |
| SM-13 | Duplicate capture | alm_capture, SLVERR | 0.001 | 0.01 | - |
| SM-14 | Pad output monitor | alm_pad | 0.001 | 0.01 | - |
| SM-15 | External clock monitor | SoC clock alarm, not through the IP | 1 | 1 | - |
| SM-16 | External reset monitor | SoC reset alarm, not through the IP | 1 | 1 | - |
| SM-17 | External start-up LBIST | SoC self-test result | 100 | 1 | - |

## 4. Tests that software runs

| ID | Mechanism | Runs | Longest interval (h) | Error injection | Expected reaction | Return to normal | Guard |
|---|---|---|---|---|---|---|---|
| SM-01 | DQS timeout | - | - | - | - | - | - |
| SM-02 | XIP short read check | - | - | - | - | - | - |
| SM-03 | Command legality check | - | - | - | - | - | - |
| SM-04 | Word EDC with sequence | - | - | ospi_err_inj, bit of edc_tx, edc_rx, edc_xip; second check: the same bit with the second key 0x5AA3 | alm_edc_*, SLVERR or PSLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) |
| SM-05 | Command and configuration CRC | - | - | ospi_err_inj, bit of crc_cmd, crc_req, crc_cfg, crc_ctrl, crc_rsp | alm_crc_*, command refused and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) |
| SM-06 | Serial domain lockstep (DCLS) | - | - | ospi_err_inj, bit of dcls_ser | alm_dcls_ser, fail-stop: chip select high, outputs off and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) |
| SM-07 | Transaction watchdogs | - | - | ospi_err_inj, bit of wdt_axi, wdt_apb | alm_wdt_*, SLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) |
| SM-09 | CSR shadow copy | - | - | ospi_err_inj, bit of csr; second check: the same bit with the second key 0x5AA3 | alm_csr and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) |
| SM-10A | AXI domain lockstep (DCLS) | - | - | ospi_err_inj, bit of dcls_axi | alm_dcls_axi, SLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) |
| SM-10B | APB domain lockstep (DCLS) | - | - | ospi_err_inj, bit of dcls_apb; second check: the same bit with the second key 0x5AA3 | alm_dcls_apb, PSLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) |
| SM-11 | Bus EDC | - | - | ospi_err_inj, bit of bus_edc | alm_bus_edc and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) |
| SM-12 | Alarm collector with self-test | - | - | ospi_err_inj, every bit, one after the other | o_safety_alarm_p/n | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) |
| SM-13 | Duplicate capture | - | - | ospi_err_inj, bit of capture | alm_capture, SLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) |
| SM-14 | Pad output monitor | - | - | ospi_err_inj, bit of pad; second check: the same bit with the second key 0x5AA3 | alm_pad and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) |

For each row with an error injection: bring the element into the state that the guard requires, clear the status, activate the control, wait for the expected reaction, return to normal and check that no alarm is left. Treat a missing reaction as a failure of the mechanism.

## 5. Configurations

| Config | Mechanisms | Result | Area | PMHF (FIT) | Note |
|---|---|---|---|---|---|
| CFG-0 | none | FAIL | 0.00 % | 2.2790 | reference point |
| CFG-1 | SM-01, SM-02, SM-03 | FAIL | 0.00 % | 2.2019 | comparable to PARA_ASIL_TARGET = 0, on the hardware of this build |
| CFG-2 | SM-01, SM-02, SM-03, SM-04, SM-05, SM-07, SM-08, SM-12, SM-15, SM-16, SM-17 | FAIL | 25.55 % | 0.8813 | comparison only; shows what the serial lockstep and the duplicate capture buy |
| CFG-3 | SM-01, SM-02, SM-03, SM-04, SM-05, SM-06, SM-07, SM-08, SM-12, SM-13, SM-15, SM-16, SM-17 | FAIL | 55.00 % | 0.2154 | comparison; PARA_ASIL_TARGET = 1, reported in the other file, with the external monitors and LBIST of the SoC |
| CFG-4 (this manual) | SM-01, SM-02, SM-03, SM-04, SM-05, SM-06, SM-07, SM-09, SM-10A, SM-10B, SM-11, SM-12, SM-13, SM-14, SM-15, SM-16, SM-17 | PASS | 93.06 % | 0.0187 | PARA_ASIL_TARGET = 2, with the external monitors and LBIST of the SoC |
| CFG-3N | SM-01, SM-02, SM-03, SM-04, SM-05, SM-06, SM-07, SM-08, SM-12, SM-13 | FAIL | 55.00 % | 0.2178 | PARA_ASIL_TARGET = 1 when the integrator leaves out SM-15, SM-16 and SM-17 |
| CFG-4N | SM-01, SM-02, SM-03, SM-04, SM-05, SM-06, SM-07, SM-09, SM-10A, SM-10B, SM-11, SM-12, SM-13, SM-14 | PASS | 93.06 % | 0.0211 | PARA_ASIL_TARGET = 2 when the integrator leaves out SM-15, SM-16 and SM-17 |

## 6. Failure modes at the boundary

NOT STATED.

## 7. Failure rate assumptions

| Item | Value and source |
|---|---|
| Method | NOT STATED |
| Technology | NOT STATED |
| Mission profile | NOT STATED |
| Junction temperature (C) | NOT STATED |
| Confidence level | NOT STATED |
| Soft error conditions | NOT STATED |
| Package | NOT STATED |
| Scaling to the target conditions | NOT STATED |
| logic_permanent_per_mgate = 5 FIT | IEC TR 62380 die model for MOS digital logic: 3.4e-6 FIT per transistor-group unit and 1.7 FIT base, 4 million transistors for 1 Mgate, 10 years of process maturity, motor-control mission profile, junction 15 K above ambient, divided by the on-time ratio 0.058: 4.57 FIT per operating hour, rounded up. Coefficients taken second-hand (github.com/evan-rw/IECTR62380), not checked against the standard; profile from TI SLOA294A (assumed) |
| memory_permanent_per_mbit = 1 FIT | engineering assumption; no effect on the result, because the IP has no memory macro (assumed) |
| flop_transient_per_mflop = 400 FIT | AMD UG116 revision 10.22, 45 nm configuration cell: 177 FIT/Mb measured, New York City, neutrons only; doubled for alpha particles (assumed) and rounded up. A flop is taken like this cell (assumed) (assumed) |
| memory_transient_per_mbit = 750 FIT | AMD UG116 revision 10.22, 45 nm block RAM: 370 FIT/Mb measured, New York City, neutrons only; doubled for alpha particles (assumed) and rounded up (assumed) |

The integrator scales the rates when the mission profile, the package or the technology differs.

## 8. Responsibilities

NOT STATED.

Not part of this configuration: SM-08 CSR parity.
