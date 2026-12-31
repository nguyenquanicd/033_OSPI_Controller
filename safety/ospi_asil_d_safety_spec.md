# OSPI_ASIL_D Safety Specification

| Item | Value |
|---|---|
| Version / date | 0.6 / 2026-12-31 |
| Target | ASIL D |
| Source specification | 033_OSPI_Controller specification 1.8 and the RTL of this version |
| Development | Safety Element out of Context (SEooC) |
| Selected configuration | CFG-4 ASIL D set |
| Result | PASS (estimate), score 93.8 |
| Credited mechanisms at integration | SM-15, SM-16, SM-17 |
| Evidence level | ESTIMATE |
| Diagrams | ospi_asil_d_safety.drawio |
| FMEDA workbook | ospi_asil_d_fmeda.xlsx |
| Safety manual | ospi_asil_d_safety_manual.md |

> This document supports an ISO 26262:2018 safety case. It is not a certificate, a confirmation review or a functional safety assessment. Failure rates or coverages are assumptions, so the verdict compares configurations and is not sign-off evidence.

## Tóm tắt tiếng Việt (Vietnamese summary)

**Kết quả (ước tính, chưa phải bằng chứng sign-off): qua ngưỡng ASIL D.** Với RTL có `PARA_ASIL_TARGET` = 2 và SoC làm đủ phần việc bên ngoài (CFG-4), SPFM lỗi vĩnh viễn là 99,43 % và SPFM lỗi thoáng qua là 99,71 %, ngưỡng 99 %. Mỗi đợt tiêm lỗi lấy một mẫu ngẫu nhiên khác. Nếu lấy kết quả xấu hơn của hai đợt gần nhất cho các khối không đổi, lỗi vĩnh viễn là 99,28 %. Khi SoC không làm phần đó (CFG-4N), mẫu này cho 99,07 %, nhưng cách tính thận trọng cho 98,92 %, **dưới ngưỡng**. Vì vậy vẫn phải coi phần việc của SoC là bắt buộc. Bản 0.5 là 99,04 %, trước khi sửa RTL theo REC-22 và REC-23.

**Việc bắt buộc của người tích hợp SoC:** bộ giám sát clock (SM-15), bộ giám sát reset (SM-16) và LBIST khi khởi động (SM-17) **nằm ngoài IP**, nhưng được tính vào điểm của CFG-3 và CFG-4. SoC phải tự làm các phần này theo mục 2. Nếu thiếu, độ bao phủ của lockstep cũng không còn cơ sở, vì một lỗi clock hoặc reset có thể làm sai cả hai bản.

**Lockstep:** mỗi vùng chỉ một miền clock, không có synchronizer bên trong. Bản phụ nhận ngõ vào trễ 2 chu kỳ. Ngõ ra bản chính được trễ 2 chu kỳ chỉ trên đường so sánh, đường chức năng không bị trễ.

**Kiểm tra khi khởi động:** phần mềm tiêm được một lỗi vào từng bộ kiểm tra mới rồi đọc lại cảnh báo. Ba cơ chế có sẵn (SM-01 đến SM-03) chưa có đường tiêm lỗi (REC-15). Các phần kiểm tra đường đọc thanh ghi, sự kiện, pad khi rỗi và con trỏ FIFO có đường tiêm lỗi riêng, chọn bằng khóa thứ hai (REC-22).

**Rủi ro chính:**

1. Biên là 0,43 điểm, hoặc 0,28 điểm theo cách tính thận trọng. Nếu độ bao phủ thật của lockstep là 97 % thay vì 99 %, SPFM lỗi vĩnh viễn (tính chung mọi mục tiêu) là 99,13 %; với 95 % là 98,88 %, dưới ngưỡng (mục 8).
2. Phần lỗi còn lại lớn nhất nằm ở logic nối của module trên cùng và ở khối thu cảnh báo, gồm các synchronizer của lệnh dừng (mục 8).
3. Tỉ lệ lỗi là giả định có nguồn (mô hình IEC TR 62380 và số đo của AMD cho 45 nm), không phải dữ liệu của nhà máy.
4. Nếu chỉ tính logic chức năng, SPFM lỗi vĩnh viễn là 98,81 %, dưới ngưỡng (mục 8).
5. Diện tích tăng khoảng 93,1 % theo cách đo từng khối.

## 1. Scope and element description

The element is the OSPI controller with `PARA_SPI_MODE` 2 and a 16 MiB XIP window. The target role is excluded (AOU-02).

Parameter `PARA_ASIL_TARGET` selects the set of mechanisms at elaboration. It is in the RTL and in the specification 1.8. The analysis is made on the build with value 2.

| Value | Set | Configuration here |
|---|---|---|
| 0 (default) | no added mechanism, same behaviour as version 1.3 | CFG-1 |
| 1 | ASIL B set | CFG-3 |
| 2 | ASIL D set | CFG-4 |

Shares and coverages are those of version 0.1, fixed before its first score; only the shares of the blocks that the RTL splits differently were set again. The sizes are now measured; those of version 0.6 come from a new mapping of the changed RTL. One later change split the failure of the clock trunk from that of the reset trunk, because the reset monitor cannot see a stopped clock. The hardware for error injection was added later as block u_err_inj.

This file reports target ASIL D, value 2.

Mechanisms that this build leaves out stay in the model as planned blocks, with the size measured in the other build. They count only in the comparison rows. The code bits in the FIFOs and mailboxes belong to those blocks and count in every row, also in CFG-0 and CFG-1, so the area column is a little low.

This analysis describes the RTL below `m_ospi` (65 files, inventory `m_ospi_rtl_inventory.json`). Blocks, sizes and mechanisms come from the RTL; CFG-4N is the design as built.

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
| PARA_ASIL_TARGET | 2 |

| Block | Name | Parent | Function | Gates | Flops | Memory bits | Safety related |
|---|---|---|---|---|---|---|---|
| HOST | SoC bus managers | - | AXI manager of the XIP window, APB manager with the driver software | - | - | - | external |
| FLASH | External serial flash | - | octal, quad or single lane flash; its own faults are outside the IP | - | - | - | external |
| SOCMON | SoC clock, reset, LBIST | - | external clock and reset monitors and LBIST; built by the SoC integrator, NOT in this IP | - | - | - | external |
| SYS | SoC fault manager | - | receives the alarms and brings the SoC to the safe state | - | - | - | external |
| IP | m_ospi | - | OSPI controller with AXI XIP and APB indirect access | - | - | - | yes |
| TOPGLUE | glue modules of m_ospi | IP | u_fifo_strobe, u_cfg_send, u_tgt_cfg, u_irq, u_apb_sts, u_eng_route, u_pad_if, u_csr_map, and the control and check registers of u_xip_guard, u_code_* and u_bus_code_* | 3711 | 330 | 0 | yes |
| APBDEC | u_apb_decode | IP | decodes APB into CSR, FIFO and head accesses, builds PRDATA and PSLVERR | 161 | 1 | 0 | yes |
| CSR | u_csr_ospi | IP | configuration, command, status and interrupt registers | 3930 | 383 | 0 | yes |
| IND | u_indirect | IP | snapshot of the indirect command and its handshake | 1139 | 150 | 0 | yes |
| INDRSP | u_indirect_rsp | IP | holds the completion status of an indirect command | 26 | 3 | 0 | yes |
| AXI | u_axi_xip | IP | checks AXI reads, builds the flash read command, drives the R and B channels | 2374 | 260 | 0 | yes |
| PACK | u_xip_rsp_pack | IP | packs FIFO words into AXI beats | 1278 | 127 | 0 | yes |
| XIPSER | u_xip_serial | IP | issues the XIP command, counts the bytes, tags the last and short words | 661 | 58 | 0 | yes |
| ARB | u_arb | IP | gives the engines to XIP or indirect commands | 1742 | 168 | 0 | yes |
| RSTSYNC | u_rst_sync | IP | reset synchronisers with scan bypass, one for each clock domain | 56 | 8 | 0 | yes |
| PINMUX | u_pin_mux | IP | selects controller or target drive values for the IO pads | 44 | 0 | 0 | yes |
| EVT | u_ctrl_event_sync | IP | carries engine error events from serial to APB | 170 | 27 | 0 | yes |
| TXF | u_ctrl_tx_fifo | IP | indirect write data, APB to serial | - | - | - | yes |
| RXF | u_ctrl_rx_fifo | IP | indirect read data, serial to APB | - | - | - | yes |
| CDC | u_cdc | IP | command mailboxes and XIP response FIFO | - | - | - | yes |
| XF | u_xip_rsp_fifo | CDC | XIP read data, serial to AXI | - | - | - | yes |
| TXF_WR | u_afifo_wr | TXF | write pointer, full flag, synchroniser of the read pointer | 292 | 28 | 0 | yes |
| TXF_MEM | u_mem | TXF | flop storage, one-hot read select, read data register | 6565 | 696 | 0 | yes |
| TXF_RD | u_afifo_rd | TXF | read pointer, empty flag, synchroniser of the write pointer | 256 | 26 | 0 | yes |
| TXF_LVL | own logic, level flags | TXF | occupancy and status flags | 143 | 20 | 0 | yes |
| RXF_WR | u_afifo_wr | RXF | write pointer, full flag, synchroniser of the read pointer | 292 | 28 | 0 | yes |
| RXF_MEM | u_mem | RXF | flop storage, one-hot read select, read data register | 6565 | 696 | 0 | yes |
| RXF_RD | u_afifo_rd | RXF | read pointer, empty flag, synchroniser of the write pointer | 256 | 26 | 0 | yes |
| RXF_LVL | own logic, level flags | RXF | occupancy and status flags | 143 | 20 | 0 | yes |
| XF_WR | u_afifo_wr | XF | write pointer, full flag, synchroniser of the read pointer | 292 | 28 | 0 | yes |
| XF_MEM | u_mem | XF | flop storage, one-hot read select, read data register | 7192 | 764 | 0 | yes |
| XF_RD | u_afifo_rd | XF | read pointer, empty flag, synchroniser of the write pointer | 256 | 26 | 0 | yes |
| XF_LVL | own logic, level flags | XF | occupancy and status flags | 274 | 36 | 0 | yes |
| CFGMBX | u_cfg_mailbox_axi | IP | configuration bundle with its code, APB to AXI | 2282 | 277 | 0 | yes |
| CTLMBX | u_ctrl_mailbox_serial | IP | enable, role and clock polarity, APB to serial | 236 | 29 | 0 | yes |
| INDMBX | u_indirect_cmd_mailbox | CDC | indirect command with its code, APB to serial | 2744 | 333 | 0 | yes |
| XIPMBX | u_xip_req_mailbox | CDC | XIP request with its codes, AXI to serial | 3734 | 453 | 0 | yes |
| RSPMBX | u_indirect_rsp_mailbox | CDC | completion status, serial to APB | 219 | 27 | 0 | yes |
| CORE | u_ctrl_core | IP | serial engines and data strobe capture | - | - | - | yes |
| COREMUX | own logic of u_ctrl_core | CORE | merges the two engines, SCLK mux | 138 | 0 | 0 | yes |
| SDR | u_controller_engine | CORE | single data rate engine for 1, 2, 4 and 8 lanes | 6614 | 504 | 0 | yes |
| SAMP | u_sdr_sampler | CORE | samples the pads and collects the bits of an SDR word | 653 | 32 | 0 | yes |
| DDR | u_ddr_engine | CORE | octal double data rate engine | 4443 | 451 | 0 | yes |
| DQS | u_dqs_capture | CORE | captures read data with the data strobe | 2714 | 310 | 0 | yes |
| TGT | target role blocks | IP | target engine, TX head, target clocks and target FIFOs | 14360 | 1474 | 0 | no: target (peripheral) role only; the outputs reach the pads and the APB data only while the target role is selected, and that selection is analysed in TOPGLUE and PINMUX (AOU-02) |
| CKTREE | clock and reset distribution | IP | buffers that the layout tool adds; not visible in the RTL | 5300 | 0 | 0 | yes |
| EDC_APB | u_edc_tx_gen, u_edc_rx_chk | IP | make the code of TX words and check RX words at the APB side | 772 | 20 | 0 | yes |
| EDC_SER | u_edc_tx_chk, u_edc_rx_gen, u_edc_xip_gen | IP | check TX words, make the code of RX and XIP words | 1166 | 30 | 0 | yes |
| EDC_AXI | u_edc_xip_chk | IP | checks XIP words at the AXI side | 439 | 10 | 0 | yes |
| CRC_APB | u_crc_cfg_gen, u_crc_ctrl_gen, u_crc_ind_gen, u_crc_rsp_chk | IP | make the codes of configuration, control and indirect command, check the completion | 3298 | 0 | 0 | yes |
| CRC_AXI | u_crc_cfg_chk, u_crc_xip_gen, u_crc_req_gen | IP | check the configuration copy all the time, make the codes of the XIP request | 5660 | 0 | 0 | yes |
| CRC_SER | u_crc_ctrl_chk, u_crc_cmd_chk, u_crc_req_chk, u_crc_rsp_gen | IP | check each command before chip select falls | 4170 | 0 | 0 | yes |
| LSS_COPY | u_dcls_serial copy | IP | second copy of ARB, XIPSER, INDRSP, COREMUX, SDR and DDR without the samplers | 13459 | 1168 | 0 | yes |
| LSS_CMP | u_dcls_serial.u_dcls_cmp | IP | delays the inputs of the copy and the main outputs by 2 cycles, compares | 6819 | 1155 | 0 | yes |
| WDT_AXI | u_wdt_axi | IP | limits the time of an AXI burst | 616 | 57 | 0 | yes |
| WDT_APB | u_wdt_apb | IP | limits the time of an indirect command | 616 | 57 | 0 | yes |
| CSRPAR | u_csr_guard, parity | IP | one parity bit for each byte of the registers | 1642 | 71 | 0 | yes |
| CSRSHD | u_csr_guard, copy | IP | inverted copy of the registers, of the start bit and of the interrupt causes; second access state with the expected read data and answer | 4722 | 522 | 0 | yes |
| LSA_COPY | u_dcls_axi copy | IP | second copy of AXI and PACK | 3655 | 387 | 0 | yes |
| LSA_CMP | u_dcls_axi.u_dcls_cmp | IP | delays the inputs of the copy and the main outputs by 2 cycles, compares | 6028 | 939 | 0 | yes |
| LSP_COPY | u_dcls_apb copy | IP | second copy of APBDEC, IND and of u_fifo_strobe, u_apb_sts, u_irq and u_cfg_send | 3435 | 318 | 0 | yes |
| LSP_CMP | u_dcls_apb.u_dcls_cmp | IP | delays the inputs of the copy and the main outputs by 2 cycles, compares | 12058 | 1922 | 0 | yes |
| EVT2 | u_ctrl_event_sync_dup, u_event_chk | IP | second crossing of the controller events and the check that each event has a partner | 421 | 54 | 0 | yes |
| PTRCHK | u_ptr_chk_wr, u_ptr_chk_rd, u_fifo_alarm_* | IP | second pointer and flag check of each side of the three controller FIFOs, collection of the FIFO alarms and self-test | 1130 | 109 | 0 | yes |
| BUSEDC | u_crc_ar, u_crc_apb_*, u_crc_r | IP | check the address and write data codes, make the read data codes | 1860 | 0 | 0 | yes |
| CAP2 | u_capture_dup, u_cap_event_sync | CORE | second strobe capture and second SDR sampler, compare of the words, error event to APB | 3653 | 358 | 0 | yes |
| PADMON | u_pad_mon | IP | compares SCLK, CS, IO and OE behind the muxes with the engine flops; SCLK, CS and OE also in idle | 388 | 49 | 0 | yes |
| FAULT | u_fault | IP | latches the alarm of each checker, dual-rail alarm output, fail-stop | 498 | 78 | 0 | yes |
| ERRINJ | u_err_inj | IP | key, one-shot error injection for each checker, armed status | 756 | 79 | 0 | yes |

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
| HSR-03 | SM-06, SM-10A and SM-10B shall feed the copy with inputs delayed by 2 cycles and compare it with main outputs delayed by 2 cycles. The functional outputs shall not be delayed. The controller events shall cross into the APB domain twice, outside of the lockstep, and a lost or an added event shall raise an alarm (target 2). | D | TSR-03 | SM-06, SM-10A, SM-10B | fault injection and directed test; CDC check that no path from another domain enters a lockstep |
| HSR-04 | A signal from another domain shall enter a lockstep only from a synchroniser or a capture flop of the local domain. Both copies shall use this one value. | D | TSR-03 | SM-06, SM-10A, SM-10B | CDC check and review |
| HSR-05 | Read data shall be captured twice. The copies shall be compared in i_clk_serial only when both are valid. | D | TSR-01 | SM-13 | fault injection and directed test |
| HSR-06 | A burst or command longer than the programmed limit, 5 ms at most, shall end with an error. | D | TSR-04 | SM-07, SM-01 | fault injection and directed test |
| HSR-07 | Each register shall have parity (target 1) or a compared inverted copy (target 2). With target 2 the read data, ready and error of each register access shall also be compared with a second computation. | D | TSR-02 | SM-08, SM-09 | fault injection and directed test |
| HSR-08 | The bus ports shall carry codes for address and data (target 2). | D | TSR-01, TSR-02 | SM-11 | fault injection and directed test |
| HSR-09 | The pads shall be compared with the engine flops while a command runs (target 2). SCLK, CS and OE shall be compared in idle too, except in the target role. | D | TSR-02 | SM-14 | fault injection and directed test |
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
| SM-06 | `i_clk_serial` | arbiter, XIP serial block, both engines without the samplers, `m_ospi_indirect_rsp` |
| SM-10A | `i_clk_axi` | `m_ospi_axi_xip`, `m_ospi_xip_rsp_pack` |
| SM-10B | `i_clk_apb` | `m_ospi_apb_decode`, `m_ospi_indirect`, `m_ospi_fifo_strobe`, `m_ospi_apb_sts`, `m_ospi_irq`, `m_ospi_cfg_send` |

1. One clock domain, no synchroniser inside, and only inputs and outputs of that domain.
2. The main copy gets its inputs directly and drives the function without delay.
3. The second copy gets every input 2 cycles later.
4. The comparator delays the main outputs by 2 cycles, so both sides show the same cycle.
5. The reset of the second copy is released 2 cycles later, and the compare starts after that.
6. A word from a FIFO is compared only while its valid flag is set, because the FIFO output can still settle when the FIFO is empty.

Mailboxes, FIFOs, synchronisers, both crossings of the controller events, capture logic and pad muxes stay outside. They are covered by SM-04, SM-05, SM-07, SM-13 and SM-14.

SM-15, SM-16 and SM-17 are external; see section 2.

### Start-up test by software

1. Tell the SoC fault manager that a test starts, and check that no alarm is active.
2. Write the key, set one bit of `ospi_err_inj`, and start a read that uses the checker.
3. Read the alarm status and both alarm rails within the sum of FDTI and FRTI.
4. Clear the status, run a good transfer, and repeat for the next checker.
5. Lock the injection again. A missing alarm means that the checker is lost.

The injection of SM-06, SM-10A and SM-10B inverts one compared bit; the LBIST covers the rest of the comparator. A second key selects the pointer checks of SM-04, the read-path check of SM-09, the event check of SM-10B and the idle check of SM-14, one alarm bit at a time. The registers are `ospi_err_key`, `ospi_err_inj`, `ospi_err_inj_sts` and `ospi_alm`; the steps are in section 11.2 of the specification.

| ID | Name | Type | Principle | Alarm | DC RF | DC latent | FDTI + FRTI (ms) | FTTI (ms) | Coverage basis | Confidence |
|---|---|---|---|---|---|---|---|---|---|---|
| SM-01 | DQS timeout | temporal monitoring | Ends an octal DDR read when no strobe arrives for 256 serial cycles after SCLK stopped. | SLVERR for XIP, sticky rx_err for indirect reads | 60.00 % | 60.00 % | 0.011 | 10 | low: sees a missing strobe, not wrong data; a detected fault latches an alarm or error, so it is not latent | assumed |
| SM-02 | XIP short read check | plausibility check | A read that ends with bytes missing is marked, and the burst ends with SLVERR. | SLVERR | 60.00 % | 60.00 % | 0.011 | 10 | low: sees missing bytes before the response FIFO only; a detected fault latches an alarm or error, so it is not latent | assumed |
| SM-03 | Command legality check | plausibility check | An illegal command field is refused before chip select falls. | sticky fl_err, SLVERR for XIP | 10.00 % | 10.00 % | 0.011 | 10 | about 15 of the 147 command bits can become illegal, so 10 %; a detected fault latches an alarm or error, so it is not latent | assumed |
| SM-04 | Word EDC with sequence | information redundancy | CRC-8 over each 32-bit word, its flags and a sequence count that both sides keep. It crosses the FIFO with the word. Each side of the three controller FIFOs also has a second pointer in its own clock and compares the Gray pointer, the stop flag and the level flag. | alm_edc_*, SLVERR or PSLVERR | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, information redundancy: high; the coverage value is unchanged from version 0.5; the count finds lost, repeated and swapped words; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-05 | Command and configuration CRC | information redundancy | CRC-16 with each command, XIP request and AXI configuration, CRC-8 with the enable bundle and the completion. Commands are checked before chip select falls; both configuration copies are checked all the time and sent again every 32768 APB cycles (0.33 ms at 100 MHz). | alm_crc_*, command refused | 99.00 % | 99.00 % | 1.11 | 10 | ISO 26262-5 Annex D, information redundancy: high; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-06 | Serial domain lockstep (DCLS) | hardware redundancy | Second copy of the arbiter, XIP serial block and engines, all in i_clk_serial. Its inputs are 2 cycles late and it leaves reset 2 cycles later; the main outputs are delayed by 2 cycles only for the compare. | alm_dcls_ser, fail-stop: chip select high, outputs off | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, hardware redundancy: high; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-07 | Transaction watchdogs | temporal monitoring | Ends an AXI burst or an indirect command that exceeds a programmed time, 5 ms at most. | alm_wdt_*, SLVERR | 90.00 % | 90.00 % | 5.1 | 10 | ISO 26262-5 Annex D, time monitoring: medium; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-08 | CSR parity | information redundancy | One parity bit for each register byte, checked every cycle. | alm_csr | 60.00 % | 60.00 % | 0.011 | 10 | ISO 26262-5 Annex D, one-bit redundancy: low; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-09 | CSR shadow copy | information redundancy | Inverted copy of each register, of the start bit and of the interrupt causes, compared every cycle. A second access state computes the expected read data, ready and error of each access. | alm_csr | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, block replication: high; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-10A | AXI domain lockstep (DCLS) | hardware redundancy | Second copy of u_axi_xip and u_xip_rsp_pack, all in i_clk_axi, with the same 2 cycle offset. | alm_dcls_axi, SLVERR | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, hardware redundancy: high; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-10B | APB domain lockstep (DCLS) | hardware redundancy | Second copy of u_apb_decode, u_indirect, u_fifo_strobe, u_apb_sts, u_irq and u_cfg_send, all in i_clk_apb, with the same 2 cycle offset. The controller events cross from i_clk_serial twice outside of the lockstep, and u_event_chk compares the two results in i_clk_apb. | alm_dcls_apb, PSLVERR | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, hardware redundancy: high; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-11 | Bus EDC | information redundancy | Codes on the AXI and APB address and data. A wrong address or write code refuses the access; the read code is checked by the bus manager. | alm_bus_edc | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, information redundancy: high; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-12 | Alarm collector with self-test | self-test | Latches every alarm, drives a dual-rail output, and lets software inject one error into each checker at start-up. | o_safety_alarm_p/n | 0.00 % | 90.00 % | 51 | n/a | one injection for each checker and alarm | assumed |
| SM-13 | Duplicate capture | hardware redundancy | Second DQS capture and second SDR sampler. This is not a lockstep: only the words are compared, in i_clk_serial, when the engine takes a word. | alm_capture, SLVERR | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, hardware redundancy: high; a detected fault latches an alarm or error, so it is not latent | literature |
| SM-14 | Pad output monitor | output monitoring | Compares SCLK, CS, IO and OE behind the muxes with the engine flops while a command runs, and SCLK, CS and OE in idle too, except in the target role. | alm_pad | 90.00 % | 90.00 % | 0.011 | 10 | ISO 26262-5 Annex D, monitored outputs: medium here, because the data pads are compared only while a command runs; a detected fault latches an alarm or error, so it is not latent | literature |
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
| SM-04 | Word EDC with sequence | not stated | 99.00 % | 99.00 % | 99.00 % | not stated | ISO 26262-5 Annex D, information redundancy: high; the coverage value is unchanged from version 0.5; the count finds lost, repeated and swapped words; a detected fault latches an alarm or error, so it is not latent | FI-01, FI-09 | literature |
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
| SM-14 | Pad output monitor | not stated | 90.00 % | 90.00 % | 90.00 % | not stated | ISO 26262-5 Annex D, monitored outputs: medium here, because the data pads are compared only while a command runs; a detected fault latches an alarm or error, so it is not latent | - | literature |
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
| SM-04 | Word EDC with sequence | implemented | detector | ospi_err_inj, bit of edc_tx, edc_rx, edc_xip; second check: the same bit with the second key 0x5AA3 | inverts one check bit after generation in the chosen direction | alm_edc_*, SLVERR or PSLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | m_ospi.sv:2360 |
| SM-05 | Command and configuration CRC | implemented | detector | ospi_err_inj, bit of crc_cmd, crc_req, crc_cfg, crc_ctrl, crc_rsp | inverts one CRC bit after generation; the command is refused, so chip select stays high | alm_crc_*, command refused and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | m_ospi.sv:2360 |
| SM-06 | Serial domain lockstep (DCLS) | implemented | detector | ospi_err_inj, bit of dcls_ser | inverts one compared bit | alm_dcls_ser, fail-stop: chip select high, outputs off and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | m_ospi.sv:2360 |
| SM-07 | Transaction watchdogs | implemented | detector | ospi_err_inj, bit of wdt_axi, wdt_apb | loads a limit of a few cycles for the next transfer | alm_wdt_*, SLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | m_ospi.sv:2360 |
| SM-08 | CSR parity | planned | detector | ospi_err_inj, bit of csr | inverts one stored parity bit | alm_csr and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | XOR or limit change at the checker; controls in u_err_inj |
| SM-09 | CSR shadow copy | implemented | detector | ospi_err_inj, bit of csr; second check: the same bit with the second key 0x5AA3 | inverts one bit of the shadow copy at the compare | alm_csr and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | m_ospi.sv:2360 |
| SM-10A | AXI domain lockstep (DCLS) | implemented | detector | ospi_err_inj, bit of dcls_axi | inverts one compared bit | alm_dcls_axi, SLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | m_ospi.sv:2360 |
| SM-10B | APB domain lockstep (DCLS) | implemented | detector | ospi_err_inj, bit of dcls_apb; second check: the same bit with the second key 0x5AA3 | inverts one compared bit | alm_dcls_apb, PSLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | m_ospi.sv:2360 |
| SM-11 | Bus EDC | implemented | detector | ospi_err_inj, bit of bus_edc | inverts one bit of the received code, and one bit of the read code sent to the bus manager | alm_bus_edc and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | m_ospi.sv:2360 |
| SM-12 | Alarm collector with self-test | implemented | detector | ospi_err_inj, every bit, one after the other | an error at each checker, so that each alarm input and both rails are seen | o_safety_alarm_p/n | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | m_ospi.sv:2360 |
| SM-13 | Duplicate capture | implemented | detector | ospi_err_inj, bit of capture | inverts one bit of the second captured word at the compare | alm_capture, SLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | m_ospi.sv:2360 |
| SM-14 | Pad output monitor | implemented | detector | ospi_err_inj, bit of pad; second check: the same bit with the second key 0x5AA3 | inverts one monitored bit at the compare during a test command | alm_pad and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | m_ospi.sv:2360 |
| SM-15 | External clock monitor | by the integrator | - | - | - | SoC clock alarm, not through the IP | - | - | AOU-04 |
| SM-16 | External reset monitor | by the integrator | - | - | - | SoC reset alarm, not through the IP | - | - | AOU-05 |
| SM-17 | External start-up LBIST | by the integrator | - | - | - | SoC self-test result | - | - | AOU-06 |

Software test sequence, for each row: bring the element into the state that the guard requires, clear the status, activate the control, wait for the expected reaction within FDTI + FRTI, then return to normal and check that no alarm is left. A missing reaction is a failure of the mechanism.

| ID | Activate | Check | Return to normal |
|---|---|---|---|
| SM-04 | ospi_err_inj, bit of edc_tx, edc_rx, edc_xip; second check: the same bit with the second key 0x5AA3 | alm_edc_*, SLVERR or PSLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-05 | ospi_err_inj, bit of crc_cmd, crc_req, crc_cfg, crc_ctrl, crc_rsp | alm_crc_*, command refused and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-06 | ospi_err_inj, bit of dcls_ser | alm_dcls_ser, fail-stop: chip select high, outputs off and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-07 | ospi_err_inj, bit of wdt_axi, wdt_apb | alm_wdt_*, SLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-08 | ospi_err_inj, bit of csr | alm_csr and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-09 | ospi_err_inj, bit of csr; second check: the same bit with the second key 0x5AA3 | alm_csr and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-10A | ospi_err_inj, bit of dcls_axi | alm_dcls_axi, SLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-10B | ospi_err_inj, bit of dcls_apb; second check: the same bit with the second key 0x5AA3 | alm_dcls_apb, PSLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-11 | ospi_err_inj, bit of bus_edc | alm_bus_edc and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-12 | ospi_err_inj, every bit, one after the other | o_safety_alarm_p/n | the bit clears itself; software clears the status and runs a good transfer |
| SM-13 | ospi_err_inj, bit of capture | alm_capture, SLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |
| SM-14 | ospi_err_inj, bit of pad; second check: the same bit with the second key 0x5AA3 | alm_pad and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer |

### Mechanisms found in the RTL

| ID | Name | State in the RTL | Evidence | Note |
|---|---|---|---|---|
| SM-01 | DQS timeout | partial | m_ospi_ddr_engine.sv:581, m_ospi_ddr_engine.sv:594, m_ospi_ddr_engine.sv:571 | octal DDR reads only; an extra strobe edge is not seen |
| SM-02 | XIP short read check | partial | m_ospi_xip_serial.sv:100, m_ospi_xip_serial.sv:116, m_ospi_xip_rsp_pack.sv:104 | no check of data, address or of words lost after the FIFO |
| SM-03 | Command legality check | partial | m_ospi_controller_engine.sv:287, m_ospi_controller_engine.sv:884, m_ospi_ddr_engine.sv:415 | a wrong but legal opcode or address is accepted |
| SM-04 | Word EDC with sequence | implemented | m_ospi.sv:1671, m_ospi.sv:1688, m_ospi.sv:1705, m_ospi.sv:1722, m_ospi.sv:1739, m_ospi.sv:1756, m_ospi_edc_seq.sv:73, m_ospi_fifo_ptr_chk.sv:139, m_ospi_fifo_alarm.sv:44 |  |
| SM-05 | Command and configuration CRC | implemented | m_ospi_code_axi.sv:72, m_ospi_code_serial.sv:88, m_ospi_code_serial.sv:98, m_ospi_code_serial.sv:108, m_ospi_code_apb.sv:102, m_ospi_code_apb.sv:114 |  |
| SM-06 | Serial domain lockstep (DCLS) | implemented | m_ospi.sv:1918, m_ospi_dcls_cmp.sv:65 |  |
| SM-07 | Transaction watchdogs | implemented | m_ospi.sv:1935, m_ospi.sv:1947, m_ospi_watchdog.sv:52 |  |
| SM-08 | CSR parity | absent | - |  |
| SM-09 | CSR shadow copy | implemented | m_ospi.sv:2001, m_ospi_csr_guard.sv:163, m_ospi_csr_guard.sv:320, m_ospi_csr_guard.sv:316 |  |
| SM-10A | AXI domain lockstep (DCLS) | implemented | m_ospi.sv:2128, m_ospi_dcls_cmp.sv:65 |  |
| SM-10B | APB domain lockstep (DCLS) | implemented | m_ospi.sv:2195, m_ospi_dcls_cmp.sv:65, m_ospi.sv:2186, m_ospi_event_chk.sv:97 |  |
| SM-11 | Bus EDC | implemented | m_ospi_bus_code_axi.sv:81, m_ospi_bus_code_apb.sv:136, m_ospi_bus_code_apb.sv:132, m_ospi_bus_code_axi.sv:73, m_ospi_bus_code_apb.sv:175 | the ends in the bus managers are built by the SoC (AOU-10) |
| SM-12 | Alarm collector with self-test | implemented | m_ospi.sv:2323, m_ospi.sv:2360, m_ospi_fault.sv:192 |  |
| SM-13 | Duplicate capture | implemented | m_ospi.sv:2030, m_ospi_capture_dup.sv:105 |  |
| SM-14 | Pad output monitor | implemented | m_ospi.sv:2280, m_ospi_pad_mon.sv:76, m_ospi_pad_mon.sv:115 |  |
| SM-15 | External clock monitor | external | - |  |
| SM-16 | External reset monitor | external | - |  |
| SM-17 | External start-up LBIST | external | - |  |

### Answers to the findings of the RTL scan

| ID | Answer |
|---|---|
| RF-001 | Pair of SM-13. Common clock, reset and pads: DFI-01, DFI-02 and DFI-09. |
| RF-002 | Pair of SM-13. Common clock, reset and pads: DFI-01, DFI-02 and DFI-09. |
| RF-003 | No pair: two regions use the same compare module, each in its own clock domain. |
| RF-004 | Lockstep pair. Common clock and reset: DFI-01 and DFI-02; the copy runs 2 cycles late and leaves reset 2 cycles later. |
| RF-005 | Lockstep pair. Common clock and reset: DFI-01 and DFI-02; the copy runs 2 cycles late and leaves reset 2 cycles later. |
| RF-006 | Lockstep pair. Common clock and reset: DFI-01 and DFI-02; the copy runs 2 cycles late and leaves reset 2 cycles later. |
| RF-007 | Lockstep pair. Common clock and reset: DFI-01 and DFI-02; the copy runs 2 cycles late and leaves reset 2 cycles later. |
| RF-008 | No pair: two regions use the same compare module, each in its own clock domain. |
| RF-009 | Lockstep pair. Common clock and reset: DFI-01 and DFI-02; the copy runs 2 cycles late and leaves reset 2 cycles later. |
| RF-010 | Lockstep pair. Common clock and reset: DFI-01 and DFI-02; the copy runs 2 cycles late and leaves reset 2 cycles later. |
| RF-011 | No pair: two regions use the same compare module, each in its own clock domain. |
| RF-012 | Lockstep pair. Common clock and reset: DFI-01 and DFI-02; the copy runs 2 cycles late and leaves reset 2 cycles later. |
| RF-013 | Lockstep pair. Common clock and reset: DFI-01 and DFI-02; the copy runs 2 cycles late and leaves reset 2 cycles later. |
| RF-014 | Lockstep pair. Common clock and reset: DFI-01 and DFI-02; the copy runs 2 cycles late and leaves reset 2 cycles later. |
| RF-015 | Lockstep pair. Common clock and reset: DFI-01 and DFI-02; the copy runs 2 cycles late and leaves reset 2 cycles later. |
| RF-016 | No pair: this event crossing and the one of SM-13 carry different events. The second crossing of the controller events is u_ctrl_event_sync_dup (SM-10B). |
| RF-017 | The injection sits at the compare behind this block: SM-04, SM-05 and SM-11 have a bit in ospi_err_inj. |
| RF-018 | Functional crossing. Its partner u_ctrl_event_sync_dup and the check behind both are part of SM-10B; see REC-22 for the self-test. |

### Answers to the mechanism candidates of the RTL scan

| ID | Answer |
|---|---|
| SC-001 | SM-13 |
| SC-002 | Code generator used by SM-04, SM-05 and SM-11; it is counted in the blocks of those mechanisms. |
| SC-003 | Code generator used by SM-04, SM-05 and SM-11; it is counted in the blocks of those mechanisms. |
| SC-004 | SM-10B |
| SC-005 | SM-10A |
| SC-006 | Compare part of SM-06, SM-10A and SM-10B; one instance in each region. |
| SC-007 | SM-06 |
| SC-008 | SM-04 |
| SC-009 | SM-04 |
| SC-010 | SM-12 |
| SC-011 | SM-10B |
| SC-012 | SM-10B for u_ctrl_event_sync_dup, the second crossing of the controller events. The other two instances are functional crossings. |
| SC-013 | SM-12 |
| SC-014 | Part of SM-04: second pointer and flag check of each FIFO side. |
| SC-015 | Part of SM-04: second pointer and flag check of each FIFO side. |
| SC-016 | SM-14 |
| SC-017 | SM-07 |
| SC-018 | SM-12 |
| SC-019 | Reset observation outputs for the external monitor SM-16; no monitor in the IP. |
| SC-020 | SM-05 |
| SC-021 | SM-12 |
| SC-022 | Signals of the lockstep blocks; see SM-06, SM-10A and SM-10B. |
| SC-023 | SM-07 |
| SC-024 | No safety mechanism: refuses a role change while the IP is busy; it does not detect a hardware fault. |
| SC-025 | No safety mechanism: check of the target word length, a function of the IP. |
| SC-026 | Part of SM-04: second pointer and flag check of each FIFO side. |
| SC-027 | Part of SM-04: second pointer and flag check of each FIFO side, with its self-test (second key). |
| SC-028 | No safety mechanism: range check of the AXI request, a function of the IP. |
| SC-029 | SM-11 |
| SC-030 | SM-11 |
| SC-031 | SM-11 |
| SC-032 | SM-11 |
| SC-033 | SM-13 |
| SC-034 | Part of SM-04: second pointer and flag check of each FIFO side, with its self-test (second key). |
| SC-035 | SM-05 |
| SC-036 | SM-05 |
| SC-037 | SM-05 |
| SC-038 | SM-05 |
| SC-039 | SM-05 |
| SC-040 | SM-05 |
| SC-041 | SM-09 |
| SC-042 | SM-09 |
| SC-043 | SM-10B |
| SC-044 | SM-10B |
| SC-045 | SM-10B |
| SC-046 | No safety mechanism: refuses a role change while the IP is busy; it does not detect a hardware fault. |
| SC-047 | Compare part of SM-06, SM-10A and SM-10B; one instance in each region. |
| SC-048 | Compare part of SM-06, SM-10A and SM-10B; one instance in each region. |
| SC-049 | SM-01 |
| SC-050 | SM-12 |
| SC-051 | SM-10B |
| SC-052 | SM-10B |
| SC-053 | Part of SM-04: second pointer and flag check of each FIFO side, with its self-test (second key). |
| SC-054 | Part of SM-04: second pointer and flag check of each FIFO side, with its self-test (second key). |
| SC-055 | No mechanism of its own: interrupt test, which injects no hardware fault. |
| SC-056 | SM-14 |
| SC-057 | SM-07 |
| SC-058 | Part of SM-04 and SM-07: removes the rest of a burst after a wrong word and starts the time limit. |
| SC-059 | No mechanism of its own: registers of SM-07 and SM-12, and the interrupt test, which injects no hardware fault. |
| SC-060 | No mechanism of its own: registers of SM-07 and SM-12, and the interrupt test, which injects no hardware fault. |
| SC-061 | No mechanism of its own: registers of SM-07 and SM-12, and the interrupt test, which injects no hardware fault. |
| SC-062 | No mechanism of its own: registers of SM-07 and SM-12, and the interrupt test, which injects no hardware fault. |
| SC-063 | No mechanism of its own: registers of SM-07 and SM-12, and the interrupt test, which injects no hardware fault. |

### Protection of each block (CFG-4)

| Block | State | Protected by | Failure modes without a mechanism |
|---|---|---|---|
| m_ospi/glue modules of m_ospi | covered | SM-04, SM-05, SM-07, SM-10B, SM-11, SM-14 | - |
| m_ospi/u_apb_decode | covered | SM-10B, SM-11 | - |
| m_ospi/u_csr_ospi | covered | SM-09 | - |
| m_ospi/u_indirect | covered | SM-03, SM-05, SM-07, SM-10B | - |
| m_ospi/u_indirect_rsp | covered | SM-06, SM-07 | - |
| m_ospi/u_axi_xip | covered | SM-03, SM-07, SM-10A, SM-11 | - |
| m_ospi/u_xip_rsp_pack | covered | SM-07, SM-10A | - |
| m_ospi/u_xip_serial | covered | SM-02, SM-06 | - |
| m_ospi/u_arb | covered | SM-03, SM-06, SM-07 | - |
| m_ospi/u_rst_sync | covered | SM-07, SM-16 | - |
| m_ospi/u_pin_mux | covered | SM-14 | - |
| m_ospi/u_ctrl_event_sync | covered | SM-10B | - |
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
| m_ospi/u_ctrl_core/u_controller_engine | covered | SM-06 | - |
| m_ospi/u_ctrl_core/u_sdr_sampler | covered | SM-13 | - |
| m_ospi/u_ctrl_core/u_ddr_engine | covered | SM-06 | - |
| m_ospi/u_ctrl_core/u_dqs_capture | covered | SM-01, SM-13 | - |
| m_ospi/target role blocks | not safety related | - | - |
| m_ospi/clock and reset distribution | covered | SM-04, SM-06, SM-09, SM-10A, SM-15, SM-16 | - |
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
| m_ospi/u_csr_guard, copy | safety mechanism | - | - |
| m_ospi/u_dcls_axi copy | safety mechanism | - | - |
| m_ospi/u_dcls_axi.u_dcls_cmp | safety mechanism | - | - |
| m_ospi/u_dcls_apb copy | safety mechanism | - | - |
| m_ospi/u_dcls_apb.u_dcls_cmp | safety mechanism | - | - |
| m_ospi/u_ctrl_event_sync_dup, u_event_chk | safety mechanism | - | - |
| m_ospi/u_ptr_chk_wr, u_ptr_chk_rd, u_fifo_alarm_* | safety mechanism | - | - |
| m_ospi/u_crc_ar, u_crc_apb_*, u_crc_r | safety mechanism | - | - |
| m_ospi/u_ctrl_core/u_capture_dup, u_cap_event_sync | safety mechanism | - | - |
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
| External serial flash | u_sdr_sampler | UNPROTECTED | outside the IP: board, pads and flash; image CRC or ECC checked by the SoC (AOU-03) |
| u_sdr_sampler | u_controller_engine | SM-13 |  |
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
| u_apb_decode | glue modules of m_ospi | SM-04 |  |
| glue modules of m_ospi | u_afifo_wr | SM-04 |  |
| u_afifo_wr | u_mem | SM-04 |  |
| u_mem | u_afifo_rd | SM-04 |  |
| u_afifo_rd | u_controller_engine | SM-04 |  |
| u_controller_engine | own logic of u_ctrl_core | SM-14 |  |
| own logic of u_ctrl_core | u_pin_mux | SM-14 |  |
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
| u_apb_decode | SoC bus managers | SM-11 |  |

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

| Check, permanent / transient | CFG-4, limit 99 % |
| --- | --- |
| SPFM of this version, all goals together | 99.3 % / 99.6 % |
| Version 0.5, before this RTL change | 99.0 % / 99.5 % |
| Blocks that did not change: the worse one of the campaigns of 0.5 and 0.6 | 99.2 % / 99.5 % |
| Before the measured residuals were applied | 99.4 % / 99.7 % |
| Functional logic alone | **98.8 %** / 99.4 % |
| Every coverage capped at 99 % | 99.3 % / 99.4 % |
| Lockstep coverage 97 % in place of 99 % | 99.1 % / 99.4 % |
| Lockstep coverage 95 % in place of 99 % | **98.8 %** / 99.2 % |
| SoC part missing (CFG-4N) | 99.0 % / 99.6 % |

Bold values miss the limit. Values are rounded down. The table adds up all goals; the verdict above uses the weakest goal and can be lower by some tenths.

### Use of the fault injection results

The campaign was repeated on the RTL of this version (`RTL_CHANGE_REC22_REC23_2026-12-31.md`). The scoring rules are those of version 0.5 and were not changed after the result:

1. The rows start from the coverages of version 0.5 before its measured residuals. No coverage was raised for the new pointer checks: SM-04 keeps its value.
2. A block with a measured residual worse than the model gets the upper 95 % bound of the measurement. The difference is in the rows "Failure at the pins without an alarm".
3. All other blocks keep the assumed values, also where the measurement is better.

Each campaign draws another random sample. The change from version 0.5 therefore has two parts: fewer residual faults in the FIFOs, which is the effect of the new checks, and other faults drawn in blocks that did not change. The row "the worse one of the campaigns" removes the second part. With it the weakest goal is at 99.28 % / 99.54 %, and at 98.92 % / 99.54 % without the SoC part.

One of the six workloads runs the target role, which is outside of the safety scope (AOU-02).

Measured over the blocks with rows, without the SoC part, permanent / transient: 99.85 % +- 0.15 / 99.93 % +- 0.09. The campaign counts every pin difference as a failure, so its residuals are high rather than low.

### Failure rates

The rates are assumptions with a source, fixed before the first score of this version. Foundry data will not be supplied.

| Rate | Value | Source and steps |
| --- | --- | --- |
| Logic, permanent, FIT per million gates | 5 | IEC TR 62380 die model for MOS digital logic: 3.4e-6 FIT per transistor-group unit and 1.7 FIT base, 4 million transistors for 1 Mgate, 10 years of process maturity, motor-control mission profile, junction 15 K above ambient, divided by the on-time ratio 0.058: 4.57 FIT per operating hour, rounded up. Coefficients taken second-hand (github.com/evan-rw/IECTR62380), not checked against the standard; profile from TI SLOA294A |
| Memory, permanent, FIT/Mbit | 1 | engineering assumption; no effect on the result, because the IP has no memory macro |
| Flop, transient, FIT per million flops | 400 | AMD UG116 revision 10.22, 45 nm configuration cell: 177 FIT/Mb measured, New York City, neutrons only; doubled for alpha particles (assumed) and rounded up. A flop is taken like this cell (assumed) |
| Memory, transient, FIT/Mbit | 750 | AMD UG116 revision 10.22, 45 nm block RAM: 370 FIT/Mb measured, New York City, neutrons only; doubled for alpha particles (assumed) and rounded up |

The SPFM is a ratio inside one fault type, so a common factor on a rate does not change it. The rates decide the PMHF only:

| Rates | SPFM permanent / transient | PMHF of CFG-4, FIT |
| --- | --- | --- |
| Rates of this version | 99.43 % / 99.71 % | 0.0187 |
| Rates of version 0.5 | 99.43 % / 99.71 % | 0.0201 |
| Permanent rate / 5 | 99.43 % / 99.71 % | 0.0157 |
| Permanent rate x 5 | 99.43 % / 99.71 % | 0.0341 |
| Transient rates / 5 | 99.43 % / 99.71 % | 0.0068 |
| Transient rates x 5 | 99.43 % / 99.71 % | 0.0783 |
| All rates x 5 | 99.43 % / 99.71 % | 0.0937 |

Not counted: package failures, single event transients in combinational cells, altitude above sea level. AMD measured at New York City sea level without alpha particles; the factor 2 for them is an assumption.

Limits for ASIL D: SPFM >= 99 %, LFM >= 90 %, PMHF < 1 FIT (10 % share of the item target).

Selected configuration, failure modes ranked by residual failure rate:

| Row | Block | Type | Failure mode | Lambda (FIT) | DC RF | Residual (FIT) |
|---|---|---|---|---|---|---|
| FM-189 | FAULT | transient | Failure at the pins without an alarm | 0.00393 | 0.00 % | 0.003933 |
| FM-128 | SDR | transient | Opcode, address, data or lane wrong | 0.14918 | 99.00 % | 0.001492 |
| FM-132 | DDR | transient | Opcode, address or data wrong | 0.13350 | 99.00 % | 0.001335 |
| FM-136 | DQS | transient | Captured byte wrong | 0.11160 | 99.00 % | 0.001116 |
| FM-018 | CSR | transient | Register bit wrong | 0.09498 | 99.00 % | 0.000950 |
| FM-030 | AXI | transient | Wrong address, length or command | 0.06240 | 99.00 % | 0.000624 |
| FM-044 | ARB | transient | Command bit wrong | 0.06048 | 99.00 % | 0.000605 |
| FM-130 | SDR | transient | Wrong phase, count or stuck state | 0.05242 | 99.00 % | 0.000524 |
| FM-134 | DDR | transient | Wrong phase, count or stuck state | 0.04690 | 99.00 % | 0.000469 |
| FM-020 | CSR | transient | Address, write or read data wrong | 0.04290 | 99.00 % | 0.000429 |
| FM-001 | TOPGLUE | permanent | Copy of the last sent bundle or refresh control wrong | 0.00831 | 90.00 % | 0.000416 |
| FM-036 | PACK | transient | Beat data or byte lane wrong | 0.04064 | 99.00 % | 0.000406 |
| FM-187 | FAULT | permanent | Failure at the pins without an alarm | 0.00040 | 0.00 % | 0.000397 |
| FM-006 | TOPGLUE | transient | Busy, role or CS state wrong | 0.00752 | 90.00 % | 0.000376 |
| FM-091 | XF_MEM | permanent | Stored bit wrong | 0.03236 | 99.00 % | 0.000324 |

The complete tables are in the workbook.

### Result of each safety goal (CFG-4)

| Goal | Text | ASIL | SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Limits (SPFM, LFM, PMHF) | Unused allowance | Own modes controlled | Verdict | Failed gates |
|---|---|---|---|---|---|---|---|---|---|---|---|
| SG-01 | The IP shall not deliver wrong read data without an indication. | D | 99.43 % | 99.71 % | 93.83 % | 0.0187 | >= 99 %, >= 90 %, < 1 FIT | 38.38 % | 99.42 % | PASS | - |
| SG-02 | The IP shall not send an unrequested or altered program or erase command to the flash without an indication. | D | 99.49 % | 99.73 % | 93.16 % | 0.0149 | >= 99 %, >= 90 %, < 1 FIT | 31.67 % | 99.47 % | PASS | - |
| SG-03 | The IP shall not block a bus or a command without an indication. | D | 99.81 % | 99.84 % | 93.14 % | 0.0079 | >= 99 %, >= 90 %, < 1 FIT | 31.40 % | 99.74 % | PASS | - |

Each safety goal is judged on its own and the weakest one decides. A goal counts all failure modes of the blocks that can violate it; modes without effect on it are safe faults. `Own modes controlled` leaves these safe faults out: a low value next to a PASS means that the logic of this goal is weak and only small compared with its blocks. `Unused allowance` is the part of the permitted uncovered failure rate that is still free.

### Result of each block (CFG-4)

A block without protection stays visible here, also when the total passes.

| Block | Name | SPFM perm. | SPFM trans. | Residual (FIT) | Part of all residual | Note |
|---|---|---|---|---|---|---|
| FAULT | u_fault | 84.07 % | 87.39 % | 0.004329 | 20.14 % | mechanism, counted in the LFM |
| SDR | u_controller_engine | 99.00 % | 99.00 % | 0.002347 | 10.92 % | - |
| DDR | u_ddr_engine | 99.00 % | 99.00 % | 0.002026 | 9.42 % | - |
| CSR | u_csr_ospi | 99.00 % | 99.00 % | 0.001729 | 8.04 % | - |
| TOPGLUE | glue modules of m_ospi | 97.27 % | 99.33 % | 0.001376 | 6.40 % | below the target |
| DQS | u_dqs_capture | 99.00 % | 99.00 % | 0.001376 | 6.40 % | - |
| AXI | u_axi_xip | 99.00 % | 99.00 % | 0.001159 | 5.39 % | - |
| ARB | u_arb | 99.00 % | 99.00 % | 0.000759 | 3.53 % | - |
| XF_MEM | u_mem | 99.00 % | 99.87 % | 0.000748 | 3.47 % | - |
| TXF_MEM | u_mem | 99.00 % | 99.87 % | 0.000682 | 3.17 % | - |
| RXF_MEM | u_mem | 99.00 % | 99.87 % | 0.000682 | 3.17 % | - |
| PACK | u_xip_rsp_pack | 99.00 % | 99.00 % | 0.000572 | 2.66 % | - |
| CKTREE | clock and reset distribution | 98.10 % | - | 0.000504 | 2.34 % | below the target |
| XIPMBX | u_xip_req_mailbox | 99.00 % | 99.86 % | 0.000433 | 2.01 % | - |
| RSTSYNC | u_rst_sync | 90.00 % | 90.00 % | 0.000348 | 1.61 % | below the target |
| INDMBX | u_indirect_cmd_mailbox | 99.00 % | 99.86 % | 0.000318 | 1.48 % | - |
| XIPSER | u_xip_serial | 99.00 % | 99.00 % | 0.000265 | 1.23 % | - |
| CFGMBX | u_cfg_mailbox_axi | 99.00 % | 99.86 % | 0.000265 | 1.23 % | - |
| IND | u_indirect | 99.00 % | 99.81 % | 0.000171 | 0.79 % | - |
| SAMP | u_sdr_sampler | 99.00 % | 99.00 % | 0.000161 | 0.74 % | - |
| TXF_WR | u_afifo_wr | 99.00 % | 99.00 % | 0.000127 | 0.58 % | - |
| RXF_WR | u_afifo_wr | 99.00 % | 99.00 % | 0.000127 | 0.58 % | - |
| XF_WR | u_afifo_wr | 99.00 % | 99.00 % | 0.000127 | 0.58 % | - |
| TXF_RD | u_afifo_rd | 99.00 % | 99.00 % | 0.000117 | 0.54 % | - |
| RXF_RD | u_afifo_rd | 99.00 % | 99.00 % | 0.000117 | 0.54 % | - |
| XF_RD | u_afifo_rd | 99.00 % | 99.00 % | 0.000117 | 0.54 % | - |
| XF_LVL | own logic, level flags | 99.30 % | 99.30 % | 0.000110 | 0.51 % | - |
| RSPMBX | u_indirect_rsp_mailbox | 99.00 % | 99.36 % | 0.000080 | 0.37 % | - |
| CTLMBX | u_ctrl_mailbox_serial | 99.00 % | 99.45 % | 0.000076 | 0.35 % | - |
| COREMUX | own logic of u_ctrl_core | 90.00 % | - | 0.000069 | 0.32 % | below the target |
| TXF_LVL | own logic, level flags | 99.30 % | 99.30 % | 0.000061 | 0.28 % | - |
| RXF_LVL | own logic, level flags | 99.30 % | 99.30 % | 0.000061 | 0.28 % | - |
| PINMUX | u_pin_mux | 90.00 % | - | 0.000022 | 0.10 % | below the target |
| INDRSP | u_indirect_rsp | 99.00 % | 99.00 % | 0.000013 | 0.06 % | - |
| APBDEC | u_apb_decode | 99.00 % | 99.00 % | 0.000012 | 0.05 % | - |
| EVT | u_ctrl_event_sync | 99.95 % | 99.95 % | 0.000006 | 0.02 % | - |
| EDC_APB | u_edc_tx_gen, u_edc_rx_chk | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| EDC_SER | u_edc_tx_chk, u_edc_rx_gen, u_edc_xip_gen | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| EDC_AXI | u_edc_xip_chk | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| CRC_APB | u_crc_cfg_gen, u_crc_ctrl_gen, u_crc_ind_gen, u_crc_rsp_chk | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| CRC_AXI | u_crc_cfg_chk, u_crc_xip_gen, u_crc_req_gen | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| CRC_SER | u_crc_ctrl_chk, u_crc_cmd_chk, u_crc_req_chk, u_crc_rsp_gen | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| LSS_COPY | u_dcls_serial copy | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| LSS_CMP | u_dcls_serial.u_dcls_cmp | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| WDT_AXI | u_wdt_axi | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| WDT_APB | u_wdt_apb | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| CSRSHD | u_csr_guard, copy | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| LSA_COPY | u_dcls_axi copy | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| LSA_CMP | u_dcls_axi.u_dcls_cmp | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| LSP_COPY | u_dcls_apb copy | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| LSP_CMP | u_dcls_apb.u_dcls_cmp | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| EVT2 | u_ctrl_event_sync_dup, u_event_chk | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| PTRCHK | u_ptr_chk_wr, u_ptr_chk_rd, u_fifo_alarm_* | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| BUSEDC | u_crc_ar, u_crc_apb_*, u_crc_r | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| CAP2 | u_capture_dup, u_cap_event_sync | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| PADMON | u_pad_mon | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| ERRINJ | u_err_inj | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |

### Sensitivity of the verdict (CFG-4)

Verdict of CFG-4 with other inputs:

| Changed input | SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Weakest goal | Verdict |
|---|---|---|---|---|---|---|
| As modelled | 99.43 % | 99.71 % | 93.14 % | 0.0187 | SG-03 | PASS |
| Equal shares for all failure modes of a block | 99.28 % | 99.39 % | 92.95 % | 0.0331 | SG-02 | PASS |
| No safe faults | 99.30 % | 99.49 % | 93.12 % | 0.0308 | SG-01 | PASS |
| All base failure rates doubled | 99.43 % | 99.71 % | 93.14 % | 0.0375 | SG-03 | PASS |

Coverage of one mechanism that may be lost, as a fraction of its value, while every gate still passes. A mechanism that decides the verdict needs evidence first:

| Mechanism | Name | Coverage that may be lost | Meaning | Coverage method |
|---|---|---|---|---|
| SM-04 | Word EDC with sequence | 3.36 % | DECIDES THE VERDICT | not stated |
| SM-06 | Serial domain lockstep (DCLS) | 4.02 % | DECIDES THE VERDICT | not stated |
| SM-05 | Command and configuration CRC | 6.27 % | DECIDES THE VERDICT | not stated |
| SM-09 | CSR shadow copy | 12.74 % | - | not stated |
| SM-13 | Duplicate capture | 17.48 % | - | not stated |
| SM-10A | AXI domain lockstep (DCLS) | 20.89 % | - | not stated |
| SM-01 | DQS timeout | none is needed | - | not stated |
| SM-02 | XIP short read check | none is needed | - | not stated |
| SM-03 | Command legality check | none is needed | - | not stated |
| SM-07 | Transaction watchdogs | none is needed | - | not stated |
| SM-10B | APB domain lockstep (DCLS) | none is needed | - | not stated |
| SM-11 | Bus EDC | none is needed | - | not stated |
| SM-12 | Alarm collector with self-test | none is needed | - | not stated |
| SM-14 | Pad output monitor | none is needed | - | not stated |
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

CFG-3 is `PARA_ASIL_TARGET` 1 and CFG-4 is `PARA_ASIL_TARGET` 2. Both count the external mechanisms SM-15, SM-16 and SM-17. **The verdict column of this table uses the limits of ASIL D for every row.** CFG-4N is the RTL as built, without the SoC part.

| Config | Name | SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Area | Score | Verdict | Failed gates | Weakest goal | Worst row | At integration | Element alone |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| CFG-0 | No mechanism | 7.57 % | 9.69 % | 75.49 % | 2.2790 | 0.00 % | 31.6 | FAIL (estimate) | SPFM permanent, SPFM transient, LFM, PMHF | SG-01 | FM-092 | - | same |
| CFG-1 | No added mechanism | 10.20 % | 12.81 % | 61.25 % | 2.2019 | 0.00 % | 39.1 | FAIL (estimate) | SPFM permanent, SPFM transient, LFM, PMHF | SG-01 | FM-092 | - | same |
| CFG-2 | ASIL B without lockstep | 70.14 % | 68.58 % | 94.40 % | 0.8813 | 25.55 % | 71.0 | FAIL (estimate) | SPFM permanent, SPFM transient | SG-01 | FM-128 | SM-15, SM-16, SM-17 | FAIL (estimate), 71.0 |
| CFG-3 | ASIL B set | 93.30 % | 94.83 % | 93.89 % | 0.2154 | 55.00 % | 70.8 | FAIL (estimate) | SPFM permanent, SPFM transient | SG-01 | FM-030 | SM-15, SM-16, SM-17 | FAIL (estimate), 70.6 |
| CFG-4 | ASIL D set | 99.43 % | 99.71 % | 93.14 % | 0.0187 | 93.06 % | 93.8 | PASS (estimate) | - | SG-03 | FM-189 | SM-15, SM-16, SM-17 | PASS (estimate), 93.8 |
| CFG-3N | ASIL B set, SoC part missing | 92.84 % | 94.83 % | 93.16 % | 0.2178 | 55.00 % | 70.6 | FAIL (estimate) | SPFM permanent, SPFM transient | SG-01 | FM-030 | - | same |
| CFG-4N | ASIL D set, RTL as built, SoC part missing | 99.07 % | 99.71 % | 93.03 % | 0.0211 | 93.06 % | 93.8 | PASS (estimate) | - | SG-01 | FM-189 | - | same |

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
| CFG-3 | SM-01, SM-02, SM-03, SM-04, SM-05, SM-06, SM-07, SM-08, SM-12, SM-13, SM-15, SM-16, SM-17 | comparison; PARA_ASIL_TARGET = 1, reported in the other file, with the external monitors and LBIST of the SoC |
| CFG-4 | SM-01, SM-02, SM-03, SM-04, SM-05, SM-06, SM-07, SM-09, SM-10A, SM-10B, SM-11, SM-12, SM-13, SM-14, SM-15, SM-16, SM-17 | PARA_ASIL_TARGET = 2, with the external monitors and LBIST of the SoC |
| CFG-3N | SM-01, SM-02, SM-03, SM-04, SM-05, SM-06, SM-07, SM-08, SM-12, SM-13 | PARA_ASIL_TARGET = 1 when the integrator leaves out SM-15, SM-16 and SM-17 |
| CFG-4N | SM-01, SM-02, SM-03, SM-04, SM-05, SM-06, SM-07, SM-09, SM-10A, SM-10B, SM-11, SM-12, SM-13, SM-14 | PARA_ASIL_TARGET = 2 when the integrator leaves out SM-15, SM-16 and SM-17 |

### Least hardware for ASIL D

Designs that reach every gate:

| Design | Aim | Mechanisms | Area | Latency (cycles) | Unused allowance | Weakest goal | Verdict | Proof |
|---|---|---|---|---|---|---|---|---|
| Selected: CFG-4 | choice of the user | SM-01, SM-02, SM-03, SM-04, SM-05, SM-06, SM-07, SM-09, SM-10A, SM-10B, SM-11, SM-12, SM-13, SM-14, SM-15, SM-16, SM-17 | 93.06 % | 0 | 31.40 % | SG-03 | PASS | - |
| Smallest area | least added area that passes | SM-04, SM-05, SM-06, SM-07, SM-09, SM-10A, SM-11, SM-12, SM-13, SM-14, SM-15, SM-16 | 73.47 % | 0 | 0.76 % | SG-02 | PASS | proven minimum |
| Balanced | least added area that keeps 25 % of every allowance unused | SM-04, SM-05, SM-06, SM-07, SM-09, SM-10A, SM-10B, SM-12, SM-13, SM-14, SM-15, SM-16, SM-17 | 90.77 % | 0 | 28.28 % | SG-01 | PASS | proven minimum |
| Largest margin | largest margin that was found | SM-04, SM-05, SM-06, SM-07, SM-09, SM-10A, SM-10B, SM-11, SM-12, SM-13, SM-14, SM-15, SM-17 | 93.06 % | 0 | 31.45 % | SG-03 | PASS | best found |

The search obeys every gate of every goal, the fault tolerant time, the alarm path, `requires` and `excludes`, the measures against dependent failures, and the limits in `optimize`. It cannot know a reason that is missing in the model: a mechanism that serves availability, debug or a customer requirement belongs in `optimize.must`.

What each mechanism of CFG-4 buys:

| Mechanism | Name | Added kgate | Latency (cycles) | Power | Verification effort | Residual FIT it removes | FIT per kgate | What fails without it |
|---|---|---|---|---|---|---|---|---|
| SM-06 | Serial domain lockstep (DCLS) | 20.28 | - | - | - | 0.522477 | 0.025766 | SPFM permanent, SPFM transient |
| SM-10B | APB domain lockstep (DCLS) | 15.91 | - | - | - | 0.018517 | 0.001164 | NOT NEEDED by a gate |
| SM-05 | Command and configuration CRC | 13.13 | - | - | - | 0.421764 | 0.032127 | SPFM permanent, SPFM transient |
| SM-10A | AXI domain lockstep (DCLS) | 9.68 | - | - | - | 0.109006 | 0.011257 | SPFM permanent, SPFM transient |
| SM-09 | CSR shadow copy | 4.72 | - | - | - | 0.174532 | 0.036961 | SPFM permanent, SPFM transient |
| SM-13 | Duplicate capture | 3.65 | - | - | - | 0.143437 | 0.039266 | SPFM permanent, SPFM transient |
| SM-04 | Word EDC with sequence | 3.51 | - | - | - | 1.048627 | 0.299010 | SPFM permanent, SPFM transient |
| SM-11 | Bus EDC | 1.86 | - | - | - | 0.001603 | 0.000862 | NOT NEEDED by a gate |
| SM-12 | Alarm collector with self-test | 1.25 | - | - | - | -0.004329 | -0.003452 | alarm path |
| SM-07 | Transaction watchdogs | 1.23 | - | - | - | 0.028753 | 0.023338 | NOT NEEDED by a gate |
| SM-14 | Pad output monitor | 0.39 | - | - | - | 0.000819 | 0.002111 | NOT NEEDED by a gate |
| SM-01 | DQS timeout | 0.00 | - | - | - | 0.000000 | no gates | NOT NEEDED by a gate |
| SM-02 | XIP short read check | 0.00 | - | - | - | 0.000000 | no gates | NOT NEEDED by a gate |
| SM-03 | Command legality check | 0.00 | - | - | - | 0.000000 | no gates | NOT NEEDED by a gate |
| SM-15 | External clock monitor | 0.00 | - | - | - | 0.001669 | no gates | NOT NEEDED by a gate |
| SM-16 | External reset monitor | 0.00 | - | - | - | 0.001758 | no gates | NOT NEEDED by a gate |
| SM-17 | External start-up LBIST | 0.00 | - | - | - | 0.000000 | no gates | NOT NEEDED by a gate |

## 10. Verification and fault injection plan

Directed fault injection ran in RTL simulation (TEST-021 to TEST-032, see `verification/docs/`). It flips chosen flops in each protected block, checks the alarm and the reaction, and checks the injection registers. A statistical campaign on the mapped netlist of this RTL ran on 2026-12-31. `RTL_CHANGE_REC22_REC23_2026-12-31.md` has the results, and `FAULT_INJECTION_REPORT_2026-12-29.md` has the method and the limits. The specification regression on this RTL passed on 2026-12-31: 546 of 546 runs in the three modes of value 2. The SoC tests of SM-15 to SM-17 have not been run.

| ID | Target | Fault model | Level | Mechanism | Faults / fault list | Faults needed | Confidence | Workload | Observation points | Diagnostic points | Window (ms) | Pass criterion | Measured coverage |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| FI-01 | FIFO storage, pointers, read select | bit flip and stuck-at | - | SM-04 | - / - | - | - | - | - | - | - | Run in simulation as TEST-023 and TEST-032: directed flips, not a coverage measurement. Measured coverage not below the FMEDA value, alarm within the FDTI | not run |
| FI-02 | mailbox bundles and handshakes | bit flip and stuck-at | - | SM-05 | - / - | - | - | - | - | - | - | Run in simulation as TEST-024: directed flips, not a coverage measurement. No chip select edge with a wrong command | not run |
| FI-03 | each flop of the serial main copy and of the second copy | bit flip and stuck-at | - | SM-06 | - / - | - | - | - | - | - | - | Run in simulation as TEST-025: directed flips, not a coverage measurement. Measured coverage at least 99 % | not run |
| FI-04 | AXI and APB lockstep copies | bit flip and stuck-at | - | SM-10A | - / - | - | - | - | - | - | - | Run in simulation as TEST-025: directed flips, not a coverage measurement. Measured coverage at least 99 % | not run |
| FI-05 | both captures, with one synchroniser one cycle late | bit flip; delay without a fault | - | SM-13 | - / - | - | - | - | - | - | - | Run in simulation as TEST-026: directed flips, not a coverage measurement. Bit flip found; no alarm for the delay | not run |
| FI-06 | registers | bit flip | - | SM-09 | - / - | - | - | - | - | - | - | Run in simulation as TEST-028: directed flips, not a coverage measurement. Alarm within 10 cycles | not run |
| FI-07 | handshakes on both sides | stuck-at | - | SM-07 | - / - | - | - | - | - | - | - | Run in simulation as TEST-027: directed flips, not a coverage measurement. Error answer before the FTTI | not run |
| FI-08 | SoC: each clock and reset of the IP | stop, wrong frequency, unexpected reset | - | SM-15 | - / - | - | - | - | - | - | - | SoC alarm within 1 ms while the IP does not run | not run |
| FI-09 | All flops and gates of the mapped netlist, sampled block by block | single stuck-at in cells and flops; single flip in flops | - | SM-04 | - / - | - | - | - | - | - | - | Run on 2026-12-31 on the RTL of this version, see RTL_CHANGE_REC22_REC23_2026-12-31.md. Measured residual of each block not above the FMEDA value | not run |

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
| OI-09 | The statistical gate-level campaign was repeated on the RTL of this version on 2026-12-31 (RTL_CHANGE_REC22_REC23_2026-12-31.md). It has limits: recorded stimulus, windows of the runs, single stuck-at faults and single flips in flops, no transient faults in combinational cells, a generic library and no layout. The campaign was not repeated for a second set of workloads. | verification engineer | the measured values replace arguments, but they are not sign-off evidence |

## 12. Improvement recommendations

The effect is that of the recommendation alone, added to CFG-4N.

| ID | Priority | Finding | Change | Mechanisms | Blocks | Effect | Alternative | Verification | Status |
|---|---|---|---|---|---|---|---|---|---|
| REC-01 | must | Version 0.1: read and write words cross three FIFOs without a code. The FIFO read select is a separate one-hot copy of the pointer (m_ospi_fifo_mem.sv of version 0.1); one upset returns wrong words with OKAY until the next reset. The overflow and underflow flags are open (m_ospi.sv of version 0.1). | Add SM-04: CRC-8 with a sequence count around u_ctrl_tx_fifo, u_ctrl_rx_fifo and u_xip_rsp_fifo. Done in this version of the RTL. | SM-04 | u_ctrl_tx_fifo, u_ctrl_rx_fifo, u_xip_rsp_fifo | not visible in the metrics | Parity for each byte: smaller, but misses a wrong entry. | Flip each storage, pointer and select bit; measure the coverage. | done |
| REC-02 | must | Version 0.1: a bit of a command or configuration bundle can change in the mailboxes and stays legal; the legality check sees about 10 % (m_ospi_controller_engine.sv of version 0.1). | Add SM-05: CRC-16 with each bundle, check before chip select falls, refresh of the AXI configuration copy each millisecond. Done in this version of the RTL. | SM-05, SM-03 | u_cfg_mailbox_axi, u_ctrl_mailbox_serial, u_indirect_cmd_mailbox, u_xip_req_mailbox | not visible in the metrics | Two copies of each mailbox: about 900 more flops. | Flip each bundle bit; no chip select edge may follow. | done |
| REC-03 | must | Version 0.1: the engines, the arbiter and the XIP serial block have no redundancy; they are the largest logic of the IP. | Add SM-06 in i_clk_serial. Split the serial status part out of m_ospi_indirect (m_ospi_indirect.sv). Move the SDR sampler and the DDR pair register out of the engines, so that no pad or strobe-domain signal enters the lockstep. Compare SCLK, CS and IO at the engine flops, before the clock mux. Done in this version of the RTL. | SM-06 | u_controller_engine, u_ddr_engine, u_arb, u_xip_serial | not visible in the metrics | State coding and counters with parity: smaller, but low coverage. | Fault injection on both copies; CDC check of the boundary; regression without a false alarm. | done |
| REC-04 | must | Version 0.1: the read capture samples pads and crosses from the strobe clock (m_ospi_dqs_capture.sv of version 0.1), so it cannot be part of a lockstep. | Add SM-13: a second capture path, words compared in i_clk_serial when both are valid. Done in this version of the RTL. | SM-13, SM-01 | u_dqs_capture, u_controller_engine, u_ddr_engine | not visible in the metrics | Rely on the image CRC only (AOU-03): no hardware, but the detection time depends on software. | Flip each capture and pointer bit; shift one capture by a cycle and see no false alarm. | done |
| REC-05 | must | Version 0.1: a lost word or handshake blocks AXI or an indirect command for ever; the IP has no watchdog. | Add SM-07 in the AXI and APB domains with a programmable limit and an error answer. Done in this version of the RTL. | SM-07, SM-02 | u_axi_xip, u_xip_rsp_pack, u_indirect | not visible in the metrics | Bus watchdog of the SoC: possible for AXI, not for the indirect command. | Hold each handshake; the transfer ends with an error in time. | done |
| REC-06 | must | Version 0.1: no register is checked, so an upset changes the opcode, address or timing of later commands. | Add SM-08 for target 1 or SM-09 for target 2. Done in this version of the RTL. | SM-08, SM-09 | u_csr_ospi | 0.0211 -> 0.0211 FIT, score 93.8 -> 93.7, area 95.08 % | Periodic readback by software: no hardware, slower. | Flip each register bit; alarm in the next cycles. | done |
| REC-07 | must | Version 0.1: there is no alarm output and no way to test a checker. | Add SM-12: alarm collector with dual-rail output, status and error injection registers. The interrupt injection of today is not a fault injection. Done in this version of the RTL. | SM-12 | m_ospi | not visible in the metrics | Use the interrupt: single rail and maskable by software. | Inject into each checker; see the alarm on both rails. | done |
| REC-08 | must | The IP cannot see a failed clock or reset, and this function stays outside the IP by decision. | SoC integrator: build SM-15 and SM-16 as in AOU-04 and AOU-05. IP: bring out the three synchronised resets for observation. The IP part is done: o_rst_n_apb_mon, o_rst_n_axi_mon and o_rst_n_serial_mon. | SM-15, SM-16 | clock and reset distribution, u_rst_sync | 0.0211 -> 0.0187 FIT, score 93.8 -> 93.8, area 93.06 % | Monitors inside the IP: rejected, they need an independent clock that the IP does not have. | SoC test: stop and slow each clock, force each reset, see the alarm within 1 ms. | accepted |
| REC-10 | must | Version 0.1: for ASIL D the AXI and APB logic is a single point: address, beat packing and register access. SM-10A is needed for the target; SM-10B alone moves the SPFM by about 0.1 points only. | Add SM-10A in i_clk_axi and SM-10B in i_clk_apb for target 2. Done in this version of the RTL. | SM-10A, SM-10B | u_axi_xip, u_xip_rsp_pack, u_apb_decode, u_indirect | not visible in the metrics | Codes through the packer instead of a second copy: smaller, but the address path stays open. | Fault injection on both copies; CDC check of the boundary. | done |
| REC-11 | must | Version 0.1: for ASIL D the bus ports and the CSR access registers carry bare data. | Add SM-11 for target 2 with codes on the AXI and APB ports. Done in this version of the RTL. | SM-11 | u_csr_ospi, u_apb_decode, u_axi_xip | not visible in the metrics | Readback by software (AOU-08) for registers only. | Flip each port and access register bit. | done |
| REC-17 | must | Was open in version 0.4. The check is in m_ospi_csr_guard.sv (SM-09) and is tested by TEST-028. Residual permanent faults of the block in the controller role: 44 of 147 before, 0 of 140 now. | Build the expected read value a second time from the register outputs and compare it with the read data. | SM-09 | u_csr_ospi | not visible in the metrics | Software reads each register back and compares it (AOU-08). This does not find a fault that also hits the readback. | Repeat the campaign on u_csr_ospi and see the residual fall. | done |
| REC-18 | must | Was open in version 0.4. u_fifo_strobe got a lockstep copy (SM-10B) in place of a code made earlier. TEST-025 covers it. Residual permanent faults of the block in the controller role: 17 of 83 before, 0 of 78 now. | Second copy of u_fifo_strobe in the APB lockstep. | SM-10B | glue modules of m_ospi | not visible in the metrics | Verify the flash content after each program command (AOU-08). | Repeat the campaign on u_fifo_strobe. | done |
| REC-19 | must | Was open in version 0.4. u_apb_sts, u_irq and u_cfg_send have a lockstep copy, and the events cross twice (SM-10B). TEST-025 covers it. Residual permanent faults of the block in the controller role: 17 of 60 before, 0 of 60 now. | Add a second copy of this logic in each clock domain with a comparison, or an end-to-end check of each event. | SM-10B | glue modules of m_ospi, u_ctrl_event_sync | not visible in the metrics | Software also polls the busy state with a time limit. This finds a lost event but not a false one. | Repeat the campaign on these instances. | done |
| REC-09 | should | A stuck fault in a checker stays latent without a start-up test. | SoC integrator: run LBIST on the IP at power-up (AOU-06). | SM-17 | m_ospi | 0.0211 -> 0.0211 FIT, score 93.8 -> 93.8, area 93.06 % | Error injection SM-12 alone: tests the alarm path, not the whole checker. | Measured stuck-at coverage of the LBIST. | accepted |
| REC-12 | should | Version 0.1: the SCLK mux and the pad mux sit behind the lockstep outputs, and the pad select comes from the APB clock (m_ospi.sv of version 0.1). | Add SM-14 for target 2. Done in this version of the RTL. | SM-14 | u_pin_mux, own logic of u_ctrl_core, glue modules of m_ospi | not visible in the metrics | Accept the gap for target 1, as done here: the logic is very small. | Force each mux output during a command. | done |
| REC-14 | should | Target 1 leaves the AXI logic and the CSR access registers without a mechanism, and they hold the largest residual rates of the ASIL B set. | Consider SM-10A for target 1 as well, to gain margin. | SM-10A | u_axi_xip, u_xip_rsp_pack | not visible in the metrics | SM-11 for target 1: smaller, but the address path inside the IP stays open. | Score of the extended set; fault injection as for REC-10. | proposed |
| REC-15 | should | The three existing checks cannot be tested in a controlled way: no hardware makes a strobe disappear or a read end early. An illegal command field written by software reaches the legality check, but only for the engine and the field that is used. | Add injection for SM-01 (block the strobe pairs of one read), SM-02 (drop the last bytes of one read) and SM-03 (mark one command as illegal at the check). | SM-01, SM-02, SM-03 | u_ddr_engine, u_xip_serial, u_arb | not visible in the metrics | Test them in production only: a later defect stays latent, but SM-05, SM-06 and SM-13 cover the same faults. | Inject once for each check; see SLVERR or the error flag, then a good transfer. | proposed |
| REC-16 | should | Was open in version 0.3: the held APB address had no mechanism. The comparison is now in m_ospi_bus_code_apb.sv and is tested by TEST-029. | Compare the held address with the bus address at the end of the access and raise the bus code alarm on a difference. | SM-11 | glue modules of m_ospi | not visible in the metrics | Readback by software (AOU-08), which finds a wrong register write but not a wrong read. | Flip each bit of the held address in the access phase; see bus_edc. | done |
| REC-20 | should | Was open in version 0.4. The pad monitor (SM-14) now also works in idle. TEST-030 covers it. Residual permanent faults of the block in the controller role: 14 of 60 before, 0 of 60 now. | Compare the pad values with a value that is made before the mux and includes the select signals. | SM-14 | u_pin_mux | not visible in the metrics | None at the pads. End-to-end protection of the flash data covers reads only. | Repeat the campaign on u_pin_mux. | done |
| REC-22 | should | Was open in version 0.5. The three checks and the new pointer checks have an injection of their own, selected by a second key. TEST-031 covers it; six RTL copies with one dead check or one dead injection each failed the tests. | Second key in ospi_err_key, same injection bits. | SM-09, SM-10B, SM-14 | u_csr_guard, copy, u_ctrl_event_sync_dup, u_event_chk, u_pad_mon | not visible in the metrics | Only the start-up LBIST (SM-17) finds a latent fault of these checks, as counted here. | Inject once for each check; see its alarm bit. | done |
| REC-23 | should | Was open in version 0.5. Residual permanent faults before and now: XIP response FIFO 8 of 308, now 1 of 306, RX FIFO 6 of 281, now 0 of 279, TX FIFO 2 of 281, now 0 of 279. | Second pointer in each clock domain. A sequence number was already in the code of each word. | SM-04 | u_afifo_wr, u_afifo_rd, u_afifo_wr, u_afifo_rd, u_afifo_wr, u_afifo_rd | not visible in the metrics | Checksum of the flash data in software for reads (AOU-03) and a read-back after each program command (AOU-08). | Repeat the campaign on the three FIFOs. | done |
| REC-13 | could | The delay flops of the lockstep inputs are larger than expected because the command bundles are wide. | Study whether the held mailbox payload can enter the copy without delay flops, with only its valid signal delayed. | - | u_dcls_serial.u_dcls_cmp, u_dcls_apb.u_dcls_cmp | not visible in the metrics | Keep all inputs delayed, as counted here. | Proof that the payload is stable for the whole offset. | proposed |

### Effect of further mechanisms

Start: CFG-4N ASIL D set, RTL as built, SoC part missing

| SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Area | Score | Failed gates |
|---|---|---|---|---|---|---|
| 99.07 % | 99.71 % | 93.03 % | 0.0211 | 93.06 % | 93.8 | none |

Each further mechanism alone:

| Add | Name | SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Area | Score | Failed gates |
|---|---|---|---|---|---|---|---|---|
| SM-15 | External clock monitor (at integration, AOU-04) | 99.32 % | 99.71 % | 93.02 % | 0.0194 | 93.06 % | 93.8 | none |
| SM-16 | External reset monitor (at integration, AOU-05) | 99.18 % | 99.71 % | 93.03 % | 0.0204 | 93.06 % | 93.8 | none |
| SM-17 | External start-up LBIST (at integration, AOU-06) | 99.07 % | 99.71 % | 93.15 % | 0.0211 | 93.06 % | 93.8 | none |
| SM-08 | CSR parity | 99.08 % | 99.71 % | 92.99 % | 0.0211 | 95.08 % | 93.7 | none |

CFG-4N reaches every gate (estimate).

Largest residual failure modes that remain at the end of the path:

| Row | Block | Type | Failure mode | DC RF | Residual (FIT) |
|---|---|---|---|---|---|
| FM-189 | u_fault | transient | Failure at the pins without an alarm | 0.00 % | 0.003933 |
| FM-051 | clock and reset distribution | permanent | Clock stops or has a wrong rate | 0.00 % | 0.001855 |
| FM-128 | u_controller_engine | transient | Opcode, address, data or lane wrong | 99.00 % | 0.001492 |
| FM-132 | u_ddr_engine | transient | Opcode, address or data wrong | 99.00 % | 0.001335 |
| FM-136 | u_dqs_capture | transient | Captured byte wrong | 99.00 % | 0.001116 |
| FM-050 | u_rst_sync | transient | Domain reset released late or never applied | 0.00 % | 0.000960 |
| FM-018 | u_csr_ospi | transient | Register bit wrong | 99.00 % | 0.000950 |
| FM-052 | clock and reset distribution | permanent | Domain reset stuck or released wrongly | 0.00 % | 0.000795 |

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
