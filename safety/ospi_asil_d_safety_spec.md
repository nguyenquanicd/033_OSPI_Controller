# OSPI_ASIL_D Safety Specification

| Item | Value |
|---|---|
| Version / date | 0.1 / 2026-12-25 |
| Target | ASIL D |
| Source specification | 033_OSPI_Controller specification 1.3 and RTL of commit 81563a8 |
| Development | Safety Element out of Context (SEooC) |
| Selected configuration | CFG-4 ASIL D set |
| Result | PASS (estimate), score 94.2 |
| Credited mechanisms at integration | SM-15, SM-16, SM-17 |
| Evidence level | ESTIMATE |
| Diagrams | ospi_asil_d_safety.drawio |
| FMEDA workbook | ospi_asil_d_fmeda.xlsx |

> This document supports an ISO 26262:2018 safety case. It is not a certificate, a confirmation review or a functional safety assessment. Failure rates or coverages are assumptions, so the verdict compares configurations and is not sign-off evidence.

## Tóm tắt tiếng Việt (Vietnamese summary)

**Kết quả (ước tính, chưa phải bằng chứng sign-off):** RTL hiện tại không đạt ASIL B hay ASIL D. Sau khi thêm đủ cơ chế, cấu hình ASIL B (CFG-3) và ASIL D (CFG-4) đều qua các ngưỡng. Báo cáo này xét mục tiêu ASIL D, tức `PARA_ASIL_TARGET` = 2.

**Việc bắt buộc của người tích hợp SoC:** bộ giám sát clock (SM-15), bộ giám sát reset (SM-16) và LBIST khi khởi động (SM-17) **nằm ngoài IP**, nhưng được tính vào điểm của CFG-3 và CFG-4. SoC phải tự làm các phần này theo mục 2. Nếu thiếu, dùng kết quả CFG-3N hoặc CFG-4N, và độ bao phủ của lockstep không còn cơ sở vì một lỗi clock hoặc reset có thể làm sai cả hai bản.

**Lockstep:** có ba vùng, mỗi vùng chỉ một miền clock, không có synchronizer bên trong. Bản phụ nhận ngõ vào trễ 2 chu kỳ. Ngõ ra bản chính được trễ 2 chu kỳ chỉ trên đường so sánh, đường chức năng không bị trễ.

**Kiểm tra khi khởi động:** phần mềm tiêm được một lỗi vào từng bộ kiểm tra mới rồi đọc lại cảnh báo. Việc tiêm lỗi cần khóa mở, chỉ chạy một lần và không đổi giá trị chức năng. Ba cơ chế có sẵn (SM-01 đến SM-03) chưa có đường tiêm lỗi (REC-15).

**Rủi ro chính:**

1. Tỉ lệ lỗi là số giữ chỗ, độ bao phủ lấy từ tài liệu và lập luận. Cần dữ liệu của nhà máy và tiêm lỗi thật.
2. Biên hẹp: nếu chỉ tính logic chức năng, SPFM lỗi vĩnh viễn là 86,1 % cho ASIL B và 98,8 % cho ASIL D, dưới ngưỡng 90 % và 99 % (mục 8).
3. Các cơ chế SM-04 đến SM-14 và tham số `PARA_ASIL_TARGET` chưa có trong RTL.
4. Diện tích tăng khoảng 51 % cho ASIL B và 84 % cho ASIL D.

## 1. Scope and element description

The element is the OSPI controller with `PARA_SPI_MODE` 2 and a 16 MiB XIP window. The target role is excluded (AOU-02).

Parameter `PARA_ASIL_TARGET` selects the set of mechanisms at elaboration. It is a requirement of this document; the RTL does not contain it yet.

| Value | Set | Configuration here |
|---|---|---|
| 0 (default) | no added mechanism, same behaviour as today | CFG-1 |
| 1 | ASIL B set | CFG-3 |
| 2 | ASIL D set | CFG-4 |

Shares, coverages and sizes were fixed before the first score. One later change split the failure of the clock trunk from that of the reset trunk, because the reset monitor cannot see a stopped clock. The hardware for error injection was added later as block u_err_inj.

This file reports target ASIL D, value 2.

This analysis describes the RTL below `m_ospi` (48 files, inventory `m_ospi_rtl_inventory.json`). Blocks, sizes and mechanisms come from the RTL; CFG-1 is the design as built.

| Top parameter | Value |
|---|---|
| PARA_SPI_MODE | 2 |
| PARA_AXI_ADDR_W | 32 |
| PARA_AXI_DATA_W | 32 |
| PARA_AXI_ID_W | 1 |
| PARA_AXI_MAX_BURST | 16 |
| PARA_XIP_BASE_ADDR | 0 |
| PARA_XIP_SIZE_BYTES | 16777216 |
| PARA_NUM_CS | 1 |
| PARA_FIFO_DEPTH | 16 |

| Block | Name | Parent | Function | Gates | Flops | Memory bits | Safety related |
|---|---|---|---|---|---|---|---|
| HOST | SoC bus managers | - | AXI manager of the XIP window, APB manager with the driver software | - | - | - | external |
| FLASH | External serial flash | - | octal, quad or single lane flash; its own faults are outside the IP | - | - | - | external |
| SOCMON | SoC clock, reset, LBIST | - | external clock and reset monitors and LBIST; built by the SoC integrator, NOT in this IP | - | - | - | external |
| SYS | SoC fault manager | - | receives the alarms and brings the SoC to the safe state | - | - | - | external |
| IP | m_ospi | - | OSPI controller with AXI XIP and APB indirect access | - | - | - | yes |
| TOPGLUE | own logic of m_ospi | IP | APB strobes and TX data register, mailbox source control, role and status glue | 1723 | 166 | 0 | yes |
| APBDEC | u_apb_decode | IP | decodes APB into CSR, FIFO and head accesses, builds PRDATA and PSLVERR | 230 | 1 | 0 | yes |
| CSR | u_csr_ospi | IP | configuration, command, status and interrupt registers | 5742 | 283 | 0 | yes |
| IND | u_indirect | IP | snapshot of the indirect command (APB) and completion status (serial) | 1243 | 153 | 0 | yes |
| AXI | u_axi_xip | IP | checks AXI reads, builds the flash read command, drives the R and B channels | 3883 | 260 | 0 | yes |
| PACK | u_xip_rsp_pack | IP | packs FIFO words into AXI beats | 1507 | 127 | 0 | yes |
| XIPSER | u_xip_serial | IP | issues the XIP command, counts the bytes, tags the last and short words | 777 | 58 | 0 | yes |
| ARB | u_arb | IP | gives the engines to XIP or indirect commands | 1539 | 152 | 0 | yes |
| RSTSYNC | u_rst_sync | IP | reset synchronisers with scan bypass, one for each clock domain | 116 | 8 | 0 | yes |
| PINMUX | u_pin_mux | IP | selects controller or target drive values for the IO pads | 64 | 0 | 0 | yes |
| EVT | u_ctrl_event_sync | IP | carries engine error events from serial to APB | 360 | 27 | 0 | yes |
| TXF | u_ctrl_tx_fifo | IP | indirect write data, APB to serial | - | - | - | yes |
| RXF | u_ctrl_rx_fifo | IP | indirect read data, serial to APB | - | - | - | yes |
| CDC | u_cdc | IP | command mailboxes and XIP response FIFO | - | - | - | yes |
| XF | u_xip_rsp_fifo | CDC | XIP read data, serial to AXI | - | - | - | yes |
| TXF_WR | u_afifo_wr | TXF | write pointer, full flag, synchroniser of the read pointer | 527 | 28 | 0 | yes |
| TXF_MEM | u_mem | TXF | flop storage, one-hot read select, read data register | 5428 | 560 | 0 | yes |
| TXF_RD | u_afifo_rd | TXF | read pointer, empty flag, synchroniser of the write pointer | 451 | 26 | 0 | yes |
| TXF_LVL | own logic, level flags | TXF | occupancy and status flags | 303 | 20 | 0 | yes |
| RXF_WR | u_afifo_wr | RXF | write pointer, full flag, synchroniser of the read pointer | 527 | 28 | 0 | yes |
| RXF_MEM | u_mem | RXF | flop storage, one-hot read select, read data register | 5428 | 560 | 0 | yes |
| RXF_RD | u_afifo_rd | RXF | read pointer, empty flag, synchroniser of the write pointer | 451 | 26 | 0 | yes |
| RXF_LVL | own logic, level flags | RXF | occupancy and status flags | 303 | 20 | 0 | yes |
| XF_WR | u_afifo_wr | XF | write pointer, full flag, synchroniser of the read pointer | 527 | 28 | 0 | yes |
| XF_MEM | u_mem | XF | flop storage, one-hot read select, read data register | 6071 | 628 | 0 | yes |
| XF_RD | u_afifo_rd | XF | read pointer, empty flag, synchroniser of the write pointer | 451 | 26 | 0 | yes |
| XF_LVL | own logic, level flags | XF | occupancy and status flags | 473 | 36 | 0 | yes |
| CFGMBX | u_cfg_mailbox_axi | IP | 95-bit configuration bundle, APB to AXI | 1626 | 197 | 0 | yes |
| CTLMBX | u_ctrl_mailbox_serial | IP | enable, role and clock polarity, APB to serial | 154 | 13 | 0 | yes |
| INDMBX | u_indirect_cmd_mailbox | CDC | 147-bit indirect command, APB to serial | 2458 | 301 | 0 | yes |
| XIPMBX | u_xip_req_mailbox | CDC | 191-bit XIP request, AXI to serial | 3162 | 389 | 0 | yes |
| RSPMBX | u_indirect_rsp_mailbox | CDC | completion status, serial to APB | 138 | 11 | 0 | yes |
| CORE | u_ctrl_core | IP | serial engines and data strobe capture | - | - | - | yes |
| COREMUX | own logic of u_ctrl_core | CORE | merges the two engines, SCLK mux | 107 | 0 | 0 | yes |
| SDR | u_controller_engine | CORE | single data rate engine for 1, 2, 4 and 8 lanes | 8418 | 535 | 0 | yes |
| DDR | u_ddr_engine | CORE | octal double data rate engine | 6192 | 465 | 0 | yes |
| DQS | u_dqs_capture | CORE | captures read data with the data strobe | 2015 | 294 | 0 | yes |
| TGT | target role blocks | IP | target engine, TX head, target clocks and target FIFOs | 15941 | 1474 | 0 | no: target (peripheral) role only; the outputs reach the pads and the APB data only while the target role is selected, and that selection is analysed in TOPGLUE and PINMUX (AOU-02) |
| CKTREE | clock and reset distribution | IP | buffers that the layout tool adds; not visible in the RTL | 2600 | 0 | 0 | yes |
| TXF_EDC | EDC bits | TXF | 8 check bits stored with each word | 1120 | 136 | 0 | yes |
| RXF_EDC | EDC bits | RXF | 8 check bits stored with each word | 1120 | 136 | 0 | yes |
| XF_EDC | EDC bits | XF | 8 check bits stored with each word | 1120 | 136 | 0 | yes |
| EDC_APB | u_edc_apb | IP | generates the code of TX words at the APB port, checks RX words | 700 | 12 | 0 | yes |
| EDC_SER | u_edc_serial | IP | checks TX words, generates the code of RX and XIP words | 700 | 12 | 0 | yes |
| EDC_AXI | u_edc_axi | IP | checks XIP words at the AXI side | 350 | 6 | 0 | yes |
| CRC_APB | u_crc_apb | IP | code of the indirect command, configuration and control bundle, periodic refresh | 1650 | 66 | 0 | yes |
| CRC_AXI | u_crc_axi | IP | checks the configuration copy all the time, generates the XIP request code | 1450 | 46 | 0 | yes |
| CRC_SER | u_crc_serial | IP | checks each command before chip select falls | 1450 | 46 | 0 | yes |
| CRC_BITS | CRC bits of the mailboxes | CDC | code bits next to the bundles in the four mailboxes | 860 | 108 | 0 | yes |
| LSS_COPY | u_dcls_ser copy | IP | second copy of ARB, XIPSER, SDR and DDR without the samplers | 16900 | 1200 | 0 | yes |
| LSS_DLY | u_dcls_ser input delay | IP | delays every input of the copy by 2 cycles | 5600 | 930 | 0 | yes |
| LSS_CMP | u_dcls_ser comparator | IP | delays the main outputs by 2 cycles and compares | 1750 | 225 | 0 | yes |
| WDT_AXI | u_wdt_axi | IP | limits the time of an AXI burst, ends it with SLVERR | 450 | 40 | 0 | yes |
| WDT_APB | u_wdt_apb | IP | limits the time of an indirect command and of the AXI watchdog heartbeat | 450 | 40 | 0 | yes |
| CSRPAR | CSR parity | IP | one parity bit for each byte of the registers | 1500 | 36 | 0 | yes |
| CSRSHD | CSR shadow copy | IP | inverted copy of the registers, compared every cycle | 3250 | 283 | 0 | yes |
| LSA_COPY | u_dcls_axi copy | IP | second copy of AXI and PACK | 5390 | 387 | 0 | yes |
| LSA_DLY | u_dcls_axi input delay | IP | delays every input of the copy by 2 cycles | 3720 | 620 | 0 | yes |
| LSA_CMP | u_dcls_axi comparator | IP | delays the main outputs by 2 cycles and compares | 3900 | 515 | 0 | yes |
| LSP_COPY | u_dcls_apb copy | IP | second copy of APBDEC and the APB part of IND | 1450 | 151 | 0 | yes |
| LSP_DLY | u_dcls_apb input delay | IP | delays every input of the copy by 2 cycles | 3480 | 580 | 0 | yes |
| LSP_CMP | u_dcls_apb comparator | IP | delays the main outputs by 2 cycles and compares | 4870 | 640 | 0 | yes |
| BUSEDC | u_bus_edc | IP | checks address and write data codes, generates read data codes | 1200 | 24 | 0 | yes |
| CAP2 | u_capture_dup | CORE | second DQS capture and second SDR sampler, compare of the captured words in serial | 2900 | 370 | 0 | yes |
| PADMON | u_pad_mon | IP | compares SCLK, CS, IO and OE behind the muxes with the engine flops | 400 | 30 | 0 | yes |
| FAULT | u_fault | IP | latches the alarm of each checker, dual-rail alarm output | 800 | 60 | 0 | yes |
| ERRINJ | u_err_inj | IP | key, one-shot error injection for each checker, armed status | 700 | 70 | 0 | yes |

## 2. Assumptions and Assumptions of Use

### Work of the SoC integrator

**The clock monitor, the reset monitor and the start-up LBIST are NOT part of this IP. The score of CFG-3 and CFG-4 counts them. If one is missing, use CFG-3N or CFG-4N instead.**

The numbers of CFG-3N and CFG-4N are only a little lower. That does not make the monitors optional: the FMEDA counts the clock and reset buffers inside the IP, not a failed clock source in the SoC. The 99 % coverage of the lockstep also assumes that one clock or reset fault cannot hit both copies unseen (DFI-01, DFI-02). Without the monitors that assumption has no support.

| What the SoC builds | Signals | Requirement | Reference |
|---|---|---|---|
| Clock monitor (SM-15) | `i_clk_apb`, `i_clk_axi`, `i_clk_serial` at the pins of the IP | stop and wrong frequency, independent reference clock, alarm within 1 ms | AOU-04, HSR-11 |
| Reset monitor (SM-16) | `i_rst_n_apb`, `i_rst_n_axi`, `i_rst_n_serial`, and the three synchronised resets brought out by the IP | unexpected or missing reset, alarm within 1 ms | AOU-05, HSR-12 |
| Start-up LBIST (SM-17) | scan ports of the IP | each power-up, before the first access | AOU-06, HSR-13 |
| Supply and temperature monitor | supply domain of the IP | not in the score, needed by the lockstep | AOU-07 |
| Fault manager | both alarm rails, clock alarm, reset alarm | safe state within the FTTI | AOU-11 |

The clock and reset alarms go straight to the fault manager. A path through the IP would fail together with the clock it reports.

The monitors do not cover the strobe `i_spi_dqs` or the target clock `i_clk_spi_tgt`. A missing strobe is found by SM-01 and SM-13.

### All assumptions

| ID | Topic | Status | Assumption |
|---|---|---|---|
| AOU-01 | Goals | open | The integrator confirms SG-01, SG-02 and SG-03, their ASIL and the FTTI of 10 ms against the hazard analysis of the item. |
| AOU-02 | Target role | open | The SPI target role is not used for a safety function. The role is set before the first transfer and is not changed while the IP is used. |
| AOU-03 | Flash content | open | Faults of the flash and the board are outside the IP. The SoC or the software checks the image with a CRC or ECC before it uses the data. |
| AOU-04 | SoC MUST BUILD: clock monitor (SM-15) | open | The IP has no clock monitor. The SoC monitors i_clk_apb, i_clk_axi and i_clk_serial at the clock pins of the IP for stop and for a frequency outside the allowed range. The reference clock is independent of the three clocks. The alarm is raised within 1 ms and goes straight to the SoC fault manager, never through the IP. It covers at least 90 % of the clock faults, and the SoC tests it at each power-up. Without this monitor the integrator must use the score of CFG-3N or CFG-4N. |
| AOU-05 | SoC MUST BUILD: reset monitor (SM-16) | open | The IP has no reset monitor. The SoC monitors i_rst_n_apb, i_rst_n_axi and i_rst_n_serial and the three synchronised resets, which the IP brings out as observation outputs when PARA_ASIL_TARGET is 1 or 2. A reset that is active without a request, or stays inactive after a request, raises an alarm within 1 ms that does not pass through the IP. It covers at least 90 % of the reset faults, and the SoC tests it at each power-up. Without this monitor the integrator must use the score of CFG-3N or CFG-4N. |
| AOU-06 | SoC MUST BUILD: start-up test (SM-17) | open | The SoC runs LBIST on the IP at each power-up before the first access, with a stuck-at coverage of at least 90 % and within 100 ms. The software then injects one error into each checker and reads the alarm back (HSR-16). |
| AOU-07 | SoC MUST BUILD: supply and temperature | open | The SoC monitors the supply and the temperature of the IP. This is not counted in the score, but the lockstep depends on it (DFI-03). |
| AOU-08 | Software | open | The software reads back the configuration and command registers before it sets the start bit, and it verifies the flash after each program or erase command. |
| AOU-09 | Command time | open | The software splits long indirect commands and holds RREADY and the clock divider in a range where each command and burst ends before the watchdog limit of 5 ms at most. The largest length with a slow divider takes longer than that. |
| AOU-10 | Bus codes | open | For PARA_ASIL_TARGET 2 the bus managers generate the codes of address and write data and check the code of the read data (SM-11). |
| AOU-11 | Alarm | open | The SoC connects both rails of the alarm, treats equal rails as an alarm, and reaches the safe state within the FTTI. |
| AOU-12 | Scan | open | i_scan_mode is tied to 0 in the mission mode by logic that a single fault cannot switch without an alarm. |
| AOU-13 | Budget | open | The IP may use 10 % of the item target, and the lifetime is 10 000 operating hours. |

## 3. Malfunctions

| ID | Function | Guide word | Malfunction | Effect at the element boundary |
|---|---|---|---|---|
| MF-01 | XIP and indirect read | incorrect | Read data is wrong but is reported as good. | the consumer uses wrong code or data |
| MF-02 | XIP and indirect read | other than | Data comes from a wrong address or chip, or in a wrong order or number of beats. | the consumer uses wrong code or data |
| MF-03 | Program and erase | unintended | A command is sent that was not requested, or its opcode, address or data is altered. | flash content is destroyed |
| MF-04 | Transfer completion | no / late | An AXI or APB transfer is not answered, or a command never ends. | the bus manager or the software stalls |
| MF-05 | Status and interrupt | incorrect | Done is reported without success, or an error flag or interrupt is lost. | a failed command is taken as good |

## 4. Safety goals

| ID | Safety goal | ASIL | Status | Safe state | FTTI (ms) | Malfunctions |
|---|---|---|---|---|---|---|
| SG-01 | The IP shall not deliver wrong read data without an indication. | D | assumed | SLVERR or PSLVERR for the transfer, and the alarm active | 10 | MF-01, MF-02, MF-05 |
| SG-02 | The IP shall not send an unrequested or altered program or erase command to the flash without an indication. | D | assumed | chip select inactive, outputs off, alarm active | 10 | MF-03, MF-05 |
| SG-03 | The IP shall not block a bus or a command without an indication. | D | assumed | the transfer ends with an error, alarm active | 10 | MF-04 |

## 5. Safety requirements

### Functional safety requirements (FSR)

| ID | Requirement | ASIL | Parents | Allocated to | Verification |
|---|---|---|---|---|---|
| FSR-01 | Wrong read data shall be detected and indicated within the FTTI. | D | SG-01 | - | - |
| FSR-02 | An altered or unrequested flash command shall be detected before chip select falls, or indicated within the FTTI. | D | SG-02 | - | - |
| FSR-03 | A transfer without end shall be ended with an error and indicated within the FTTI. | D | SG-03 | - | - |
| FSR-04 | Loss of a safety mechanism shall be found before the next drive cycle. | D | SG-01, SG-02, SG-03 | - | - |
| FSR-05 | The SoC shall detect a failed clock or reset of the IP and react without the help of the IP. | D | SG-01, SG-02, SG-03 | - | - |

### Technical safety requirements (TSR)

| ID | Requirement | ASIL | Parents | Allocated to | Verification |
|---|---|---|---|---|---|
| TSR-01 | Each word shall carry a code from the capture to the bus side of the IP. | D | FSR-01 | - | - |
| TSR-02 | Each command and configuration bundle shall carry a code from its register to the engine. | D | FSR-01, FSR-02 | - | - |
| TSR-03 | Control logic shall run in lockstep. Each lockstep shall hold one clock domain, no synchroniser, and only inputs and outputs of the same domain. | D | FSR-01, FSR-02 | - | - |
| TSR-04 | Each bus transfer and each command shall have a time limit below the FTTI. | D | FSR-03 | - | - |
| TSR-05 | Each checker and alarm shall be testable at start-up. | D | FSR-04 | - | - |
| TSR-06 | SoC integration: the clocks and resets of the IP shall be monitored outside the IP, with alarms that do not use the IP. | D | FSR-05 | - | - |
| TSR-07 | PARA_ASIL_TARGET shall select no mechanisms (0), the ASIL B set (1) or the ASIL D set (2) at elaboration. | D | FSR-01, FSR-02, FSR-03 | - | - |

### Hardware safety requirements (HSR)

| ID | Requirement | ASIL | Parents | Allocated to | Verification |
|---|---|---|---|---|---|
| HSR-01 | SM-04 shall be generated before and checked after each FIFO, with a sequence count on both sides that is not sent. | D | TSR-01 | SM-04 | fault injection and directed test |
| HSR-02 | SM-05 shall refuse a command with a wrong code before chip select falls. | D | TSR-02 | SM-05 | fault injection and directed test |
| HSR-03 | SM-06, SM-10A and SM-10B shall feed the copy with inputs delayed by 2 cycles and compare it with main outputs delayed by 2 cycles. The functional outputs shall not be delayed. | D | TSR-03 | SM-06, SM-10A, SM-10B | fault injection and directed test; CDC check that no path from another domain enters a lockstep |
| HSR-04 | A signal from another domain shall enter a lockstep only from a synchroniser or a capture flop of the local domain. Both copies shall use this one value. | D | TSR-03 | SM-06, SM-10A, SM-10B | CDC check and review |
| HSR-05 | Read data shall be captured twice. The copies shall be compared in i_clk_serial only when both are valid. | D | TSR-01 | SM-13 | fault injection and directed test |
| HSR-06 | A burst or command longer than the programmed limit, 5 ms at most, shall end with an error. | D | TSR-04 | SM-07, SM-01 | fault injection and directed test |
| HSR-07 | Each register shall have parity (target 1) or a compared inverted copy (target 2). | D | TSR-02 | SM-08, SM-09 | fault injection and directed test |
| HSR-08 | The bus ports shall carry codes for address and data (target 2). | D | TSR-01, TSR-02 | SM-11 | fault injection and directed test |
| HSR-09 | The pads shall be compared with the engine flops while a command runs (target 2). | D | TSR-02 | SM-14 | fault injection and directed test |
| HSR-10 | Each alarm shall be latched in its own clock domain, cross through its own synchroniser, and leave the IP as a dual-rail signal. | D | TSR-05 | SM-12 | fault injection and directed test |
| HSR-16 | Software shall be able to inject one error before the detector of each added mechanism and to read its alarm back. The injection shall be one shot, need a key, be refused while a transfer runs, and never change a functional value. | D | TSR-05 | SM-12 | fault injection and directed test |
| HSR-11 | EXTERNAL, SoC: monitor i_clk_apb, i_clk_axi and i_clk_serial for stop and wrong frequency with an independent reference. Alarm within 1 ms. | D | TSR-06 | SM-15 | SoC integration review and SoC level test |
| HSR-12 | EXTERNAL, SoC: monitor i_rst_n_apb, i_rst_n_axi, i_rst_n_serial and the three synchronised resets that the IP shall bring out. Alarm within 1 ms. | D | TSR-06 | SM-16 | SoC integration review and SoC level test |
| HSR-13 | EXTERNAL, SoC: run LBIST on the IP at each power-up before the first access. | D | TSR-05 | SM-17 | SoC integration review and SoC level test |
| HSR-14 | The existing checks of command fields and read length shall stay active in every configuration. | D | TSR-02 | SM-02, SM-03 | regression tests of the IP |
| HSR-15 | With PARA_ASIL_TARGET 0 the IP shall behave cycle for cycle like the present RTL. | D | TSR-07 | IP | regression and equivalence check |

## 6. Safety mechanisms

### Lockstep rules

| Lockstep | Clock | Logic inside |
|---|---|---|
| SM-06 | `i_clk_serial` | arbiter, XIP serial block, both engines without the samplers, serial part of `m_ospi_indirect` |
| SM-10A | `i_clk_axi` | `m_ospi_axi_xip`, `m_ospi_xip_rsp_pack` |
| SM-10B | `i_clk_apb` | `m_ospi_apb_decode`, APB part of `m_ospi_indirect` |

1. One clock domain, no synchroniser inside, and only inputs and outputs of that domain.
2. The main copy gets its inputs directly and drives the function without delay.
3. The second copy gets every input 2 cycles later.
4. The comparator delays the main outputs by 2 cycles, so both sides show the same cycle.
5. The reset of the second copy is released 2 cycles later, and the compare starts after that.
6. A word from a FIFO is compared only while its valid flag is set, because the FIFO output can still settle when the FIFO is empty.

Mailboxes, FIFOs, synchronisers, capture logic and pad muxes stay outside. They are covered by SM-04, SM-05, SM-07, SM-13 and SM-14.

SM-15, SM-16 and SM-17 are external; see section 2.

### Start-up test by software

1. Tell the SoC fault manager that a test starts, and check that no alarm is active.
2. Write the key, set one bit of `ERR_INJ`, and start a read that uses the checker.
3. Read the alarm status and both alarm rails within the sum of FDTI and FRTI.
4. Clear the status, run a good transfer, and repeat for the next checker.
5. Lock the injection again. A missing alarm means that the checker is lost.

For SM-06, SM-10A and SM-10B repeat the test for each group of compared signals. The register names are proposals; the CSR map does not contain them yet (OI-08).

| ID | Name | Type | Principle | Alarm | DC RF | DC latent | FDTI + FRTI (ms) | FTTI (ms) | Coverage basis | Confidence |
|---|---|---|---|---|---|---|---|---|---|---|
| SM-01 | DQS timeout | temporal monitoring | Ends an octal DDR read when no strobe arrives for 256 serial cycles after SCLK stopped. | SLVERR for XIP, sticky rx_err for indirect reads | 60.00 % | 60.00 % | 0.011 | 10 | low: sees a missing strobe, not wrong data; a detected fault latches an alarm or error, so it is not latent | assumed |
| SM-02 | XIP short read check | plausibility check | A read that ends with bytes missing is marked, and the burst ends with SLVERR. | SLVERR | 60.00 % | 60.00 % | 0.011 | 10 | low: sees missing bytes before the response FIFO only; a detected fault latches an alarm or error, so it is not latent | assumed |
| SM-03 | Command legality check | plausibility check | An illegal command field is refused before chip select falls. | sticky fl_err, SLVERR for XIP | 10.00 % | 10.00 % | 0.011 | 10 | about 15 of the 147 command bits can become illegal, so 10 %; a detected fault latches an alarm or error, so it is not latent | assumed |
| SM-04 | Word EDC with sequence | information redundancy | CRC-8 over each 32-bit word, its flags and a sequence count that both sides keep. It crosses the FIFO with the word. | alm_edc_*, SLVERR or PSLVERR | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, information redundancy: high; the count finds lost, repeated and swapped words; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-05 | Command and configuration CRC | information redundancy | CRC-16 with each command, configuration and status bundle. Commands are checked before chip select falls; the AXI copy of the configuration is checked all the time and sent again every millisecond. | alm_crc_*, command refused | 99.00 % | 99.00 % | 1.11 | 10 | ISO 26262-5 Annex D, information redundancy: high; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-06 | Serial domain lockstep (DCLS) | hardware redundancy | Second copy of the arbiter, XIP serial block and engines, all in i_clk_serial. Its inputs are 2 cycles late; the main outputs are delayed by 2 cycles only for the compare. | alm_dcls_ser, chip select released | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, hardware redundancy: high; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-07 | Transaction watchdogs | temporal monitoring | Ends an AXI burst or an indirect command that exceeds a programmed time, 5 ms at most. | alm_wdt_*, SLVERR | 90.00 % | 90.00 % | 5.1 | 10 | ISO 26262-5 Annex D, time monitoring: medium; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-08 | CSR parity | information redundancy | One parity bit for each register byte, checked every cycle. | alm_csr_par | 60.00 % | 60.00 % | 0.011 | 10 | ISO 26262-5 Annex D, one-bit redundancy: low; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-09 | CSR shadow copy | information redundancy | Inverted copy of each register, compared every cycle. | alm_csr_shadow | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, block replication: high; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-10A | AXI domain lockstep (DCLS) | hardware redundancy | Second copy of u_axi_xip and u_xip_rsp_pack, all in i_clk_axi, with the same 2 cycle offset. | alm_dcls_axi, SLVERR | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, hardware redundancy: high; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-10B | APB domain lockstep (DCLS) | hardware redundancy | Second copy of u_apb_decode and of the APB part of u_indirect, all in i_clk_apb, with the same 2 cycle offset. | alm_dcls_apb, PSLVERR | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, hardware redundancy: high; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-11 | Bus EDC | information redundancy | Codes on the AXI and APB address and data. The write code is checked behind the CSR access registers; the read code is checked by the bus manager. | alm_bus_edc | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, information redundancy: high; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-12 | Alarm collector with self-test | self-test | Latches every alarm, drives a dual-rail output, and lets software inject one error into each checker at start-up. | o_safety_alarm_p/n | 0.00 % | 90.00 % | 51 | n/a | one injection for each checker and alarm | assumed |
| SM-13 | Duplicate capture | hardware redundancy | Second DQS capture and second SDR sampler. This is not a lockstep: only the words are compared, in i_clk_serial, after both copies report a valid word. | alm_capture, SLVERR | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, hardware redundancy: high; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-14 | Pad output monitor | output monitoring | Compares SCLK, CS, IO and OE behind the muxes with the engine flops while a command runs. | alm_pad | 90.00 % | 90.00 % | 0.011 | 10 | ISO 26262-5 Annex D, monitored outputs: medium here, because it works only while a command runs; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-15 | External clock monitor (at integration, AOU-04) | monitoring (external) | EXTERNAL: built by the SoC integrator, not part of this IP. Checks i_clk_apb, i_clk_axi and i_clk_serial for stop and frequency against an independent clock (AOU-04). | SoC clock alarm, not through the IP | 90.00 % | 90.00 % | 2 | 10 | ISO 26262-5 Annex D, clock monitoring: medium; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-16 | External reset monitor (at integration, AOU-05) | monitoring (external) | EXTERNAL: built by the SoC integrator, not part of this IP. Checks the three reset inputs and the three synchronised resets for an unexpected level (AOU-05). | SoC reset alarm, not through the IP | 90.00 % | 90.00 % | 2 | 10 | ISO 26262-5 Annex D, reset monitoring: medium; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-17 | External start-up LBIST (at integration, AOU-06) | self-test (external) | EXTERNAL: built by the SoC integrator, not part of this IP. Logic self-test of the IP at each power-up before the first access (AOU-06). | SoC self-test result | 0.00 % | 90.00 % | 101 | n/a | stuck-at coverage target of the test insertion | assumed |

> **Note:** Mechanisms under `At integration` are implemented outside this element, by the integrator, and are credited in the metrics, score and verdict. The credit is valid only when the integrator fulfils the named Assumption of Use; `Element alone` shows the result without it. Their hardware, failure rate and area are not in this FMEDA.

| ID | Mechanism at integration | Assumption of Use | Text |
|---|---|---|---|
| SM-15 | External clock monitor | AOU-04 | The IP has no clock monitor. The SoC monitors i_clk_apb, i_clk_axi and i_clk_serial at the clock pins of the IP for stop and for a frequency outside the allowed range. The reference clock is independent of the three clocks. The alarm is raised within 1 ms and goes straight to the SoC fault manager, never through the IP. It covers at least 90 % of the clock faults, and the SoC tests it at each power-up. Without this monitor the integrator must use the score of CFG-3N or CFG-4N. |
| SM-16 | External reset monitor | AOU-05 | The IP has no reset monitor. The SoC monitors i_rst_n_apb, i_rst_n_axi and i_rst_n_serial and the three synchronised resets, which the IP brings out as observation outputs when PARA_ASIL_TARGET is 1 or 2. A reset that is active without a request, or stays inactive after a request, raises an alarm within 1 ms that does not pass through the IP. It covers at least 90 % of the reset faults, and the SoC tests it at each power-up. Without this monitor the integrator must use the score of CFG-3N or CFG-4N. |
| SM-17 | External start-up LBIST | AOU-06 | The SoC runs LBIST on the IP at each power-up before the first access, with a stuck-at coverage of at least 90 % and within 100 ms. The software then injects one error into each checker and reads the alarm back (HSR-16). |

### Error injection for software tests in silicon

Software uses these controls on the real chip to prove that each mechanism still detects an error and that its alarm arrives. Scope `detector`: the error enters before the check. Scope `alarm`: only the alarm is forced, so the detector stays untested.

| ID | Mechanism | State | Scope | Software control | Injected error | Expected reaction | Return to normal | Guard against unintended use | Hardware, evidence or reason |
|---|---|---|---|---|---|---|---|---|---|
| SM-01 | DQS timeout | absent | - | - | - | - | - | - | - |
| SM-02 | XIP short read check | absent | - | - | - | - | - | - | - |
| SM-03 | Command legality check | absent | - | - | - | - | - | - | - |
| SM-04 | Word EDC with sequence | planned | detector | ERR_INJ.edc_apb, edc_ser, edc_axi | inverts one check bit after generation in the chosen direction | alm_edc_*, SLVERR or PSLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ERR_INJ_STAT.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | XOR in the EDC blocks; controls in u_err_inj |
| SM-05 | Command and configuration CRC | planned | detector | ERR_INJ.crc_cmd, crc_cfg, crc_xip | inverts one CRC bit after generation; the command is refused, so chip select stays high | alm_crc_*, command refused and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ERR_INJ_STAT.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | XOR in the CRC blocks; controls in u_err_inj |
| SM-06 | Serial domain lockstep (DCLS) | planned | detector | ERR_INJ.dcls_ser | inverts one comparator input of the chosen signal group | alm_dcls_ser, chip select released and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ERR_INJ_STAT.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | XOR in u_dcls_ser comparator; controls in u_err_inj |
| SM-07 | Transaction watchdogs | planned | detector | ERR_INJ.wdt_axi, wdt_apb | loads a limit of a few cycles for the next transfer | alm_wdt_*, SLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ERR_INJ_STAT.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | mux in the watchdogs; controls in u_err_inj |
| SM-08 | CSR parity | planned | detector | ERR_INJ.csr | inverts one stored parity bit | alm_csr_par and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ERR_INJ_STAT.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | XOR in the CSR parity; controls in u_err_inj |
| SM-09 | CSR shadow copy | planned | detector | ERR_INJ.csr | inverts one bit of the shadow copy at the compare | alm_csr_shadow and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ERR_INJ_STAT.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | XOR in the CSR shadow copy; controls in u_err_inj |
| SM-10A | AXI domain lockstep (DCLS) | planned | detector | ERR_INJ.dcls_axi | inverts one comparator input of the chosen signal group | alm_dcls_axi, SLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ERR_INJ_STAT.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | XOR in u_dcls_axi comparator; controls in u_err_inj |
| SM-10B | APB domain lockstep (DCLS) | planned | detector | ERR_INJ.dcls_apb | inverts one comparator input of the chosen signal group | alm_dcls_apb, PSLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ERR_INJ_STAT.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | XOR in u_dcls_apb comparator; controls in u_err_inj |
| SM-11 | Bus EDC | planned | detector | ERR_INJ.bus_edc | inverts one bit of the received code, and one bit of the read code sent to the bus manager | alm_bus_edc and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ERR_INJ_STAT.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | XOR in u_bus_edc; controls in u_err_inj |
| SM-12 | Alarm collector with self-test | planned | detector | ERR_INJ.all fields, one after the other | an error at each checker, so that each alarm input and both rails are seen | o_safety_alarm_p/n | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ERR_INJ_STAT.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | u_err_inj; controls in u_err_inj |
| SM-13 | Duplicate capture | planned | detector | ERR_INJ.capture | inverts one bit of the second captured word at the compare | alm_capture, SLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ERR_INJ_STAT.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | XOR in u_capture_dup; controls in u_err_inj |
| SM-14 | Pad output monitor | planned | detector | ERR_INJ.pad | inverts one monitored bit at the compare during a test command | alm_pad and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ERR_INJ_STAT.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | XOR in u_pad_mon; controls in u_err_inj |
| SM-15 | External clock monitor | by the integrator | - | - | - | SoC clock alarm, not through the IP | - | - | AOU-04 |
| SM-16 | External reset monitor | by the integrator | - | - | - | SoC reset alarm, not through the IP | - | - | AOU-05 |
| SM-17 | External start-up LBIST | by the integrator | - | - | - | SoC self-test result | - | - | AOU-06 |

Software test sequence, for each row: bring the element into the state that the guard requires, clear the status, activate the control, wait for the expected reaction within FDTI + FRTI, then return to normal and check that no alarm is left. A missing reaction is a failure of the mechanism.

| ID | Activate | Check | Return to normal |
|---|---|---|---|
| SM-04 | ERR_INJ.edc_apb, edc_ser, edc_axi | alm_edc_*, SLVERR or PSLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-05 | ERR_INJ.crc_cmd, crc_cfg, crc_xip | alm_crc_*, command refused and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-06 | ERR_INJ.dcls_ser | alm_dcls_ser, chip select released and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-07 | ERR_INJ.wdt_axi, wdt_apb | alm_wdt_*, SLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-08 | ERR_INJ.csr | alm_csr_par and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-09 | ERR_INJ.csr | alm_csr_shadow and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-10A | ERR_INJ.dcls_axi | alm_dcls_axi, SLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-10B | ERR_INJ.dcls_apb | alm_dcls_apb, PSLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-11 | ERR_INJ.bus_edc | alm_bus_edc and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-12 | ERR_INJ.all fields, one after the other | o_safety_alarm_p/n | the bit clears itself; software clears the status and runs a good transfer |
| SM-13 | ERR_INJ.capture | alm_capture, SLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-14 | ERR_INJ.pad | alm_pad and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |

### Mechanisms found in the RTL

| ID | Name | State in the RTL | Evidence | Note |
|---|---|---|---|---|
| SM-01 | DQS timeout | partial | m_ospi_ddr_engine.sv:555, m_ospi_ddr_engine.sv:570, m_ospi_ddr_engine.sv:571 | octal DDR reads only; an extra strobe edge is not seen |
| SM-02 | XIP short read check | partial | m_ospi_xip_serial.sv:95, m_ospi_xip_serial.sv:111, m_ospi_xip_rsp_pack.sv:100 | no check of data, address or of words lost after the FIFO |
| SM-03 | Command legality check | partial | m_ospi_controller_engine.sv:283, m_ospi_controller_engine.sv:888, m_ospi_ddr_engine.sv:398 | a wrong but legal opcode or address is accepted |
| SM-04 | Word EDC with sequence | absent | - |  |
| SM-05 | Command and configuration CRC | absent | - |  |
| SM-06 | Serial domain lockstep (DCLS) | absent | - |  |
| SM-07 | Transaction watchdogs | absent | - |  |
| SM-08 | CSR parity | absent | - |  |
| SM-09 | CSR shadow copy | absent | - |  |
| SM-10A | AXI domain lockstep (DCLS) | absent | - |  |
| SM-10B | APB domain lockstep (DCLS) | absent | - |  |
| SM-11 | Bus EDC | absent | - |  |
| SM-12 | Alarm collector with self-test | absent | - |  |
| SM-13 | Duplicate capture | absent | - |  |
| SM-14 | Pad output monitor | absent | - |  |
| SM-15 | External clock monitor | external | - |  |
| SM-16 | External reset monitor | external | - |  |
| SM-17 | External start-up LBIST | external | - |  |

### Answers to the mechanism candidates of the RTL scan

| ID | Answer |
|---|---|
| SC-001 | No safety mechanism: software sets interrupt flags for a driver test; no hardware fault is injected. |
| SC-002 | No safety mechanism: refuses a role change while the IP is busy; it does not detect a hardware fault. |
| SC-003 | No safety mechanism: range check of the AXI request, a function of the IP; its own logic is not checked. |
| SC-004 | SM-01 |
| SC-005 | No safety mechanism: register bits of the interrupt test in SC-001. |

### Protection of each block (CFG-4)

| Block | State | Protected by | Failure modes without a mechanism |
|---|---|---|---|
| m_ospi/own logic of m_ospi | covered | SM-04, SM-05, SM-07, SM-14 | - |
| m_ospi/u_apb_decode | covered | SM-10B, SM-11 | - |
| m_ospi/u_csr_ospi | covered | SM-09, SM-11 | - |
| m_ospi/u_indirect | covered | SM-03, SM-05, SM-07, SM-10B | - |
| m_ospi/u_axi_xip | covered | SM-03, SM-07, SM-10A, SM-11 | - |
| m_ospi/u_xip_rsp_pack | covered | SM-07, SM-10A | - |
| m_ospi/u_xip_serial | covered | SM-02, SM-06 | - |
| m_ospi/u_arb | covered | SM-03, SM-06, SM-07 | - |
| m_ospi/u_rst_sync | covered | SM-07, SM-16 | - |
| m_ospi/u_pin_mux | covered | SM-14 | - |
| m_ospi/u_ctrl_event_sync | NOT covered | - | FM-053, FM-054 |
| m_ospi/u_ctrl_tx_fifo/u_afifo_wr | covered | SM-04, SM-07 | - |
| m_ospi/u_ctrl_tx_fifo/u_mem | covered | SM-04 | - |
| m_ospi/u_ctrl_tx_fifo/u_afifo_rd | covered | SM-04, SM-07 | - |
| m_ospi/u_ctrl_tx_fifo/own logic, level flags | covered | SM-04 | - |
| m_ospi/u_ctrl_rx_fifo/u_afifo_wr | covered | SM-04, SM-07 | - |
| m_ospi/u_ctrl_rx_fifo/u_mem | covered | SM-04 | - |
| m_ospi/u_ctrl_rx_fifo/u_afifo_rd | covered | SM-04, SM-07 | - |
| m_ospi/u_ctrl_rx_fifo/own logic, level flags | covered | SM-04 | - |
| m_ospi/u_cdc/u_xip_rsp_fifo/u_afifo_wr | covered | SM-04, SM-07 | - |
| m_ospi/u_cdc/u_xip_rsp_fifo/u_mem | covered | SM-04 | - |
| m_ospi/u_cdc/u_xip_rsp_fifo/u_afifo_rd | covered | SM-04, SM-07 | - |
| m_ospi/u_cdc/u_xip_rsp_fifo/own logic, level flags | covered | SM-04 | - |
| m_ospi/u_cfg_mailbox_axi | covered | SM-03, SM-05, SM-07 | - |
| m_ospi/u_ctrl_mailbox_serial | covered | SM-03, SM-05, SM-07 | - |
| m_ospi/u_cdc/u_indirect_cmd_mailbox | covered | SM-03, SM-05, SM-07 | - |
| m_ospi/u_cdc/u_xip_req_mailbox | covered | SM-03, SM-05, SM-07 | - |
| m_ospi/u_cdc/u_indirect_rsp_mailbox | covered | SM-05, SM-07 | - |
| m_ospi/u_ctrl_core/own logic of u_ctrl_core | covered | SM-14 | - |
| m_ospi/u_ctrl_core/u_controller_engine | covered | SM-06, SM-13 | - |
| m_ospi/u_ctrl_core/u_ddr_engine | covered | SM-06, SM-13 | - |
| m_ospi/u_ctrl_core/u_dqs_capture | covered | SM-01, SM-13 | - |
| m_ospi/target role blocks | not safety related | - | - |
| m_ospi/clock and reset distribution | covered | SM-04, SM-06, SM-09, SM-10A, SM-15, SM-16 | - |
| m_ospi/u_ctrl_tx_fifo/EDC bits | safety mechanism | - | - |
| m_ospi/u_ctrl_rx_fifo/EDC bits | safety mechanism | - | - |
| m_ospi/u_cdc/u_xip_rsp_fifo/EDC bits | safety mechanism | - | - |
| m_ospi/u_edc_apb | safety mechanism | - | - |
| m_ospi/u_edc_serial | safety mechanism | - | - |
| m_ospi/u_edc_axi | safety mechanism | - | - |
| m_ospi/u_crc_apb | safety mechanism | - | - |
| m_ospi/u_crc_axi | safety mechanism | - | - |
| m_ospi/u_crc_serial | safety mechanism | - | - |
| m_ospi/u_cdc/CRC bits of the mailboxes | safety mechanism | - | - |
| m_ospi/u_dcls_ser copy | safety mechanism | - | - |
| m_ospi/u_dcls_ser input delay | safety mechanism | - | - |
| m_ospi/u_dcls_ser comparator | safety mechanism | - | - |
| m_ospi/u_wdt_axi | safety mechanism | - | - |
| m_ospi/u_wdt_apb | safety mechanism | - | - |
| m_ospi/CSR shadow copy | safety mechanism | - | - |
| m_ospi/u_dcls_axi copy | safety mechanism | - | - |
| m_ospi/u_dcls_axi input delay | safety mechanism | - | - |
| m_ospi/u_dcls_axi comparator | safety mechanism | - | - |
| m_ospi/u_dcls_apb copy | safety mechanism | - | - |
| m_ospi/u_dcls_apb input delay | safety mechanism | - | - |
| m_ospi/u_dcls_apb comparator | safety mechanism | - | - |
| m_ospi/u_bus_edc | safety mechanism | - | - |
| m_ospi/u_ctrl_core/u_capture_dup | safety mechanism | - | - |
| m_ospi/u_pad_mon | safety mechanism | - | - |
| m_ospi/u_fault | safety mechanism | - | - |
| m_ospi/u_err_inj | safety mechanism | - | - |

### Protection of each data route (CFG-4)

**R1 XIP request to the octal DDR engine**

| From | To | Protected by | Note |
|---|---|---|---|
| SoC bus managers | u_axi_xip | SM-11 |  |
| u_axi_xip | u_xip_req_mailbox | SM-05 |  |
| u_xip_req_mailbox | u_xip_serial | SM-05 |  |
| u_xip_serial | u_arb | SM-06 |  |
| u_arb | u_ddr_engine | SM-06 |  |
| u_ddr_engine | own logic of u_ctrl_core | SM-14 |  |
| own logic of u_ctrl_core | u_pin_mux | SM-14 |  |
| u_pin_mux | External serial flash | UNPROTECTED | outside the IP: board, pads and flash; image CRC or ECC checked by the SoC (AOU-03) |

**R2 XIP read data, octal DDR**

| From | To | Protected by | Note |
|---|---|---|---|
| External serial flash | u_dqs_capture | UNPROTECTED | outside the IP: board, pads and flash; image CRC or ECC checked by the SoC (AOU-03) |
| u_dqs_capture | u_ddr_engine | SM-13 |  |
| u_ddr_engine | u_xip_serial | SM-06 |  |
| u_xip_serial | u_afifo_wr | SM-04 |  |
| u_afifo_wr | u_mem | SM-04 |  |
| u_mem | u_afifo_rd | SM-04 |  |
| u_afifo_rd | u_xip_rsp_pack | SM-04 |  |
| u_xip_rsp_pack | u_axi_xip | SM-10A, SM-11 |  |
| u_axi_xip | SoC bus managers | SM-11 |  |

**R3 XIP read data, single data rate**

| From | To | Protected by | Note |
|---|---|---|---|
| External serial flash | u_controller_engine | UNPROTECTED | outside the IP: board, pads and flash; image CRC or ECC checked by the SoC (AOU-03) |
| u_controller_engine | u_xip_serial | SM-06 |  |
| u_xip_serial | u_afifo_wr | SM-04 |  |
| u_afifo_wr | u_mem | SM-04 |  |
| u_mem | u_afifo_rd | SM-04 |  |
| u_afifo_rd | u_xip_rsp_pack | SM-04 |  |
| u_xip_rsp_pack | u_axi_xip | SM-10A, SM-11 |  |
| u_axi_xip | SoC bus managers | SM-11 |  |

**R4 Indirect command**

| From | To | Protected by | Note |
|---|---|---|---|
| SoC bus managers | u_apb_decode | SM-11 |  |
| u_apb_decode | u_csr_ospi | SM-11, SM-10B |  |
| u_csr_ospi | u_indirect | SM-09 |  |
| u_indirect | u_indirect_cmd_mailbox | SM-05 |  |
| u_indirect_cmd_mailbox | u_arb | SM-05 |  |
| u_arb | u_controller_engine | SM-06 |  |
| u_controller_engine | own logic of u_ctrl_core | SM-14 |  |
| own logic of u_ctrl_core | u_pin_mux | SM-14 |  |
| u_pin_mux | External serial flash | UNPROTECTED | outside the IP: board, pads and flash; image CRC or ECC checked by the SoC (AOU-03) |

**R5 Indirect write data**

| From | To | Protected by | Note |
|---|---|---|---|
| SoC bus managers | u_apb_decode | SM-11 |  |
| u_apb_decode | own logic of m_ospi | SM-04 |  |
| own logic of m_ospi | u_afifo_wr | SM-04 |  |
| u_afifo_wr | u_mem | SM-04 |  |
| u_mem | u_afifo_rd | SM-04 |  |
| u_afifo_rd | u_controller_engine | SM-04 |  |
| u_controller_engine | own logic of u_ctrl_core | SM-14 |  |
| own logic of u_ctrl_core | u_pin_mux | SM-14 |  |
| u_pin_mux | External serial flash | UNPROTECTED | outside the IP: board, pads and flash; image CRC or ECC checked by the SoC (AOU-03) |

**R6 Indirect read data**

| From | To | Protected by | Note |
|---|---|---|---|
| External serial flash | u_controller_engine | UNPROTECTED | outside the IP: board, pads and flash; image CRC or ECC checked by the SoC (AOU-03) |
| u_controller_engine | u_afifo_wr | SM-04 |  |
| u_afifo_wr | u_mem | SM-04 |  |
| u_mem | u_afifo_rd | SM-04 |  |
| u_afifo_rd | u_apb_decode | SM-04 |  |
| u_apb_decode | SoC bus managers | SM-11 |  |

**R7 Configuration to the AXI domain**

| From | To | Protected by | Note |
|---|---|---|---|
| u_csr_ospi | u_cfg_mailbox_axi | SM-05 |  |
| u_cfg_mailbox_axi | u_axi_xip | SM-05 |  |

## 7. Dependent failure analysis

| ID | Initiator | Elements | Coupling mechanism | Measure | Residual |
|---|---|---|---|---|---|
| DFI-01 | Common clock | each lockstep pair SM-06, SM-10A, SM-10B; both captures of SM-13 | one clock for main and copy | copy runs 2 cycles late; external clock monitor SM-15 (AOU-04) | low with SM-15, open without it |
| DFI-02 | Common reset | each lockstep pair | one synchronised reset for both | separate reset synchroniser for the copy, released 2 cycles later; external reset monitor SM-16 (AOU-05) | low with SM-16, open without it |
| DFI-03 | Common supply and temperature | each lockstep pair | one supply domain | 2 cycle offset; supply and temperature monitor in the SoC (AOU-07) | to be confirmed by the integrator |
| DFI-04 | Placement | each lockstep pair; both captures of SM-13 | adjacent cells, shared routing | separate regions in the floorplan | to be verified in layout |
| DFI-05 | Shared input value | each lockstep pair | both copies use the same synchronised value | each such value carries its own code (SM-04, SM-05) or is compared (SM-13); a separate synchroniser for each copy would cause false alarms | single control bits such as FIFO flags are covered by SM-04 and SM-07 |
| DFI-06 | Scan logic | all clocks and resets | i_scan_mode switches every clock and reset mux | tie-off of the integrator (AOU-12) | to be confirmed by the integrator |
| DFI-07 | Synthesis | each lockstep pair, CSR shadow copy, EDC logic | the tool can merge equal flops | keep constraints and a netlist check | to be verified after synthesis |
| DFI-08 | Shared alarm collector | all checkers and u_fault | one collector for all alarms | dual-rail output, start-up injection SM-12; SLVERR is a second path | low |
| DFI-09 | Shared pads | both captures of SM-13 | the same input pads and strobe | image CRC or ECC (AOU-03) | outside the IP |

## 8. FMEDA results

### Sensitivity of the result

| Check | CFG-3, limit 90 % | CFG-4, limit 99 % |
|---|---|---|
| SPFM as counted by the method, permanent / transient | 91.5 % / 95.3 % | 99.4 % / 99.7 % |
| SPFM over the functional logic alone, permanent / transient | **86.1 %** / 92.1 % | **98.8 %** / 99.4 % |
| Every coverage capped at 99 % | 91.5 % / 95.0 % | 99.4 % / 99.5 % |
| Lockstep coverage 97 % in place of 99 % | 91.2 % / 95.0 % | 99.1 % / 99.5 % |
| Lockstep coverage 95 % in place of 99 % | 90.8 % / 94.8 % | **98.7 %** / 99.2 % |

Bold values miss the limit. The method counts the hardware of the mechanisms as safety related, and that hardware has no single-point faults, so it raises the SPFM. The second row leaves it out (OI-07). With SM-10A added to the ASIL B set, the value over the functional logic is 92.8 % / 97.7 % (REC-14). The strict count is not met for ASIL D by any set in this model. Values are rounded down.

Limits for ASIL D: SPFM >= 99 %, LFM >= 90 %, PMHF < 1 FIT (10 % share of the item target).

Selected configuration, failure modes ranked by residual failure rate:

| Row | Block | Type | Failure mode | Lambda (FIT) | DC RF | Residual (FIT) |
|---|---|---|---|---|---|---|
| FM-122 | SDR | transient | Opcode, address, data or lane wrong | 0.18190 | 99.00 % | 0.001819 |
| FM-128 | DDR | transient | Opcode, address or data wrong | 0.16507 | 99.00 % | 0.001651 |
| FM-132 | DQS | transient | Captured byte wrong | 0.13230 | 99.00 % | 0.001323 |
| FM-014 | CSR | transient | Register bit wrong | 0.08773 | 99.00 % | 0.000877 |
| FM-024 | AXI | transient | Wrong address, length or command | 0.07800 | 99.00 % | 0.000780 |
| FM-124 | SDR | transient | Wrong phase, count or stuck state | 0.06955 | 99.00 % | 0.000696 |
| FM-038 | ARB | transient | Command bit wrong | 0.06840 | 99.00 % | 0.000684 |
| FM-054 | EVT | transient | Error event lost | 0.00675 | 0.00 % | 0.000675 |
| FM-130 | DDR | transient | Wrong phase, count or stuck state | 0.06045 | 99.00 % | 0.000605 |
| FM-030 | PACK | transient | Beat data or byte lane wrong | 0.05080 | 99.00 % | 0.000508 |
| FM-006 | TOPGLUE | transient | Controller pads given to the target role | 0.00498 | 90.00 % | 0.000498 |
| FM-008 | TOPGLUE | transient | Busy or CS state wrong | 0.00996 | 90.00 % | 0.000498 |
| FM-016 | CSR | transient | Address, write or read data wrong | 0.03962 | 99.00 % | 0.000396 |
| FM-026 | AXI | transient | Wrong RDATA, RID, RRESP or RLAST | 0.03250 | 99.00 % | 0.000325 |
| FM-086 | XF_MEM | transient | Stored bit wrong | 0.30458 | 99.90 % | 0.000305 |

The complete tables are in the workbook.

## 9. Safety score of each configuration

CFG-3 is `PARA_ASIL_TARGET` 1 and CFG-4 is `PARA_ASIL_TARGET` 2. Both count the external mechanisms SM-15, SM-16 and SM-17. **The verdict column of this table uses the limits of ASIL D for every row.**

| Config | Name | SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Area | Score | Verdict | Failed gates | Worst row | At integration | Element alone |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| CFG-0 | No mechanism | 1.91 % | 2.82 % | 100.00 % | 2.7640 | 0.00 % | 41.2 | FAIL (estimate) | SPFM permanent, SPFM transient, PMHF | FM-086 | - | same |
| CFG-1 | RTL as built | 4.14 % | 5.64 % | 56.57 % | 2.6844 | 0.00 % | 36.1 | FAIL (estimate) | SPFM permanent, SPFM transient, LFM, PMHF | FM-086 | - | same |
| CFG-2 | ASIL B without lockstep | 65.14 % | 70.78 % | 95.48 % | 0.9869 | 17.81 % | 70.9 | FAIL (estimate) | SPFM permanent, SPFM transient | FM-122 | SM-15, SM-16, SM-17 | FAIL (estimate), 70.9 |
| CFG-3 | ASIL B set | 91.52 % | 95.31 % | 94.68 % | 0.2311 | 51.36 % | 70.4 | FAIL (estimate) | SPFM permanent, SPFM transient | FM-024 | SM-15, SM-16, SM-17 | FAIL (estimate), 70.3 |
| CFG-4 | ASIL D set | 99.42 % | 99.73 % | 94.27 % | 0.0178 | 83.68 % | 94.2 | PASS (estimate) | - | FM-122 | SM-15, SM-16, SM-17 | PASS (estimate), 94.2 |
| CFG-3N | ASIL B set, SoC part missing | 91.27 % | 95.29 % | 93.68 % | 0.2327 | 51.36 % | 70.3 | FAIL (estimate) | SPFM permanent, SPFM transient | FM-024 | - | same |
| CFG-4N | ASIL D set, SoC part missing | 99.22 % | 99.71 % | 94.28 % | 0.0194 | 83.68 % | 94.2 | PASS (estimate) | - | FM-122 | - | same |

> **Note:** Mechanisms under `At integration` are implemented outside this element, by the integrator, and are credited in the metrics, score and verdict. The credit is valid only when the integrator fulfils the named Assumption of Use; `Element alone` shows the result without it. Their hardware, failure rate and area are not in this FMEDA.

| ID | Mechanism at integration | Assumption of Use | Text |
|---|---|---|---|
| SM-15 | External clock monitor | AOU-04 | The IP has no clock monitor. The SoC monitors i_clk_apb, i_clk_axi and i_clk_serial at the clock pins of the IP for stop and for a frequency outside the allowed range. The reference clock is independent of the three clocks. The alarm is raised within 1 ms and goes straight to the SoC fault manager, never through the IP. It covers at least 90 % of the clock faults, and the SoC tests it at each power-up. Without this monitor the integrator must use the score of CFG-3N or CFG-4N. |
| SM-16 | External reset monitor | AOU-05 | The IP has no reset monitor. The SoC monitors i_rst_n_apb, i_rst_n_axi and i_rst_n_serial and the three synchronised resets, which the IP brings out as observation outputs when PARA_ASIL_TARGET is 1 or 2. A reset that is active without a request, or stays inactive after a request, raises an alarm within 1 ms that does not pass through the IP. It covers at least 90 % of the reset faults, and the SoC tests it at each power-up. Without this monitor the integrator must use the score of CFG-3N or CFG-4N. |
| SM-17 | External start-up LBIST | AOU-06 | The SoC runs LBIST on the IP at each power-up before the first access, with a stuck-at coverage of at least 90 % and within 100 ms. The software then injects one error into each checker and reads the alarm back (HSR-16). |

A configuration passes only when every gate passes. The score ranks configurations and never offsets a failed gate.

| Config | Mechanisms | Note |
|---|---|---|
| CFG-0 | none | reference point |
| CFG-1 | SM-01, SM-02, SM-03 | PARA_ASIL_TARGET = 0 |
| CFG-2 | SM-01, SM-02, SM-03, SM-04, SM-05, SM-07, SM-08, SM-12, SM-15, SM-16, SM-17 | comparison only; shows what the serial lockstep and the duplicate capture buy |
| CFG-3 | SM-01, SM-02, SM-03, SM-04, SM-05, SM-06, SM-07, SM-08, SM-12, SM-13, SM-15, SM-16, SM-17 | PARA_ASIL_TARGET = 1, with the external monitors and LBIST of the SoC |
| CFG-4 | SM-01, SM-02, SM-03, SM-04, SM-05, SM-06, SM-07, SM-09, SM-10A, SM-10B, SM-11, SM-12, SM-13, SM-14, SM-15, SM-16, SM-17 | PARA_ASIL_TARGET = 2, with the external monitors and LBIST of the SoC |
| CFG-3N | SM-01, SM-02, SM-03, SM-04, SM-05, SM-06, SM-07, SM-08, SM-12, SM-13 | PARA_ASIL_TARGET = 1 when the integrator leaves out SM-15, SM-16 and SM-17 |
| CFG-4N | SM-01, SM-02, SM-03, SM-04, SM-05, SM-06, SM-07, SM-09, SM-10A, SM-10B, SM-11, SM-12, SM-13, SM-14 | PARA_ASIL_TARGET = 2 when the integrator leaves out SM-15, SM-16 and SM-17 |

## 10. Verification and fault injection plan

Nothing in this plan has been run. The mechanisms do not exist in the RTL yet.

| ID | Target | Fault model | Mechanism | Pass criterion |
|---|---|---|---|---|
| FI-01 | FIFO storage, pointers, read select | bit flip and stuck-at | SM-04 | measured coverage not below the FMEDA value, alarm within the FDTI |
| FI-02 | mailbox bundles and handshakes | bit flip and stuck-at | SM-05 | no chip select edge with a wrong command |
| FI-03 | each flop of the serial main copy and of the second copy | bit flip and stuck-at | SM-06 | measured coverage at least 99 % |
| FI-04 | AXI and APB lockstep copies | bit flip and stuck-at | SM-10A | measured coverage at least 99 % |
| FI-05 | both captures, with one synchroniser one cycle late | bit flip; delay without a fault | SM-13 | bit flip found; no alarm for the delay |
| FI-06 | registers | bit flip | SM-09 | alarm within 10 cycles |
| FI-07 | handshakes on both sides | stuck-at | SM-07 | error answer before the FTTI |
| FI-08 | SoC: each clock and reset of the IP | stop, wrong frequency, unexpected reset | SM-15 | SoC alarm within 1 ms while the IP does not run |

## 11. Open issues

| ID | Issue | Owner | Impact |
|---|---|---|---|
| OI-01 | All failure rates are placeholders, and the coverages come from literature or argument. | foundry contact, safety manager | the verdict is an estimate and not sign-off evidence |
| OI-02 | The specification states in section 18 that the IP has no safety function and leaves it to the integrator. The analysis needs PARA_ASIL_TARGET, new ports and registers. | designer | the specification and the RTL need an update before this result applies |
| OI-03 | None of SM-04 to SM-14 exists in the RTL. Their sizes are estimates. | designer | area, SPFM and LFM change after the RTL is written |
| OI-04 | The clock and reset buffers are not in the RTL; their size is an estimate. | physical design | share of the failure rate that the external monitors cover |
| OI-05 | Bytes that already left the pads cannot be recalled. An engine fault in the middle of a program command is indicated, not prevented. | system engineer | SG-02 needs the verify step of AOU-08 |
| OI-06 | The command CRC adds up to 12 clock cycles before a command starts. | designer | first word latency of XIP |
| OI-07 | The SPFM counts the hardware of the mechanisms as safety related, as the method allows. That hardware has no single-point faults and raises the result. Counted over the functional logic alone, the permanent SPFM is below the limit for both targets (see section 8). | safety manager | the margin is small; the assessor may ask for the stricter count |
| OI-08 | The registers for the key, the injection and the alarm status have no address in the CSR map yet. | designer | HSR-10 and HSR-16 need a new version of the CSR workbook |

## 12. Improvement recommendations

The effect is that of the recommendation alone, added to CFG-1.

| ID | Priority | Finding | Change | Mechanisms | Blocks | Effect | Alternative | Verification | Status |
|---|---|---|---|---|---|---|---|---|---|
| REC-01 | must | Read and write words cross three FIFOs without a code. The FIFO read select is a separate one-hot copy of the pointer (m_ospi_fifo_mem.sv:53); one upset returns wrong words with OKAY until the next reset. The overflow and underflow flags are open (m_ospi.sv:942). | Add SM-04: CRC-8 with a sequence count around u_ctrl_tx_fifo, u_ctrl_rx_fifo and u_xip_rsp_fifo. | SM-04 | u_ctrl_tx_fifo, u_ctrl_rx_fifo, u_xip_rsp_fifo | 2.6844 -> 1.6683 FIT, score 36.1 -> 47.4, area 6.31 % | Parity for each byte: smaller, but misses a wrong entry. | Flip each storage, pointer and select bit; measure the coverage. | accepted |
| REC-02 | must | A bit of a command or configuration bundle can change in the mailboxes and stays legal; the legality check sees about 10 % (m_ospi_controller_engine.sv:283). | Add SM-05: CRC-16 with each bundle, check before chip select falls, refresh of the AXI configuration copy each millisecond. | SM-05, SM-03 | u_cfg_mailbox_axi, u_ctrl_mailbox_serial, u_indirect_cmd_mailbox, u_xip_req_mailbox | 2.6844 -> 2.1954 FIT, score 36.1 -> 39.5, area 6.68 % | Two copies of each mailbox: about 900 more flops. | Flip each bundle bit; no chip select edge may follow. | accepted |
| REC-03 | must | The engines, the arbiter and the XIP serial block have no redundancy; they are the largest logic of the IP. | Add SM-06 in i_clk_serial. Split the serial status part out of m_ospi_indirect (m_ospi_indirect.sv:140). Move the SDR sampler and the DDR pair register out of the engines, so that no pad or strobe-domain signal enters the lockstep. Compare SCLK, CS and IO at the engine flops, before the clock mux. | SM-06 | u_controller_engine, u_ddr_engine, u_arb, u_xip_serial | 2.6844 -> 2.0856 FIT, score 36.1 -> 38.4, area 29.96 % | State coding and counters with parity: smaller, but low coverage. | Fault injection on both copies; CDC check of the boundary; regression without a false alarm. | accepted |
| REC-04 | must | The read capture samples pads and crosses from the strobe clock (m_ospi_dqs_capture.sv:69), so it cannot be part of a lockstep. | Add SM-13: a second capture path, words compared in i_clk_serial when both are valid. | SM-13, SM-01 | u_dqs_capture, u_controller_engine, u_ddr_engine | 2.6844 -> 2.5200 FIT, score 36.1 -> 36.2, area 3.58 % | Rely on the image CRC only (AOU-03): no hardware, but the detection time depends on software. | Flip each capture and pointer bit; shift one capture by a cycle and see no false alarm. | accepted |
| REC-05 | must | A lost word or handshake blocks AXI or an indirect command for ever; the IP has no watchdog. | Add SM-07 in the AXI and APB domains with a programmable limit and an error answer. | SM-07, SM-02 | u_axi_xip, u_xip_rsp_pack, u_indirect | 2.6844 -> 2.5783 FIT, score 36.1 -> 37.3, area 1.11 % | Bus watchdog of the SoC: possible for AXI, not for the indirect command. | Hold each handshake; the transfer ends with an error in time. | accepted |
| REC-06 | must | No register is checked, so an upset changes the opcode, address or timing of later commands. | Add SM-08 for target 1 or SM-09 for target 2. | SM-08, SM-09 | u_csr_ospi | 2.6844 -> 2.5746 FIT, score 36.1 -> 36.0, area 5.86 % | Periodic readback by software: no hardware, slower. | Flip each register bit; alarm in the next cycles. | accepted |
| REC-07 | must | There is no alarm output and no way to test a checker. | Add SM-12: alarm collector with dual-rail output, status and error injection registers. The interrupt injection of today is not a fault injection. | SM-12 | m_ospi | 2.6844 -> 2.6844 FIT, score 36.1 -> 37.8, area 1.85 % | Use the interrupt: single rail and maskable by software. | Inject into each checker; see the alarm on both rails. | accepted |
| REC-08 | must | The IP cannot see a failed clock or reset, and this function stays outside the IP by decision. | SoC integrator: build SM-15 and SM-16 as in AOU-04 and AOU-05. IP: bring out the three synchronised resets for observation. | SM-15, SM-16 | clock and reset distribution, u_rst_sync | 2.6844 -> 2.6801 FIT, score 36.1 -> 36.5, area 0.00 % | Monitors inside the IP: rejected, they need an independent clock that the IP does not have. | SoC test: stop and slow each clock, force each reset, see the alarm within 1 ms. | accepted |
| REC-10 | must | For ASIL D the AXI and APB logic is a single point: address, beat packing and register access. SM-10A is needed for the target; SM-10B alone moves the SPFM by about 0.1 points only. | Add SM-10A in i_clk_axi and SM-10B in i_clk_apb for target 2. | SM-10A, SM-10B | u_axi_xip, u_xip_rsp_pack, u_apb_decode, u_indirect | 2.6844 -> 2.4180 FIT, score 36.1 -> 35.6, area 28.18 % | Codes through the packer instead of a second copy: smaller, but the address path stays open. | Fault injection on both copies; CDC check of the boundary. | accepted |
| REC-11 | must | For ASIL D the bus ports and the CSR access registers carry bare data. | Add SM-11 for target 2 with codes on the AXI and APB ports. | SM-11 | u_csr_ospi, u_apb_decode, u_axi_xip | 2.6844 -> 2.6072 FIT, score 36.1 -> 37.3, area 1.48 % | Readback by software (AOU-08) for registers only. | Flip each port and access register bit. | accepted |
| REC-09 | should | A stuck fault in a checker stays latent without a start-up test. | SoC integrator: run LBIST on the IP at power-up (AOU-06). | SM-17 | m_ospi | 2.6844 -> 2.6844 FIT, score 36.1 -> 51.5, area 0.00 % | Error injection SM-12 alone: tests the alarm path, not the whole checker. | Measured stuck-at coverage of the LBIST. | accepted |
| REC-12 | should | The SCLK mux and the pad mux sit behind the lockstep outputs, and the pad select comes from the APB clock (m_ospi.sv:1117). | Add SM-14 for target 2. | SM-14 | u_pin_mux, own logic of u_ctrl_core, own logic of m_ospi | 2.6844 -> 2.6793 FIT, score 36.1 -> 35.7, area 0.49 % | Accept the gap for target 1, as done here: the logic is very small. | Force each mux output during a command. | accepted |
| REC-14 | should | Target 1 leaves the AXI logic and the CSR access registers without a mechanism, and they hold the largest residual rates of the ASIL B set. | Consider SM-10A for target 1 as well, to gain margin. | SM-10A | u_axi_xip, u_xip_rsp_pack | 2.6844 -> 2.4900 FIT, score 36.1 -> 35.5, area 16.07 % | SM-11 for target 1: smaller, but the address path inside the IP stays open. | Score of the extended set; fault injection as for REC-10. | proposed |
| REC-15 | should | The three existing checks cannot be tested in a controlled way: no hardware makes a strobe disappear or a read end early. An illegal command field written by software reaches the legality check, but only for the engine and the field that is used. | Add injection for SM-01 (block the strobe pairs of one read), SM-02 (drop the last bytes of one read) and SM-03 (mark one command as illegal at the check). | SM-01, SM-02, SM-03 | u_ddr_engine, u_xip_serial, u_arb | not visible in the metrics | Test them in production only: a later defect stays latent, but SM-05, SM-06 and SM-13 cover the same faults. | Inject once for each check; see SLVERR or the error flag, then a good transfer. | proposed |
| REC-13 | could | The delay flops of the lockstep inputs are larger than expected because the command bundles are wide. | Study whether the held mailbox payload can enter the copy without delay flops, with only its valid signal delayed. | - | u_dcls_ser input delay, u_dcls_apb input delay | not visible in the metrics | Keep all inputs delayed, as counted here. | Proof that the payload is stable for the whole offset. | proposed |

### Effect of further mechanisms

Start: CFG-1 RTL as built

| SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Area | Score | Failed gates |
|---|---|---|---|---|---|---|
| 4.14 % | 5.64 % | 56.57 % | 2.6844 | 0.00 % | 36.1 | SPFM permanent, SPFM transient, LFM, PMHF |

Each further mechanism alone:

| Add | Name | SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Area | Score | Failed gates |
|---|---|---|---|---|---|---|---|---|
| SM-04 | Word EDC with sequence | 41.45 % | 45.90 % | 77.65 % | 1.6683 | 6.31 % | 47.4 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-06 | Serial domain lockstep (DCLS) | 48.62 % | 48.74 % | 41.39 % | 2.0856 | 29.96 % | 38.4 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-05 | Command and configuration CRC | 23.01 % | 26.67 % | 63.36 % | 2.1954 | 6.68 % | 39.5 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-10A | AXI domain lockstep (DCLS) | 26.90 % | 31.60 % | 33.17 % | 2.4900 | 16.07 % | 35.5 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-13 | Duplicate capture | 11.79 % | 17.17 % | 49.76 % | 2.5200 | 3.58 % | 36.2 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-09 | CSR shadow copy | 15.20 % | 13.85 % | 56.95 % | 2.5746 | 4.01 % | 36.6 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-08 | CSR parity | 10.34 % | 9.96 % | 45.57 % | 2.5781 | 1.85 % | 35.6 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-07 | Transaction watchdogs | 9.52 % | 10.67 % | 62.72 % | 2.5783 | 1.11 % | 37.3 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-11 | Bus EDC | 9.98 % | 8.69 % | 63.71 % | 2.6072 | 1.48 % | 37.3 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-10B | APB domain lockstep (DCLS) | 18.50 % | 26.72 % | 21.36 % | 2.6123 | 12.10 % | 34.4 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-14 | Pad output monitor | 5.16 % | 6.33 % | 52.62 % | 2.6793 | 0.49 % | 35.7 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-16 | External reset monitor (at integration, AOU-05) | 4.41 % | 5.78 % | 58.60 % | 2.6804 | 0.00 % | 36.3 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-15 | External clock monitor (at integration, AOU-04) | 4.40 % | 5.64 % | 58.49 % | 2.6840 | 0.00 % | 36.3 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-17 | External start-up LBIST (at integration, AOU-06) | 4.14 % | 5.64 % | 94.60 % | 2.6844 | 0.00 % | 51.5 | SPFM permanent, SPFM transient, PMHF |
| SM-12 | Alarm collector with self-test | 6.31 % | 7.85 % | 68.52 % | 2.6844 | 1.85 % | 37.8 | SPFM permanent, SPFM transient, LFM, PMHF |

Step by step, largest gain first:

| Step | Add | Name | SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Area | Score | Failed gates |
|---|---|---|---|---|---|---|---|---|---|
| 1 | SM-17 | External start-up LBIST (at integration, AOU-06) | 4.14 % | 5.64 % | 94.60 % | 2.6844 | 0.00 % | 51.5 | SPFM permanent, SPFM transient, PMHF |
| 2 | SM-04 | Word EDC with sequence | 41.45 % | 45.90 % | 97.00 % | 1.6683 | 6.31 % | 58.5 | SPFM permanent, SPFM transient, PMHF |
| 3 | SM-06 | Serial domain lockstep (DCLS) | 73.92 % | 75.17 % | 95.07 % | 1.0695 | 36.27 % | 68.8 | SPFM permanent, SPFM transient, PMHF |
| 4 | SM-07 | Transaction watchdogs | 76.76 % | 77.67 % | 94.83 % | 0.9707 | 37.38 % | 70.7 | SPFM permanent, SPFM transient |
| 5 | SM-15 | External clock monitor (at integration, AOU-04) | 76.94 % | 77.67 % | 94.82 % | 0.9704 | 37.38 % | 70.7 | SPFM permanent, SPFM transient |
| 6 | SM-16 | External reset monitor (at integration, AOU-05) | 77.04 % | 77.69 % | 94.81 % | 0.9691 | 37.38 % | 70.7 | SPFM permanent, SPFM transient |
| 7 | SM-14 | Pad output monitor | 77.43 % | 77.88 % | 94.77 % | 0.9641 | 37.88 % | 70.6 | SPFM permanent, SPFM transient |
| 8 | SM-11 | Bus EDC | 80.51 % | 79.66 % | 94.84 % | 0.8869 | 39.36 % | 70.4 | SPFM permanent, SPFM transient |
| 9 | SM-05 | Command and configuration CRC | 89.10 % | 90.78 % | 95.03 % | 0.4194 | 46.04 % | 70.4 | SPFM permanent, SPFM transient |
| 10 | SM-09 | CSR shadow copy | 93.64 % | 93.34 % | 95.04 % | 0.3097 | 50.06 % | 71.5 | SPFM permanent, SPFM transient |
| 11 | SM-10A | AXI domain lockstep (DCLS) | 97.24 % | 96.61 % | 94.67 % | 0.1831 | 66.13 % | 74.1 | SPFM permanent, SPFM transient |
| 12 | SM-13 | Duplicate capture | 99.30 % | 99.68 % | 94.66 % | 0.0188 | 69.72 % | 95.0 | none |

CFG-1+SM-17+SM-04+SM-06+SM-07+SM-15+SM-16+SM-14+SM-11+SM-05+SM-09+SM-10A+SM-13 reaches every gate (estimate).

Largest residual failure modes that remain at the end of the path:

| Row | Block | Type | Failure mode | DC RF | Residual (FIT) |
|---|---|---|---|---|---|
| FM-122 | u_controller_engine | transient | Opcode, address, data or lane wrong | 99.00 % | 0.001819 |
| FM-128 | u_ddr_engine | transient | Opcode, address or data wrong | 99.00 % | 0.001651 |
| FM-132 | u_dqs_capture | transient | Captured byte wrong | 99.00 % | 0.001323 |
| FM-014 | u_csr_ospi | transient | Register bit wrong | 99.00 % | 0.000877 |
| FM-024 | u_axi_xip | transient | Wrong address, length or command | 99.00 % | 0.000780 |
| FM-022 | u_indirect | transient | Command lost, repeated or false status | 90.00 % | 0.000765 |
| FM-124 | u_controller_engine | transient | Wrong phase, count or stuck state | 99.00 % | 0.000696 |
| FM-038 | u_arb | transient | Command bit wrong | 99.00 % | 0.000684 |

## 13. Abbreviations

| Term | Meaning |
|---|---|
| ASIL | Automotive Safety Integrity Level |
| SM | Safety Mechanism |
| SG | Safety Goal |
| FSR / TSR / HSR | Functional / Technical / Hardware Safety Requirement |
| SEooC | Safety Element out of Context |
| FTTI | Fault Tolerant Time Interval |
| FDTI / FRTI | Fault Detection / Fault Reaction Time Interval |
| DC | Diagnostic Coverage |
| SPFM / LFM | Single-Point / Latent Fault Metric |
| PMHF | Probabilistic Metric for random Hardware Failures |
| FIT | Failures In Time, 1 per 1e9 hours |
| DFA | Dependent Failure Analysis |
| FMEDA | Failure Modes, Effects and Diagnostic Analysis |
| AoU | Assumption of Use: a condition the SoC integrator must meet |
| CDC | Clock Domain Crossing |
| CS | Chip Select |
| CSR | Control and Status Register |
| DCLS | Dual-Core Lockstep: two copies of the same logic with compared outputs |
| DDR, SDR | Double and Single Data Rate |
| DQS | Data Strobe that the flash sends with the read data |
| EDC, CRC | Error Detecting Code, Cyclic Redundancy Check |
| LBIST | Logic Built-In Self-Test |
| OE | Output Enable |
| SCLK | Serial Clock of the flash |
| XIP | Execute In Place: flash reads through the AXI window |
