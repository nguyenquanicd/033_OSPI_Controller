# OSPI_ASIL_B Safety Specification

| Item | Value |
|---|---|
| Version / date | 0.6 / 2026-12-31 |
| Target | ASIL B |
| Source specification | 033_OSPI_Controller specification 1.8 and the RTL of this version |
| Development | Safety Element out of Context (SEooC) |
| Selected configuration | CFG-3 ASIL B set |
| Result | PASS (estimate), score 96.4 |
| Credited mechanisms at integration | SM-15, SM-16, SM-17 |
| Evidence level | ESTIMATE |
| Diagrams | ospi_asil_b_safety.drawio |
| FMEDA workbook | ospi_asil_b_fmeda.xlsx |
| Safety manual | ospi_asil_b_safety_manual.md |

> This document supports an ISO 26262:2018 safety case. It is not a certificate, a confirmation review or a functional safety assessment. Failure rates or coverages are assumptions, so the verdict compares configurations and is not sign-off evidence.

## Tóm tắt tiếng Việt (Vietnamese summary)

**Kết quả (ước tính, chưa phải bằng chứng sign-off):** RTL với `PARA_ASIL_TARGET` = 1 qua các ngưỡng ASIL B: SPFM 91,5 % (lỗi vĩnh viễn) và 95,4 % (lỗi thoáng qua). Khi SoC không có phần việc bên ngoài (CFG-3N), kết quả là 91,2 % và 95,4 %. Đây là số của mục tiêu yếu nhất, và đã dùng kết quả tiêm lỗi ngày 2026-12-29.

**Việc bắt buộc của người tích hợp SoC:** bộ giám sát clock (SM-15), bộ giám sát reset (SM-16) và LBIST khi khởi động (SM-17) **nằm ngoài IP**, nhưng được tính vào điểm của CFG-3 và CFG-4. SoC phải tự làm các phần này theo mục 2. Nếu thiếu, độ bao phủ của lockstep cũng không còn cơ sở, vì một lỗi clock hoặc reset có thể làm sai cả hai bản.

**Lockstep:** mỗi vùng chỉ một miền clock, không có synchronizer bên trong. Bản phụ nhận ngõ vào trễ 2 chu kỳ. Ngõ ra bản chính được trễ 2 chu kỳ chỉ trên đường so sánh, đường chức năng không bị trễ.

**Kiểm tra khi khởi động:** phần mềm tiêm được một lỗi vào từng bộ kiểm tra mới rồi đọc lại cảnh báo. Ba cơ chế có sẵn (SM-01 đến SM-03) chưa có đường tiêm lỗi (REC-15).

**Rủi ro chính:**

1. Biên hẹp: SPFM lỗi vĩnh viễn chỉ cao hơn ngưỡng 90 % khoảng 1,6 điểm. Nếu chỉ tính logic chức năng, con số là 86,7 %, dưới ngưỡng (mục 8).
2. Mã kiểm tra lệnh được tạo từ lệnh đã qua `u_indirect`, nên một lỗi trong khối này không bị phát hiện (REC-21).
3. Tỉ lệ lỗi là giả định có nguồn (mô hình IEC TR 62380 và số đo của AMD cho 45 nm), không phải dữ liệu của nhà máy.
4. Diện tích tăng khoảng 55 % theo cách đo từng khối.

## 1. Scope and element description

The element is the OSPI controller with `PARA_SPI_MODE` 2 and a 16 MiB XIP window. The target role is excluded (AOU-02).

Parameter `PARA_ASIL_TARGET` selects the set of mechanisms at elaboration. It is in the RTL and in the specification 1.8. The analysis is made on the build with value 1.

| Value | Set | Configuration here |
|---|---|---|
| 0 (default) | no added mechanism, same behaviour as version 1.3 | CFG-1 |
| 1 | ASIL B set | CFG-3 |
| 2 | ASIL D set | CFG-4 |

Shares and coverages are those of version 0.1, fixed before its first score; only the shares of the blocks that the RTL splits differently were set again. The sizes are now measured. One later change split the failure of the clock trunk from that of the reset trunk, because the reset monitor cannot see a stopped clock. The hardware for error injection was added later as block u_err_inj.

This file reports target ASIL B, value 1.

Mechanisms that this build leaves out stay in the model as planned blocks, with the size measured in the other build. They count only in the comparison rows. The code bits in the FIFOs and mailboxes belong to those blocks and count in every row, also in CFG-0 and CFG-1, so the area column is a little low.

Version 0.5 changed only references. Version 0.6 uses failure rates with a source; coverages and shares are unchanged. The RTL change for REC-22 and REC-23 is only in the build with value 2, and this build is proven equivalent to the RTL of version 0.5 in all three modes. No fault injection was repeated for it.

This analysis describes the RTL below `m_ospi` (64 files, inventory `m_ospi_rtl_inventory.json`). Blocks, sizes and mechanisms come from the RTL; CFG-3N is the design as built.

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
| PARA_ASIL_TARGET | 1 |

| Block | Name | Parent | Function | Gates | Flops | Memory bits | Safety related |
|---|---|---|---|---|---|---|---|
| HOST | SoC bus managers | - | AXI manager of the XIP window, APB manager with the driver software | - | - | - | external |
| FLASH | External serial flash | - | octal, quad or single lane flash; its own faults are outside the IP | - | - | - | external |
| SOCMON | SoC clock, reset, LBIST | - | external clock and reset monitors and LBIST; built by the SoC integrator, NOT in this IP | - | - | - | external |
| SYS | SoC fault manager | - | receives the alarms and brings the SoC to the safe state | - | - | - | external |
| IP | m_ospi | - | OSPI controller with AXI XIP and APB indirect access | - | - | - | yes |
| TOPGLUE | glue modules of m_ospi | IP | u_fifo_strobe, u_cfg_send, u_tgt_cfg, u_irq, u_apb_sts, u_eng_route, u_pad_if, u_csr_map, and the control and check registers of u_xip_guard, u_code_* and u_bus_code_* | 3325 | 307 | 0 | yes |
| APBDEC | u_apb_decode | IP | decodes APB into CSR, FIFO and head accesses, builds PRDATA and PSLVERR | 161 | 1 | 0 | yes |
| CSR | u_csr_ospi | IP | configuration, command, status and interrupt registers | 3932 | 383 | 0 | yes |
| IND | u_indirect | IP | snapshot of the indirect command and its handshake | 1139 | 150 | 0 | yes |
| INDRSP | u_indirect_rsp | IP | holds the completion status of an indirect command | 26 | 3 | 0 | yes |
| AXI | u_axi_xip | IP | checks AXI reads, builds the flash read command, drives the R and B channels | 2380 | 260 | 0 | yes |
| PACK | u_xip_rsp_pack | IP | packs FIFO words into AXI beats | 1276 | 127 | 0 | yes |
| XIPSER | u_xip_serial | IP | issues the XIP command, counts the bytes, tags the last and short words | 662 | 58 | 0 | yes |
| ARB | u_arb | IP | gives the engines to XIP or indirect commands | 1742 | 168 | 0 | yes |
| RSTSYNC | u_rst_sync | IP | reset synchronisers with scan bypass, one for each clock domain | 56 | 8 | 0 | yes |
| PINMUX | u_pin_mux | IP | selects controller or target drive values for the IO pads | 44 | 0 | 0 | yes |
| EVT | u_ctrl_event_sync | IP | carries engine error events from serial to APB | 170 | 27 | 0 | yes |
| TXF | u_ctrl_tx_fifo | IP | indirect write data, APB to serial | - | - | - | yes |
| RXF | u_ctrl_rx_fifo | IP | indirect read data, serial to APB | - | - | - | yes |
| CDC | u_cdc | IP | command mailboxes and XIP response FIFO | - | - | - | yes |
| XF | u_xip_rsp_fifo | CDC | XIP read data, serial to AXI | - | - | - | yes |
| TXF_WR | u_afifo_wr | TXF | write pointer, full flag, synchroniser of the read pointer | 292 | 28 | 0 | yes |
| TXF_MEM | u_mem | TXF | flop storage, one-hot read select, read data register | 6558 | 696 | 0 | yes |
| TXF_RD | u_afifo_rd | TXF | read pointer, empty flag, synchroniser of the write pointer | 256 | 26 | 0 | yes |
| TXF_LVL | own logic, level flags | TXF | occupancy and status flags | 143 | 20 | 0 | yes |
| RXF_WR | u_afifo_wr | RXF | write pointer, full flag, synchroniser of the read pointer | 292 | 28 | 0 | yes |
| RXF_MEM | u_mem | RXF | flop storage, one-hot read select, read data register | 6558 | 696 | 0 | yes |
| RXF_RD | u_afifo_rd | RXF | read pointer, empty flag, synchroniser of the write pointer | 256 | 26 | 0 | yes |
| RXF_LVL | own logic, level flags | RXF | occupancy and status flags | 143 | 20 | 0 | yes |
| XF_WR | u_afifo_wr | XF | write pointer, full flag, synchroniser of the read pointer | 292 | 28 | 0 | yes |
| XF_MEM | u_mem | XF | flop storage, one-hot read select, read data register | 7196 | 764 | 0 | yes |
| XF_RD | u_afifo_rd | XF | read pointer, empty flag, synchroniser of the write pointer | 256 | 26 | 0 | yes |
| XF_LVL | own logic, level flags | XF | occupancy and status flags | 274 | 36 | 0 | yes |
| CFGMBX | u_cfg_mailbox_axi | IP | configuration bundle with its code, APB to AXI | 2282 | 277 | 0 | yes |
| CTLMBX | u_ctrl_mailbox_serial | IP | enable, role and clock polarity, APB to serial | 236 | 29 | 0 | yes |
| INDMBX | u_indirect_cmd_mailbox | CDC | indirect command with its code, APB to serial | 2744 | 333 | 0 | yes |
| XIPMBX | u_xip_req_mailbox | CDC | XIP request with its codes, AXI to serial | 3734 | 453 | 0 | yes |
| RSPMBX | u_indirect_rsp_mailbox | CDC | completion status, serial to APB | 219 | 27 | 0 | yes |
| CORE | u_ctrl_core | IP | serial engines and data strobe capture | - | - | - | yes |
| COREMUX | own logic of u_ctrl_core | CORE | merges the two engines, SCLK mux | 138 | 0 | 0 | yes |
| SDR | u_controller_engine | CORE | single data rate engine for 1, 2, 4 and 8 lanes | 6620 | 504 | 0 | yes |
| SAMP | u_sdr_sampler | CORE | samples the pads and collects the bits of an SDR word | 653 | 32 | 0 | yes |
| DDR | u_ddr_engine | CORE | octal double data rate engine | 4448 | 451 | 0 | yes |
| DQS | u_dqs_capture | CORE | captures read data with the data strobe | 2711 | 310 | 0 | yes |
| TGT | target role blocks | IP | target engine, TX head, target clocks and target FIFOs | 14365 | 1474 | 0 | no: target (peripheral) role only; the outputs reach the pads and the APB data only while the target role is selected, and that selection is analysed in TOPGLUE and PINMUX (AOU-02) |
| CKTREE | clock and reset distribution | IP | buffers that the layout tool adds; not visible in the RTL | 4100 | 0 | 0 | yes |
| EDC_APB | u_edc_tx_gen, u_edc_rx_chk | IP | make the code of TX words and check RX words at the APB side | 813 | 20 | 0 | yes |
| EDC_SER | u_edc_tx_chk, u_edc_rx_gen, u_edc_xip_gen | IP | check TX words, make the code of RX and XIP words | 1250 | 30 | 0 | yes |
| EDC_AXI | u_edc_xip_chk | IP | checks XIP words at the AXI side | 436 | 10 | 0 | yes |
| CRC_APB | u_crc_cfg_gen, u_crc_ctrl_gen, u_crc_ind_gen, u_crc_rsp_chk | IP | make the codes of configuration, control and indirect command, check the completion | 3298 | 0 | 0 | yes |
| CRC_AXI | u_crc_cfg_chk, u_crc_xip_gen, u_crc_req_gen | IP | check the configuration copy all the time, make the codes of the XIP request | 5660 | 0 | 0 | yes |
| CRC_SER | u_crc_ctrl_chk, u_crc_cmd_chk, u_crc_req_chk, u_crc_rsp_gen | IP | check each command before chip select falls | 4170 | 0 | 0 | yes |
| LSS_COPY | u_dcls_serial copy | IP | second copy of ARB, XIPSER, INDRSP, COREMUX, SDR and DDR without the samplers | 13467 | 1168 | 0 | yes |
| LSS_CMP | u_dcls_serial.u_dcls_cmp | IP | delays the inputs of the copy and the main outputs by 2 cycles, compares | 6819 | 1155 | 0 | yes |
| WDT_AXI | u_wdt_axi | IP | limits the time of an AXI burst | 617 | 57 | 0 | yes |
| WDT_APB | u_wdt_apb | IP | limits the time of an indirect command | 617 | 57 | 0 | yes |
| CSRPAR | u_csr_guard, parity | IP | one parity bit for each byte of the registers | 1642 | 71 | 0 | yes |
| CSRSHD | u_csr_guard, copy | IP | inverted copy of the registers, compared every cycle | 3029 | 463 | 0 | yes |
| LSA_COPY | u_dcls_axi copy | IP | second copy of AXI and PACK | 3657 | 387 | 0 | yes |
| LSA_CMP | u_dcls_axi.u_dcls_cmp | IP | delays the inputs of the copy and the main outputs by 2 cycles, compares | 6028 | 939 | 0 | yes |
| LSP_COPY | u_dcls_apb copy | IP | second copy of APBDEC and IND | 1341 | 151 | 0 | yes |
| LSP_CMP | u_dcls_apb.u_dcls_cmp | IP | delays the inputs of the copy and the main outputs by 2 cycles, compares | 8006 | 1251 | 0 | yes |
| BUSEDC | u_crc_ar, u_crc_apb_*, u_crc_r | IP | check the address and write data codes, make the read data codes | 1860 | 0 | 0 | yes |
| CAP2 | u_capture_dup, u_cap_event_sync | CORE | second strobe capture and second SDR sampler, compare of the words, error event to APB | 3649 | 358 | 0 | yes |
| PADMON | u_pad_mon | IP | compares SCLK, CS, IO and OE behind the muxes with the engine flops | 324 | 39 | 0 | yes |
| FAULT | u_fault | IP | latches the alarm of each checker, dual-rail alarm output, fail-stop | 478 | 78 | 0 | yes |
| ERRINJ | u_err_inj | IP | key, one-shot error injection for each checker, armed status | 513 | 61 | 0 | yes |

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
| SG-01 | The IP shall not deliver wrong read data without an indication. | B | assumed | SLVERR or PSLVERR for the transfer, and the alarm active | 10 | MF-01, MF-02, MF-05 |
| SG-02 | The IP shall not send an unrequested or altered program or erase command to the flash without an indication. | B | assumed | chip select inactive, outputs off, alarm active | 10 | MF-03, MF-05 |
| SG-03 | The IP shall not block a bus or a command without an indication. | B | assumed | the transfer ends with an error, alarm active | 10 | MF-04 |

## 5. Safety requirements

### Functional safety requirements (FSR)

| ID | Requirement | ASIL | Parents | Allocated to | Verification |
|---|---|---|---|---|---|
| FSR-01 | Wrong read data shall be detected and indicated within the FTTI. | B | SG-01 | - | - |
| FSR-02 | An altered or unrequested flash command shall be detected before chip select falls, or indicated within the FTTI. | B | SG-02 | - | - |
| FSR-03 | A transfer without end shall be ended with an error and indicated within the FTTI. | B | SG-03 | - | - |
| FSR-04 | Loss of a safety mechanism shall be found before the next drive cycle. | B | SG-01, SG-02, SG-03 | - | - |
| FSR-05 | The SoC shall detect a failed clock or reset of the IP and react without the help of the IP. | B | SG-01, SG-02, SG-03 | - | - |

### Technical safety requirements (TSR)

| ID | Requirement | ASIL | Parents | Allocated to | Verification |
|---|---|---|---|---|---|
| TSR-01 | Each word shall carry a code from the capture to the bus side of the IP. | B | FSR-01 | - | - |
| TSR-02 | Each command and configuration bundle shall carry a code from its register to the engine. | B | FSR-01, FSR-02 | - | - |
| TSR-03 | Control logic shall run in lockstep. Each lockstep shall hold one clock domain, no synchroniser, and only inputs and outputs of the same domain. | B | FSR-01, FSR-02 | - | - |
| TSR-04 | Each bus transfer and each command shall have a time limit below the FTTI. | B | FSR-03 | - | - |
| TSR-05 | Each checker and alarm shall be testable at start-up. | B | FSR-04 | - | - |
| TSR-06 | SoC integration: the clocks and resets of the IP shall be monitored outside the IP, with alarms that do not use the IP. | B | FSR-05 | - | - |
| TSR-07 | PARA_ASIL_TARGET shall select no mechanisms (0), the ASIL B set (1) or the ASIL D set (2) at elaboration. | B | FSR-01, FSR-02, FSR-03 | - | - |

### Hardware safety requirements (HSR)

| ID | Requirement | ASIL | Parents | Allocated to | Verification |
|---|---|---|---|---|---|
| HSR-01 | SM-04 shall be generated before and checked after each FIFO, with a sequence count on both sides that is not sent. | B | TSR-01 | SM-04 | fault injection and directed test |
| HSR-02 | SM-05 shall refuse a command with a wrong code before chip select falls. | B | TSR-02 | SM-05 | fault injection and directed test |
| HSR-03 | SM-06, SM-10A and SM-10B shall feed the copy with inputs delayed by 2 cycles and compare it with main outputs delayed by 2 cycles. The functional outputs shall not be delayed. | B | TSR-03 | SM-06, SM-10A, SM-10B | fault injection and directed test; CDC check that no path from another domain enters a lockstep |
| HSR-04 | A signal from another domain shall enter a lockstep only from a synchroniser or a capture flop of the local domain. Both copies shall use this one value. | B | TSR-03 | SM-06, SM-10A, SM-10B | CDC check and review |
| HSR-05 | Read data shall be captured twice. The copies shall be compared in i_clk_serial only when both are valid. | B | TSR-01 | SM-13 | fault injection and directed test |
| HSR-06 | A burst or command longer than the programmed limit, 5 ms at most, shall end with an error. | B | TSR-04 | SM-07, SM-01 | fault injection and directed test |
| HSR-07 | Each register shall have parity (target 1) or a compared inverted copy (target 2). | B | TSR-02 | SM-08, SM-09 | fault injection and directed test |
| HSR-08 | The bus ports shall carry codes for address and data (target 2). | B | TSR-01, TSR-02 | SM-11 | fault injection and directed test |
| HSR-09 | The pads shall be compared with the engine flops while a command runs (target 2). | B | TSR-02 | SM-14 | fault injection and directed test |
| HSR-10 | Each alarm shall be latched in its own clock domain, cross through its own synchroniser, and leave the IP as a dual-rail signal. | B | TSR-05 | SM-12 | fault injection and directed test |
| HSR-16 | Software shall be able to inject one error before the detector of each added mechanism and to read its alarm back. The injection shall be one shot, need a key, be refused while a transfer runs, and never change a functional value. | B | TSR-05 | SM-12 | fault injection and directed test |
| HSR-11 | EXTERNAL, SoC: monitor i_clk_apb, i_clk_axi and i_clk_serial for stop and wrong frequency with an independent reference. Alarm within 1 ms. | B | TSR-06 | SM-15 | SoC integration review and SoC level test |
| HSR-12 | EXTERNAL, SoC: monitor i_rst_n_apb, i_rst_n_axi, i_rst_n_serial and the three synchronised resets that the IP shall bring out. Alarm within 1 ms. | B | TSR-06 | SM-16 | SoC integration review and SoC level test |
| HSR-13 | EXTERNAL, SoC: run LBIST on the IP at each power-up before the first access. | B | TSR-05 | SM-17 | SoC integration review and SoC level test |
| HSR-14 | The existing checks of command fields and read length shall stay active in every configuration. | B | TSR-02 | SM-02, SM-03 | regression tests of the IP |
| HSR-15 | With PARA_ASIL_TARGET 0 the IP shall behave cycle for cycle like the present RTL. | B | TSR-07 | IP | regression and equivalence check |

## 6. Safety mechanisms

### Lockstep rules

| Lockstep | Clock | Logic inside |
|---|---|---|
| SM-06 | `i_clk_serial` | arbiter, XIP serial block, both engines without the samplers, `m_ospi_indirect_rsp` |
| SM-10A | `i_clk_axi` | `m_ospi_axi_xip`, `m_ospi_xip_rsp_pack` |
| SM-10B | `i_clk_apb` | `m_ospi_apb_decode`, `m_ospi_indirect` |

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
2. Write the key, set one bit of `ospi_err_inj`, and start a read that uses the checker.
3. Read the alarm status and both alarm rails within the sum of FDTI and FRTI.
4. Clear the status, run a good transfer, and repeat for the next checker.
5. Lock the injection again. A missing alarm means that the checker is lost.

The injection of SM-06, SM-10A and SM-10B inverts one compared bit; the LBIST covers the rest of the comparator. The registers are `ospi_err_key`, `ospi_err_inj`, `ospi_err_inj_sts` and `ospi_alm`; the steps are in section 11.2 of the specification.

| ID | Name | Type | Principle | Alarm | DC RF | DC latent | FDTI + FRTI (ms) | FTTI (ms) | Coverage basis | Confidence |
|---|---|---|---|---|---|---|---|---|---|---|
| SM-01 | DQS timeout | temporal monitoring | Ends an octal DDR read when no strobe arrives for 256 serial cycles after SCLK stopped. | SLVERR for XIP, sticky rx_err for indirect reads | 60.00 % | 60.00 % | 0.011 | 10 | low: sees a missing strobe, not wrong data; a detected fault latches an alarm or error, so it is not latent | assumed |
| SM-02 | XIP short read check | plausibility check | A read that ends with bytes missing is marked, and the burst ends with SLVERR. | SLVERR | 60.00 % | 60.00 % | 0.011 | 10 | low: sees missing bytes before the response FIFO only; a detected fault latches an alarm or error, so it is not latent | assumed |
| SM-03 | Command legality check | plausibility check | An illegal command field is refused before chip select falls. | sticky fl_err, SLVERR for XIP | 10.00 % | 10.00 % | 0.011 | 10 | about 15 of the 147 command bits can become illegal, so 10 %; a detected fault latches an alarm or error, so it is not latent | assumed |
| SM-04 | Word EDC with sequence | information redundancy | CRC-8 over each 32-bit word, its flags and a sequence count that both sides keep. It crosses the FIFO with the word. | alm_edc_*, SLVERR or PSLVERR | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, information redundancy: high; the count finds lost, repeated and swapped words; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-05 | Command and configuration CRC | information redundancy | CRC-16 with each command, XIP request and AXI configuration, CRC-8 with the enable bundle and the completion. Commands are checked before chip select falls; both configuration copies are checked all the time and sent again every 32768 APB cycles (0.33 ms at 100 MHz). | alm_crc_*, command refused | 99.00 % | 99.00 % | 1.11 | 10 | ISO 26262-5 Annex D, information redundancy: high; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-06 | Serial domain lockstep (DCLS) | hardware redundancy | Second copy of the arbiter, XIP serial block and engines, all in i_clk_serial. Its inputs are 2 cycles late and it leaves reset 2 cycles later; the main outputs are delayed by 2 cycles only for the compare. | alm_dcls_ser, fail-stop: chip select high, outputs off | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, hardware redundancy: high; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-07 | Transaction watchdogs | temporal monitoring | Ends an AXI burst or an indirect command that exceeds a programmed time, 5 ms at most. | alm_wdt_*, SLVERR | 90.00 % | 90.00 % | 5.1 | 10 | ISO 26262-5 Annex D, time monitoring: medium; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-08 | CSR parity | information redundancy | One parity bit for each register byte, checked every cycle. | alm_csr | 60.00 % | 60.00 % | 0.011 | 10 | ISO 26262-5 Annex D, one-bit redundancy: low; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-09 | CSR shadow copy | information redundancy | Inverted copy of each register, compared every cycle. | alm_csr | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, block replication: high; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-10A | AXI domain lockstep (DCLS) | hardware redundancy | Second copy of u_axi_xip and u_xip_rsp_pack, all in i_clk_axi, with the same 2 cycle offset. | alm_dcls_axi, SLVERR | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, hardware redundancy: high; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-10B | APB domain lockstep (DCLS) | hardware redundancy | Second copy of u_apb_decode and of the u_indirect, all in i_clk_apb, with the same 2 cycle offset. | alm_dcls_apb, PSLVERR | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, hardware redundancy: high; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-11 | Bus EDC | information redundancy | Codes on the AXI and APB address and data. A wrong address or write code refuses the access; the read code is checked by the bus manager. | alm_bus_edc | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, information redundancy: high; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-12 | Alarm collector with self-test | self-test | Latches every alarm, drives a dual-rail output, and lets software inject one error into each checker at start-up. | o_safety_alarm_p/n | 0.00 % | 90.00 % | 51 | n/a | one injection for each checker and alarm | assumed |
| SM-13 | Duplicate capture | hardware redundancy | Second DQS capture and second SDR sampler. This is not a lockstep: only the words are compared, in i_clk_serial, when the engine takes a word. | alm_capture, SLVERR | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, hardware redundancy: high; a detected fault latches an alarm or error, so it is not latent | literature |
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

### Evidence of the coverage

A mechanism that runs only at start-up or on demand gets no credit for transient faults.

| ID | Name | Runs | DC permanent | DC transient | DC latent | Method | Formula or basis | Campaigns | Confidence |
|---|---|---|---|---|---|---|---|---|---|
| SM-01 | DQS timeout | not stated | 60.00 % | 60.00 % | 60.00 % | not stated | low: sees a missing strobe, not wrong data; a detected fault latches an alarm or error, so it is not latent | - | assumed |
| SM-02 | XIP short read check | not stated | 60.00 % | 60.00 % | 60.00 % | not stated | low: sees missing bytes before the response FIFO only; a detected fault latches an alarm or error, so it is not latent | - | assumed |
| SM-03 | Command legality check | not stated | 10.00 % | 10.00 % | 10.00 % | not stated | about 15 of the 147 command bits can become illegal, so 10 %; a detected fault latches an alarm or error, so it is not latent | - | assumed |
| SM-04 | Word EDC with sequence | not stated | 99.00 % | 99.00 % | 99.00 % | not stated | ISO 26262-5 Annex D, information redundancy: high; the count finds lost, repeated and swapped words; a detected fault latches an alarm or error, so it is not latent | FI-01, FI-09 | literature |
| SM-05 | Command and configuration CRC | not stated | 99.00 % | 99.00 % | 99.00 % | not stated | ISO 26262-5 Annex D, information redundancy: high; a detected fault latches an alarm or error, so it is not latent | FI-02 | literature |
| SM-06 | Serial domain lockstep (DCLS) | not stated | 99.00 % | 99.00 % | 99.00 % | not stated | ISO 26262-5 Annex D, hardware redundancy: high; a detected fault latches an alarm or error, so it is not latent | FI-03 | literature |
| SM-07 | Transaction watchdogs | not stated | 90.00 % | 90.00 % | 90.00 % | not stated | ISO 26262-5 Annex D, time monitoring: medium; a detected fault latches an alarm or error, so it is not latent | FI-07 | literature |
| SM-08 | CSR parity | not stated | 60.00 % | 60.00 % | 60.00 % | not stated | ISO 26262-5 Annex D, one-bit redundancy: low; a detected fault latches an alarm or error, so it is not latent | - | literature |
| SM-09 | CSR shadow copy | not stated | 99.00 % | 99.00 % | 99.00 % | not stated | ISO 26262-5 Annex D, block replication: high; a detected fault latches an alarm or error, so it is not latent | FI-06 | literature |
| SM-10A | AXI domain lockstep (DCLS) | not stated | 99.00 % | 99.00 % | 99.00 % | not stated | ISO 26262-5 Annex D, hardware redundancy: high; a detected fault latches an alarm or error, so it is not latent | FI-04 | literature |
| SM-10B | APB domain lockstep (DCLS) | not stated | 99.00 % | 99.00 % | 99.00 % | not stated | ISO 26262-5 Annex D, hardware redundancy: high; a detected fault latches an alarm or error, so it is not latent | - | literature |
| SM-11 | Bus EDC | not stated | 99.00 % | 99.00 % | 99.00 % | not stated | ISO 26262-5 Annex D, information redundancy: high; a detected fault latches an alarm or error, so it is not latent | - | literature |
| SM-12 | Alarm collector with self-test | not stated | 0.00 % | 0.00 % | 90.00 % | not stated | one injection for each checker and alarm | - | assumed |
| SM-13 | Duplicate capture | not stated | 99.00 % | 99.00 % | 99.00 % | not stated | ISO 26262-5 Annex D, hardware redundancy: high; a detected fault latches an alarm or error, so it is not latent | FI-05 | literature |
| SM-14 | Pad output monitor | not stated | 90.00 % | 90.00 % | 90.00 % | not stated | ISO 26262-5 Annex D, monitored outputs: medium here, because it works only while a command runs; a detected fault latches an alarm or error, so it is not latent | - | literature |
| SM-15 | External clock monitor | not stated | 90.00 % | 90.00 % | 90.00 % | not stated | ISO 26262-5 Annex D, clock monitoring: medium; a detected fault latches an alarm or error, so it is not latent | FI-08 | literature |
| SM-16 | External reset monitor | not stated | 90.00 % | 90.00 % | 90.00 % | not stated | ISO 26262-5 Annex D, reset monitoring: medium; a detected fault latches an alarm or error, so it is not latent | - | literature |
| SM-17 | External start-up LBIST | not stated | 0.00 % | 0.00 % | 90.00 % | not stated | stuck-at coverage target of the test insertion | - | assumed |

### Error injection for software tests in silicon

Software uses these controls on the real chip to prove that each mechanism still detects an error and that its alarm arrives. Scope `detector`: the error enters before the check. Scope `alarm`: only the alarm is forced, so the detector stays untested.

| ID | Mechanism | State | Scope | Software control | Injected error | Expected reaction | Return to normal | Guard against unintended use | Hardware, evidence or reason |
|---|---|---|---|---|---|---|---|---|---|
| SM-01 | DQS timeout | absent | - | - | - | - | - | - | - |
| SM-02 | XIP short read check | absent | - | - | - | - | - | - | - |
| SM-03 | Command legality check | absent | - | - | - | - | - | - | - |
| SM-04 | Word EDC with sequence | implemented | detector | ospi_err_inj, bit of edc_tx, edc_rx, edc_xip | inverts one check bit after generation in the chosen direction | alm_edc_*, SLVERR or PSLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | m_ospi.sv:2360 |
| SM-05 | Command and configuration CRC | implemented | detector | ospi_err_inj, bit of crc_cmd, crc_req, crc_cfg, crc_ctrl, crc_rsp | inverts one CRC bit after generation; the command is refused, so chip select stays high | alm_crc_*, command refused and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | m_ospi.sv:2360 |
| SM-06 | Serial domain lockstep (DCLS) | implemented | detector | ospi_err_inj, bit of dcls_ser | inverts one compared bit | alm_dcls_ser, fail-stop: chip select high, outputs off and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | m_ospi.sv:2360 |
| SM-07 | Transaction watchdogs | implemented | detector | ospi_err_inj, bit of wdt_axi, wdt_apb | loads a limit of a few cycles for the next transfer | alm_wdt_*, SLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | m_ospi.sv:2360 |
| SM-08 | CSR parity | implemented | detector | ospi_err_inj, bit of csr | inverts one stored parity bit | alm_csr and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | m_ospi.sv:2360 |
| SM-09 | CSR shadow copy | planned | detector | ospi_err_inj, bit of csr | inverts one bit of the shadow copy at the compare | alm_csr and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | XOR or limit change at the checker; controls in u_err_inj |
| SM-10A | AXI domain lockstep (DCLS) | planned | detector | ospi_err_inj, bit of dcls_axi | inverts one compared bit | alm_dcls_axi, SLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | XOR or limit change at the checker; controls in u_err_inj |
| SM-10B | APB domain lockstep (DCLS) | planned | detector | ospi_err_inj, bit of dcls_apb | inverts one compared bit | alm_dcls_apb, PSLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | XOR or limit change at the checker; controls in u_err_inj |
| SM-11 | Bus EDC | planned | detector | ospi_err_inj, bit of bus_edc | inverts one bit of the received code, and one bit of the read code sent to the bus manager | alm_bus_edc and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | XOR or limit change at the checker; controls in u_err_inj |
| SM-12 | Alarm collector with self-test | implemented | detector | ospi_err_inj, every bit, one after the other | an error at each checker, so that each alarm input and both rails are seen | o_safety_alarm_p/n | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | m_ospi.sv:2360 |
| SM-13 | Duplicate capture | implemented | detector | ospi_err_inj, bit of capture | inverts one bit of the second captured word at the compare | alm_capture, SLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | m_ospi.sv:2360 |
| SM-14 | Pad output monitor | planned | detector | ospi_err_inj, bit of pad | inverts one monitored bit at the compare during a test command | alm_pad and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | XOR or limit change at the checker; controls in u_err_inj |
| SM-15 | External clock monitor | by the integrator | - | - | - | SoC clock alarm, not through the IP | - | - | AOU-04 |
| SM-16 | External reset monitor | by the integrator | - | - | - | SoC reset alarm, not through the IP | - | - | AOU-05 |
| SM-17 | External start-up LBIST | by the integrator | - | - | - | SoC self-test result | - | - | AOU-06 |

Software test sequence, for each row: bring the element into the state that the guard requires, clear the status, activate the control, wait for the expected reaction within FDTI + FRTI, then return to normal and check that no alarm is left. A missing reaction is a failure of the mechanism.

| ID | Activate | Check | Return to normal |
|---|---|---|---|
| SM-04 | ospi_err_inj, bit of edc_tx, edc_rx, edc_xip | alm_edc_*, SLVERR or PSLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-05 | ospi_err_inj, bit of crc_cmd, crc_req, crc_cfg, crc_ctrl, crc_rsp | alm_crc_*, command refused and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-06 | ospi_err_inj, bit of dcls_ser | alm_dcls_ser, fail-stop: chip select high, outputs off and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-07 | ospi_err_inj, bit of wdt_axi, wdt_apb | alm_wdt_*, SLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-08 | ospi_err_inj, bit of csr | alm_csr and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-09 | ospi_err_inj, bit of csr | alm_csr and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-10A | ospi_err_inj, bit of dcls_axi | alm_dcls_axi, SLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-10B | ospi_err_inj, bit of dcls_apb | alm_dcls_apb, PSLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-11 | ospi_err_inj, bit of bus_edc | alm_bus_edc and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-12 | ospi_err_inj, every bit, one after the other | o_safety_alarm_p/n | the bit clears itself; software clears the status and runs a good transfer |
| SM-13 | ospi_err_inj, bit of capture | alm_capture, SLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-14 | ospi_err_inj, bit of pad | alm_pad and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |

### Mechanisms found in the RTL

| ID | Name | State in the RTL | Evidence | Note |
|---|---|---|---|---|
| SM-01 | DQS timeout | partial | m_ospi_ddr_engine.sv:581, m_ospi_ddr_engine.sv:594, m_ospi_ddr_engine.sv:571 | octal DDR reads only; an extra strobe edge is not seen |
| SM-02 | XIP short read check | partial | m_ospi_xip_serial.sv:100, m_ospi_xip_serial.sv:116, m_ospi_xip_rsp_pack.sv:104 | no check of data, address or of words lost after the FIFO |
| SM-03 | Command legality check | partial | m_ospi_controller_engine.sv:287, m_ospi_controller_engine.sv:884, m_ospi_ddr_engine.sv:415 | a wrong but legal opcode or address is accepted |
| SM-04 | Word EDC with sequence | implemented | m_ospi.sv:1671, m_ospi.sv:1688, m_ospi.sv:1705, m_ospi.sv:1722, m_ospi.sv:1739, m_ospi.sv:1756, m_ospi_edc_seq.sv:73 |  |
| SM-05 | Command and configuration CRC | implemented | m_ospi_code_axi.sv:72, m_ospi_code_serial.sv:88, m_ospi_code_serial.sv:98, m_ospi_code_serial.sv:108, m_ospi_code_apb.sv:102, m_ospi_code_apb.sv:114 |  |
| SM-06 | Serial domain lockstep (DCLS) | implemented | m_ospi.sv:1918, m_ospi_dcls_cmp.sv:65 |  |
| SM-07 | Transaction watchdogs | implemented | m_ospi.sv:1935, m_ospi.sv:1947, m_ospi_watchdog.sv:52 |  |
| SM-08 | CSR parity | implemented | m_ospi.sv:2001, m_ospi_csr_guard.sv:163 |  |
| SM-09 | CSR shadow copy | absent | - |  |
| SM-10A | AXI domain lockstep (DCLS) | absent | - |  |
| SM-10B | APB domain lockstep (DCLS) | absent | - |  |
| SM-11 | Bus EDC | absent | - |  |
| SM-12 | Alarm collector with self-test | implemented | m_ospi.sv:2323, m_ospi.sv:2360, m_ospi_fault.sv:192 |  |
| SM-13 | Duplicate capture | implemented | m_ospi.sv:2030, m_ospi_capture_dup.sv:105 |  |
| SM-14 | Pad output monitor | absent | - |  |
| SM-15 | External clock monitor | external | - |  |
| SM-16 | External reset monitor | external | - |  |
| SM-17 | External start-up LBIST | external | - |  |

### Answers to the findings of the RTL scan

| ID | Answer |
|---|---|
| RF-001 | Pair of SM-13. Common clock, reset and pads: DFI-01, DFI-02 and DFI-09. |
| RF-002 | Pair of SM-13. Common clock, reset and pads: DFI-01, DFI-02 and DFI-09. |
| RF-003 | Lockstep pair. Common clock and reset: DFI-01 and DFI-02; the copy runs 2 cycles late and leaves reset 2 cycles later. |
| RF-004 | Lockstep pair. Common clock and reset: DFI-01 and DFI-02; the copy runs 2 cycles late and leaves reset 2 cycles later. |
| RF-005 | Lockstep pair. Common clock and reset: DFI-01 and DFI-02; the copy runs 2 cycles late and leaves reset 2 cycles later. |
| RF-006 | Lockstep pair. Common clock and reset: DFI-01 and DFI-02; the copy runs 2 cycles late and leaves reset 2 cycles later. |
| RF-007 | The injection sits at the compare behind this block: SM-04, SM-05 and SM-11 have a bit in ospi_err_inj. |

### Answers to the mechanism candidates of the RTL scan

| ID | Answer |
|---|---|
| SC-001 | SM-13 |
| SC-002 | Code generator used by SM-04, SM-05 and SM-11; it is counted in the blocks of those mechanisms. |
| SC-003 | Code generator used by SM-04, SM-05 and SM-11; it is counted in the blocks of those mechanisms. |
| SC-004 | Compare part of SM-06, SM-10A and SM-10B; one instance in each region. |
| SC-005 | SM-06 |
| SC-006 | SM-04 |
| SC-007 | SM-04 |
| SC-008 | SM-12 |
| SC-009 | SM-12 |
| SC-010 | SM-07 |
| SC-011 | SM-12 |
| SC-012 | Reset observation outputs for the external monitor SM-16; no monitor in the IP. |
| SC-013 | SM-05 |
| SC-014 | SM-12 |
| SC-015 | Signals of the lockstep blocks; see SM-06, SM-10A and SM-10B. |
| SC-016 | SM-07 |
| SC-017 | No safety mechanism: refuses a role change while the IP is busy; it does not detect a hardware fault. |
| SC-018 | No safety mechanism: check of the target word length, a function of the IP. |
| SC-019 | Not in this build: the pointer checks of SM-04 and the second key exist only with PARA_ASIL_TARGET = 2. |
| SC-020 | Not in this build: the pointer checks of SM-04 and the second key exist only with PARA_ASIL_TARGET = 2. |
| SC-021 | No safety mechanism: range check of the AXI request, a function of the IP. |
| SC-022 | SM-13 |
| SC-023 | Not in this build: the pointer checks of SM-04 and the second key exist only with PARA_ASIL_TARGET = 2. |
| SC-024 | SM-05 |
| SC-025 | SM-05 |
| SC-026 | SM-05 |
| SC-027 | SM-05 |
| SC-028 | SM-05 |
| SC-029 | SM-05 |
| SC-030 | SM-08 |
| SC-031 | SM-08 |
| SC-032 | Compare part of SM-06, SM-10A and SM-10B; one instance in each region. |
| SC-033 | Compare part of SM-06, SM-10A and SM-10B; one instance in each region. |
| SC-034 | SM-01 |
| SC-035 | SM-12 |
| SC-036 | No mechanism of its own: interrupt test, which injects no hardware fault. |
| SC-037 | SM-07 |
| SC-038 | Part of SM-04 and SM-07: removes the rest of a burst after a wrong word and starts the time limit. |
| SC-039 | No mechanism of its own: registers of SM-07 and SM-12, and the interrupt test, which injects no hardware fault. |
| SC-040 | No mechanism of its own: registers of SM-07 and SM-12, and the interrupt test, which injects no hardware fault. |
| SC-041 | No mechanism of its own: registers of SM-07 and SM-12, and the interrupt test, which injects no hardware fault. |
| SC-042 | No mechanism of its own: registers of SM-07 and SM-12, and the interrupt test, which injects no hardware fault. |
| SC-043 | No mechanism of its own: registers of SM-07 and SM-12, and the interrupt test, which injects no hardware fault. |

### Protection of each block (CFG-3)

| Block | State | Protected by | Failure modes without a mechanism |
|---|---|---|---|
| m_ospi/glue modules of m_ospi | partly covered | SM-04, SM-05, SM-07 | FM-003, FM-004, FM-190 |
| m_ospi/u_apb_decode | NOT covered | - | FM-011, FM-012, FM-013, FM-014 |
| m_ospi/u_csr_ospi | partly covered | SM-08 | FM-017, FM-018 |
| m_ospi/u_indirect | covered | SM-03, SM-07 | - |
| m_ospi/u_indirect_rsp | covered | SM-06, SM-07 | - |
| m_ospi/u_axi_xip | partly covered | SM-03, SM-07 | FM-029, FM-030 |
| m_ospi/u_xip_rsp_pack | partly covered | SM-07 | FM-033, FM-034 |
| m_ospi/u_xip_serial | covered | SM-02, SM-06 | - |
| m_ospi/u_arb | covered | SM-03, SM-06, SM-07 | - |
| m_ospi/u_rst_sync | covered | SM-07, SM-16 | - |
| m_ospi/u_pin_mux | NOT covered | - | FM-055 |
| m_ospi/u_ctrl_event_sync | NOT covered | - | FM-057, FM-058, FM-187, FM-192 |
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
| m_ospi/u_ctrl_core/own logic of u_ctrl_core | NOT covered | - | FM-056 |
| m_ospi/u_ctrl_core/u_controller_engine | covered | SM-06 | - |
| m_ospi/u_ctrl_core/u_sdr_sampler | covered | SM-13 | - |
| m_ospi/u_ctrl_core/u_ddr_engine | covered | SM-06 | - |
| m_ospi/u_ctrl_core/u_dqs_capture | covered | SM-01, SM-13 | - |
| m_ospi/target role blocks | not safety related | - | - |
| m_ospi/clock and reset distribution | partly covered | SM-04, SM-06, SM-08, SM-15, SM-16 | FM-053 |
| m_ospi/u_edc_tx_gen, u_edc_rx_chk | safety mechanism | - | - |
| m_ospi/u_edc_tx_chk, u_edc_rx_gen, u_edc_xip_gen | safety mechanism | - | - |
| m_ospi/u_edc_xip_chk | safety mechanism | - | - |
| m_ospi/u_crc_cfg_gen, u_crc_ctrl_gen, u_crc_ind_gen, u_crc_rsp_chk | safety mechanism | - | - |
| m_ospi/u_crc_cfg_chk, u_crc_xip_gen, u_crc_req_gen | safety mechanism | - | - |
| m_ospi/u_crc_ctrl_chk, u_crc_cmd_chk, u_crc_req_chk, u_crc_rsp_gen | safety mechanism | - | - |
| m_ospi/u_dcls_serial copy | safety mechanism | - | - |
| m_ospi/u_dcls_serial.u_dcls_cmp | safety mechanism | - | - |
| m_ospi/u_wdt_axi | safety mechanism | - | - |
| m_ospi/u_wdt_apb | safety mechanism | - | - |
| m_ospi/u_csr_guard, parity | safety mechanism | - | - |
| m_ospi/u_ctrl_core/u_capture_dup, u_cap_event_sync | safety mechanism | - | - |
| m_ospi/u_fault | safety mechanism | - | - |
| m_ospi/u_err_inj | safety mechanism | - | - |

### Protection of each data route (CFG-3)

**R1 XIP request to the octal DDR engine**

| From | To | Protected by | Note |
|---|---|---|---|
| SoC bus managers | u_axi_xip | UNPROTECTED | bare AXI data in this configuration; SM-11 closes it for ASIL D |
| u_axi_xip | u_xip_req_mailbox | SM-05 |  |
| u_xip_req_mailbox | u_xip_serial | SM-05 |  |
| u_xip_serial | u_arb | SM-06 |  |
| u_arb | u_ddr_engine | SM-06 |  |
| u_ddr_engine | own logic of u_ctrl_core | UNPROTECTED | no monitor behind the muxes in this configuration; SM-14 closes it for ASIL D |
| own logic of u_ctrl_core | u_pin_mux | UNPROTECTED | no monitor behind the muxes in this configuration; SM-14 closes it for ASIL D |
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
| u_xip_rsp_pack | u_axi_xip | UNPROTECTED | bare AXI data in this configuration; SM-11 closes it for ASIL D |
| u_axi_xip | SoC bus managers | UNPROTECTED | bare AXI data in this configuration; SM-11 closes it for ASIL D |

**R3 XIP read data, single data rate**

| From | To | Protected by | Note |
|---|---|---|---|
| External serial flash | u_sdr_sampler | UNPROTECTED | outside the IP: board, pads and flash; image CRC or ECC checked by the SoC (AOU-03) |
| u_sdr_sampler | u_controller_engine | SM-13 |  |
| u_controller_engine | u_xip_serial | SM-06 |  |
| u_xip_serial | u_afifo_wr | SM-04 |  |
| u_afifo_wr | u_mem | SM-04 |  |
| u_mem | u_afifo_rd | SM-04 |  |
| u_afifo_rd | u_xip_rsp_pack | SM-04 |  |
| u_xip_rsp_pack | u_axi_xip | UNPROTECTED | bare AXI data in this configuration; SM-11 closes it for ASIL D |
| u_axi_xip | SoC bus managers | UNPROTECTED | bare AXI data in this configuration; SM-11 closes it for ASIL D |

**R4 Indirect command**

| From | To | Protected by | Note |
|---|---|---|---|
| SoC bus managers | u_apb_decode | UNPROTECTED | software reads the registers back before the start (AOU-08); SM-10B and SM-11 close it for ASIL D |
| u_apb_decode | u_csr_ospi | UNPROTECTED | software reads the registers back before the start (AOU-08); SM-10B and SM-11 close it for ASIL D |
| u_csr_ospi | u_indirect | SM-08 |  |
| u_indirect | u_indirect_cmd_mailbox | SM-05 |  |
| u_indirect_cmd_mailbox | u_arb | SM-05 |  |
| u_arb | u_controller_engine | SM-06 |  |
| u_controller_engine | own logic of u_ctrl_core | UNPROTECTED | no monitor behind the muxes in this configuration; SM-14 closes it for ASIL D |
| own logic of u_ctrl_core | u_pin_mux | UNPROTECTED | no monitor behind the muxes in this configuration; SM-14 closes it for ASIL D |
| u_pin_mux | External serial flash | UNPROTECTED | outside the IP: board, pads and flash; image CRC or ECC checked by the SoC (AOU-03) |

**R5 Indirect write data**

| From | To | Protected by | Note |
|---|---|---|---|
| SoC bus managers | u_apb_decode | UNPROTECTED | bare APB data; software verifies the flash after a program (AOU-08); SM-11 closes it for ASIL D |
| u_apb_decode | glue modules of m_ospi | SM-04 |  |
| glue modules of m_ospi | u_afifo_wr | SM-04 |  |
| u_afifo_wr | u_mem | SM-04 |  |
| u_mem | u_afifo_rd | SM-04 |  |
| u_afifo_rd | u_controller_engine | SM-04 |  |
| u_controller_engine | own logic of u_ctrl_core | UNPROTECTED | no monitor behind the muxes in this configuration; SM-14 closes it for ASIL D |
| own logic of u_ctrl_core | u_pin_mux | UNPROTECTED | no monitor behind the muxes in this configuration; SM-14 closes it for ASIL D |
| u_pin_mux | External serial flash | UNPROTECTED | outside the IP: board, pads and flash; image CRC or ECC checked by the SoC (AOU-03) |

**R6 Indirect read data**

| From | To | Protected by | Note |
|---|---|---|---|
| External serial flash | u_sdr_sampler | UNPROTECTED | outside the IP: board, pads and flash; image CRC or ECC checked by the SoC (AOU-03) |
| u_sdr_sampler | u_controller_engine | SM-13 |  |
| u_controller_engine | u_afifo_wr | SM-04 |  |
| u_afifo_wr | u_mem | SM-04 |  |
| u_mem | u_afifo_rd | SM-04 |  |
| u_afifo_rd | u_apb_decode | SM-04 |  |
| u_apb_decode | SoC bus managers | UNPROTECTED | bare APB data; the image CRC of the software covers it (AOU-03); SM-11 closes it for ASIL D |

**R7 Configuration to the AXI domain**

| From | To | Protected by | Note |
|---|---|---|---|
| u_csr_ospi | u_cfg_mailbox_axi | SM-05 |  |
| u_cfg_mailbox_axi | u_axi_xip | SM-05 |  |

## 7. Dependent failure analysis

| ID | Class | Initiator | Redundancy | Elements | Coupling | Avoid or control | Mechanisms | Measure checked against the same initiator | Verification | Result |
|---|---|---|---|---|---|---|---|---|---|---|
| DFI-01 | - | Common clock | - | each lockstep pair SM-06, SM-10A, SM-10B; both captures of SM-13 | one clock for main and copy | copy runs 2 cycles late; external clock monitor SM-15 (AOU-04) | - | - | - | low with SM-15, open without it |
| DFI-02 | - | Common reset | - | each lockstep pair | one synchronised reset for both | the reset of the copy comes 2 cycles after the reset of the main logic from two extra flops in m_ospi_dcls_cmp; external reset monitor SM-16 (AOU-05) | - | - | - | low with SM-16, open without it |
| DFI-03 | - | Common supply and temperature | - | each lockstep pair | one supply domain | 2 cycle offset; supply and temperature monitor in the SoC (AOU-07) | - | - | - | to be confirmed by the integrator |
| DFI-04 | - | Placement | - | each lockstep pair; both captures of SM-13 | adjacent cells, shared routing | separate regions in the floorplan | - | - | - | to be verified in layout |
| DFI-05 | - | Shared input value | - | each lockstep pair | both copies use the same synchronised value | each such value carries its own code (SM-04, SM-05) or is compared (SM-13); a separate synchroniser for each copy would cause false alarms | - | - | - | single control bits such as FIFO flags are covered by SM-04 and SM-07 |
| DFI-06 | - | Scan logic | - | all clocks and resets | i_scan_mode switches every clock and reset mux | tie-off of the integrator (AOU-12) | - | - | - | to be confirmed by the integrator |
| DFI-07 | - | Synthesis | - | each lockstep pair, CSR shadow copy, EDC logic | the tool can merge equal flops | keep attribute on the second capture, constraints of the specification section 17.3, and a netlist check | - | - | - | to be verified after synthesis |
| DFI-08 | - | Shared alarm collector | - | all checkers and u_fault | one collector for all alarms | dual-rail output, start-up injection SM-12; SLVERR is a second path | - | - | - | low |
| DFI-09 | - | Shared pads | - | both captures of SM-13 | the same input pads and strobe | image CRC or ECC (AOU-03) | - | - | - | outside the IP |

## 8. FMEDA results

### Sensitivity of the result

| Check, permanent / transient | CFG-3, limit 90 % |
| --- | --- |
| SPFM of this version, all goals together | 91.7 % / 95.5 % |
| Version 0.3, before the campaign | 93.8 % / 95.2 % |
| Functional logic alone | **86.7 %** / 93.8 % |
| Every coverage capped at 99 % | 91.7 % / 95.2 % |
| Lockstep coverage 97 % in place of 99 % | 91.4 % / 95.3 % |
| Lockstep coverage 95 % in place of 99 % | 91.2 % / 95.0 % |
| Without the SoC part (CFG-3N) | 91.3 % / 95.5 % |

Bold values miss the limit. Values are rounded down. The table adds up all goals; the verdict above uses the weakest goal and can be lower by some tenths. The added hardware of the recommendations is not counted.

### Use of the fault injection results

The campaign of 2026-12-29 (`FAULT_INJECTION_REPORT_2026-12-29.md`) measured the share of faults that reach the pins without an alarm, block by block. Step 1 was scored first. Steps 2 to 4 were fixed after that score and before the final one:

1. A coverage that the RTL cannot give was removed: SM-11 for a wrong register read or write path, SM-04 for a TX word that is wrong before its code is made, and SM-05 for a command that is wrong before its code is made.
2. A block with a measured residual worse than the model gets the upper 95 % bound of the measurement. The difference is in the rows "Failure at the pins without an alarm".
3. A block that step 1 made too pessimistic for transient faults gets the upper 95 % bound as well. The campaign flipped flops only.
4. All other blocks keep the assumed values, also where the measurement is better.

Measured over the blocks with rows, without the SoC part, permanent / transient: 94.44 % +- 0.50 / 99.32 % +- 0.20. The campaign counts every pin difference as a failure, so its residuals are high rather than low.

### Failure rates

The rates are assumptions with a source, fixed before the first score of this version. Foundry data will not be supplied.

| Rate | Value | Source and steps |
| --- | --- | --- |
| Logic, permanent, FIT per million gates | 5 | IEC TR 62380 die model for MOS digital logic: 3.4e-6 FIT per transistor-group unit and 1.7 FIT base, 4 million transistors for 1 Mgate, 10 years of process maturity, motor-control mission profile, junction 15 K above ambient, divided by the on-time ratio 0.058: 4.57 FIT per operating hour, rounded up. Coefficients taken second-hand (github.com/evan-rw/IECTR62380), not checked against the standard; profile from TI SLOA294A |
| Memory, permanent, FIT/Mbit | 1 | engineering assumption; no effect on the result, because the IP has no memory macro |
| Flop, transient, FIT per million flops | 400 | AMD UG116 revision 10.22, 45 nm configuration cell: 177 FIT/Mb measured, New York City, neutrons only; doubled for alpha particles (assumed) and rounded up. A flop is taken like this cell (assumed) |
| Memory, transient, FIT/Mbit | 750 | AMD UG116 revision 10.22, 45 nm block RAM: 370 FIT/Mb measured, New York City, neutrons only; doubled for alpha particles (assumed) and rounded up |

The SPFM is a ratio inside one fault type, so a common factor on a rate does not change it. The rates decide the PMHF only:

| Rates | SPFM permanent / transient | PMHF of CFG-3, FIT |
| --- | --- | --- |
| Rates of this version | 91.58 % / 95.43 % | 0.1998 |
| Rates of version 0.5 | 91.58 % / 95.43 % | 0.2134 |
| Permanent rate / 5 | 91.58 % / 95.43 % | 0.1656 |
| Permanent rate x 5 | 91.58 % / 95.43 % | 0.3706 |
| Transient rates / 5 | 91.58 % / 95.43 % | 0.0741 |
| Transient rates x 5 | 91.58 % / 95.43 % | 0.8281 |
| All rates x 5 | 91.58 % / 95.43 % | 0.9989 |

Not counted: package failures, single event transients in combinational cells, altitude above sea level. AMD measured at New York City sea level without alpha particles; the factor 2 for them is an assumption.

Limits for ASIL B: SPFM >= 90 %, LFM >= 60 %, PMHF < 10 FIT (10 % share of the item target).

Selected configuration, failure modes ranked by residual failure rate:

| Row | Block | Type | Failure mode | Lambda (FIT) | DC RF | Residual (FIT) |
|---|---|---|---|---|---|---|
| FM-028 | AXI | transient | Wrong address, length or command | 0.06240 | 10.00 % | 0.056160 |
| FM-034 | PACK | transient | Beat data or byte lane wrong | 0.04064 | 0.00 % | 0.040640 |
| FM-030 | AXI | transient | Wrong RDATA, RID, RRESP or RLAST | 0.02600 | 0.00 % | 0.026000 |
| FM-018 | CSR | transient | Address, write or read data wrong | 0.04290 | 0.00 % | 0.008854 |
| FM-004 | TOPGLUE | transient | TX word or FIFO strobe wrong, checked RX word altered | 0.01498 | 0.00 % | 0.006887 |
| FM-027 | AXI | permanent | Wrong address, length or command | 0.00714 | 10.00 % | 0.006426 |
| FM-191 | CAP2 | transient | Failure at the pins without an alarm | 0.00624 | 0.00 % | 0.006243 |
| FM-017 | CSR | permanent | Address, write or read data wrong | 0.00550 | 0.00 % | 0.005505 |
| FM-033 | PACK | permanent | Beat data or byte lane wrong | 0.00510 | 0.00 % | 0.005104 |
| FM-015 | CSR | permanent | Register bit wrong | 0.01219 | 60.00 % | 0.004876 |
| FM-023 | IND | permanent | Command bit wrong | 0.00513 | 10.00 % | 0.004613 |
| FM-193 | FAULT | transient | Failure at the pins without an alarm | 0.00426 | 0.00 % | 0.004256 |
| FM-190 | TOPGLUE | permanent | Failure at the pins without an alarm | 0.00351 | 0.00 % | 0.003513 |
| FM-192 | EVT | transient | Failure at the pins without an alarm | 0.00333 | 0.00 % | 0.003334 |
| FM-029 | AXI | permanent | Wrong RDATA, RID, RRESP or RLAST | 0.00298 | 0.00 % | 0.002975 |

The complete tables are in the workbook.

### Result of each safety goal (CFG-3)

| Goal | Text | ASIL | SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Limits (SPFM, LFM, PMHF) | Unused allowance | Own modes controlled | Verdict | Failed gates |
|---|---|---|---|---|---|---|---|---|---|---|---|
| SG-01 | The IP shall not deliver wrong read data without an indication. | B | 91.58 % | 95.42 % | 94.53 % | 0.1998 | >= 90 %, >= 60 %, < 10 FIT | 15.81 % | 91.40 % | PASS | - |
| SG-02 | The IP shall not send an unrequested or altered program or erase command to the flash without an indication. | B | 93.67 % | 98.72 % | 93.84 % | 0.0623 | >= 90 %, >= 60 %, < 10 FIT | 36.70 % | 93.31 % | PASS | - |
| SG-03 | The IP shall not block a bus or a command without an indication. | B | 99.38 % | 99.48 % | 94.24 % | 0.0157 | >= 90 %, >= 60 %, < 10 FIT | 85.61 % | 99.02 % | PASS | - |

Each safety goal is judged on its own and the weakest one decides. A goal counts all failure modes of the blocks that can violate it; modes without effect on it are safe faults. `Own modes controlled` leaves these safe faults out: a low value next to a PASS means that the logic of this goal is weak and only small compared with its blocks. `Unused allowance` is the part of the permitted uncovered failure rate that is still free.

### Result of each block (CFG-3)

A block without protection stays visible here, also when the total passes.

| Block | Name | SPFM perm. | SPFM trans. | Residual (FIT) | Part of all residual | Note |
|---|---|---|---|---|---|---|
| AXI | u_axi_xip | 20.85 % | 20.85 % | 0.091735 | 43.54 % | weak |
| PACK | u_xip_rsp_pack | 19.80 % | 19.80 % | 0.045858 | 21.76 % | weak |
| CSR | u_csr_ospi | 43.20 % | 94.07 % | 0.020248 | 9.61 % | weak |
| TOPGLUE | glue modules of m_ospi | 67.09 % | 94.12 % | 0.012683 | 6.02 % | below the target |
| IND | u_indirect | 18.00 % | 95.43 % | 0.007410 | 3.51 % | weak |
| CAP2 | u_capture_dup, u_cap_event_sync | 100.00 % | 95.64 % | 0.006243 | 2.96 % | mechanism, counted in the LFM |
| FAULT | u_fault | 84.07 % | 86.35 % | 0.004637 | 2.20 % | mechanism, counted in the LFM |
| EVT | u_ctrl_event_sync | 55.76 % | 65.67 % | 0.004083 | 1.93 % | weak |
| CKTREE | clock and reset distribution | 86.10 % | - | 0.002850 | 1.35 % | below the target |
| SDR | u_controller_engine | 99.00 % | 99.00 % | 0.002347 | 1.11 % | - |
| DDR | u_ddr_engine | 99.00 % | 99.00 % | 0.002026 | 0.96 % | - |
| DQS | u_dqs_capture | 99.00 % | 99.00 % | 0.001376 | 0.65 % | - |
| APBDEC | u_apb_decode | 0.00 % | 0.00 % | 0.001205 | 0.57 % | UNPROTECTED |
| ARB | u_arb | 99.00 % | 99.00 % | 0.000759 | 0.36 % | - |
| XF_MEM | u_mem | 99.00 % | 99.87 % | 0.000748 | 0.35 % | - |
| COREMUX | own logic of u_ctrl_core | 0.00 % | - | 0.000690 | 0.32 % | UNPROTECTED |
| TXF_MEM | u_mem | 99.00 % | 99.87 % | 0.000681 | 0.32 % | - |
| RXF_MEM | u_mem | 99.00 % | 99.87 % | 0.000681 | 0.32 % | - |
| CRC_AXI | u_crc_cfg_chk, u_crc_xip_gen, u_crc_req_gen | 98.40 % | 100.00 % | 0.000452 | 0.21 % | mechanism, counted in the LFM |
| XIPMBX | u_xip_req_mailbox | 99.00 % | 99.86 % | 0.000433 | 0.20 % | - |
| RSTSYNC | u_rst_sync | 90.00 % | 90.00 % | 0.000348 | 0.16 % | - |
| CRC_SER | u_crc_ctrl_chk, u_crc_cmd_chk, u_crc_req_chk, u_crc_rsp_gen | 98.40 % | 100.00 % | 0.000333 | 0.15 % | mechanism, counted in the LFM |
| INDMBX | u_indirect_cmd_mailbox | 99.00 % | 99.86 % | 0.000318 | 0.15 % | - |
| XIPSER | u_xip_serial | 99.00 % | 99.00 % | 0.000265 | 0.12 % | - |
| CFGMBX | u_cfg_mailbox_axi | 99.00 % | 99.86 % | 0.000265 | 0.12 % | - |
| CRC_APB | u_crc_cfg_gen, u_crc_ctrl_gen, u_crc_ind_gen, u_crc_rsp_chk | 98.40 % | 100.00 % | 0.000263 | 0.12 % | mechanism, counted in the LFM |
| PINMUX | u_pin_mux | 0.00 % | - | 0.000220 | 0.10 % | UNPROTECTED |
| SAMP | u_sdr_sampler | 99.00 % | 99.00 % | 0.000161 | 0.07 % | - |
| TXF_WR | u_afifo_wr | 99.00 % | 99.00 % | 0.000127 | 0.06 % | - |
| RXF_WR | u_afifo_wr | 99.00 % | 99.00 % | 0.000127 | 0.06 % | - |
| XF_WR | u_afifo_wr | 99.00 % | 99.00 % | 0.000127 | 0.06 % | - |
| TXF_RD | u_afifo_rd | 99.00 % | 99.00 % | 0.000117 | 0.05 % | - |
| RXF_RD | u_afifo_rd | 99.00 % | 99.00 % | 0.000117 | 0.05 % | - |
| XF_RD | u_afifo_rd | 99.00 % | 99.00 % | 0.000117 | 0.05 % | - |
| XF_LVL | own logic, level flags | 99.30 % | 99.30 % | 0.000110 | 0.05 % | - |
| EDC_SER | u_edc_tx_chk, u_edc_rx_gen, u_edc_xip_gen | 98.40 % | 100.00 % | 0.000100 | 0.04 % | mechanism, counted in the LFM |
| RSPMBX | u_indirect_rsp_mailbox | 99.00 % | 99.36 % | 0.000080 | 0.03 % | - |
| CTLMBX | u_ctrl_mailbox_serial | 99.00 % | 99.45 % | 0.000076 | 0.03 % | - |
| EDC_APB | u_edc_tx_gen, u_edc_rx_chk | 98.40 % | 100.00 % | 0.000065 | 0.03 % | mechanism, counted in the LFM |
| TXF_LVL | own logic, level flags | 99.30 % | 99.30 % | 0.000061 | 0.02 % | - |
| RXF_LVL | own logic, level flags | 99.30 % | 99.30 % | 0.000061 | 0.02 % | - |
| EDC_AXI | u_edc_xip_chk | 98.40 % | 100.00 % | 0.000035 | 0.01 % | mechanism, counted in the LFM |
| INDRSP | u_indirect_rsp | 99.00 % | 99.00 % | 0.000013 | 0.00 % | - |
| LSS_COPY | u_dcls_serial copy | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| LSS_CMP | u_dcls_serial.u_dcls_cmp | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| WDT_AXI | u_wdt_axi | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| WDT_APB | u_wdt_apb | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| CSRPAR | u_csr_guard, parity | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| ERRINJ | u_err_inj | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |

### Sensitivity of the verdict (CFG-3)

Verdict of CFG-3 with other inputs:

| Changed input | SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Weakest goal | Verdict |
|---|---|---|---|---|---|---|
| As modelled | 91.58 % | 95.42 % | 93.84 % | 0.1998 | SG-01 | PASS |
| Equal shares for all failure modes of a block | 84.69 % | 94.02 % | 94.11 % | 0.2828 | SG-01 | FAIL |
| No safe faults | 91.42 % | 92.69 % | 93.82 % | 0.2943 | SG-01 | PASS |
| All base failure rates doubled | 91.58 % | 95.42 % | 93.84 % | 0.3995 | SG-01 | PASS |

Coverage of one mechanism that may be lost, as a fraction of its value, while every gate still passes. A mechanism that decides the verdict needs evidence first:

| Mechanism | Name | Coverage that may be lost | Meaning | Coverage method |
|---|---|---|---|---|
| SM-04 | Word EDC with sequence | 9.59 % | DECIDES THE VERDICT | not stated |
| SM-06 | Serial domain lockstep (DCLS) | 11.35 % | - | not stated |
| SM-05 | Command and configuration CRC | 17.62 % | - | not stated |
| SM-13 | Duplicate capture | 49.36 % | - | not stated |
| SM-08 | CSR parity | 79.46 % | - | not stated |
| SM-01 | DQS timeout | none is needed | - | not stated |
| SM-02 | XIP short read check | none is needed | - | not stated |
| SM-03 | Command legality check | none is needed | - | not stated |
| SM-07 | Transaction watchdogs | none is needed | - | not stated |
| SM-12 | Alarm collector with self-test | none is needed | - | not stated |
| SM-15 | External clock monitor | none is needed | - | not stated |
| SM-16 | External reset monitor | none is needed | - | not stated |
| SM-17 | External start-up LBIST | none is needed | - | not stated |

### Base failure rates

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

## 9. Safety score of each configuration

CFG-3 is `PARA_ASIL_TARGET` 1 and CFG-4 is `PARA_ASIL_TARGET` 2. Both count the external mechanisms SM-15, SM-16 and SM-17. **The verdict column of this table uses the limits of ASIL B for every row.** CFG-3N is the RTL as built, without the SoC part.

| Config | Name | SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Area | Score | Verdict | Failed gates | Weakest goal | Worst row | At integration | Element alone |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| CFG-0 | No mechanism | 6.51 % | 17.19 % | 78.84 % | 2.1008 | 0.00 % | 63.2 | FAIL (estimate) | SPFM permanent, SPFM transient | SG-01 | FM-090 | - | same |
| CFG-1 | No added mechanism | 9.22 % | 20.10 % | 61.67 % | 2.0288 | 0.00 % | 73.3 | FAIL (estimate) | SPFM permanent, SPFM transient | SG-01 | FM-090 | - | same |
| CFG-2 | ASIL B without lockstep | 67.33 % | 69.03 % | 94.38 % | 0.8583 | 24.46 % | 79.2 | FAIL (estimate) | SPFM permanent, SPFM transient | SG-01 | FM-126 | SM-15, SM-16, SM-17 | FAIL (estimate), 79.1 |
| CFG-3 | ASIL B set | 91.58 % | 95.42 % | 93.84 % | 0.1998 | 54.50 % | 96.4 | PASS (estimate) | - | SG-01 | FM-028 | SM-15, SM-16, SM-17 | PASS (estimate), 96.4 |
| CFG-4 | ASIL D set | 97.31 % | 99.19 % | 93.31 % | 0.0468 | 82.87 % | 94.2 | PASS (estimate) | - | SG-02 | FM-018 | SM-15, SM-16, SM-17 | PASS (estimate), 94.2 |
| CFG-3N | ASIL B set, RTL as built, SoC part missing | 91.21 % | 95.42 % | 93.10 % | 0.2016 | 54.50 % | 96.4 | PASS (estimate) | - | SG-01 | FM-028 | - | same |
| CFG-4N | ASIL D set, SoC part missing | 96.97 % | 99.19 % | 93.32 % | 0.0486 | 82.87 % | 94.2 | PASS (estimate) | - | SG-02 | FM-018 | - | same |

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
| CFG-1 | SM-01, SM-02, SM-03 | comparable to PARA_ASIL_TARGET = 0, on the hardware of this build |
| CFG-2 | SM-01, SM-02, SM-03, SM-04, SM-05, SM-07, SM-08, SM-12, SM-15, SM-16, SM-17 | comparison only; shows what the serial lockstep and the duplicate capture buy |
| CFG-3 | SM-01, SM-02, SM-03, SM-04, SM-05, SM-06, SM-07, SM-08, SM-12, SM-13, SM-15, SM-16, SM-17 | PARA_ASIL_TARGET = 1, with the external monitors and LBIST of the SoC |
| CFG-4 | SM-01, SM-02, SM-03, SM-04, SM-05, SM-06, SM-07, SM-09, SM-10A, SM-10B, SM-11, SM-12, SM-13, SM-14, SM-15, SM-16, SM-17 | comparison; PARA_ASIL_TARGET = 2, reported in the other file, with the external monitors and LBIST of the SoC |
| CFG-3N | SM-01, SM-02, SM-03, SM-04, SM-05, SM-06, SM-07, SM-08, SM-12, SM-13 | PARA_ASIL_TARGET = 1 when the integrator leaves out SM-15, SM-16 and SM-17 |
| CFG-4N | SM-01, SM-02, SM-03, SM-04, SM-05, SM-06, SM-07, SM-09, SM-10A, SM-10B, SM-11, SM-12, SM-13, SM-14 | PARA_ASIL_TARGET = 2 when the integrator leaves out SM-15, SM-16 and SM-17 |

### Least hardware for ASIL B

Designs that reach every gate:

| Design | Aim | Mechanisms | Area | Latency (cycles) | Unused allowance | Weakest goal | Verdict | Proof |
|---|---|---|---|---|---|---|---|---|
| Selected: CFG-3 | choice of the user | SM-01, SM-02, SM-03, SM-04, SM-05, SM-06, SM-07, SM-08, SM-12, SM-13, SM-15, SM-16, SM-17 | 54.50 % | 0 | 15.81 % | SG-01 | PASS | - |
| Smallest area | least added area that passes | SM-03, SM-04, SM-05, SM-06, SM-09, SM-11, SM-12, SM-15 | 52.45 % | 0 | 0.12 % | SG-01 | PASS | proven minimum |
| Balanced | least added area that keeps 25 % of every allowance unused | SM-04, SM-05, SM-06, SM-09, SM-12, SM-13, SM-15 | 54.69 % | 0 | 25.35 % | SG-01 | PASS | proven minimum |
| Largest margin | largest margin that was found | SM-04, SM-05, SM-06, SM-07, SM-08, SM-09, SM-10A, SM-10B, SM-11, SM-12, SM-13, SM-14, SM-15, SM-16 | 84.93 % | 0 | 73.54 % | SG-02 | PASS | best found |

The search obeys every gate of every goal, the fault tolerant time, the alarm path, `requires` and `excludes`, the measures against dependent failures, and the limits in `optimize`. It cannot know a reason that is missing in the model: a mechanism that serves availability, debug or a customer requirement belongs in `optimize.must`.

What each mechanism of CFG-3 buys:

| Mechanism | Name | Added kgate | Latency (cycles) | Power | Verification effort | Residual FIT it removes | FIT per kgate | What fails without it |
|---|---|---|---|---|---|---|---|---|
| SM-06 | Serial domain lockstep (DCLS) | 20.29 | - | - | - | 0.521348 | 0.025700 | SPFM permanent, SPFM transient |
| SM-05 | Command and configuration CRC | 13.13 | - | - | - | 0.417864 | 0.031830 | SPFM permanent, SPFM transient |
| SM-13 | Duplicate capture | 3.65 | - | - | - | 0.137181 | 0.037594 | SPFM permanent |
| SM-04 | Word EDC with sequence | 2.50 | - | - | - | 1.045408 | 0.418330 | SPFM permanent, SPFM transient |
| SM-08 | CSR parity | 1.64 | - | - | - | 0.032631 | 0.019873 | SPFM permanent |
| SM-07 | Transaction watchdogs | 1.23 | - | - | - | 0.060008 | 0.048629 | NOT NEEDED by a gate |
| SM-12 | Alarm collector with self-test | 0.99 | - | - | - | -0.004637 | -0.004679 | alarm path |
| SM-01 | DQS timeout | 0.00 | - | - | - | 0.000000 | no gates | NOT NEEDED by a gate |
| SM-02 | XIP short read check | 0.00 | - | - | - | 0.000000 | no gates | NOT NEEDED by a gate |
| SM-03 | Command legality check | 0.00 | - | - | - | 0.007767 | no gates | NOT NEEDED by a gate |
| SM-15 | External clock monitor | 0.00 | - | - | - | 0.001292 | no gates | NOT NEEDED by a gate |
| SM-16 | External reset monitor | 0.00 | - | - | - | 0.001616 | no gates | NOT NEEDED by a gate |
| SM-17 | External start-up LBIST | 0.00 | - | - | - | 0.000000 | no gates | NOT NEEDED by a gate |

## 10. Verification and fault injection plan

Directed fault injection ran in RTL simulation (TEST-021 to TEST-031, see `verification/docs/`). It flips chosen flops in each protected block, checks the alarm and the reaction, and checks the injection registers. A statistical campaign on the mapped netlist ran on 2026-12-29; `FAULT_INJECTION_REPORT_2026-12-29.md` has its method, results and limits. The SoC tests of SM-15 to SM-17 have not been run.

| ID | Target | Fault model | Level | Mechanism | Faults / fault list | Faults needed | Confidence | Workload | Observation points | Diagnostic points | Window (ms) | Pass criterion | Measured coverage |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| FI-01 | FIFO storage, pointers, read select | bit flip and stuck-at | - | SM-04 | - / - | - | - | - | - | - | - | Run in simulation as TEST-023: directed flips, not a coverage measurement. Measured coverage not below the FMEDA value, alarm within the FDTI | not run |
| FI-02 | mailbox bundles and handshakes | bit flip and stuck-at | - | SM-05 | - / - | - | - | - | - | - | - | Run in simulation as TEST-024: directed flips, not a coverage measurement. No chip select edge with a wrong command | not run |
| FI-03 | each flop of the serial main copy and of the second copy | bit flip and stuck-at | - | SM-06 | - / - | - | - | - | - | - | - | Run in simulation as TEST-025: directed flips, not a coverage measurement. Measured coverage at least 99 % | not run |
| FI-04 | AXI and APB lockstep copies | bit flip and stuck-at | - | SM-10A | - / - | - | - | - | - | - | - | Run in simulation as TEST-025: directed flips, not a coverage measurement. Measured coverage at least 99 % | not run |
| FI-05 | both captures, with one synchroniser one cycle late | bit flip; delay without a fault | - | SM-13 | - / - | - | - | - | - | - | - | Run in simulation as TEST-026: directed flips, not a coverage measurement. Bit flip found; no alarm for the delay | not run |
| FI-06 | registers | bit flip | - | SM-09 | - / - | - | - | - | - | - | - | Run in simulation as TEST-028: directed flips, not a coverage measurement. Alarm within 10 cycles | not run |
| FI-07 | handshakes on both sides | stuck-at | - | SM-07 | - / - | - | - | - | - | - | - | Run in simulation as TEST-027: directed flips, not a coverage measurement. Error answer before the FTTI | not run |
| FI-08 | SoC: each clock and reset of the IP | stop, wrong frequency, unexpected reset | - | SM-15 | - / - | - | - | - | - | - | - | SoC alarm within 1 ms while the IP does not run | not run |
| FI-09 | All flops and gates of the mapped netlist, sampled block by block | single stuck-at in cells and flops; single flip in flops | - | SM-04 | - / - | - | - | - | - | - | - | Run on 2026-12-29, 162 of 189 batches valid, see FAULT_INJECTION_REPORT_2026-12-29.md. Measured residual of each block not above the FMEDA value | not run |

The coverage counts detected faults against all dangerous faults; safe faults are left out. The model may claim at most the lower bound.

## 11. Open issues

| ID | Issue | Owner | Impact |
|---|---|---|---|
| OI-01 | The failure rates are assumptions with a source, not foundry data: Nguyen Quan decided on 2026-12-31 to work without foundry data. The coverages come from literature or argument. | safety manager | the verdict is an estimate and not sign-off evidence |
| OI-02 | The specification 1.8 contains PARA_ASIL_TARGET, the ports, the registers and the duties of the integrator. Its safety requirements REQ-SAFE-001 to REQ-SAFE-012 wait for the review of the safety owner. | safety manager | the requirements are assumptions of a Safety Element out of Context |
| OI-03 | The mechanisms of this build are in the RTL. Their sizes come from a pre-layout mapping, block by block, to a 45 nm library. The mapping of the whole IP is smaller, because the tool optimises across blocks. | designer | area, SPFM and LFM change with the real library and layout |
| OI-04 | The clock and reset buffers are not in the RTL; their size is an estimate. | physical design | share of the failure rate that the external monitors cover |
| OI-05 | Bytes that already left the pads cannot be recalled. An engine fault in the middle of a program command is indicated, not prevented. | system engineer | SG-02 needs the verify step of AOU-08 |
| OI-06 | The command check holds a command for a few cycles of i_clk_serial before it starts. With target 2 each APB transfer takes one more wait state, and a received word is visible one i_clk_apb cycle later. | designer | first word latency of XIP and APB access time |
| OI-07 | The SPFM counts the hardware of the mechanisms as safety related, as the method allows. That hardware has few single-point faults and raises the result. Counted over the functional logic alone, the permanent SPFM is below the limit for both targets (see section 8). | safety manager | the margin is small; the assessor may ask for the stricter count |
| OI-08 | The registers of the alarms, the key and the injection are in the CSR workbook of 2026-12-26 at 0x44 to 0x5C. | - | closed |
| OI-09 | A statistical gate-level campaign was run on 2026-12-29 (FAULT_INJECTION_REPORT_2026-12-29.md). It has limits: recorded stimulus, windows of the runs, single stuck-at faults and single flips in flops, no transient faults in combinational cells, a generic library and no layout. The campaign was not repeated for a second set of workloads. | verification engineer | the measured values replace arguments, but they are not sign-off evidence |

## 12. Improvement recommendations

The effect is that of the recommendation alone, added to CFG-3N.

| ID | Priority | Finding | Change | Mechanisms | Blocks | Effect | Alternative | Verification | Status |
|---|---|---|---|---|---|---|---|---|---|
| REC-01 | must | Version 0.1: read and write words cross three FIFOs without a code. The FIFO read select is a separate one-hot copy of the pointer (m_ospi_fifo_mem.sv of version 0.1); one upset returns wrong words with OKAY until the next reset. The overflow and underflow flags are open (m_ospi.sv of version 0.1). | Add SM-04: CRC-8 with a sequence count around u_ctrl_tx_fifo, u_ctrl_rx_fifo and u_xip_rsp_fifo. Done in this version of the RTL. | SM-04 | u_ctrl_tx_fifo, u_ctrl_rx_fifo, u_xip_rsp_fifo | not visible in the metrics | Parity for each byte: smaller, but misses a wrong entry. | Flip each storage, pointer and select bit; measure the coverage. | done |
| REC-02 | must | Version 0.1: a bit of a command or configuration bundle can change in the mailboxes and stays legal; the legality check sees about 10 % (m_ospi_controller_engine.sv of version 0.1). | Add SM-05: CRC-16 with each bundle, check before chip select falls, refresh of the AXI configuration copy each millisecond. Done in this version of the RTL. | SM-05, SM-03 | u_cfg_mailbox_axi, u_ctrl_mailbox_serial, u_indirect_cmd_mailbox, u_xip_req_mailbox | not visible in the metrics | Two copies of each mailbox: about 900 more flops. | Flip each bundle bit; no chip select edge may follow. | done |
| REC-03 | must | Version 0.1: the engines, the arbiter and the XIP serial block have no redundancy; they are the largest logic of the IP. | Add SM-06 in i_clk_serial. Split the serial status part out of m_ospi_indirect (m_ospi_indirect.sv). Move the SDR sampler and the DDR pair register out of the engines, so that no pad or strobe-domain signal enters the lockstep. Compare SCLK, CS and IO at the engine flops, before the clock mux. Done in this version of the RTL. | SM-06 | u_controller_engine, u_ddr_engine, u_arb, u_xip_serial | not visible in the metrics | State coding and counters with parity: smaller, but low coverage. | Fault injection on both copies; CDC check of the boundary; regression without a false alarm. | done |
| REC-04 | must | Version 0.1: the read capture samples pads and crosses from the strobe clock (m_ospi_dqs_capture.sv of version 0.1), so it cannot be part of a lockstep. | Add SM-13: a second capture path, words compared in i_clk_serial when both are valid. Done in this version of the RTL. | SM-13, SM-01 | u_dqs_capture, u_controller_engine, u_ddr_engine | not visible in the metrics | Rely on the image CRC only (AOU-03): no hardware, but the detection time depends on software. | Flip each capture and pointer bit; shift one capture by a cycle and see no false alarm. | done |
| REC-05 | must | Version 0.1: a lost word or handshake blocks AXI or an indirect command for ever; the IP has no watchdog. | Add SM-07 in the AXI and APB domains with a programmable limit and an error answer. Done in this version of the RTL. | SM-07, SM-02 | u_axi_xip, u_xip_rsp_pack, u_indirect | not visible in the metrics | Bus watchdog of the SoC: possible for AXI, not for the indirect command. | Hold each handshake; the transfer ends with an error in time. | done |
| REC-06 | must | Version 0.1: no register is checked, so an upset changes the opcode, address or timing of later commands. | Add SM-08 for target 1 or SM-09 for target 2. Done in this version of the RTL. | SM-08, SM-09 | u_csr_ospi | 0.2016 -> 0.1951 FIT, score 96.4 -> 96.0, area 58.30 % | Periodic readback by software: no hardware, slower. | Flip each register bit; alarm in the next cycles. | done |
| REC-07 | must | Version 0.1: there is no alarm output and no way to test a checker. | Add SM-12: alarm collector with dual-rail output, status and error injection registers. The interrupt injection of today is not a fault injection. Done in this version of the RTL. | SM-12 | m_ospi | not visible in the metrics | Use the interrupt: single rail and maskable by software. | Inject into each checker; see the alarm on both rails. | done |
| REC-08 | must | The IP cannot see a failed clock or reset, and this function stays outside the IP by decision. | SoC integrator: build SM-15 and SM-16 as in AOU-04 and AOU-05. IP: bring out the three synchronised resets for observation. The IP part is done: o_rst_n_apb_mon, o_rst_n_axi_mon and o_rst_n_serial_mon. | SM-15, SM-16 | clock and reset distribution, u_rst_sync | 0.2016 -> 0.1998 FIT, score 96.4 -> 96.4, area 54.50 % | Monitors inside the IP: rejected, they need an independent clock that the IP does not have. | SoC test: stop and slow each clock, force each reset, see the alarm within 1 ms. | accepted |
| REC-10 | must | For ASIL D the AXI and APB logic is a single point: address, beat packing and register access. SM-10A is needed for the target; SM-10B alone moves the SPFM by about 0.1 points only. | Add SM-10A in i_clk_axi and SM-10B in i_clk_apb for target 2. | SM-10A, SM-10B | u_axi_xip, u_xip_rsp_pack, u_apb_decode, u_indirect | 0.2016 -> 0.0560 FIT, score 96.4 -> 94.5, area 78.39 % | Codes through the packer instead of a second copy: smaller, but the address path stays open. | Fault injection on both copies; CDC check of the boundary. | accepted |
| REC-11 | must | For ASIL D the bus ports and the CSR access registers carry bare data. | Add SM-11 for target 2 with codes on the AXI and APB ports. | SM-11 | u_csr_ospi, u_apb_decode, u_axi_xip | 0.2016 -> 0.1721 FIT, score 96.4 -> 96.2, area 56.83 % | Readback by software (AOU-08) for registers only. | Flip each port and access register bit. | accepted |
| REC-09 | should | A stuck fault in a checker stays latent without a start-up test. | SoC integrator: run LBIST on the IP at power-up (AOU-06). | SM-17 | m_ospi | 0.2016 -> 0.2016 FIT, score 96.4 -> 96.4, area 54.50 % | Error injection SM-12 alone: tests the alarm path, not the whole checker. | Measured stuck-at coverage of the LBIST. | accepted |
| REC-12 | should | The SCLK mux and the pad mux sit behind the lockstep outputs, and the pad select comes from the APB clock (m_ospi.sv of version 0.1). | Add SM-14 for target 2. | SM-14 | u_pin_mux, own logic of u_ctrl_core, glue modules of m_ospi | 0.2016 -> 0.2008 FIT, score 96.4 -> 96.4, area 54.91 % | Accept the gap for target 1, as done here: the logic is very small. | Force each mux output during a command. | accepted |
| REC-14 | should | Target 1 leaves the AXI logic and the CSR access registers without a mechanism, and they hold the largest residual rates of the ASIL B set. | Consider SM-10A for target 1 as well, to gain margin. | SM-10A | u_axi_xip, u_xip_rsp_pack | 0.2016 -> 0.0643 FIT, score 96.4 -> 95.3, area 66.65 % | SM-11 for target 1: smaller, but the address path inside the IP stays open. | Score of the extended set; fault injection as for REC-10. | proposed |
| REC-15 | should | The three existing checks cannot be tested in a controlled way: no hardware makes a strobe disappear or a read end early. An illegal command field written by software reaches the legality check, but only for the engine and the field that is used. | Add injection for SM-01 (block the strobe pairs of one read), SM-02 (drop the last bytes of one read) and SM-03 (mark one command as illegal at the check). | SM-01, SM-02, SM-03 | u_ddr_engine, u_xip_serial, u_arb | not visible in the metrics | Test them in production only: a later defect stays latent, but SM-05, SM-06 and SM-13 cover the same faults. | Inject once for each check; see SLVERR or the error flag, then a good transfer. | proposed |
| REC-17 | should | The code of the APB read data is made from the output of the register read mux. A stuck fault in the mux or in the address path of the register block gives wrong data with a correct code. Fault injection found 23.2 % of the permanent faults of the register block at the pins without an alarm. | Build the expected read value a second time from the register outputs and compare it with the read data. | SM-11 | u_csr_ospi | 0.2016 -> 0.1721 FIT, score 96.4 -> 96.2, area 56.83 % | Software reads each register back and compares it (AOU-08). This does not find a fault that also hits the readback. | Repeat the campaign on u_csr_ospi and see the residual fall. | proposed |
| REC-18 | should | The check code of a TX word is made after u_fifo_strobe. A fault in that module changes the word or its strobe before the code exists, so SM-04 cannot see it. | Make the code from the APB write data before the strobe module, and count the pushes on both sides. | SM-04 | glue modules of m_ospi | not visible in the metrics | Verify the flash content after each program command (AOU-08). | Repeat the campaign on u_fifo_strobe. | proposed |
| REC-19 | should | Faults in the status, interrupt, configuration send and event logic (u_apb_sts, u_irq, u_cfg_send, u_ctrl_event_sync) reach the pins without an alarm. | Add a second copy of this logic in each clock domain with a comparison, or an end-to-end check of each event. | SM-10B | glue modules of m_ospi, u_ctrl_event_sync | 0.2016 -> 0.1932 FIT, score 96.4 -> 95.3, area 66.23 % | Software also polls the busy state with a time limit. This finds a lost event but not a false one. | Repeat the campaign on these instances. | proposed |
| REC-20 | should | No mechanism of this build watches the pin mux. | Compare the pad values with a value that is made before the mux and includes the select signals. | SM-14 | u_pin_mux | 0.2016 -> 0.2008 FIT, score 96.4 -> 96.4, area 54.91 % | None at the pads. End-to-end protection of the flash data covers reads only. | Repeat the campaign on u_pin_mux. | proposed |
| REC-21 | should | The command code of SM-05 is made from the output of u_indirect. A wrong command bit made in u_indirect therefore gets a correct code. Fault injection found 83.3 % of the permanent faults of this block at the pins without an alarm. | Make the command code from the register outputs, before u_indirect. Or add SM-10B to this build, as the ASIL D set has it. | SM-10B | u_indirect | 0.2016 -> 0.1932 FIT, score 96.4 -> 95.3, area 66.23 % | Verify the flash content after each program command (AOU-08). | Repeat the campaign on u_indirect. | proposed |
| REC-13 | could | The delay flops of the lockstep inputs are larger than expected because the command bundles are wide. | Study whether the held mailbox payload can enter the copy without delay flops, with only its valid signal delayed. | - | u_dcls_serial.u_dcls_cmp, u_dcls_apb.u_dcls_cmp | not visible in the metrics | Keep all inputs delayed, as counted here. | Proof that the payload is stable for the whole offset. | proposed |

### Effect of further mechanisms

Start: CFG-3N ASIL B set, RTL as built, SoC part missing

| SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Area | Score | Failed gates |
|---|---|---|---|---|---|---|
| 91.21 % | 95.42 % | 93.10 % | 0.2016 | 54.50 % | 96.4 | none |

Each further mechanism alone:

| Add | Name | SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Area | Score | Failed gates |
|---|---|---|---|---|---|---|---|---|
| SM-10A | AXI domain lockstep (DCLS) | 93.92 % | 98.93 % | 92.76 % | 0.0643 | 66.65 % | 95.3 | none |
| SM-11 | Bus EDC | 92.05 % | 96.18 % | 93.04 % | 0.1721 | 56.83 % | 96.2 | none |
| SM-10B | APB domain lockstep (DCLS) | 92.92 % | 96.14 % | 92.86 % | 0.1932 | 66.23 % | 95.3 | none |
| SM-09 | CSR shadow copy | 92.72 % | 95.66 % | 94.02 % | 0.1951 | 58.30 % | 96.0 | none |
| SM-15 | External clock monitor (at integration, AOU-04) | 91.47 % | 95.42 % | 93.09 % | 0.2003 | 54.50 % | 96.4 | none |
| SM-14 | Pad output monitor | 91.40 % | 95.44 % | 93.08 % | 0.2008 | 54.91 % | 96.4 | none |
| SM-16 | External reset monitor (at integration, AOU-05) | 91.32 % | 95.42 % | 93.10 % | 0.2011 | 54.50 % | 96.4 | none |
| SM-17 | External start-up LBIST (at integration, AOU-06) | 91.21 % | 95.42 % | 93.86 % | 0.2016 | 54.50 % | 96.4 | none |

CFG-3N reaches every gate (estimate).

Largest residual failure modes that remain at the end of the path:

| Row | Block | Type | Failure mode | DC RF | Residual (FIT) |
|---|---|---|---|---|---|
| FM-028 | u_axi_xip | transient | Wrong address, length or command | 10.00 % | 0.056160 |
| FM-034 | u_xip_rsp_pack | transient | Beat data or byte lane wrong | 0.00 % | 0.040640 |
| FM-030 | u_axi_xip | transient | Wrong RDATA, RID, RRESP or RLAST | 0.00 % | 0.026000 |
| FM-018 | u_csr_ospi | transient | Address, write or read data wrong | 0.00 % | 0.008854 |
| FM-004 | glue modules of m_ospi | transient | TX word or FIFO strobe wrong, checked RX word altered | 0.00 % | 0.006887 |
| FM-027 | u_axi_xip | permanent | Wrong address, length or command | 10.00 % | 0.006426 |
| FM-191 | u_capture_dup, u_cap_event_sync | transient | Failure at the pins without an alarm | 0.00 % | 0.006243 |
| FM-017 | u_csr_ospi | permanent | Address, write or read data wrong | 0.00 % | 0.005505 |

## 13. Systematic faults and freedom from interference

Random hardware metrics say nothing about design errors. These activities control them:

| Activity | Status | Evidence or reason | Owner |
|---|---|---|---|
| Requirements are traced to design and tests | NOT STATED | - | - |
| Robust design principles are kept: synchronous, modular, defined after reset | NOT STATED | - | - |
| RTL coding rules are checked | NOT STATED | - | - |
| Lint is clean or every finding is explained | NOT STATED | - | - |
| Clock domain crossings are reviewed | NOT STATED | - | - |
| Reset domain crossings are reviewed | NOT STATED | - | - |
| Third-party macros are validated and used within their constraints | NOT STATED | - | - |
| Functional verification covers every requirement | NOT STATED | - | - |
| Code and functional coverage are closed | NOT STATED | - | - |
| Timing constraints and timing are reviewed | NOT STATED | - | - |
| Netlist is equivalent to the RTL, safety logic is not optimised away | NOT STATED | - | - |
| Production test and its isolation in operation are reviewed | NOT STATED | - | - |
| Equivalence, timing and clock crossings are checked again after test insertion and after layout | NOT STATED | - | - |
| Physical independence is checked in the layout | NOT STATED | - | - |
| Voltage drop, electromigration and crosstalk are signed off | NOT STATED | - | - |
| Design rules and layout against schematic are clean | NOT STATED | - | - |
| Manufacturing test coverage and screening of early failures are defined | NOT STATED | - | - |
| Characterisation, error injection and qualification are done on silicon | NOT STATED | - | - |
| Versions of specification, RTL, model and evidence are recorded | NOT STATED | - | - |
| Confidence in the tools is assessed | NOT STATED | - | - |

## 14. Abbreviations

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
