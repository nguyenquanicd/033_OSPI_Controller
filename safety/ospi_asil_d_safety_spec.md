# OSPI_ASIL_D Safety Specification

| Item | Value |
|---|---|
| Version / date | 0.3 / 2026-12-27 |
| Target | ASIL D |
| Source specification | 033_OSPI_Controller specification 1.5 and the RTL of this version. Version 0.3 changes only the names and lines of the hierarchy; the sizes are those of version 0.2, because each build is formally equivalent to it |
| Development | Safety Element out of Context (SEooC) |
| Selected configuration | CFG-4 ASIL D set |
| Result | PASS (estimate), score 94.3 |
| Credited mechanisms at integration | SM-15, SM-16, SM-17 |
| Evidence level | ESTIMATE |
| Diagrams | ospi_asil_d_safety.drawio |
| FMEDA workbook | ospi_asil_d_fmeda.xlsx |

> This document supports an ISO 26262:2018 safety case. It is not a certificate, a confirmation review or a functional safety assessment. Failure rates or coverages are assumptions, so the verdict compares configurations and is not sign-off evidence.

## Tóm tắt tiếng Việt (Vietnamese summary)

**Kết quả (ước tính, chưa phải bằng chứng sign-off):** RTL với `PARA_ASIL_TARGET` = 2 qua các ngưỡng ASIL D **chỉ khi SoC có đủ phần việc bên ngoài** (CFG-4): SPFM 99,2 % (lỗi vĩnh viễn) và 99,7 % (lỗi thoáng qua). Khi thiếu phần đó (CFG-4N), SPFM lỗi vĩnh viễn là 98,8 %, **không đạt** ngưỡng 99 %.

**Việc bắt buộc của người tích hợp SoC:** bộ giám sát clock (SM-15), bộ giám sát reset (SM-16) và LBIST khi khởi động (SM-17) **nằm ngoài IP**, nhưng được tính vào điểm của CFG-3 và CFG-4. SoC phải tự làm các phần này theo mục 2. Nếu thiếu, độ bao phủ của lockstep cũng không còn cơ sở, vì một lỗi clock hoặc reset có thể làm sai cả hai bản.

**Lockstep:** mỗi vùng chỉ một miền clock, không có synchronizer bên trong. Bản phụ nhận ngõ vào trễ 2 chu kỳ. Ngõ ra bản chính được trễ 2 chu kỳ chỉ trên đường so sánh, đường chức năng không bị trễ.

**Kiểm tra khi khởi động:** phần mềm tiêm được một lỗi vào từng bộ kiểm tra mới rồi đọc lại cảnh báo. Ba cơ chế có sẵn (SM-01 đến SM-03) chưa có đường tiêm lỗi (REC-15).

**Rủi ro chính:**

1. Tỉ lệ lỗi là số giữ chỗ, độ bao phủ lấy từ tài liệu và lập luận. Cần dữ liệu của nhà máy và tiêm lỗi diện rộng.
2. Biên hẹp: nếu chỉ tính logic chức năng, SPFM lỗi vĩnh viễn là 98,5 %, dưới ngưỡng 99 % (mục 8).
3. Diện tích tăng khoảng 81 % theo cách đo từng khối.
4. Địa chỉ APB được giữ trong một thanh ghi sau bước kiểm tra mã, và chưa có cơ chế nào giám sát thanh ghi này. Khi thêm REC-16, SPFM lỗi vĩnh viễn thành 99,3 % và cấu hình thiếu phần SoC cũng đạt 99,0 %.

## 1. Scope and element description

The element is the OSPI controller with `PARA_SPI_MODE` 2 and a 16 MiB XIP window. The target role is excluded (AOU-02).

Parameter `PARA_ASIL_TARGET` selects the set of mechanisms at elaboration. It is in the RTL and in the specification 1.5. The analysis is made on the build with value 2.

| Value | Set | Configuration here |
|---|---|---|
| 0 (default) | no added mechanism, same behaviour as version 1.3 | CFG-1 |
| 1 | ASIL B set | CFG-3 |
| 2 | ASIL D set | CFG-4 |

Shares and coverages are those of version 0.1, fixed before its first score; only the shares of the blocks that the RTL splits differently were set again. The sizes are now measured. One later change split the failure of the clock trunk from that of the reset trunk, because the reset monitor cannot see a stopped clock. The hardware for error injection was added later as block u_err_inj.

This file reports target ASIL D, value 2.

Mechanisms that this build leaves out stay in the model as planned blocks, with the size measured in the other build. They count only in the comparison rows. The code bits in the FIFOs and mailboxes belong to those blocks and count in every row, also in CFG-0 and CFG-1, so the area column is a little low.

This analysis describes the RTL below `m_ospi` (62 files, inventory `m_ospi_rtl_inventory.json`). Blocks, sizes and mechanisms come from the RTL; CFG-4N is the design as built.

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
| TOPGLUE | glue modules of m_ospi | IP | u_fifo_strobe, u_cfg_send, u_tgt_cfg, u_irq, u_apb_sts, u_eng_route, u_pad_if, u_csr_map, and the control and check registers of u_xip_guard, u_code_* and u_bus_code_* | 3715 | 327 | 0 | yes |
| APBDEC | u_apb_decode | IP | decodes APB into CSR, FIFO and head accesses, builds PRDATA and PSLVERR | 161 | 1 | 0 | yes |
| CSR | u_csr_ospi | IP | configuration, command, status and interrupt registers | 3932 | 383 | 0 | yes |
| IND | u_indirect | IP | snapshot of the indirect command and its handshake | 1139 | 150 | 0 | yes |
| INDRSP | u_indirect_rsp | IP | holds the completion status of an indirect command | 26 | 3 | 0 | yes |
| AXI | u_axi_xip | IP | checks AXI reads, builds the flash read command, drives the R and B channels | 2379 | 260 | 0 | yes |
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
| TXF_WR | u_afifo_wr | TXF | write pointer, full flag, synchroniser of the read pointer | 294 | 28 | 0 | yes |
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
| SDR | u_controller_engine | CORE | single data rate engine for 1, 2, 4 and 8 lanes | 6616 | 504 | 0 | yes |
| SAMP | u_sdr_sampler | CORE | samples the pads and collects the bits of an SDR word | 653 | 32 | 0 | yes |
| DDR | u_ddr_engine | CORE | octal double data rate engine | 4450 | 451 | 0 | yes |
| DQS | u_dqs_capture | CORE | captures read data with the data strobe | 2714 | 310 | 0 | yes |
| TGT | target role blocks | IP | target engine, TX head, target clocks and target FIFOs | 14365 | 1474 | 0 | no: target (peripheral) role only; the outputs reach the pads and the APB data only while the target role is selected, and that selection is analysed in TOPGLUE and PINMUX (AOU-02) |
| CKTREE | clock and reset distribution | IP | buffers that the layout tool adds; not visible in the RTL | 5300 | 0 | 0 | yes |
| EDC_APB | u_edc_tx_gen, u_edc_rx_chk | IP | make the code of TX words and check RX words at the APB side | 812 | 20 | 0 | yes |
| EDC_SER | u_edc_tx_chk, u_edc_rx_gen, u_edc_xip_gen | IP | check TX words, make the code of RX and XIP words | 1247 | 30 | 0 | yes |
| EDC_AXI | u_edc_xip_chk | IP | checks XIP words at the AXI side | 436 | 10 | 0 | yes |
| CRC_APB | u_crc_cfg_gen, u_crc_ctrl_gen, u_crc_ind_gen, u_crc_rsp_chk | IP | make the codes of configuration, control and indirect command, check the completion | 3298 | 0 | 0 | yes |
| CRC_AXI | u_crc_cfg_chk, u_crc_xip_gen, u_crc_req_gen | IP | check the configuration copy all the time, make the codes of the XIP request | 5660 | 0 | 0 | yes |
| CRC_SER | u_crc_ctrl_chk, u_crc_cmd_chk, u_crc_req_chk, u_crc_rsp_gen | IP | check each command before chip select falls | 4170 | 0 | 0 | yes |
| LSS_COPY | u_dcls_serial copy | IP | second copy of ARB, XIPSER, INDRSP, COREMUX, SDR and DDR without the samplers | 13514 | 1168 | 0 | yes |
| LSS_CMP | u_dcls_serial.u_dcls_cmp | IP | delays the inputs of the copy and the main outputs by 2 cycles, compares | 6819 | 1155 | 0 | yes |
| WDT_AXI | u_wdt_axi | IP | limits the time of an AXI burst | 620 | 57 | 0 | yes |
| WDT_APB | u_wdt_apb | IP | limits the time of an indirect command | 617 | 57 | 0 | yes |
| CSRPAR | u_csr_guard, parity | IP | one parity bit for each byte of the registers | 1642 | 71 | 0 | yes |
| CSRSHD | u_csr_guard, copy | IP | inverted copy of the registers, compared every cycle | 3029 | 463 | 0 | yes |
| LSA_COPY | u_dcls_axi copy | IP | second copy of AXI and PACK | 3657 | 387 | 0 | yes |
| LSA_CMP | u_dcls_axi.u_dcls_cmp | IP | delays the inputs of the copy and the main outputs by 2 cycles, compares | 6028 | 939 | 0 | yes |
| LSP_COPY | u_dcls_apb copy | IP | second copy of APBDEC and IND | 1341 | 151 | 0 | yes |
| LSP_CMP | u_dcls_apb.u_dcls_cmp | IP | delays the inputs of the copy and the main outputs by 2 cycles, compares | 8006 | 1251 | 0 | yes |
| BUSEDC | u_crc_ar, u_crc_apb_*, u_crc_r | IP | check the address and write data codes, make the read data codes | 1860 | 0 | 0 | yes |
| CAP2 | u_capture_dup, u_cap_event_sync | CORE | second strobe capture and second SDR sampler, compare of the words, error event to APB | 3657 | 358 | 0 | yes |
| PADMON | u_pad_mon | IP | compares SCLK, CS, IO and OE behind the muxes with the engine flops | 324 | 39 | 0 | yes |
| FAULT | u_fault | IP | latches the alarm of each checker, dual-rail alarm output, fail-stop | 478 | 78 | 0 | yes |
| ERRINJ | u_err_inj | IP | key, one-shot error injection for each checker, armed status | 583 | 61 | 0 | yes |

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

### Error injection for software tests in silicon

Software uses these controls on the real chip to prove that each mechanism still detects an error and that its alarm arrives. Scope `detector`: the error enters before the check. Scope `alarm`: only the alarm is forced, so the detector stays untested.

| ID | Mechanism | State | Scope | Software control | Injected error | Expected reaction | Return to normal | Guard against unintended use | Hardware, evidence or reason |
|---|---|---|---|---|---|---|---|---|---|
| SM-01 | DQS timeout | absent | - | - | - | - | - | - | - |
| SM-02 | XIP short read check | absent | - | - | - | - | - | - | - |
| SM-03 | Command legality check | absent | - | - | - | - | - | - | - |
| SM-04 | Word EDC with sequence | implemented | detector | ospi_err_inj, bit of edc_tx, edc_rx, edc_xip | inverts one check bit after generation in the chosen direction | alm_edc_*, SLVERR or PSLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | m_ospi.sv:2223 |
| SM-05 | Command and configuration CRC | implemented | detector | ospi_err_inj, bit of crc_cmd, crc_req, crc_cfg, crc_ctrl, crc_rsp | inverts one CRC bit after generation; the command is refused, so chip select stays high | alm_crc_*, command refused and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | m_ospi.sv:2223 |
| SM-06 | Serial domain lockstep (DCLS) | implemented | detector | ospi_err_inj, bit of dcls_ser | inverts one compared bit | alm_dcls_ser, fail-stop: chip select high, outputs off and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | m_ospi.sv:2223 |
| SM-07 | Transaction watchdogs | implemented | detector | ospi_err_inj, bit of wdt_axi, wdt_apb | loads a limit of a few cycles for the next transfer | alm_wdt_*, SLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | m_ospi.sv:2223 |
| SM-08 | CSR parity | planned | detector | ospi_err_inj, bit of csr | inverts one stored parity bit | alm_csr and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | XOR or limit change at the checker; controls in u_err_inj |
| SM-09 | CSR shadow copy | implemented | detector | ospi_err_inj, bit of csr | inverts one bit of the shadow copy at the compare | alm_csr and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | m_ospi.sv:2223 |
| SM-10A | AXI domain lockstep (DCLS) | implemented | detector | ospi_err_inj, bit of dcls_axi | inverts one compared bit | alm_dcls_axi, SLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | m_ospi.sv:2223 |
| SM-10B | APB domain lockstep (DCLS) | implemented | detector | ospi_err_inj, bit of dcls_apb | inverts one compared bit | alm_dcls_apb, PSLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | m_ospi.sv:2223 |
| SM-11 | Bus EDC | implemented | detector | ospi_err_inj, bit of bus_edc | inverts one bit of the received code, and one bit of the read code sent to the bus manager | alm_bus_edc and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | m_ospi.sv:2223 |
| SM-12 | Alarm collector with self-test | implemented | detector | ospi_err_inj, every bit, one after the other | an error at each checker, so that each alarm input and both rails are seen | o_safety_alarm_p/n | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | m_ospi.sv:2223 |
| SM-13 | Duplicate capture | implemented | detector | ospi_err_inj, bit of capture | inverts one bit of the second captured word at the compare | alm_capture, SLVERR and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | m_ospi.sv:2223 |
| SM-14 | Pad output monitor | implemented | detector | ospi_err_inj, bit of pad | inverts one monitored bit at the compare during a test command | alm_pad and its bit in the alarm status | the bit clears itself; software clears the status and runs a good transfer | reset value off, one shot; accepted only after the key is written and while no transfer runs; ospi_err_inj_sts.armed is visible; an unintended injection changes the check side only (a code bit, a compare input or a watchdog limit) and gives a false alarm (rows of u_err_inj) | m_ospi.sv:2223 |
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
| SM-04 | Word EDC with sequence | implemented | m_ospi.sv:1636, m_ospi.sv:1653, m_ospi.sv:1670, m_ospi.sv:1687, m_ospi.sv:1704, m_ospi.sv:1721, m_ospi_edc_seq.sv:73 |  |
| SM-05 | Command and configuration CRC | implemented | m_ospi_code_axi.sv:72, m_ospi_code_serial.sv:88, m_ospi_code_serial.sv:98, m_ospi_code_serial.sv:108, m_ospi_code_apb.sv:102, m_ospi_code_apb.sv:114 |  |
| SM-06 | Serial domain lockstep (DCLS) | implemented | m_ospi.sv:1888, m_ospi_dcls_cmp.sv:65 |  |
| SM-07 | Transaction watchdogs | implemented | m_ospi.sv:1905, m_ospi.sv:1917, m_ospi_watchdog.sv:52 |  |
| SM-08 | CSR parity | absent | - |  |
| SM-09 | CSR shadow copy | implemented | m_ospi.sv:1954, m_ospi_csr_guard.sv:133 |  |
| SM-10A | AXI domain lockstep (DCLS) | implemented | m_ospi.sv:2039, m_ospi_dcls_cmp.sv:65 |  |
| SM-10B | APB domain lockstep (DCLS) | implemented | m_ospi.sv:2079, m_ospi_dcls_cmp.sv:65 |  |
| SM-11 | Bus EDC | implemented | m_ospi_bus_code_axi.sv:81, m_ospi_bus_code_apb.sv:134, m_ospi_bus_code_apb.sv:130, m_ospi_bus_code_axi.sv:73 | the ends in the bus managers are built by the SoC (AOU-10) |
| SM-12 | Alarm collector with self-test | implemented | m_ospi.sv:2187, m_ospi.sv:2223, m_ospi_fault.sv:192 |  |
| SM-13 | Duplicate capture | implemented | m_ospi.sv:1975, m_ospi_capture_dup.sv:105 |  |
| SM-14 | Pad output monitor | implemented | m_ospi.sv:2149, m_ospi_pad_mon.sv:63 |  |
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
| RF-006 | No pair: two regions use the same compare module, each in its own clock domain. |
| RF-007 | Lockstep pair. Common clock and reset: DFI-01 and DFI-02; the copy runs 2 cycles late and leaves reset 2 cycles later. |
| RF-008 | Lockstep pair. Common clock and reset: DFI-01 and DFI-02; the copy runs 2 cycles late and leaves reset 2 cycles later. |
| RF-009 | No pair: two regions use the same compare module, each in its own clock domain. |
| RF-010 | Lockstep pair. Common clock and reset: DFI-01 and DFI-02; the copy runs 2 cycles late and leaves reset 2 cycles later. |
| RF-011 | Lockstep pair. Common clock and reset: DFI-01 and DFI-02; the copy runs 2 cycles late and leaves reset 2 cycles later. |
| RF-012 | Lockstep pair. Common clock and reset: DFI-01 and DFI-02; the copy runs 2 cycles late and leaves reset 2 cycles later. |
| RF-013 | Lockstep pair. Common clock and reset: DFI-01 and DFI-02; the copy runs 2 cycles late and leaves reset 2 cycles later. |
| RF-014 | The injection sits at the compare behind this block: SM-04, SM-05 and SM-11 have a bit in ospi_err_inj. |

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
| SC-011 | SM-12 |
| SC-012 | SM-14 |
| SC-013 | SM-07 |
| SC-014 | SM-12 |
| SC-015 | Reset observation outputs for the external monitor SM-16; no monitor in the IP. |
| SC-016 | SM-05 |
| SC-017 | SM-12 |
| SC-018 | Signals of the lockstep blocks; see SM-06, SM-10A and SM-10B. |
| SC-019 | SM-07 |
| SC-020 | No safety mechanism: refuses a role change while the IP is busy; it does not detect a hardware fault. |
| SC-021 | No safety mechanism: check of the target word length, a function of the IP. |
| SC-022 | No safety mechanism: range check of the AXI request, a function of the IP. |
| SC-023 | SM-11 |
| SC-024 | SM-11 |
| SC-025 | SM-11 |
| SC-026 | SM-11 |
| SC-027 | SM-13 |
| SC-028 | SM-05 |
| SC-029 | SM-05 |
| SC-030 | SM-05 |
| SC-031 | SM-05 |
| SC-032 | SM-05 |
| SC-033 | SM-05 |
| SC-034 | SM-09 |
| SC-035 | SM-09 |
| SC-036 | No safety mechanism: refuses a role change while the IP is busy; it does not detect a hardware fault. |
| SC-037 | Compare part of SM-06, SM-10A and SM-10B; one instance in each region. |
| SC-038 | Compare part of SM-06, SM-10A and SM-10B; one instance in each region. |
| SC-039 | SM-01 |
| SC-040 | SM-12 |
| SC-041 | No mechanism of its own: interrupt test, which injects no hardware fault. |
| SC-042 | SM-14 |
| SC-043 | SM-07 |
| SC-044 | Part of SM-04 and SM-07: removes the rest of a burst after a wrong word and starts the time limit. |
| SC-045 | No mechanism of its own: registers of SM-07 and SM-12, and the interrupt test, which injects no hardware fault. |
| SC-046 | No mechanism of its own: registers of SM-07 and SM-12, and the interrupt test, which injects no hardware fault. |
| SC-047 | No mechanism of its own: registers of SM-07 and SM-12, and the interrupt test, which injects no hardware fault. |
| SC-048 | No mechanism of its own: registers of SM-07 and SM-12, and the interrupt test, which injects no hardware fault. |
| SC-049 | No mechanism of its own: registers of SM-07 and SM-12, and the interrupt test, which injects no hardware fault. |

### Protection of each block (CFG-4)

| Block | State | Protected by | Failure modes without a mechanism |
|---|---|---|---|
| m_ospi/glue modules of m_ospi | partly covered | SM-04, SM-05, SM-07, SM-14 | FM-011, FM-012 |
| m_ospi/u_apb_decode | covered | SM-10B, SM-11 | - |
| m_ospi/u_csr_ospi | covered | SM-09, SM-11 | - |
| m_ospi/u_indirect | covered | SM-03, SM-05, SM-07, SM-10B | - |
| m_ospi/u_indirect_rsp | covered | SM-06, SM-07 | - |
| m_ospi/u_axi_xip | covered | SM-03, SM-07, SM-10A, SM-11 | - |
| m_ospi/u_xip_rsp_pack | covered | SM-07, SM-10A | - |
| m_ospi/u_xip_serial | covered | SM-02, SM-06 | - |
| m_ospi/u_arb | covered | SM-03, SM-06, SM-07 | - |
| m_ospi/u_rst_sync | covered | SM-07, SM-16 | - |
| m_ospi/u_pin_mux | covered | SM-14 | - |
| m_ospi/u_ctrl_event_sync | NOT covered | - | FM-059, FM-060 |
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

| ID | Initiator | Elements | Coupling mechanism | Measure | Residual |
|---|---|---|---|---|---|
| DFI-01 | Common clock | each lockstep pair SM-06, SM-10A, SM-10B; both captures of SM-13 | one clock for main and copy | copy runs 2 cycles late; external clock monitor SM-15 (AOU-04) | low with SM-15, open without it |
| DFI-02 | Common reset | each lockstep pair | one synchronised reset for both | the reset of the copy comes 2 cycles after the reset of the main logic from two extra flops in m_ospi_dcls_cmp; external reset monitor SM-16 (AOU-05) | low with SM-16, open without it |
| DFI-03 | Common supply and temperature | each lockstep pair | one supply domain | 2 cycle offset; supply and temperature monitor in the SoC (AOU-07) | to be confirmed by the integrator |
| DFI-04 | Placement | each lockstep pair; both captures of SM-13 | adjacent cells, shared routing | separate regions in the floorplan | to be verified in layout |
| DFI-05 | Shared input value | each lockstep pair | both copies use the same synchronised value | each such value carries its own code (SM-04, SM-05) or is compared (SM-13); a separate synchroniser for each copy would cause false alarms | single control bits such as FIFO flags are covered by SM-04 and SM-07 |
| DFI-06 | Scan logic | all clocks and resets | i_scan_mode switches every clock and reset mux | tie-off of the integrator (AOU-12) | to be confirmed by the integrator |
| DFI-07 | Synthesis | each lockstep pair, CSR shadow copy, EDC logic | the tool can merge equal flops | keep attribute on the second capture, constraints of the specification section 17.3, and a netlist check | to be verified after synthesis |
| DFI-08 | Shared alarm collector | all checkers and u_fault | one collector for all alarms | dual-rail output, start-up injection SM-12; SLVERR is a second path | low |
| DFI-09 | Shared pads | both captures of SM-13 | the same input pads and strobe | image CRC or ECC (AOU-03) | outside the IP |

## 8. FMEDA results

### Sensitivity of the result

| Check | CFG-4, limit 99 % |
| --- | --- |
| SPFM as counted by the method, permanent / transient | 99.2 % / 99.7 % |
| SPFM over the functional logic alone, permanent / transient | **98.5 %** / 99.4 % |
| Every coverage capped at 99 % | 99.2 % / 99.4 % |
| Lockstep coverage 97 % in place of 99 % | **98.9 %** / 99.4 % |
| Lockstep coverage 95 % in place of 99 % | **98.7 %** / 99.2 % |
| Without the SoC part (CFG-4N) | **98.8 %** / 99.6 % |
| With REC-16, CFG-4 | 99.3 % / 99.7 %; without the SoC part 99.0 % / 99.7 % |

Bold values miss the limit. The method counts the hardware of the mechanisms as safety related, and that hardware has no single-point faults, so it raises the SPFM. The second row leaves it out (OI-07). Values are rounded down. The strict count is not met for ASIL D by any set in this model.

Version 0.1 gave 99.4 % / 99.7 %. The change comes from the measured sizes and from the held APB address, which has no mechanism (REC-16).

Limits for ASIL D: SPFM >= 99 %, LFM >= 90 %, PMHF < 1 FIT (10 % share of the item target).

Selected configuration, failure modes ranked by residual failure rate:

| Row | Block | Type | Failure mode | Lambda (FIT) | DC RF | Residual (FIT) |
|---|---|---|---|---|---|---|
| FM-128 | SDR | transient | Opcode, address, data or lane wrong | 0.18648 | 99.00 % | 0.001865 |
| FM-132 | DDR | transient | Opcode, address or data wrong | 0.16687 | 99.00 % | 0.001669 |
| FM-136 | DQS | transient | Captured byte wrong | 0.13950 | 99.00 % | 0.001395 |
| FM-018 | CSR | transient | Register bit wrong | 0.11873 | 99.00 % | 0.001187 |
| FM-012 | TOPGLUE | transient | Address bit wrong after the code check | 0.00834 | 0.00 % | 0.000834 |
| FM-030 | AXI | transient | Wrong address, length or command | 0.07800 | 99.00 % | 0.000780 |
| FM-044 | ARB | transient | Command bit wrong | 0.07560 | 99.00 % | 0.000756 |
| FM-060 | EVT | transient | Error event lost | 0.00675 | 0.00 % | 0.000675 |
| FM-130 | SDR | transient | Wrong phase, count or stuck state | 0.06552 | 99.00 % | 0.000655 |
| FM-134 | DDR | transient | Wrong phase, count or stuck state | 0.05863 | 99.00 % | 0.000586 |
| FM-020 | CSR | transient | Address, write or read data wrong | 0.05362 | 99.00 % | 0.000536 |
| FM-036 | PACK | transient | Beat data or byte lane wrong | 0.05080 | 99.00 % | 0.000508 |
| FM-006 | TOPGLUE | transient | Busy, role or CS state wrong | 0.00932 | 90.00 % | 0.000466 |
| FM-011 | TOPGLUE | permanent | Address bit wrong after the code check | 0.00038 | 0.00 % | 0.000379 |
| FM-092 | XF_MEM | transient | Stored bit wrong | 0.37054 | 99.90 % | 0.000371 |

The complete tables are in the workbook.

## 9. Safety score of each configuration

CFG-3 is `PARA_ASIL_TARGET` 1 and CFG-4 is `PARA_ASIL_TARGET` 2. Both count the external mechanisms SM-15, SM-16 and SM-17. **The verdict column of this table uses the limits of ASIL D for every row.** CFG-4N is the RTL as built, without the SoC part.

| Config | Name | SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Area | Score | Verdict | Failed gates | Worst row | At integration | Element alone |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| CFG-0 | No mechanism | 3.54 % | 4.89 % | 53.37 % | 3.1354 | 0.00 % | 24.2 | FAIL (estimate) | SPFM permanent, SPFM transient, LFM, PMHF | FM-092 | - | same |
| CFG-1 | No added mechanism | 5.89 % | 7.63 % | 40.21 % | 3.0456 | 0.00 % | 33.5 | FAIL (estimate) | SPFM permanent, SPFM transient, LFM, PMHF | FM-092 | - | same |
| CFG-2 | ASIL B without lockstep | 72.19 % | 71.66 % | 95.32 % | 0.9981 | 24.07 % | 71.1 | FAIL (estimate) | SPFM permanent, SPFM transient | FM-128 | SM-15, SM-16, SM-17 | FAIL (estimate), 71.1 |
| CFG-3 | ASIL B set | 93.63 % | 95.22 % | 94.76 % | 0.2380 | 53.58 % | 71.2 | FAIL (estimate) | SPFM permanent, SPFM transient | FM-030 | SM-15, SM-16, SM-17 | FAIL (estimate), 70.9 |
| CFG-4 | ASIL D set | 99.25 % | 99.71 % | 94.33 % | 0.0198 | 81.40 % | 94.3 | PASS (estimate) | - | FM-128 | SM-15, SM-16, SM-17 | FAIL (estimate), 91.1 |
| CFG-3N | ASIL B set, SoC part missing | 93.19 % | 95.20 % | 94.05 % | 0.2400 | 53.58 % | 70.9 | FAIL (estimate) | SPFM permanent, SPFM transient | FM-030 | - | same |
| CFG-4N | ASIL D set, RTL as built, SoC part missing | 98.88 % | 99.69 % | 94.34 % | 0.0218 | 81.40 % | 91.1 | FAIL (estimate) | SPFM permanent | FM-128 | - | same |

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

## 10. Verification and fault injection plan

Directed fault injection ran in RTL simulation (TEST-021 to TEST-031, see `verification/docs/`). It flips chosen flops in each protected block, checks the alarm and the reaction, and checks the injection registers. A statistical campaign, a gate-level campaign and the SoC tests of SM-15 to SM-17 have not been run, so no coverage here is measured.

| ID | Target | Fault model | Mechanism | Pass criterion |
|---|---|---|---|---|
| FI-01 | FIFO storage, pointers, read select | bit flip and stuck-at | SM-04 | Run in simulation as TEST-023: directed flips, not a coverage measurement. Measured coverage not below the FMEDA value, alarm within the FDTI |
| FI-02 | mailbox bundles and handshakes | bit flip and stuck-at | SM-05 | Run in simulation as TEST-024: directed flips, not a coverage measurement. No chip select edge with a wrong command |
| FI-03 | each flop of the serial main copy and of the second copy | bit flip and stuck-at | SM-06 | Run in simulation as TEST-025: directed flips, not a coverage measurement. Measured coverage at least 99 % |
| FI-04 | AXI and APB lockstep copies | bit flip and stuck-at | SM-10A | Run in simulation as TEST-025: directed flips, not a coverage measurement. Measured coverage at least 99 % |
| FI-05 | both captures, with one synchroniser one cycle late | bit flip; delay without a fault | SM-13 | Run in simulation as TEST-026: directed flips, not a coverage measurement. Bit flip found; no alarm for the delay |
| FI-06 | registers | bit flip | SM-09 | Run in simulation as TEST-027: directed flips, not a coverage measurement. Alarm within 10 cycles |
| FI-07 | handshakes on both sides | stuck-at | SM-07 | Run in simulation as TEST-028: directed flips, not a coverage measurement. Error answer before the FTTI |
| FI-08 | SoC: each clock and reset of the IP | stop, wrong frequency, unexpected reset | SM-15 | SoC alarm within 1 ms while the IP does not run |

## 11. Open issues

| ID | Issue | Owner | Impact |
|---|---|---|---|
| OI-01 | All failure rates are placeholders, and the coverages come from literature or argument. | foundry contact, safety manager | the verdict is an estimate and not sign-off evidence |
| OI-02 | The specification 1.5 contains PARA_ASIL_TARGET, the ports, the registers and the duties of the integrator. Its safety requirements REQ-SAFE-001 to REQ-SAFE-012 wait for the review of the safety owner. | safety manager | the requirements are assumptions of a Safety Element out of Context |
| OI-03 | The mechanisms of this build are in the RTL. Their sizes come from a pre-layout mapping, block by block, to a 45 nm library. The mapping of the whole IP is smaller, because the tool optimises across blocks. | designer | area, SPFM and LFM change with the real library and layout |
| OI-04 | The clock and reset buffers are not in the RTL; their size is an estimate. | physical design | share of the failure rate that the external monitors cover |
| OI-05 | Bytes that already left the pads cannot be recalled. An engine fault in the middle of a program command is indicated, not prevented. | system engineer | SG-02 needs the verify step of AOU-08 |
| OI-06 | The command check holds a command for a few cycles of i_clk_serial before it starts. With target 2 each APB transfer takes one more wait state, and a received word is visible one i_clk_apb cycle later. | designer | first word latency of XIP and APB access time |
| OI-07 | The SPFM counts the hardware of the mechanisms as safety related, as the method allows. That hardware has no single-point faults and raises the result. Counted over the functional logic alone, the permanent SPFM is below the limit for both targets (see section 8). | safety manager | the margin is small; the assessor may ask for the stricter count |
| OI-08 | The registers of the alarms, the key and the injection are in the CSR workbook of 2026-12-26 at 0x44 to 0x5C. | - | closed |
| OI-09 | The fault injection of this version is a directed RTL campaign: single flips in chosen flops of each protected block. It is no statistical campaign over all flops and no gate-level campaign, so it gives no measured coverage. | verification engineer | the coverages stay arguments |

## 12. Improvement recommendations

The effect is that of the recommendation alone, added to CFG-4N.

| ID | Priority | Finding | Change | Mechanisms | Blocks | Effect | Alternative | Verification | Status |
|---|---|---|---|---|---|---|---|---|---|
| REC-01 | must | Version 0.1: read and write words cross three FIFOs without a code. The FIFO read select is a separate one-hot copy of the pointer (m_ospi_fifo_mem.sv of version 0.1); one upset returns wrong words with OKAY until the next reset. The overflow and underflow flags are open (m_ospi.sv of version 0.1). | Add SM-04: CRC-8 with a sequence count around u_ctrl_tx_fifo, u_ctrl_rx_fifo and u_xip_rsp_fifo. Done in this version of the RTL. | SM-04 | u_ctrl_tx_fifo, u_ctrl_rx_fifo, u_xip_rsp_fifo | not visible in the metrics | Parity for each byte: smaller, but misses a wrong entry. | Flip each storage, pointer and select bit; measure the coverage. | done |
| REC-02 | must | Version 0.1: a bit of a command or configuration bundle can change in the mailboxes and stays legal; the legality check sees about 10 % (m_ospi_controller_engine.sv of version 0.1). | Add SM-05: CRC-16 with each bundle, check before chip select falls, refresh of the AXI configuration copy each millisecond. Done in this version of the RTL. | SM-05, SM-03 | u_cfg_mailbox_axi, u_ctrl_mailbox_serial, u_indirect_cmd_mailbox, u_xip_req_mailbox | not visible in the metrics | Two copies of each mailbox: about 900 more flops. | Flip each bundle bit; no chip select edge may follow. | done |
| REC-03 | must | Version 0.1: the engines, the arbiter and the XIP serial block have no redundancy; they are the largest logic of the IP. | Add SM-06 in i_clk_serial. Split the serial status part out of m_ospi_indirect (m_ospi_indirect.sv). Move the SDR sampler and the DDR pair register out of the engines, so that no pad or strobe-domain signal enters the lockstep. Compare SCLK, CS and IO at the engine flops, before the clock mux. Done in this version of the RTL. | SM-06 | u_controller_engine, u_ddr_engine, u_arb, u_xip_serial | not visible in the metrics | State coding and counters with parity: smaller, but low coverage. | Fault injection on both copies; CDC check of the boundary; regression without a false alarm. | done |
| REC-04 | must | Version 0.1: the read capture samples pads and crosses from the strobe clock (m_ospi_dqs_capture.sv of version 0.1), so it cannot be part of a lockstep. | Add SM-13: a second capture path, words compared in i_clk_serial when both are valid. Done in this version of the RTL. | SM-13, SM-01 | u_dqs_capture, u_controller_engine, u_ddr_engine | not visible in the metrics | Rely on the image CRC only (AOU-03): no hardware, but the detection time depends on software. | Flip each capture and pointer bit; shift one capture by a cycle and see no false alarm. | done |
| REC-05 | must | Version 0.1: a lost word or handshake blocks AXI or an indirect command for ever; the IP has no watchdog. | Add SM-07 in the AXI and APB domains with a programmable limit and an error answer. Done in this version of the RTL. | SM-07, SM-02 | u_axi_xip, u_xip_rsp_pack, u_indirect | not visible in the metrics | Bus watchdog of the SoC: possible for AXI, not for the indirect command. | Hold each handshake; the transfer ends with an error in time. | done |
| REC-06 | must | Version 0.1: no register is checked, so an upset changes the opcode, address or timing of later commands. | Add SM-08 for target 1 or SM-09 for target 2. Done in this version of the RTL. | SM-08, SM-09 | u_csr_ospi | 0.0218 -> 0.0218 FIT, score 91.1 -> 91.4, area 83.42 % | Periodic readback by software: no hardware, slower. | Flip each register bit; alarm in the next cycles. | done |
| REC-07 | must | Version 0.1: there is no alarm output and no way to test a checker. | Add SM-12: alarm collector with dual-rail output, status and error injection registers. The interrupt injection of today is not a fault injection. Done in this version of the RTL. | SM-12 | m_ospi | not visible in the metrics | Use the interrupt: single rail and maskable by software. | Inject into each checker; see the alarm on both rails. | done |
| REC-08 | must | The IP cannot see a failed clock or reset, and this function stays outside the IP by decision. | SoC integrator: build SM-15 and SM-16 as in AOU-04 and AOU-05. IP: bring out the three synchronised resets for observation. The IP part is done: o_rst_n_apb_mon, o_rst_n_axi_mon and o_rst_n_serial_mon. | SM-15, SM-16 | clock and reset distribution, u_rst_sync | 0.0218 -> 0.0198 FIT, score 91.1 -> 94.3, area 81.40 % | Monitors inside the IP: rejected, they need an independent clock that the IP does not have. | SoC test: stop and slow each clock, force each reset, see the alarm within 1 ms. | accepted |
| REC-10 | must | Version 0.1: for ASIL D the AXI and APB logic is a single point: address, beat packing and register access. SM-10A is needed for the target; SM-10B alone moves the SPFM by about 0.1 points only. | Add SM-10A in i_clk_axi and SM-10B in i_clk_apb for target 2. Done in this version of the RTL. | SM-10A, SM-10B | u_axi_xip, u_xip_rsp_pack, u_apb_decode, u_indirect | not visible in the metrics | Codes through the packer instead of a second copy: smaller, but the address path stays open. | Fault injection on both copies; CDC check of the boundary. | done |
| REC-11 | must | Version 0.1: for ASIL D the bus ports and the CSR access registers carry bare data. | Add SM-11 for target 2 with codes on the AXI and APB ports. Done in this version of the RTL. | SM-11 | u_csr_ospi, u_apb_decode, u_axi_xip | not visible in the metrics | Readback by software (AOU-08) for registers only. | Flip each port and access register bit. | done |
| REC-09 | should | A stuck fault in a checker stays latent without a start-up test. | SoC integrator: run LBIST on the IP at power-up (AOU-06). | SM-17 | m_ospi | 0.0218 -> 0.0218 FIT, score 91.1 -> 91.1, area 81.40 % | Error injection SM-12 alone: tests the alarm path, not the whole checker. | Measured stuck-at coverage of the LBIST. | accepted |
| REC-12 | should | Version 0.1: the SCLK mux and the pad mux sit behind the lockstep outputs, and the pad select comes from the APB clock (m_ospi.sv of version 0.1). | Add SM-14 for target 2. Done in this version of the RTL. | SM-14 | u_pin_mux, own logic of u_ctrl_core, glue modules of m_ospi | not visible in the metrics | Accept the gap for target 1, as done here: the logic is very small. | Force each mux output during a command. | done |
| REC-14 | should | Target 1 leaves the AXI logic and the CSR access registers without a mechanism, and they hold the largest residual rates of the ASIL B set. | Consider SM-10A for target 1 as well, to gain margin. | SM-10A | u_axi_xip, u_xip_rsp_pack | not visible in the metrics | SM-11 for target 1: smaller, but the address path inside the IP stays open. | Score of the extended set; fault injection as for REC-10. | proposed |
| REC-15 | should | The three existing checks cannot be tested in a controlled way: no hardware makes a strobe disappear or a read end early. An illegal command field written by software reaches the legality check, but only for the engine and the field that is used. | Add injection for SM-01 (block the strobe pairs of one read), SM-02 (drop the last bytes of one read) and SM-03 (mark one command as illegal at the check). | SM-01, SM-02, SM-03 | u_ddr_engine, u_xip_serial, u_arb | not visible in the metrics | Test them in production only: a later defect stays latent, but SM-05, SM-06 and SM-13 cover the same faults. | Inject once for each check; see SLVERR or the error flag, then a good transfer. | proposed |
| REC-16 | should | The APB address is held in a register behind the code check (reg_apb_paddr in m_ospi_bus_code_apb.sv). Both copies of the APB lockstep and the register copy use this one value, so an upset between the check and the access selects another register without an alarm. It is the only functional register of the IP that no mechanism sees in this build. | Compare the held address with the bus address at the end of the access and raise the bus code alarm on a difference. | SM-11 | glue modules of m_ospi | not visible in the metrics | Readback by software (AOU-08), which finds a wrong register write but not a wrong read. | Flip each bit of the held address in the access phase; see bus_edc. | proposed |
| REC-13 | could | The delay flops of the lockstep inputs are larger than expected because the command bundles are wide. | Study whether the held mailbox payload can enter the copy without delay flops, with only its valid signal delayed. | - | u_dcls_serial.u_dcls_cmp, u_dcls_apb.u_dcls_cmp | not visible in the metrics | Keep all inputs delayed, as counted here. | Proof that the payload is stable for the whole offset. | proposed |

### Effect of further mechanisms

Start: CFG-4N ASIL D set, RTL as built, SoC part missing

| SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Area | Score | Failed gates |
|---|---|---|---|---|---|---|
| 98.88 % | 99.69 % | 94.34 % | 0.0218 | 81.40 % | 91.1 | SPFM permanent |

Each further mechanism alone:

| Add | Name | SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Area | Score | Failed gates |
|---|---|---|---|---|---|---|---|---|
| SM-16 | External reset monitor (at integration, AOU-05) | 99.00 % | 99.71 % | 94.34 % | 0.0204 | 81.40 % | 94.3 | none |
| SM-15 | External clock monitor (at integration, AOU-04) | 99.13 % | 99.69 % | 94.33 % | 0.0212 | 81.40 % | 94.3 | none |
| SM-17 | External start-up LBIST (at integration, AOU-06) | 98.88 % | 99.69 % | 94.34 % | 0.0218 | 81.40 % | 91.1 | SPFM permanent |
| SM-08 | CSR parity | 98.89 % | 99.70 % | 94.29 % | 0.0218 | 83.42 % | 91.4 | SPFM permanent |

Step by step, largest gain first:

| Step | Add | Name | SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Area | Score | Failed gates |
|---|---|---|---|---|---|---|---|---|---|
| 1 | SM-16 | External reset monitor (at integration, AOU-05) | 99.00 % | 99.71 % | 94.34 % | 0.0204 | 81.40 % | 94.3 | none |

CFG-4N+SM-16 reaches every gate (estimate).

Largest residual failure modes that remain at the end of the path:

| Row | Block | Type | Failure mode | DC RF | Residual (FIT) |
|---|---|---|---|---|---|
| FM-128 | u_controller_engine | transient | Opcode, address, data or lane wrong | 99.00 % | 0.001865 |
| FM-132 | u_ddr_engine | transient | Opcode, address or data wrong | 99.00 % | 0.001669 |
| FM-136 | u_dqs_capture | transient | Captured byte wrong | 99.00 % | 0.001395 |
| FM-018 | u_csr_ospi | transient | Register bit wrong | 99.00 % | 0.001187 |
| FM-012 | glue modules of m_ospi | transient | Address bit wrong after the code check | 0.00 % | 0.000834 |
| FM-030 | u_axi_xip | transient | Wrong address, length or command | 99.00 % | 0.000780 |
| FM-044 | u_arb | transient | Command bit wrong | 99.00 % | 0.000756 |
| FM-051 | clock and reset distribution | permanent | Clock stops or has a wrong rate | 0.00 % | 0.000742 |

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
