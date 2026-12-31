# RTL IP Report — OSPI controller (033) — PARA_ASIL_TARGET — plan version 2

Status: Implemented

Version 1 was approved on 2026-12-26. Its RTL exceeded the approved change budget, so version 2 (end of section 8.11) was written and approved on 2026-12-26. It is implemented; the results are in section 9.

Sections 1 to 7 describe the RTL before the change (version 1.0); most of their tables are generated from the source. Section 8 is the approved plan. The line numbers of `m_ospi.sv` in section 9.1 belong to commit `790ae82`; section 9.5 describes the later hierarchy change.

## 1. Inputs and scope
| Item | Value |
|---|---|
| RTL directories | `rtl/`; 24 files, 24 modules (22 designed, 2 generated CSR modules); shared cells from `000_Common` and `001_AsyncGrayFIFO` are read only |
| Top module | `m_ospi` |
| Specification | `spec/VLSIT_OSPI_CONTROLLER_HDS.md`, version 1.3 |
| Requirement source | user request of 2026-12-26; `safety/ospi_asil_b_safety_spec.md`, `safety/ospi_asil_d_safety_spec.md` (commit e1cf4f7) |
| Task-start snapshot | `rtl/` of commit `e1cf4f7`, copied before the first edit |
| Tools available | Icarus Verilog, Verilator, yosys with slang, tclsh; no commercial CDC or fault-injection tool |
| Analysis limits | text-level scan; generate blocks not elaborated, so conditional library cells are all listed; no simulation, lint or synthesis was run for this report (RSC-022) |
| Pre-existing working-tree changes | none |

## 2. Hierarchy (top-down)
| Level | Instance path | Module | Count at this level | Count basis | Source |
| --- | --- | --- | --- | --- | --- |
| 0 | m_ospi | m_ospi | 1 | top module | rtl/m_ospi.sv:14 |
| 1 | u_rst_sync | m_ospi_reset_sync | 1 |  | rtl/m_ospi.sv:598 |
| 2 | u_rst_sync.u_rst_sync_apb | m_vlsit_rst_sync | 1 |  | rtl/m_ospi_reset_sync.sv:39 |
| 3 | u_rst_sync.u_rst_sync_apb.u_dont_touch_tieh | VLSIT_CELL_TIEH | 1 |  | rtl_lib/m_vlsit_rst_sync.sv:47 |
| 3 | u_rst_sync.u_rst_sync_apb.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | if(PARA_RST_SYNC_TYPE == LPARA_TYPE_DFF2) conditional | rtl_lib/m_vlsit_rst_sync.sv:52 |
| 3 | u_rst_sync.u_rst_sync_apb.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | if(PARA_RST_SYNC_TYPE == LPARA_TYPE_DFF2) conditional | rtl_lib/m_vlsit_rst_sync.sv:53 |
| 3 | u_rst_sync.u_rst_sync_apb.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_rst_sync.sv:56 |
| 3 | u_rst_sync.u_rst_sync_apb.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_rst_sync.sv:59 |
| 3 | u_rst_sync.u_rst_sync_apb.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional | rtl_lib/m_vlsit_rst_sync.sv:62 |
| 2 | u_rst_sync.u_rst_sync_axi | m_vlsit_rst_sync | 1 |  | rtl/m_ospi_reset_sync.sv:46 |
| 3 | u_rst_sync.u_rst_sync_axi.u_dont_touch_tieh | VLSIT_CELL_TIEH | 1 |  | rtl_lib/m_vlsit_rst_sync.sv:47 |
| 3 | u_rst_sync.u_rst_sync_axi.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | if(PARA_RST_SYNC_TYPE == LPARA_TYPE_DFF2) conditional | rtl_lib/m_vlsit_rst_sync.sv:52 |
| 3 | u_rst_sync.u_rst_sync_axi.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | if(PARA_RST_SYNC_TYPE == LPARA_TYPE_DFF2) conditional | rtl_lib/m_vlsit_rst_sync.sv:53 |
| 3 | u_rst_sync.u_rst_sync_axi.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_rst_sync.sv:56 |
| 3 | u_rst_sync.u_rst_sync_axi.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_rst_sync.sv:59 |
| 3 | u_rst_sync.u_rst_sync_axi.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional | rtl_lib/m_vlsit_rst_sync.sv:62 |
| 2 | u_rst_sync.u_rst_sync_serial | m_vlsit_rst_sync | 1 |  | rtl/m_ospi_reset_sync.sv:53 |
| 3 | u_rst_sync.u_rst_sync_serial.u_dont_touch_tieh | VLSIT_CELL_TIEH | 1 |  | rtl_lib/m_vlsit_rst_sync.sv:47 |
| 3 | u_rst_sync.u_rst_sync_serial.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | if(PARA_RST_SYNC_TYPE == LPARA_TYPE_DFF2) conditional | rtl_lib/m_vlsit_rst_sync.sv:52 |
| 3 | u_rst_sync.u_rst_sync_serial.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | if(PARA_RST_SYNC_TYPE == LPARA_TYPE_DFF2) conditional | rtl_lib/m_vlsit_rst_sync.sv:53 |
| 3 | u_rst_sync.u_rst_sync_serial.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_rst_sync.sv:56 |
| 3 | u_rst_sync.u_rst_sync_serial.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_rst_sync.sv:59 |
| 3 | u_rst_sync.u_rst_sync_serial.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional | rtl_lib/m_vlsit_rst_sync.sv:62 |
| 2 | u_rst_sync.u_rst_sync_target | m_vlsit_rst_sync | 1 |  | rtl/m_ospi_reset_sync.sv:60 |
| 3 | u_rst_sync.u_rst_sync_target.u_dont_touch_tieh | VLSIT_CELL_TIEH | 1 |  | rtl_lib/m_vlsit_rst_sync.sv:47 |
| 3 | u_rst_sync.u_rst_sync_target.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | if(PARA_RST_SYNC_TYPE == LPARA_TYPE_DFF2) conditional | rtl_lib/m_vlsit_rst_sync.sv:52 |
| 3 | u_rst_sync.u_rst_sync_target.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | if(PARA_RST_SYNC_TYPE == LPARA_TYPE_DFF2) conditional | rtl_lib/m_vlsit_rst_sync.sv:53 |
| 3 | u_rst_sync.u_rst_sync_target.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_rst_sync.sv:56 |
| 3 | u_rst_sync.u_rst_sync_target.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_rst_sync.sv:59 |
| 3 | u_rst_sync.u_rst_sync_target.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional | rtl_lib/m_vlsit_rst_sync.sv:62 |
| 2 | u_rst_sync.u_dont_touch_scan_rst_apb | VLSIT_CELL_MUX2 | 1 |  | rtl/m_ospi_reset_sync.sv:67 |
| 2 | u_rst_sync.u_dont_touch_scan_rst_axi | VLSIT_CELL_MUX2 | 1 |  | rtl/m_ospi_reset_sync.sv:74 |
| 2 | u_rst_sync.u_dont_touch_scan_rst_serial | VLSIT_CELL_MUX2 | 1 |  | rtl/m_ospi_reset_sync.sv:81 |
| 2 | u_rst_sync.u_dont_touch_scan_rst_target | VLSIT_CELL_MUX2 | 1 |  | rtl/m_ospi_reset_sync.sv:88 |
| 1 | u_cfg_mailbox_axi | m_ospi_mailbox | 1 |  | rtl/m_ospi.sv:628 |
| 2 | u_cfg_mailbox_axi.u_dont_touch_req_sync | VLSIT_CELL_SYNC_2FF_RN | 1 |  | rtl/m_ospi_mailbox.sv:60 |
| 2 | u_cfg_mailbox_axi.u_dont_touch_ack_sync | VLSIT_CELL_SYNC_2FF_RN | 1 |  | rtl/m_ospi_mailbox.sv:67 |
| 1 | u_tgt_cs_sync_axi | m_ospi_sync_bus | 1 |  | rtl/m_ospi.sv:644 |
| 2 | u_tgt_cs_sync_axi.u_dont_touch_cfg_sync | VLSIT_CELL_SYNC_2FF_RN | 1 | for(gen_sync_idx < PARA_SYNC_W) | rtl/m_ospi_sync_bus.sv:30 |
| 1 | u_ctrl_mailbox_serial | m_ospi_mailbox | 1 |  | rtl/m_ospi.sv:675 |
| 2 | u_ctrl_mailbox_serial.u_dont_touch_req_sync | VLSIT_CELL_SYNC_2FF_RN | 1 |  | rtl/m_ospi_mailbox.sv:60 |
| 2 | u_ctrl_mailbox_serial.u_dont_touch_ack_sync | VLSIT_CELL_SYNC_2FF_RN | 1 |  | rtl/m_ospi_mailbox.sv:67 |
| 1 | u_tgt_cs_sync_apb | m_ospi_sync_bus | 1 |  | rtl/m_ospi.sv:690 |
| 2 | u_tgt_cs_sync_apb.u_dont_touch_cfg_sync | VLSIT_CELL_SYNC_2FF_RN | 1 | for(gen_sync_idx < PARA_SYNC_W) | rtl/m_ospi_sync_bus.sv:30 |
| 1 | u_ctrl_sts_sync_apb | m_ospi_sync_bus | 1 |  | rtl/m_ospi.sv:707 |
| 2 | u_ctrl_sts_sync_apb.u_dont_touch_cfg_sync | VLSIT_CELL_SYNC_2FF_RN | 1 | for(gen_sync_idx < PARA_SYNC_W) | rtl/m_ospi_sync_bus.sv:30 |
| 1 | u_xip_sts_sync_apb | m_ospi_sync_bus | 1 |  | rtl/m_ospi.sv:716 |
| 2 | u_xip_sts_sync_apb.u_dont_touch_cfg_sync | VLSIT_CELL_SYNC_2FF_RN | 1 | for(gen_sync_idx < PARA_SYNC_W) | rtl/m_ospi_sync_bus.sv:30 |
| 1 | u_ctrl_event_sync | m_ospi_event_sync | 1 |  | rtl/m_ospi.sv:730 |
| 2 | u_ctrl_event_sync.u_vlsit_event_sync | m_vlsit_event_sync | 1 |  | rtl/m_ospi_event_sync.sv:32 |
| 3 | u_ctrl_event_sync.u_vlsit_event_sync.u_vlsit_afifo_cell_sync_0 | m_vlsit_afifo_cell_sync | 3 | for(gen_event_idx < PARA_EVENT_SYNC_W) | rtl_lib/m_vlsit_event_sync.sv:48 |
| 4 | u_ctrl_event_sync.u_vlsit_event_sync.u_vlsit_afifo_cell_sync_0.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 4 | u_ctrl_event_sync.u_vlsit_event_sync.u_vlsit_afifo_cell_sync_0.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 4 | u_ctrl_event_sync.u_vlsit_event_sync.u_vlsit_afifo_cell_sync_0.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 4 | u_ctrl_event_sync.u_vlsit_event_sync.u_vlsit_afifo_cell_sync_0.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 4 | u_ctrl_event_sync.u_vlsit_event_sync.u_vlsit_afifo_cell_sync_0.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 4 | u_ctrl_event_sync.u_vlsit_event_sync.u_vlsit_afifo_cell_sync_0.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 4 | u_ctrl_event_sync.u_vlsit_event_sync.u_vlsit_afifo_cell_sync_0.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 4 | u_ctrl_event_sync.u_vlsit_event_sync.u_vlsit_afifo_cell_sync_0.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 4 | u_ctrl_event_sync.u_vlsit_event_sync.u_vlsit_afifo_cell_sync_0.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 4 | u_ctrl_event_sync.u_vlsit_event_sync.u_vlsit_afifo_cell_sync_0.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 3 | u_ctrl_event_sync.u_vlsit_event_sync.u_vlsit_afifo_cell_sync_1 | m_vlsit_afifo_cell_sync | 3 | for(gen_event_idx < PARA_EVENT_SYNC_W) | rtl_lib/m_vlsit_event_sync.sv:58 |
| 4 | u_ctrl_event_sync.u_vlsit_event_sync.u_vlsit_afifo_cell_sync_1.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 4 | u_ctrl_event_sync.u_vlsit_event_sync.u_vlsit_afifo_cell_sync_1.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 4 | u_ctrl_event_sync.u_vlsit_event_sync.u_vlsit_afifo_cell_sync_1.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 4 | u_ctrl_event_sync.u_vlsit_event_sync.u_vlsit_afifo_cell_sync_1.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 4 | u_ctrl_event_sync.u_vlsit_event_sync.u_vlsit_afifo_cell_sync_1.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 4 | u_ctrl_event_sync.u_vlsit_event_sync.u_vlsit_afifo_cell_sync_1.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 4 | u_ctrl_event_sync.u_vlsit_event_sync.u_vlsit_afifo_cell_sync_1.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 4 | u_ctrl_event_sync.u_vlsit_event_sync.u_vlsit_afifo_cell_sync_1.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 4 | u_ctrl_event_sync.u_vlsit_event_sync.u_vlsit_afifo_cell_sync_1.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 4 | u_ctrl_event_sync.u_vlsit_event_sync.u_vlsit_afifo_cell_sync_1.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 1 | u_tgt_err_sync_apb | m_ospi_sync_bus | 1 |  | rtl/m_ospi.sv:743 |
| 2 | u_tgt_err_sync_apb.u_dont_touch_cfg_sync | VLSIT_CELL_SYNC_2FF_RN | 2 | for(gen_sync_idx < PARA_SYNC_W) | rtl/m_ospi_sync_bus.sv:30 |
| 1 | u_apb_decode | m_ospi_apb_decode | 1 |  | rtl/m_ospi.sv:765 |
| 1 | u_tie_protect_en | m_vlsit_tie | 1 |  | rtl/m_ospi.sv:826 |
| 2 | u_tie_protect_en.u_dont_touch_tieh | VLSIT_CELL_TIEH | 1 | for(gv_bit < PARA_TIE_WIDTH) if(PARA_TIE_VALUE[gv_bit]) conditional | rtl_lib/m_vlsit_tie.sv:36 |
| 2 | u_tie_protect_en.u_dont_touch_tiel | VLSIT_CELL_TIEL | 1 | for(gv_bit < PARA_TIE_WIDTH) else conditional | rtl_lib/m_vlsit_tie.sv:38 |
| 1 | u_tie_slverr_en | m_vlsit_tie | 1 |  | rtl/m_ospi.sv:833 |
| 2 | u_tie_slverr_en.u_dont_touch_tieh | VLSIT_CELL_TIEH | 1 | for(gv_bit < PARA_TIE_WIDTH) if(PARA_TIE_VALUE[gv_bit]) conditional | rtl_lib/m_vlsit_tie.sv:36 |
| 2 | u_tie_slverr_en.u_dont_touch_tiel | VLSIT_CELL_TIEL | 1 | for(gv_bit < PARA_TIE_WIDTH) else conditional | rtl_lib/m_vlsit_tie.sv:38 |
| 1 | u_csr_ospi | m_vlsit_csr_ospi | 1 |  | rtl/m_ospi.sv:841 |
| 2 | u_csr_ospi.u_rd_ack_sync | m_vlsit_csr_sync | 1 | if(PARA_ASYNCHRONOUS == 32'd1) conditional | rtl/csr/m_vlsit_csr_ospi.sv:412 |
| 3 | u_csr_ospi.u_rd_ack_sync.u_sync | m_vlsit_afifo_cell_sync | 1 |  | rtl/csr/m_vlsit_csr_sync.sv:33 |
| 4 | u_csr_ospi.u_rd_ack_sync.u_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 4 | u_csr_ospi.u_rd_ack_sync.u_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 4 | u_csr_ospi.u_rd_ack_sync.u_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 4 | u_csr_ospi.u_rd_ack_sync.u_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 4 | u_csr_ospi.u_rd_ack_sync.u_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 4 | u_csr_ospi.u_rd_ack_sync.u_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 4 | u_csr_ospi.u_rd_ack_sync.u_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 4 | u_csr_ospi.u_rd_ack_sync.u_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 4 | u_csr_ospi.u_rd_ack_sync.u_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 4 | u_csr_ospi.u_rd_ack_sync.u_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 2 | u_csr_ospi.u_wr_ack_sync | m_vlsit_csr_sync | 1 | if(PARA_ASYNCHRONOUS == 32'd1) conditional | rtl/csr/m_vlsit_csr_ospi.sv:435 |
| 3 | u_csr_ospi.u_wr_ack_sync.u_sync | m_vlsit_afifo_cell_sync | 1 |  | rtl/csr/m_vlsit_csr_sync.sv:33 |
| 4 | u_csr_ospi.u_wr_ack_sync.u_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 4 | u_csr_ospi.u_wr_ack_sync.u_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 4 | u_csr_ospi.u_wr_ack_sync.u_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 4 | u_csr_ospi.u_wr_ack_sync.u_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 4 | u_csr_ospi.u_wr_ack_sync.u_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 4 | u_csr_ospi.u_wr_ack_sync.u_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 4 | u_csr_ospi.u_wr_ack_sync.u_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 4 | u_csr_ospi.u_wr_ack_sync.u_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 4 | u_csr_ospi.u_wr_ack_sync.u_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 4 | u_csr_ospi.u_wr_ack_sync.u_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 2 | u_csr_ospi.u_rd_req_sync | m_vlsit_csr_sync | 1 | if(PARA_ASYNCHRONOUS == 32'd1) conditional | rtl/csr/m_vlsit_csr_ospi.sv:456 |
| 3 | u_csr_ospi.u_rd_req_sync.u_sync | m_vlsit_afifo_cell_sync | 1 |  | rtl/csr/m_vlsit_csr_sync.sv:33 |
| 4 | u_csr_ospi.u_rd_req_sync.u_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 4 | u_csr_ospi.u_rd_req_sync.u_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 4 | u_csr_ospi.u_rd_req_sync.u_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 4 | u_csr_ospi.u_rd_req_sync.u_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 4 | u_csr_ospi.u_rd_req_sync.u_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 4 | u_csr_ospi.u_rd_req_sync.u_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 4 | u_csr_ospi.u_rd_req_sync.u_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 4 | u_csr_ospi.u_rd_req_sync.u_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 4 | u_csr_ospi.u_rd_req_sync.u_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 4 | u_csr_ospi.u_rd_req_sync.u_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 2 | u_csr_ospi.u_wr_req_sync | m_vlsit_csr_sync | 1 | if(PARA_ASYNCHRONOUS == 32'd1) conditional | rtl/csr/m_vlsit_csr_ospi.sv:474 |
| 3 | u_csr_ospi.u_wr_req_sync.u_sync | m_vlsit_afifo_cell_sync | 1 |  | rtl/csr/m_vlsit_csr_sync.sv:33 |
| 4 | u_csr_ospi.u_wr_req_sync.u_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 4 | u_csr_ospi.u_wr_req_sync.u_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 4 | u_csr_ospi.u_wr_req_sync.u_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 4 | u_csr_ospi.u_wr_req_sync.u_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 4 | u_csr_ospi.u_wr_req_sync.u_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 4 | u_csr_ospi.u_wr_req_sync.u_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 4 | u_csr_ospi.u_wr_req_sync.u_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 4 | u_csr_ospi.u_wr_req_sync.u_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 4 | u_csr_ospi.u_wr_req_sync.u_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 4 | u_csr_ospi.u_wr_req_sync.u_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 1 | u_ctrl_tx_fifo | m_ospi_async_fifo | 1 |  | rtl/m_ospi.sv:933 |
| 2 | u_ctrl_tx_fifo.u_afifo_wr | m_vlsit_afifo_wr | 1 |  | rtl/m_ospi_async_fifo.sv:70 |
| 3 | u_ctrl_tx_fifo.u_afifo_wr.u_sync_rd_gray | m_vlsit_afifo_sync | 1 |  | rtl/m_vlsit_afifo_wr.sv:236 |
| 4 | u_ctrl_tx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync | m_vlsit_afifo_cell_sync | 4 | for(gen_bit < PARA_AFIFO_SYNC_W) | rtl/m_vlsit_afifo_sync.sv:47 |
| 5 | u_ctrl_tx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 5 | u_ctrl_tx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 5 | u_ctrl_tx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 5 | u_ctrl_tx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 5 | u_ctrl_tx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 5 | u_ctrl_tx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 5 | u_ctrl_tx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 5 | u_ctrl_tx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 5 | u_ctrl_tx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 5 | u_ctrl_tx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 3 | u_ctrl_tx_fifo.u_afifo_wr.u_sync_ack | m_vlsit_afifo_sync | 1 |  | rtl/m_vlsit_afifo_wr.sv:248 |
| 4 | u_ctrl_tx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync | m_vlsit_afifo_cell_sync | 1 | for(gen_bit < PARA_AFIFO_SYNC_W) | rtl/m_vlsit_afifo_sync.sv:47 |
| 5 | u_ctrl_tx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 5 | u_ctrl_tx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 5 | u_ctrl_tx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 5 | u_ctrl_tx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 5 | u_ctrl_tx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 5 | u_ctrl_tx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 5 | u_ctrl_tx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 5 | u_ctrl_tx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 5 | u_ctrl_tx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 5 | u_ctrl_tx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 2 | u_ctrl_tx_fifo.u_afifo_rd | m_vlsit_afifo_rd | 1 |  | rtl/m_ospi_async_fifo.sv:94 |
| 3 | u_ctrl_tx_fifo.u_afifo_rd.u_sync_wr_gray | m_vlsit_afifo_sync | 1 |  | rtl/m_vlsit_afifo_rd.sv:212 |
| 4 | u_ctrl_tx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync | m_vlsit_afifo_cell_sync | 4 | for(gen_bit < PARA_AFIFO_SYNC_W) | rtl/m_vlsit_afifo_sync.sv:47 |
| 5 | u_ctrl_tx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 5 | u_ctrl_tx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 5 | u_ctrl_tx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 5 | u_ctrl_tx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 5 | u_ctrl_tx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 5 | u_ctrl_tx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 5 | u_ctrl_tx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 5 | u_ctrl_tx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 5 | u_ctrl_tx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 5 | u_ctrl_tx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 3 | u_ctrl_tx_fifo.u_afifo_rd.u_sync_req | m_vlsit_afifo_sync | 1 |  | rtl/m_vlsit_afifo_rd.sv:224 |
| 4 | u_ctrl_tx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync | m_vlsit_afifo_cell_sync | 1 | for(gen_bit < PARA_AFIFO_SYNC_W) | rtl/m_vlsit_afifo_sync.sv:47 |
| 5 | u_ctrl_tx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 5 | u_ctrl_tx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 5 | u_ctrl_tx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 5 | u_ctrl_tx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 5 | u_ctrl_tx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 5 | u_ctrl_tx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 5 | u_ctrl_tx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 5 | u_ctrl_tx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 5 | u_ctrl_tx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 5 | u_ctrl_tx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 2 | u_ctrl_tx_fifo.u_mem | m_ospi_fifo_mem | 1 |  | rtl/m_ospi_async_fifo.sv:116 |
| 2 | u_ctrl_tx_fifo.u_level_sync | m_vlsit_afifo_sync | 1 |  | rtl/m_ospi_async_fifo.sv:132 |
| 3 | u_ctrl_tx_fifo.u_level_sync.u_vlsit_afifo_cell_sync | m_vlsit_afifo_cell_sync | 5 | for(gen_bit < PARA_AFIFO_SYNC_W) | rtl/m_vlsit_afifo_sync.sv:47 |
| 4 | u_ctrl_tx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 4 | u_ctrl_tx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 4 | u_ctrl_tx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 4 | u_ctrl_tx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 4 | u_ctrl_tx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 4 | u_ctrl_tx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 4 | u_ctrl_tx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 4 | u_ctrl_tx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 4 | u_ctrl_tx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 4 | u_ctrl_tx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 2 | u_ctrl_tx_fifo.u_rd_full_sync | m_vlsit_afifo_sync | 1 |  | rtl/m_ospi_async_fifo.sv:195 |
| 3 | u_ctrl_tx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync | m_vlsit_afifo_cell_sync | 5 | for(gen_bit < PARA_AFIFO_SYNC_W) | rtl/m_vlsit_afifo_sync.sv:47 |
| 4 | u_ctrl_tx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 4 | u_ctrl_tx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 4 | u_ctrl_tx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 4 | u_ctrl_tx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 4 | u_ctrl_tx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 4 | u_ctrl_tx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 4 | u_ctrl_tx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 4 | u_ctrl_tx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 4 | u_ctrl_tx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 4 | u_ctrl_tx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 1 | u_ctrl_rx_fifo | m_ospi_async_fifo | 1 |  | rtl/m_ospi.sv:953 |
| 2 | u_ctrl_rx_fifo.u_afifo_wr | m_vlsit_afifo_wr | 1 |  | rtl/m_ospi_async_fifo.sv:70 |
| 3 | u_ctrl_rx_fifo.u_afifo_wr.u_sync_rd_gray | m_vlsit_afifo_sync | 1 |  | rtl/m_vlsit_afifo_wr.sv:236 |
| 4 | u_ctrl_rx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync | m_vlsit_afifo_cell_sync | 4 | for(gen_bit < PARA_AFIFO_SYNC_W) | rtl/m_vlsit_afifo_sync.sv:47 |
| 5 | u_ctrl_rx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 5 | u_ctrl_rx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 5 | u_ctrl_rx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 5 | u_ctrl_rx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 5 | u_ctrl_rx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 5 | u_ctrl_rx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 5 | u_ctrl_rx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 5 | u_ctrl_rx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 5 | u_ctrl_rx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 5 | u_ctrl_rx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 3 | u_ctrl_rx_fifo.u_afifo_wr.u_sync_ack | m_vlsit_afifo_sync | 1 |  | rtl/m_vlsit_afifo_wr.sv:248 |
| 4 | u_ctrl_rx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync | m_vlsit_afifo_cell_sync | 1 | for(gen_bit < PARA_AFIFO_SYNC_W) | rtl/m_vlsit_afifo_sync.sv:47 |
| 5 | u_ctrl_rx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 5 | u_ctrl_rx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 5 | u_ctrl_rx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 5 | u_ctrl_rx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 5 | u_ctrl_rx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 5 | u_ctrl_rx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 5 | u_ctrl_rx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 5 | u_ctrl_rx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 5 | u_ctrl_rx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 5 | u_ctrl_rx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 2 | u_ctrl_rx_fifo.u_afifo_rd | m_vlsit_afifo_rd | 1 |  | rtl/m_ospi_async_fifo.sv:94 |
| 3 | u_ctrl_rx_fifo.u_afifo_rd.u_sync_wr_gray | m_vlsit_afifo_sync | 1 |  | rtl/m_vlsit_afifo_rd.sv:212 |
| 4 | u_ctrl_rx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync | m_vlsit_afifo_cell_sync | 4 | for(gen_bit < PARA_AFIFO_SYNC_W) | rtl/m_vlsit_afifo_sync.sv:47 |
| 5 | u_ctrl_rx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 5 | u_ctrl_rx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 5 | u_ctrl_rx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 5 | u_ctrl_rx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 5 | u_ctrl_rx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 5 | u_ctrl_rx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 5 | u_ctrl_rx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 5 | u_ctrl_rx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 5 | u_ctrl_rx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 5 | u_ctrl_rx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 3 | u_ctrl_rx_fifo.u_afifo_rd.u_sync_req | m_vlsit_afifo_sync | 1 |  | rtl/m_vlsit_afifo_rd.sv:224 |
| 4 | u_ctrl_rx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync | m_vlsit_afifo_cell_sync | 1 | for(gen_bit < PARA_AFIFO_SYNC_W) | rtl/m_vlsit_afifo_sync.sv:47 |
| 5 | u_ctrl_rx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 5 | u_ctrl_rx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 5 | u_ctrl_rx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 5 | u_ctrl_rx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 5 | u_ctrl_rx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 5 | u_ctrl_rx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 5 | u_ctrl_rx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 5 | u_ctrl_rx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 5 | u_ctrl_rx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 5 | u_ctrl_rx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 2 | u_ctrl_rx_fifo.u_mem | m_ospi_fifo_mem | 1 |  | rtl/m_ospi_async_fifo.sv:116 |
| 2 | u_ctrl_rx_fifo.u_level_sync | m_vlsit_afifo_sync | 1 |  | rtl/m_ospi_async_fifo.sv:132 |
| 3 | u_ctrl_rx_fifo.u_level_sync.u_vlsit_afifo_cell_sync | m_vlsit_afifo_cell_sync | 5 | for(gen_bit < PARA_AFIFO_SYNC_W) | rtl/m_vlsit_afifo_sync.sv:47 |
| 4 | u_ctrl_rx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 4 | u_ctrl_rx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 4 | u_ctrl_rx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 4 | u_ctrl_rx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 4 | u_ctrl_rx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 4 | u_ctrl_rx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 4 | u_ctrl_rx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 4 | u_ctrl_rx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 4 | u_ctrl_rx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 4 | u_ctrl_rx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 2 | u_ctrl_rx_fifo.u_rd_full_sync | m_vlsit_afifo_sync | 1 |  | rtl/m_ospi_async_fifo.sv:195 |
| 3 | u_ctrl_rx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync | m_vlsit_afifo_cell_sync | 5 | for(gen_bit < PARA_AFIFO_SYNC_W) | rtl/m_vlsit_afifo_sync.sv:47 |
| 4 | u_ctrl_rx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 4 | u_ctrl_rx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 4 | u_ctrl_rx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 4 | u_ctrl_rx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 4 | u_ctrl_rx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 4 | u_ctrl_rx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 4 | u_ctrl_rx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 4 | u_ctrl_rx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 4 | u_ctrl_rx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 4 | u_ctrl_rx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 1 | u_tgt_tx_fifo | m_ospi_async_fifo | 1 |  | rtl/m_ospi.sv:974 |
| 2 | u_tgt_tx_fifo.u_afifo_wr | m_vlsit_afifo_wr | 1 |  | rtl/m_ospi_async_fifo.sv:70 |
| 3 | u_tgt_tx_fifo.u_afifo_wr.u_sync_rd_gray | m_vlsit_afifo_sync | 1 |  | rtl/m_vlsit_afifo_wr.sv:236 |
| 4 | u_tgt_tx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync | m_vlsit_afifo_cell_sync | 4 | for(gen_bit < PARA_AFIFO_SYNC_W) | rtl/m_vlsit_afifo_sync.sv:47 |
| 5 | u_tgt_tx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 5 | u_tgt_tx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 5 | u_tgt_tx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 5 | u_tgt_tx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 5 | u_tgt_tx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 5 | u_tgt_tx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 5 | u_tgt_tx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 5 | u_tgt_tx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 5 | u_tgt_tx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 5 | u_tgt_tx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 3 | u_tgt_tx_fifo.u_afifo_wr.u_sync_ack | m_vlsit_afifo_sync | 1 |  | rtl/m_vlsit_afifo_wr.sv:248 |
| 4 | u_tgt_tx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync | m_vlsit_afifo_cell_sync | 1 | for(gen_bit < PARA_AFIFO_SYNC_W) | rtl/m_vlsit_afifo_sync.sv:47 |
| 5 | u_tgt_tx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 5 | u_tgt_tx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 5 | u_tgt_tx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 5 | u_tgt_tx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 5 | u_tgt_tx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 5 | u_tgt_tx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 5 | u_tgt_tx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 5 | u_tgt_tx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 5 | u_tgt_tx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 5 | u_tgt_tx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 2 | u_tgt_tx_fifo.u_afifo_rd | m_vlsit_afifo_rd | 1 |  | rtl/m_ospi_async_fifo.sv:94 |
| 3 | u_tgt_tx_fifo.u_afifo_rd.u_sync_wr_gray | m_vlsit_afifo_sync | 1 |  | rtl/m_vlsit_afifo_rd.sv:212 |
| 4 | u_tgt_tx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync | m_vlsit_afifo_cell_sync | 4 | for(gen_bit < PARA_AFIFO_SYNC_W) | rtl/m_vlsit_afifo_sync.sv:47 |
| 5 | u_tgt_tx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 5 | u_tgt_tx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 5 | u_tgt_tx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 5 | u_tgt_tx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 5 | u_tgt_tx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 5 | u_tgt_tx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 5 | u_tgt_tx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 5 | u_tgt_tx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 5 | u_tgt_tx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 5 | u_tgt_tx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 3 | u_tgt_tx_fifo.u_afifo_rd.u_sync_req | m_vlsit_afifo_sync | 1 |  | rtl/m_vlsit_afifo_rd.sv:224 |
| 4 | u_tgt_tx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync | m_vlsit_afifo_cell_sync | 1 | for(gen_bit < PARA_AFIFO_SYNC_W) | rtl/m_vlsit_afifo_sync.sv:47 |
| 5 | u_tgt_tx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 5 | u_tgt_tx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 5 | u_tgt_tx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 5 | u_tgt_tx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 5 | u_tgt_tx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 5 | u_tgt_tx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 5 | u_tgt_tx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 5 | u_tgt_tx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 5 | u_tgt_tx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 5 | u_tgt_tx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 2 | u_tgt_tx_fifo.u_mem | m_ospi_fifo_mem | 1 |  | rtl/m_ospi_async_fifo.sv:116 |
| 2 | u_tgt_tx_fifo.u_level_sync | m_vlsit_afifo_sync | 1 |  | rtl/m_ospi_async_fifo.sv:132 |
| 3 | u_tgt_tx_fifo.u_level_sync.u_vlsit_afifo_cell_sync | m_vlsit_afifo_cell_sync | 5 | for(gen_bit < PARA_AFIFO_SYNC_W) | rtl/m_vlsit_afifo_sync.sv:47 |
| 4 | u_tgt_tx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 4 | u_tgt_tx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 4 | u_tgt_tx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 4 | u_tgt_tx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 4 | u_tgt_tx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 4 | u_tgt_tx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 4 | u_tgt_tx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 4 | u_tgt_tx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 4 | u_tgt_tx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 4 | u_tgt_tx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 2 | u_tgt_tx_fifo.u_rd_full_sync | m_vlsit_afifo_sync | 1 |  | rtl/m_ospi_async_fifo.sv:195 |
| 3 | u_tgt_tx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync | m_vlsit_afifo_cell_sync | 5 | for(gen_bit < PARA_AFIFO_SYNC_W) | rtl/m_vlsit_afifo_sync.sv:47 |
| 4 | u_tgt_tx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 4 | u_tgt_tx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 4 | u_tgt_tx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 4 | u_tgt_tx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 4 | u_tgt_tx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 4 | u_tgt_tx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 4 | u_tgt_tx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 4 | u_tgt_tx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 4 | u_tgt_tx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 4 | u_tgt_tx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 1 | u_tgt_rx_fifo | m_ospi_async_fifo | 1 |  | rtl/m_ospi.sv:994 |
| 2 | u_tgt_rx_fifo.u_afifo_wr | m_vlsit_afifo_wr | 1 |  | rtl/m_ospi_async_fifo.sv:70 |
| 3 | u_tgt_rx_fifo.u_afifo_wr.u_sync_rd_gray | m_vlsit_afifo_sync | 1 |  | rtl/m_vlsit_afifo_wr.sv:236 |
| 4 | u_tgt_rx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync | m_vlsit_afifo_cell_sync | 4 | for(gen_bit < PARA_AFIFO_SYNC_W) | rtl/m_vlsit_afifo_sync.sv:47 |
| 5 | u_tgt_rx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 5 | u_tgt_rx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 5 | u_tgt_rx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 5 | u_tgt_rx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 5 | u_tgt_rx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 5 | u_tgt_rx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 5 | u_tgt_rx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 5 | u_tgt_rx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 5 | u_tgt_rx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 5 | u_tgt_rx_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 3 | u_tgt_rx_fifo.u_afifo_wr.u_sync_ack | m_vlsit_afifo_sync | 1 |  | rtl/m_vlsit_afifo_wr.sv:248 |
| 4 | u_tgt_rx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync | m_vlsit_afifo_cell_sync | 1 | for(gen_bit < PARA_AFIFO_SYNC_W) | rtl/m_vlsit_afifo_sync.sv:47 |
| 5 | u_tgt_rx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 5 | u_tgt_rx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 5 | u_tgt_rx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 5 | u_tgt_rx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 5 | u_tgt_rx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 5 | u_tgt_rx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 5 | u_tgt_rx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 5 | u_tgt_rx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 5 | u_tgt_rx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 5 | u_tgt_rx_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 2 | u_tgt_rx_fifo.u_afifo_rd | m_vlsit_afifo_rd | 1 |  | rtl/m_ospi_async_fifo.sv:94 |
| 3 | u_tgt_rx_fifo.u_afifo_rd.u_sync_wr_gray | m_vlsit_afifo_sync | 1 |  | rtl/m_vlsit_afifo_rd.sv:212 |
| 4 | u_tgt_rx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync | m_vlsit_afifo_cell_sync | 4 | for(gen_bit < PARA_AFIFO_SYNC_W) | rtl/m_vlsit_afifo_sync.sv:47 |
| 5 | u_tgt_rx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 5 | u_tgt_rx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 5 | u_tgt_rx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 5 | u_tgt_rx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 5 | u_tgt_rx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 5 | u_tgt_rx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 5 | u_tgt_rx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 5 | u_tgt_rx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 5 | u_tgt_rx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 5 | u_tgt_rx_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 3 | u_tgt_rx_fifo.u_afifo_rd.u_sync_req | m_vlsit_afifo_sync | 1 |  | rtl/m_vlsit_afifo_rd.sv:224 |
| 4 | u_tgt_rx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync | m_vlsit_afifo_cell_sync | 1 | for(gen_bit < PARA_AFIFO_SYNC_W) | rtl/m_vlsit_afifo_sync.sv:47 |
| 5 | u_tgt_rx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 5 | u_tgt_rx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 5 | u_tgt_rx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 5 | u_tgt_rx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 5 | u_tgt_rx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 5 | u_tgt_rx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 5 | u_tgt_rx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 5 | u_tgt_rx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 5 | u_tgt_rx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 5 | u_tgt_rx_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 2 | u_tgt_rx_fifo.u_mem | m_ospi_fifo_mem | 1 |  | rtl/m_ospi_async_fifo.sv:116 |
| 2 | u_tgt_rx_fifo.u_level_sync | m_vlsit_afifo_sync | 1 |  | rtl/m_ospi_async_fifo.sv:132 |
| 3 | u_tgt_rx_fifo.u_level_sync.u_vlsit_afifo_cell_sync | m_vlsit_afifo_cell_sync | 5 | for(gen_bit < PARA_AFIFO_SYNC_W) | rtl/m_vlsit_afifo_sync.sv:47 |
| 4 | u_tgt_rx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 4 | u_tgt_rx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 4 | u_tgt_rx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 4 | u_tgt_rx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 4 | u_tgt_rx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 4 | u_tgt_rx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 4 | u_tgt_rx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 4 | u_tgt_rx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 4 | u_tgt_rx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 4 | u_tgt_rx_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 2 | u_tgt_rx_fifo.u_rd_full_sync | m_vlsit_afifo_sync | 1 |  | rtl/m_ospi_async_fifo.sv:195 |
| 3 | u_tgt_rx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync | m_vlsit_afifo_cell_sync | 5 | for(gen_bit < PARA_AFIFO_SYNC_W) | rtl/m_vlsit_afifo_sync.sv:47 |
| 4 | u_tgt_rx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 4 | u_tgt_rx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 4 | u_tgt_rx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 4 | u_tgt_rx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 4 | u_tgt_rx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 4 | u_tgt_rx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 4 | u_tgt_rx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 4 | u_tgt_rx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 4 | u_tgt_rx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 4 | u_tgt_rx_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 1 | u_target_tx_head | m_ospi_target_tx_head | 1 |  | rtl/m_ospi.sv:1015 |
| 2 | u_target_tx_head.u_dont_touch_ack_sync | VLSIT_CELL_SYNC_2FF_RN | 1 |  | rtl/m_ospi_target_tx_head.sv:61 |
| 1 | u_tgt_fifo_clk | m_ospi_tgt_fifo_clock | 1 |  | rtl/m_ospi.sv:1064 |
| 2 | u_tgt_fifo_clk.u_dont_touch_sam_sel_inv | VLSIT_CELL_INV | 1 |  | rtl/m_ospi_tgt_fifo_clock.sv:47 |
| 2 | u_tgt_fifo_clk.u_dont_touch_cs_clk_inv | VLSIT_CELL_CKINV | 1 |  | rtl/m_ospi_tgt_fifo_clock.sv:55 |
| 2 | u_tgt_fifo_clk.u_dont_touch_scan_cs_clk | VLSIT_CELL_CKMUX2 | 1 |  | rtl/m_ospi_tgt_fifo_clock.sv:60 |
| 2 | u_tgt_fifo_clk.u_dont_touch_tgt_head_valid_ff | VLSIT_CELL_DFF_RN | 1 |  | rtl/m_ospi_tgt_fifo_clock.sv:67 |
| 2 | u_tgt_fifo_clk.u_dont_touch_tgt_head_token_ff | VLSIT_CELL_DFF_RN | 1 |  | rtl/m_ospi_tgt_fifo_clock.sv:74 |
| 2 | u_tgt_fifo_clk.u_dont_touch_sclk_inverter | VLSIT_CELL_CKINV | 1 |  | rtl/m_ospi_tgt_fifo_clock.sv:82 |
| 2 | u_tgt_fifo_clk.u_dont_touch_tgt_clk_mux | VLSIT_CELL_CKMUX2 | 1 |  | rtl/m_ospi_tgt_fifo_clock.sv:87 |
| 2 | u_tgt_fifo_clk.u_dont_touch_sam_clk_mux | VLSIT_CELL_CKMUX2 | 1 |  | rtl/m_ospi_tgt_fifo_clock.sv:94 |
| 2 | u_tgt_fifo_clk.u_dont_touch_scan_shift_clk | VLSIT_CELL_CKMUX2 | 1 |  | rtl/m_ospi_tgt_fifo_clock.sv:103 |
| 2 | u_tgt_fifo_clk.u_dont_touch_scan_sample_clk | VLSIT_CELL_CKMUX2 | 1 |  | rtl/m_ospi_tgt_fifo_clock.sv:110 |
| 1 | u_target_engine | m_ospi_target_engine | 1 |  | rtl/m_ospi.sv:1080 |
| 2 | u_target_engine.u_dont_touch_scan_frame_rst | VLSIT_CELL_MUX2 | 1 |  | rtl/m_ospi_target_engine.sv:160 |
| 2 | u_target_engine.u_dont_touch_cs_sync_apb | VLSIT_CELL_SYNC_2FF_SN | 1 |  | rtl/m_ospi_target_engine.sv:341 |
| 2 | u_target_engine.u_dont_touch_partial_sync_apb | VLSIT_CELL_SYNC_2FF_RN | 1 |  | rtl/m_ospi_target_engine.sv:348 |
| 1 | u_pin_mux | m_ospi_pin_mux | 1 |  | rtl/m_ospi.sv:1116 |
| 1 | u_indirect | m_ospi_indirect | 1 |  | rtl/m_ospi.sv:1127 |
| 1 | u_axi_xip | m_ospi_axi_xip | 1 |  | rtl/m_ospi.sv:1176 |
| 1 | u_xip_rsp_pack | m_ospi_xip_rsp_pack | 1 |  | rtl/m_ospi.sv:1266 |
| 1 | u_cdc | m_ospi_cdc | 1 |  | rtl/m_ospi.sv:1286 |
| 2 | u_cdc.u_indirect_cmd_mailbox | m_ospi_mailbox | 1 |  | rtl/m_ospi_cdc.sv:75 |
| 3 | u_cdc.u_indirect_cmd_mailbox.u_dont_touch_req_sync | VLSIT_CELL_SYNC_2FF_RN | 1 |  | rtl/m_ospi_mailbox.sv:60 |
| 3 | u_cdc.u_indirect_cmd_mailbox.u_dont_touch_ack_sync | VLSIT_CELL_SYNC_2FF_RN | 1 |  | rtl/m_ospi_mailbox.sv:67 |
| 2 | u_cdc.u_indirect_rsp_mailbox | m_ospi_mailbox | 1 |  | rtl/m_ospi_cdc.sv:91 |
| 3 | u_cdc.u_indirect_rsp_mailbox.u_dont_touch_req_sync | VLSIT_CELL_SYNC_2FF_RN | 1 |  | rtl/m_ospi_mailbox.sv:60 |
| 3 | u_cdc.u_indirect_rsp_mailbox.u_dont_touch_ack_sync | VLSIT_CELL_SYNC_2FF_RN | 1 |  | rtl/m_ospi_mailbox.sv:67 |
| 2 | u_cdc.u_xip_req_mailbox | m_ospi_mailbox | 1 |  | rtl/m_ospi_cdc.sv:107 |
| 3 | u_cdc.u_xip_req_mailbox.u_dont_touch_req_sync | VLSIT_CELL_SYNC_2FF_RN | 1 |  | rtl/m_ospi_mailbox.sv:60 |
| 3 | u_cdc.u_xip_req_mailbox.u_dont_touch_ack_sync | VLSIT_CELL_SYNC_2FF_RN | 1 |  | rtl/m_ospi_mailbox.sv:67 |
| 2 | u_cdc.u_xip_rsp_fifo | m_ospi_async_fifo | 1 |  | rtl/m_ospi_cdc.sv:123 |
| 3 | u_cdc.u_xip_rsp_fifo.u_afifo_wr | m_vlsit_afifo_wr | 1 |  | rtl/m_ospi_async_fifo.sv:70 |
| 4 | u_cdc.u_xip_rsp_fifo.u_afifo_wr.u_sync_rd_gray | m_vlsit_afifo_sync | 1 |  | rtl/m_vlsit_afifo_wr.sv:236 |
| 5 | u_cdc.u_xip_rsp_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync | m_vlsit_afifo_cell_sync | 4 | for(gen_bit < PARA_AFIFO_SYNC_W) | rtl/m_vlsit_afifo_sync.sv:47 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_wr.u_sync_rd_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 4 | u_cdc.u_xip_rsp_fifo.u_afifo_wr.u_sync_ack | m_vlsit_afifo_sync | 1 |  | rtl/m_vlsit_afifo_wr.sv:248 |
| 5 | u_cdc.u_xip_rsp_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync | m_vlsit_afifo_cell_sync | 1 | for(gen_bit < PARA_AFIFO_SYNC_W) | rtl/m_vlsit_afifo_sync.sv:47 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_wr.u_sync_ack.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 3 | u_cdc.u_xip_rsp_fifo.u_afifo_rd | m_vlsit_afifo_rd | 1 |  | rtl/m_ospi_async_fifo.sv:94 |
| 4 | u_cdc.u_xip_rsp_fifo.u_afifo_rd.u_sync_wr_gray | m_vlsit_afifo_sync | 1 |  | rtl/m_vlsit_afifo_rd.sv:212 |
| 5 | u_cdc.u_xip_rsp_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync | m_vlsit_afifo_cell_sync | 4 | for(gen_bit < PARA_AFIFO_SYNC_W) | rtl/m_vlsit_afifo_sync.sv:47 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_rd.u_sync_wr_gray.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 4 | u_cdc.u_xip_rsp_fifo.u_afifo_rd.u_sync_req | m_vlsit_afifo_sync | 1 |  | rtl/m_vlsit_afifo_rd.sv:224 |
| 5 | u_cdc.u_xip_rsp_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync | m_vlsit_afifo_cell_sync | 1 | for(gen_bit < PARA_AFIFO_SYNC_W) | rtl/m_vlsit_afifo_sync.sv:47 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 6 | u_cdc.u_xip_rsp_fifo.u_afifo_rd.u_sync_req.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 3 | u_cdc.u_xip_rsp_fifo.u_mem | m_ospi_fifo_mem | 1 |  | rtl/m_ospi_async_fifo.sv:116 |
| 3 | u_cdc.u_xip_rsp_fifo.u_level_sync | m_vlsit_afifo_sync | 1 |  | rtl/m_ospi_async_fifo.sv:132 |
| 4 | u_cdc.u_xip_rsp_fifo.u_level_sync.u_vlsit_afifo_cell_sync | m_vlsit_afifo_cell_sync | 5 | for(gen_bit < PARA_AFIFO_SYNC_W) | rtl/m_vlsit_afifo_sync.sv:47 |
| 5 | u_cdc.u_xip_rsp_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 5 | u_cdc.u_xip_rsp_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 5 | u_cdc.u_xip_rsp_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 5 | u_cdc.u_xip_rsp_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 5 | u_cdc.u_xip_rsp_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 5 | u_cdc.u_xip_rsp_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 5 | u_cdc.u_xip_rsp_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 5 | u_cdc.u_xip_rsp_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 5 | u_cdc.u_xip_rsp_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 5 | u_cdc.u_xip_rsp_fifo.u_level_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 3 | u_cdc.u_xip_rsp_fifo.u_rd_full_sync | m_vlsit_afifo_sync | 1 |  | rtl/m_ospi_async_fifo.sv:195 |
| 4 | u_cdc.u_xip_rsp_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync | m_vlsit_afifo_cell_sync | 5 | for(gen_bit < PARA_AFIFO_SYNC_W) | rtl/m_vlsit_afifo_sync.sv:47 |
| 5 | u_cdc.u_xip_rsp_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:61 |
| 5 | u_cdc.u_xip_rsp_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:62 |
| 5 | u_cdc.u_xip_rsp_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_0 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:64 |
| 5 | u_cdc.u_xip_rsp_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_dff_1 | VLSIT_CELL_SYNC_DFF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:65 |
| 5 | u_cdc.u_xip_rsp_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_RN | 1 | if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) if(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_SYNC2) begin : gen_sync2 if (PARA_AFIFO_CELL_RST_VAL == 32'd0) conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:70 |
| 5 | u_cdc.u_xip_rsp_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync2ff | VLSIT_CELL_SYNC_2FF_SN | 1 | conditional (generate) | rtl_lib/m_vlsit_afifo_cell_sync.sv:72 |
| 5 | u_cdc.u_xip_rsp_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_RN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:77 |
| 5 | u_cdc.u_xip_rsp_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync3ff | VLSIT_CELL_SYNC_3FF_SN | 1 | conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:79 |
| 5 | u_cdc.u_xip_rsp_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_RN | 1 | else conditional (generate)| rtl_lib/m_vlsit_afifo_cell_sync.sv:84 |
| 5 | u_cdc.u_xip_rsp_fifo.u_rd_full_sync.u_vlsit_afifo_cell_sync.u_dont_touch_sync4ff | VLSIT_CELL_SYNC_4FF_SN | 1 | else else conditional | rtl_lib/m_vlsit_afifo_cell_sync.sv:86 |
| 1 | u_xip_serial | m_ospi_xip_serial | 1 |  | rtl/m_ospi.sv:1325 |
| 1 | u_arb | m_ospi_arbiter | 1 |  | rtl/m_ospi.sv:1349 |
| 1 | u_ctrl_core | m_ospi_ctrl_core | 1 |  | rtl/m_ospi.sv:1377 |
| 2 | u_ctrl_core.u_controller_engine | m_ospi_controller_engine | 1 |  | rtl/m_ospi_ctrl_core.sv:136 |
| 2 | u_ctrl_core.u_dont_touch_sclk_mux | VLSIT_CELL_CKMUX2 | 1 | if(PARA_SPI_MODE == LPARA_MODE_OSPI) conditional | rtl/m_ospi_ctrl_core.sv:228 |
| 2 | u_ctrl_core.u_ddr_engine | m_ospi_ddr_engine | 1 | if(PARA_SPI_MODE == LPARA_MODE_OSPI) conditional | rtl/m_ospi_ctrl_core.sv:235 |
| 2 | u_ctrl_core.u_dqs_capture | m_ospi_dqs_capture | 1 | if(PARA_SPI_MODE == LPARA_MODE_OSPI) conditional | rtl/m_ospi_ctrl_core.sv:287 |
| 3 | u_ctrl_core.u_dqs_capture.u_wr_ptr_sync | m_ospi_sync_bus | 1 |  | rtl/m_ospi_dqs_capture.sv:108 |
| 4 | u_ctrl_core.u_dqs_capture.u_wr_ptr_sync.u_dont_touch_cfg_sync | VLSIT_CELL_SYNC_2FF_RN | 5 | for(gen_sync_idx < PARA_SYNC_W) | rtl/m_ospi_sync_bus.sv:30 |
| 3 | u_ctrl_core.u_dqs_capture.u_dont_touch_dqs_inv | VLSIT_CELL_CKINV | 1 |  | rtl/m_ospi_dqs_capture.sv:118 |
| 3 | u_ctrl_core.u_dqs_capture.u_dont_touch_scan_dqs_rise | VLSIT_CELL_CKMUX2 | 1 |  | rtl/m_ospi_dqs_capture.sv:123 |
| 3 | u_ctrl_core.u_dqs_capture.u_dont_touch_scan_dqs_fall | VLSIT_CELL_CKMUX2 | 1 |  | rtl/m_ospi_dqs_capture.sv:130 |
| 3 | u_ctrl_core.u_dqs_capture.u_dont_touch_scan_dqs_rst | VLSIT_CELL_MUX2 | 1 |  | rtl/m_ospi_dqs_capture.sv:139 |

| Module | Total instances under the top | Parent modules | Source |
| --- | --- | --- | --- |
| VLSIT_CELL_CKINV | 3 | m_ospi_dqs_capture, m_ospi_tgt_fifo_clock | rtl_cells/VLSIT_CELL_CKINV.sv:16 |
| VLSIT_CELL_CKMUX2 | 8 | m_ospi_ctrl_core, m_ospi_dqs_capture, m_ospi_tgt_fifo_clock | rtl_cells/VLSIT_CELL_CKMUX2.sv:16 |
| VLSIT_CELL_DFF_RN | 2 | m_ospi_tgt_fifo_clock | rtl_cells/VLSIT_CELL_DFF_RN.sv:16 |
| VLSIT_CELL_INV | 1 | m_ospi_tgt_fifo_clock | rtl_cells/VLSIT_CELL_INV.sv:16 |
| VLSIT_CELL_MUX2 | 6 | m_ospi_dqs_capture, m_ospi_reset_sync, m_ospi_target_engine | rtl_cells/VLSIT_CELL_MUX2.sv:16 |
| VLSIT_CELL_SYNC_2FF_RN | 137 | m_ospi_mailbox, m_ospi_sync_bus, m_ospi_target_engine, m_ospi_target_tx_head, m_vlsit_afifo_cell_sync, m_vlsit_rst_sync | rtl_cells/VLSIT_CELL_SYNC_2FF_RN.sv:19 |
| VLSIT_CELL_SYNC_2FF_SN | 111 | m_ospi_target_engine, m_vlsit_afifo_cell_sync | rtl_cells/VLSIT_CELL_SYNC_2FF_SN.sv:19 |
| VLSIT_CELL_SYNC_3FF_RN | 114 | m_vlsit_afifo_cell_sync, m_vlsit_rst_sync | rtl_cells/VLSIT_CELL_SYNC_3FF_RN.sv:19 |
| VLSIT_CELL_SYNC_3FF_SN | 110 | m_vlsit_afifo_cell_sync | rtl_cells/VLSIT_CELL_SYNC_3FF_SN.sv:19 |
| VLSIT_CELL_SYNC_4FF_RN | 114 | m_vlsit_afifo_cell_sync, m_vlsit_rst_sync | rtl_cells/VLSIT_CELL_SYNC_4FF_RN.sv:19 |
| VLSIT_CELL_SYNC_4FF_SN | 110 | m_vlsit_afifo_cell_sync | rtl_cells/VLSIT_CELL_SYNC_4FF_SN.sv:19 |
| VLSIT_CELL_SYNC_DFF_RN | 228 | m_vlsit_afifo_cell_sync, m_vlsit_rst_sync | rtl_cells/VLSIT_CELL_SYNC_DFF_RN.sv:18 |
| VLSIT_CELL_SYNC_DFF_SN | 220 | m_vlsit_afifo_cell_sync | rtl_cells/VLSIT_CELL_SYNC_DFF_SN.sv:18 |
| VLSIT_CELL_TIEH | 6 | m_vlsit_rst_sync, m_vlsit_tie | rtl_cells/VLSIT_CELL_TIEH.sv:16 |
| VLSIT_CELL_TIEL | 2 | m_vlsit_tie | rtl_cells/VLSIT_CELL_TIEL.sv:16 |
| m_ospi_apb_decode | 1 | m_ospi | rtl/m_ospi_apb_decode.sv:12 |
| m_ospi_arbiter | 1 | m_ospi | rtl/m_ospi_arbiter.sv:14 |
| m_ospi_async_fifo | 5 | m_ospi, m_ospi_cdc | rtl/m_ospi_async_fifo.sv:12 |
| m_ospi_axi_xip | 1 | m_ospi | rtl/m_ospi_axi_xip.sv:12 |
| m_ospi_cdc | 1 | m_ospi | rtl/m_ospi_cdc.sv:12 |
| m_ospi_controller_engine | 1 | m_ospi_ctrl_core | rtl/m_ospi_controller_engine.sv:20 |
| m_ospi_ctrl_core | 1 | m_ospi | rtl/m_ospi_ctrl_core.sv:16 |
| m_ospi_ddr_engine | 1 | m_ospi_ctrl_core | rtl/m_ospi_ddr_engine.sv:19 |
| m_ospi_dqs_capture | 1 | m_ospi_ctrl_core | rtl/m_ospi_dqs_capture.sv:18 |
| m_ospi_event_sync | 1 | m_ospi | rtl/m_ospi_event_sync.sv:11 |
| m_ospi_fifo_mem | 5 | m_ospi_async_fifo | rtl/m_ospi_fifo_mem.sv:13 |
| m_ospi_indirect | 1 | m_ospi | rtl/m_ospi_indirect.sv:12 |
| m_ospi_mailbox | 5 | m_ospi, m_ospi_cdc | rtl/m_ospi_mailbox.sv:12 |
| m_ospi_pin_mux | 1 | m_ospi | rtl/m_ospi_pin_mux.sv:12 |
| m_ospi_reset_sync | 1 | m_ospi | rtl/m_ospi_reset_sync.sv:13 |
| m_ospi_sync_bus | 6 | m_ospi, m_ospi_dqs_capture | rtl/m_ospi_sync_bus.sv:12 |
| m_ospi_target_engine | 1 | m_ospi | rtl/m_ospi_target_engine.sv:12 |
| m_ospi_target_tx_head | 1 | m_ospi | rtl/m_ospi_target_tx_head.sv:12 |
| m_ospi_tgt_fifo_clock | 1 | m_ospi | rtl/m_ospi_tgt_fifo_clock.sv:15 |
| m_ospi_xip_rsp_pack | 1 | m_ospi | rtl/m_ospi_xip_rsp_pack.sv:12 |
| m_ospi_xip_serial | 1 | m_ospi | rtl/m_ospi_xip_serial.sv:12 |
| m_vlsit_afifo_cell_sync | 110 | m_vlsit_afifo_sync, m_vlsit_csr_sync, m_vlsit_event_sync | rtl_lib/m_vlsit_afifo_cell_sync.sv:25 |
| m_vlsit_afifo_rd | 5 | m_ospi_async_fifo | rtl/m_vlsit_afifo_rd.sv:22 |
| m_vlsit_afifo_sync | 30 | m_ospi_async_fifo, m_vlsit_afifo_rd, m_vlsit_afifo_wr | rtl/m_vlsit_afifo_sync.sv:17 |
| m_vlsit_afifo_wr | 5 | m_ospi_async_fifo | rtl/m_vlsit_afifo_wr.sv:21 |
| m_vlsit_csr_ospi | 1 | m_ospi | rtl/csr/m_vlsit_csr_ospi.sv:15 |
| m_vlsit_csr_sync | 4 | m_vlsit_csr_ospi | rtl/csr/m_vlsit_csr_sync.sv:17 |
| m_vlsit_event_sync | 1 | m_ospi_event_sync | rtl_lib/m_vlsit_event_sync.sv:14 |
| m_vlsit_rst_sync | 4 | m_ospi_reset_sync | rtl_lib/m_vlsit_rst_sync.sv:23 |
| m_vlsit_tie | 2 | m_ospi | rtl_lib/m_vlsit_tie.sv:17 |

Modules not reachable from the top: VLSIT_CELL_AND2, VLSIT_CELL_AND3, VLSIT_CELL_AND4, VLSIT_CELL_AO21, VLSIT_CELL_AO22, VLSIT_CELL_AOI21, VLSIT_CELL_AOI211, VLSIT_CELL_AOI22, VLSIT_CELL_BUF, VLSIT_CELL_CKAND2, VLSIT_CELL_CKBUF, VLSIT_CELL_DFF, VLSIT_CELL_DFFE, VLSIT_CELL_DFFE_RN, VLSIT_CELL_DFFN, VLSIT_CELL_DFFN_RN, VLSIT_CELL_DFF_RSN, VLSIT_CELL_DFF_SN, VLSIT_CELL_FA, VLSIT_CELL_HA, VLSIT_CELL_ICG, VLSIT_CELL_LAT_H, VLSIT_CELL_LAT_L, VLSIT_CELL_MUX4, VLSIT_CELL_MUXI2, VLSIT_CELL_NAND2, VLSIT_CELL_NAND3, VLSIT_CELL_NAND4, VLSIT_CELL_NOR2, VLSIT_CELL_NOR3, VLSIT_CELL_NOR4, VLSIT_CELL_OA21, VLSIT_CELL_OA22, VLSIT_CELL_OAI21, VLSIT_CELL_OAI211, VLSIT_CELL_OAI22, VLSIT_CELL_OR2, VLSIT_CELL_OR3, VLSIT_CELL_OR4, VLSIT_CELL_SDFF, VLSIT_CELL_SDFF_RN, VLSIT_CELL_SRAM_1W1R, VLSIT_CELL_XNOR2, VLSIT_CELL_XNOR3, VLSIT_CELL_XOR2, VLSIT_CELL_XOR3, m_vlsit_afifo_mem, m_vlsit_afifo_ram_macro, m_vlsit_afifo_top, m_vlsit_clk_inv, m_vlsit_icg, m_vlsit_rst_sync_scan, m_vlsit_sfifo_ram_macro

Unresolved or unreachable modules: none unresolved. Shared library files that the IP does not use are not listed.

## 3. Block diagrams
### 3.1 TOP block diagram: `m_ospi`
![TOP block diagram of m_ospi](rtl_ip_report_figures/top_m_ospi.svg)

Source: `rtl_ip_report_figures/top_m_ospi.drawio` (draw.io, VLSIT library, generated by `vlsit_rtl_ip_scan.py drawio`); content: blocks only; 99 connections are in the functional and interface tables; layout check: RESULT: PASS.

### 3.2 Level 1 block diagrams
#### Level 1 block diagram: `m_ospi_async_fifo`

![Level 1 block diagram of m_ospi_async_fifo](rtl_ip_report_figures/l1_m_ospi_async_fifo.svg)

Source: `rtl_ip_report_figures/l1_m_ospi_async_fifo.drawio` (draw.io, VLSIT library, generated by `vlsit_rtl_ip_scan.py drawio`); content: full; layout check: RESULT: PASS.

#### Level 1 block diagram: `m_ospi_cdc`

![Level 1 block diagram of m_ospi_cdc](rtl_ip_report_figures/l1_m_ospi_cdc.svg)

Source: `rtl_ip_report_figures/l1_m_ospi_cdc.drawio` (draw.io, VLSIT library, generated by `vlsit_rtl_ip_scan.py drawio`); content: full; layout check: RESULT: PASS.

#### Level 1 block diagram: `m_ospi_ctrl_core`

![Level 1 block diagram of m_ospi_ctrl_core](rtl_ip_report_figures/l1_m_ospi_ctrl_core.svg)

Source: `rtl_ip_report_figures/l1_m_ospi_ctrl_core.drawio` (draw.io, VLSIT library, generated by `vlsit_rtl_ip_scan.py drawio`); content: all arrows; net names are in the interface tables; layout check: RESULT: PASS.

#### Level 1 block diagram: `m_ospi_event_sync`

![Level 1 block diagram of m_ospi_event_sync](rtl_ip_report_figures/l1_m_ospi_event_sync.svg)

Source: `rtl_ip_report_figures/l1_m_ospi_event_sync.drawio` (draw.io, VLSIT library, generated by `vlsit_rtl_ip_scan.py drawio`); content: full; layout check: RESULT: PASS.

#### Level 1 block diagram: `m_ospi_mailbox`

![Level 1 block diagram of m_ospi_mailbox](rtl_ip_report_figures/l1_m_ospi_mailbox.svg)

Source: `rtl_ip_report_figures/l1_m_ospi_mailbox.drawio` (draw.io, VLSIT library, generated by `vlsit_rtl_ip_scan.py drawio`); content: full; layout check: RESULT: PASS.

#### Level 1 block diagram: `m_ospi_reset_sync`

![Level 1 block diagram of m_ospi_reset_sync](rtl_ip_report_figures/l1_m_ospi_reset_sync.svg)

Source: `rtl_ip_report_figures/l1_m_ospi_reset_sync.drawio` (draw.io, VLSIT library, generated by `vlsit_rtl_ip_scan.py drawio`); content: sibling links only; port connections are in the interface tables; layout check: RESULT: PASS.

#### Level 1 block diagram: `m_ospi_sync_bus`

![Level 1 block diagram of m_ospi_sync_bus](rtl_ip_report_figures/l1_m_ospi_sync_bus.svg)

Source: `rtl_ip_report_figures/l1_m_ospi_sync_bus.drawio` (draw.io, VLSIT library, generated by `vlsit_rtl_ip_scan.py drawio`); content: full; layout check: RESULT: PASS.

#### Level 1 block diagram: `m_ospi_target_engine`

![Level 1 block diagram of m_ospi_target_engine](rtl_ip_report_figures/l1_m_ospi_target_engine.svg)

Source: `rtl_ip_report_figures/l1_m_ospi_target_engine.drawio` (draw.io, VLSIT library, generated by `vlsit_rtl_ip_scan.py drawio`); content: full; layout check: RESULT: PASS.

#### Level 1 block diagram: `m_ospi_target_tx_head`

![Level 1 block diagram of m_ospi_target_tx_head](rtl_ip_report_figures/l1_m_ospi_target_tx_head.svg)

Source: `rtl_ip_report_figures/l1_m_ospi_target_tx_head.drawio` (draw.io, VLSIT library, generated by `vlsit_rtl_ip_scan.py drawio`); content: full; layout check: RESULT: PASS.

#### Level 1 block diagram: `m_ospi_tgt_fifo_clock`

![Level 1 block diagram of m_ospi_tgt_fifo_clock](rtl_ip_report_figures/l1_m_ospi_tgt_fifo_clock.svg)

Source: `rtl_ip_report_figures/l1_m_ospi_tgt_fifo_clock.drawio` (draw.io, VLSIT library, generated by `vlsit_rtl_ip_scan.py drawio`); content: sibling links only; port connections are in the interface tables; layout check: RESULT: PASS.

#### Level 1 block diagram: `m_vlsit_csr_ospi`

![Level 1 block diagram of m_vlsit_csr_ospi](rtl_ip_report_figures/l1_m_vlsit_csr_ospi.svg)

Source: `rtl_ip_report_figures/l1_m_vlsit_csr_ospi.drawio` (draw.io, VLSIT library, generated by `vlsit_rtl_ip_scan.py drawio`); content: full; layout check: RESULT: PASS.

#### Level 1 block diagram: `m_vlsit_tie`

![Level 1 block diagram of m_vlsit_tie](rtl_ip_report_figures/l1_m_vlsit_tie.svg)

Source: `rtl_ip_report_figures/l1_m_vlsit_tie.drawio` (draw.io, VLSIT library, generated by `vlsit_rtl_ip_scan.py drawio`); content: full; layout check: RESULT: PASS.

### 3.3 Level 2 block diagrams
#### Level 2 block diagram: `m_vlsit_afifo_rd`

![Level 2 block diagram of m_vlsit_afifo_rd](rtl_ip_report_figures/l2_m_vlsit_afifo_rd.svg)

Source: `rtl_ip_report_figures/l2_m_vlsit_afifo_rd.drawio` (draw.io, VLSIT library, generated by `vlsit_rtl_ip_scan.py drawio`); content: full; layout check: RESULT: PASS.

#### Level 2 block diagram: `m_vlsit_afifo_sync`

![Level 2 block diagram of m_vlsit_afifo_sync](rtl_ip_report_figures/l2_m_vlsit_afifo_sync.svg)

Source: `rtl_ip_report_figures/l2_m_vlsit_afifo_sync.drawio` (draw.io, VLSIT library, generated by `vlsit_rtl_ip_scan.py drawio`); content: full; layout check: RESULT: PASS.

#### Level 2 block diagram: `m_vlsit_afifo_wr`

![Level 2 block diagram of m_vlsit_afifo_wr](rtl_ip_report_figures/l2_m_vlsit_afifo_wr.svg)

Source: `rtl_ip_report_figures/l2_m_vlsit_afifo_wr.drawio` (draw.io, VLSIT library, generated by `vlsit_rtl_ip_scan.py drawio`); content: full; layout check: RESULT: PASS.

#### Level 2 block diagram: `m_ospi_dqs_capture`

![Level 2 block diagram of m_ospi_dqs_capture](rtl_ip_report_figures/l2_m_ospi_dqs_capture.svg)

Source: `rtl_ip_report_figures/l2_m_ospi_dqs_capture.drawio` (draw.io, VLSIT library, generated by `vlsit_rtl_ip_scan.py drawio`); content: full; layout check: RESULT: PASS.

#### Level 2 block diagram: `m_vlsit_event_sync`

![Level 2 block diagram of m_vlsit_event_sync](rtl_ip_report_figures/l2_m_vlsit_event_sync.svg)

Source: `rtl_ip_report_figures/l2_m_vlsit_event_sync.drawio` (draw.io, VLSIT library, generated by `vlsit_rtl_ip_scan.py drawio`); content: full; layout check: RESULT: PASS.

#### Level 2 block diagram: `m_vlsit_rst_sync`

![Level 2 block diagram of m_vlsit_rst_sync](rtl_ip_report_figures/l2_m_vlsit_rst_sync.svg)

Source: `rtl_ip_report_figures/l2_m_vlsit_rst_sync.drawio` (draw.io, VLSIT library, generated by `vlsit_rtl_ip_scan.py drawio`); content: full; layout check: RESULT: PASS.

#### Level 2 block diagram: `m_vlsit_csr_sync`

![Level 2 block diagram of m_vlsit_csr_sync](rtl_ip_report_figures/l2_m_vlsit_csr_sync.svg)

Source: `rtl_ip_report_figures/l2_m_vlsit_csr_sync.drawio` (draw.io, VLSIT library, generated by `vlsit_rtl_ip_scan.py drawio`); content: full; layout check: RESULT: PASS.

Leaf modules without children: m_ospi_apb_decode, m_ospi_arbiter, m_ospi_axi_xip, m_ospi_indirect, m_ospi_pin_mux, m_ospi_xip_rsp_pack, m_ospi_xip_serial, m_ospi_fifo_mem, VLSIT_CELL_CKMUX2, m_ospi_controller_engine, m_ospi_ddr_engine, VLSIT_CELL_SYNC_2FF_RN, VLSIT_CELL_MUX2, VLSIT_CELL_SYNC_2FF_SN, VLSIT_CELL_CKINV, VLSIT_CELL_DFF_RN, VLSIT_CELL_INV, VLSIT_CELL_TIEH, VLSIT_CELL_TIEL

### 3.4 draw.io diagram
Not produced: the specification already has the architecture diagram, and it is updated with the new blocks after approval.

## 4. Functional analysis by instance
| Instance (path) | Module | Role in the IP | Receives from | Sends to | Behavior across the interface | Evidence |
|---|---|---|---|---|---|---|
| `u_apb_decode` | `m_ospi_apb_decode` | Splits the APB space into CSR, TX, RX and target head windows | APB pins; `u_csr_ospi` answer; FIFO flags | `u_csr_ospi`; FIFO strobes | one transfer at a time in `i_clk_apb` | `rtl/m_ospi.sv:765` |
| `u_csr_ospi` | `m_vlsit_csr_ospi` | Holds every register | `u_apb_decode`; status and interrupt events | configuration to `u_cfg_mailbox_axi`, `u_ctrl_mailbox_serial`, `u_indirect` | generated; synchronous APB | `rtl/m_ospi.sv:841` |
| `u_indirect` | `m_ospi_indirect` | Starts one indirect command and reports its end | `u_csr_ospi` fields; engine result | `u_cdc` command mailbox; CSR busy and done | two clocks: APB command side and serial response side | `rtl/m_ospi.sv:1127` |
| `u_cfg_mailbox_axi` | `m_ospi_mailbox` | Copies the XIP profile to the AXI clock | `w_cfg_csr_bus` | `u_axi_xip` | toggle handshake; sent when the bundle changes | `rtl/m_ospi.sv:630` |
| `u_ctrl_mailbox_serial` | `m_ospi_mailbox` | Copies enable, role and idle polarity to the serial clock | CSR | `u_arb`, `u_ctrl_core` | a command waits until this mailbox is idle | `rtl/m_ospi.sv:677` |
| `u_axi_xip` | `m_ospi_axi_xip` | Checks an AXI read and turns it into one flash read; refuses writes | AXI pins; `u_xip_rsp_pack` | `u_cdc` XIP mailbox | one burst at a time; bad requests answered SLVERR | `rtl/m_ospi.sv:1183` |
| `u_xip_rsp_pack` | `m_ospi_xip_rsp_pack` | Packs FIFO words into AXI beats | XIP response FIFO | `u_axi_xip` | an error word turns the rest of the burst into SLVERR | `rtl/m_ospi.sv:1268` |
| `u_cdc` | `m_ospi_cdc` | Holds three mailboxes and the XIP response FIFO | `u_indirect`, `u_axi_xip`, `u_xip_serial` | the same blocks in the other clock | all command crossings | `rtl/m_ospi.sv:1290` |
| `u_xip_serial` | `m_ospi_xip_serial` | Counts burst bytes and writes response words | `u_cdc`; engine RX words | `u_arb`; XIP response FIFO | stalls SCLK when the FIFO is almost full; marks a short read | `rtl/m_ospi.sv:1328` |
| `u_arb` | `m_ospi_arbiter` | Selects XIP or indirect command, round robin | `u_xip_serial`; indirect mailbox | `u_ctrl_core` | holds the command; flushes it when the controller is off | `rtl/m_ospi.sv:1351` |
| `u_ctrl_core` | `m_ospi_ctrl_core` | Sends each command to the SDR or the DDR engine and merges the pads | `u_arb`; controller FIFOs; pads | `u_pin_mux`; controller FIFOs; events | a command starts only when both engines are idle | `rtl/m_ospi.sv:1380` |
| `u_ctrl_core.u_controller_engine` | `m_ospi_controller_engine` | Runs single data rate frames on 1, 2, 4 or 8 lanes | `u_ctrl_core`; pads | pads; RX words | samples the pads in `i_clk_serial` | `rtl/m_ospi_ctrl_core.sv:139` |
| `u_ctrl_core.gen_ddr.u_ddr_engine` | `m_ospi_ddr_engine` | Runs 8D-8D-8D frames | `u_dqs_capture` pairs | pads; RX words | credit limits outstanding pairs; DQS timeout | `rtl/m_ospi_ctrl_core.sv:237` |
| `u_ctrl_core.gen_ddr.u_dqs_capture` | `m_ospi_dqs_capture` | Captures byte pairs with the data strobe | `i_spi_dqs`, `i_spi_io_i` | `u_ddr_engine` | Gray pointer from the strobe clock to `i_clk_serial` | `rtl/m_ospi_ctrl_core.sv:287` |
| `u_ctrl_tx_fifo` | `m_ospi_async_fifo` | Carries program data to the engine | `u_apb_decode` strobes | `u_ctrl_core` | APB to serial clock; show-ahead read | `rtl/m_ospi.sv:936` |
| `u_ctrl_rx_fifo` | `m_ospi_async_fifo` | Carries indirect read data to software | `u_ctrl_core` | `u_apb_decode` | serial to APB clock | `rtl/m_ospi.sv:956` |
| `u_pin_mux` | `m_ospi_pin_mux` | Selects controller or target pads | `u_ctrl_core`, `u_target_engine` | serial pads | selected by a quasi-static role flop | `rtl/m_ospi.sv:1116` |
| `u_target_engine` | `m_ospi_target_engine` | SPI target role | external SCLK and CS | target FIFOs; events | outside the safety scope (AOU-02) | `rtl/m_ospi.sv:1080` |
| `u_rst_sync` | `m_ospi_reset_sync` | Synchronizes the release of each reset | reset pins | all blocks | scan mux behind each synchronizer | `rtl/m_ospi.sv:598` |

## 5. Module interfaces and signals
The function of a port is the comment of its port group in the source.

### 5.1 `m_ospi`
Source: `rtl/m_ospi.sv:14`

| Parameter | Default | Kind |
| --- | --- | --- |
| `PARA_SPI_MODE` | `32'd2` | parameter |
| `PARA_AXI_ADDR_W` | `32'd32` | parameter |
| `PARA_AXI_DATA_W` | `32'd32` | parameter |
| `PARA_AXI_ID_W` | `32'd1` | parameter |
| `PARA_AXI_MAX_BURST` | `32'd16` | parameter |
| `PARA_XIP_BASE_ADDR` | `32'd0` | parameter |
| `PARA_XIP_SIZE_BYTES` | `32'd0` | parameter |
| `PARA_NUM_CS` | `32'd1` | parameter |
| `PARA_FIFO_DEPTH` | `32'd16` | parameter |
| `LPARA_MODE_SPI` | `32'd0` | parameter |
| `LPARA_MODE_QSPI` | `32'd1` | parameter |
| `LPARA_MODE_OSPI` | `32'd2` | parameter |
| `LPARA_IO_W` | `(PARA_SPI_MODE == LPARA_MODE_SPI) ? 32'd2 : (PARA_SPI_MODE == LPARA_MODE_QSPI) ? 32'd4 : 32'd8` | parameter |
| `LPARA_DATA_LANES` | `(PARA_SPI_MODE == LPARA_MODE_SPI) ? 32'd1 : LPARA_IO_W` | parameter |
| `LPARA_DDR_EN` | `{31'd0, PARA_SPI_MODE == LPARA_MODE_OSPI}` | parameter |
| `LPARA_XIP_LEN_W` | `32'd8` | parameter |
| `LPARA_XIP_SIZE_W` | `32'd3` | parameter |
| `LPARA_CMD_DATA_W` | `32'd147` | parameter |
| `LPARA_XIP_REQ_DATA_W` | `LPARA_CMD_DATA_W + PARA_AXI_ADDR_W + LPARA_XIP_LEN_W + LPARA_XIP_SIZE_W + PARA_AXI_ID_W` | parameter |
| `LPARA_CFG_AXI_W` | `32'd95` | parameter |
| `LPARA_CTRL_CFG_W` | `32'd3` | parameter |
| `LPARA_CTRL_EVENT_W` | `32'd3` | parameter |
| `LPARA_TGT_ERR_W` | `32'd2` | parameter |
| `LPARA_WORD_LEN_M1_MIN` | `32'd3` | parameter |
| `LPARA_WORD_LEN_M1_MAX` | `32'd31` | parameter |
| `LPARA_FIFO_DATA_W` | `32'd32` | parameter |
| `LPARA_ERR_CODE_CMD` | `32'd1` | parameter |
| `LPARA_ERR_CODE_TX` | `32'd2` | parameter |
| `LPARA_ERR_CODE_RX` | `32'd3` | parameter |
| `LPARA_ID_CODE` | `32'h4F53` | parameter |
| `LPARA_VER_MAJOR` | `32'd1` | parameter |
| `LPARA_VER_MINOR` | `32'd0` | parameter |

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `i_clk_apb` | input | 1 | wire | APB, AXI, controller, and target clocks/resets | 83 |
| `i_rst_n_apb` | input | 1 | wire | APB, AXI, controller, and target clocks/resets | 84 |
| `i_clk_axi` | input | 1 | wire | APB, AXI, controller, and target clocks/resets | 85 |
| `i_rst_n_axi` | input | 1 | wire | APB, AXI, controller, and target clocks/resets | 86 |
| `i_clk_serial` | input | 1 | wire | APB, AXI, controller, and target clocks/resets | 87 |
| `i_rst_n_serial` | input | 1 | wire | APB, AXI, controller, and target clocks/resets | 88 |
| `i_scan_mode` | input | 1 | wire | Scan test controls: tie i_scan_mode to 0 in functional use (BUG-043) | 91 |
| `i_clk_scan` | input | 1 | wire | Scan test controls: tie i_scan_mode to 0 in functional use (BUG-043) | 92 |
| `i_rst_n_scan` | input | 1 | wire | Scan test controls: tie i_scan_mode to 0 in functional use (BUG-043) | 93 |
| `i_apb_psel` | input | 1 | wire | APB4 CSR and data-window subordinate interface | 96 |
| `i_apb_penable` | input | 1 | wire | APB4 CSR and data-window subordinate interface | 97 |
| `i_apb_pwrite` | input | 1 | wire | APB4 CSR and data-window subordinate interface | 98 |
| `i_apb_paddr` | input | [15:0] | wire | APB4 CSR and data-window subordinate interface | 99 |
| `i_apb_pwdata` | input | [31:0] | wire | APB4 CSR and data-window subordinate interface | 100 |
| `i_apb_pstrb` | input | [3:0] | wire | APB4 CSR and data-window subordinate interface | 101 |
| `i_apb_pprot` | input | [2:0] | wire | APB4 CSR and data-window subordinate interface | 102 |
| `o_apb_pready` | output | 1 | logic | APB4 CSR and data-window subordinate interface | 103 |
| `o_apb_prdata` | output | [31:0] | logic | APB4 CSR and data-window subordinate interface | 104 |
| `o_apb_pslverr` | output | 1 | logic | APB4 CSR and data-window subordinate interface | 105 |
| `i_axi_awaddr` | input | [PARA_AXI_ADDR_W-1:0] | wire | AXI4 XIP write-address channel | 108 |
| `i_axi_awid` | input | [PARA_AXI_ID_W-1:0] | wire | AXI4 XIP write-address channel | 109 |
| `i_axi_awlen` | input | [7:0] | wire | AXI4 XIP write-address channel | 110 |
| `i_axi_awsize` | input | [2:0] | wire | AXI4 XIP write-address channel | 111 |
| `i_axi_awburst` | input | [1:0] | wire | AXI4 XIP write-address channel | 112 |
| `i_axi_awlock` | input | 1 | wire | AXI4 XIP write-address channel | 113 |
| `i_axi_awcache` | input | [3:0] | wire | AXI4 XIP write-address channel | 114 |
| `i_axi_awprot` | input | [2:0] | wire | AXI4 XIP write-address channel | 115 |
| `i_axi_awqos` | input | [3:0] | wire | AXI4 XIP write-address channel | 116 |
| `i_axi_awregion` | input | [3:0] | wire | AXI4 XIP write-address channel | 117 |
| `i_axi_awvalid` | input | 1 | wire | AXI4 XIP write-address channel | 118 |
| `o_axi_awready` | output | 1 | logic | AXI4 XIP write-address channel | 119 |
| `i_axi_wdata` | input | [PARA_AXI_DATA_W-1:0] | wire | AXI4 XIP write-data and response channels | 122 |
| `i_axi_wstrb` | input | [PARA_AXI_DATA_W/8-1:0] | wire | AXI4 XIP write-data and response channels | 123 |
| `i_axi_wlast` | input | 1 | wire | AXI4 XIP write-data and response channels | 124 |
| `i_axi_wvalid` | input | 1 | wire | AXI4 XIP write-data and response channels | 125 |
| `o_axi_wready` | output | 1 | logic | AXI4 XIP write-data and response channels | 126 |
| `o_axi_bid` | output | [PARA_AXI_ID_W-1:0] | logic | AXI4 XIP write-data and response channels | 127 |
| `o_axi_bresp` | output | [1:0] | logic | AXI4 XIP write-data and response channels | 128 |
| `o_axi_bvalid` | output | 1 | logic | AXI4 XIP write-data and response channels | 129 |
| `i_axi_bready` | input | 1 | wire | AXI4 XIP write-data and response channels | 130 |
| `i_axi_araddr` | input | [PARA_AXI_ADDR_W-1:0] | wire | AXI4 XIP read-address channel | 133 |
| `i_axi_arid` | input | [PARA_AXI_ID_W-1:0] | wire | AXI4 XIP read-address channel | 134 |
| `i_axi_arlen` | input | [7:0] | wire | AXI4 XIP read-address channel | 135 |
| `i_axi_arsize` | input | [2:0] | wire | AXI4 XIP read-address channel | 136 |
| `i_axi_arburst` | input | [1:0] | wire | AXI4 XIP read-address channel | 137 |
| `i_axi_arlock` | input | 1 | wire | AXI4 XIP read-address channel | 138 |
| `i_axi_arcache` | input | [3:0] | wire | AXI4 XIP read-address channel | 139 |
| `i_axi_arprot` | input | [2:0] | wire | AXI4 XIP read-address channel | 140 |
| `i_axi_arqos` | input | [3:0] | wire | AXI4 XIP read-address channel | 141 |
| `i_axi_arregion` | input | [3:0] | wire | AXI4 XIP read-address channel | 142 |
| `i_axi_arvalid` | input | 1 | wire | AXI4 XIP read-address channel | 143 |
| `o_axi_arready` | output | 1 | logic | AXI4 XIP read-address channel | 144 |
| `o_axi_rid` | output | [PARA_AXI_ID_W-1:0] | logic | AXI4 XIP read-response channel | 147 |
| `o_axi_rdata` | output | [PARA_AXI_DATA_W-1:0] | logic | AXI4 XIP read-response channel | 148 |
| `o_axi_rresp` | output | [1:0] | logic | AXI4 XIP read-response channel | 149 |
| `o_axi_rlast` | output | 1 | logic | AXI4 XIP read-response channel | 150 |
| `o_axi_rvalid` | output | 1 | logic | AXI4 XIP read-response channel | 151 |
| `i_axi_rready` | input | 1 | wire | AXI4 XIP read-response channel | 152 |
| `o_clk_spi_ctrl` | output | 1 | logic | Controller and target SPI pins | 155 |
| `i_clk_spi_tgt` | input | 1 | wire | Controller and target SPI pins | 156 |
| `i_spi_cs_tgt_n` | input | 1 | wire | Controller and target SPI pins | 157 |
| `i_spi_io_i` | input | [LPARA_IO_W-1:0] | wire | Controller and target SPI pins | 158 |
| `o_spi_io_o` | output | [LPARA_IO_W-1:0] | logic | Controller and target SPI pins | 159 |
| `o_spi_io_oe` | output | [LPARA_IO_W-1:0] | logic | Controller and target SPI pins | 160 |
| `o_spi_cs_ctrl_n` | output | [PARA_NUM_CS-1:0] | logic | Controller and target SPI pins | 161 |
| `i_spi_dqs` | input | 1 | wire | Octal DDR read data strobe, centred in the data eye by the SoC; not used below mode 2 | 164 |
| `o_int_ospi` | output | 1 | logic | Combined enabled interrupt output | 167 |

### 5.2 `VLSIT_CELL_CKINV`
Source: `rtl_cells/VLSIT_CELL_CKINV.sv:16`

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `I` | input | 1 | wire | input | 18 |
| `ZN` | output | 1 | logic | inverted output | 19 |

### 5.3 `VLSIT_CELL_CKMUX2`
Source: `rtl_cells/VLSIT_CELL_CKMUX2.sv:16`

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `I0` | input | 1 | wire | input for S = 0 | 18 |
| `I1` | input | 1 | wire | input for S = 1 | 19 |
| `S` | input | 1 | wire | select | 20 |
| `Z` | output | 1 | logic | output | 21 |

### 5.4 `VLSIT_CELL_DFF_RN`
Source: `rtl_cells/VLSIT_CELL_DFF_RN.sv:16`

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `CK` | input | 1 | wire | clock | 18 |
| `RN` | input | 1 | wire | active-low asynchronous reset | 19 |
| `D` | input | 1 | wire | data input | 22 |
| `Q` | output | 1 | logic | data output | 23 |

### 5.5 `VLSIT_CELL_INV`
Source: `rtl_cells/VLSIT_CELL_INV.sv:16`

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `I` | input | 1 | wire | input | 18 |
| `ZN` | output | 1 | logic | inverted output | 19 |

### 5.6 `VLSIT_CELL_MUX2`
Source: `rtl_cells/VLSIT_CELL_MUX2.sv:16`

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `I0` | input | 1 | wire | input for S = 0 | 18 |
| `I1` | input | 1 | wire | input for S = 1 | 19 |
| `S` | input | 1 | wire | select | 20 |
| `Z` | output | 1 | logic | output | 21 |

### 5.7 `VLSIT_CELL_SYNC_2FF_RN`
Source: `rtl_cells/VLSIT_CELL_SYNC_2FF_RN.sv:19`

| Parameter | Default | Kind |
| --- | --- | --- |
| `LPARA_CELL_STAGE` | `2` | parameter |

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `CK` | input | 1 | wire | clock | 23 |
| `RN` | input | 1 | wire | active-low asynchronous reset | 24 |
| `D` | input | 1 | wire | data input | 27 |
| `Q` | output | 1 | logic | data output | 28 |

### 5.8 `VLSIT_CELL_SYNC_2FF_SN`
Source: `rtl_cells/VLSIT_CELL_SYNC_2FF_SN.sv:19`

| Parameter | Default | Kind |
| --- | --- | --- |
| `LPARA_CELL_STAGE` | `2` | parameter |

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `CK` | input | 1 | wire | clock | 23 |
| `SN` | input | 1 | wire | active-low asynchronous set | 24 |
| `D` | input | 1 | wire | data input | 27 |
| `Q` | output | 1 | logic | data output | 28 |

### 5.9 `VLSIT_CELL_SYNC_3FF_RN`
Source: `rtl_cells/VLSIT_CELL_SYNC_3FF_RN.sv:19`

| Parameter | Default | Kind |
| --- | --- | --- |
| `LPARA_CELL_STAGE` | `3` | parameter |

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `CK` | input | 1 | wire | clock | 23 |
| `RN` | input | 1 | wire | active-low asynchronous reset | 24 |
| `D` | input | 1 | wire | data input | 27 |
| `Q` | output | 1 | logic | data output | 28 |

### 5.10 `VLSIT_CELL_SYNC_3FF_SN`
Source: `rtl_cells/VLSIT_CELL_SYNC_3FF_SN.sv:19`

| Parameter | Default | Kind |
| --- | --- | --- |
| `LPARA_CELL_STAGE` | `3` | parameter |

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `CK` | input | 1 | wire | clock | 23 |
| `SN` | input | 1 | wire | active-low asynchronous set | 24 |
| `D` | input | 1 | wire | data input | 27 |
| `Q` | output | 1 | logic | data output | 28 |

### 5.11 `VLSIT_CELL_SYNC_4FF_RN`
Source: `rtl_cells/VLSIT_CELL_SYNC_4FF_RN.sv:19`

| Parameter | Default | Kind |
| --- | --- | --- |
| `LPARA_CELL_STAGE` | `4` | parameter |

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `CK` | input | 1 | wire | clock | 23 |
| `RN` | input | 1 | wire | active-low asynchronous reset | 24 |
| `D` | input | 1 | wire | data input | 27 |
| `Q` | output | 1 | logic | data output | 28 |

### 5.12 `VLSIT_CELL_SYNC_4FF_SN`
Source: `rtl_cells/VLSIT_CELL_SYNC_4FF_SN.sv:19`

| Parameter | Default | Kind |
| --- | --- | --- |
| `LPARA_CELL_STAGE` | `4` | parameter |

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `CK` | input | 1 | wire | clock | 23 |
| `SN` | input | 1 | wire | active-low asynchronous set | 24 |
| `D` | input | 1 | wire | data input | 27 |
| `Q` | output | 1 | logic | data output | 28 |

### 5.13 `VLSIT_CELL_SYNC_DFF_RN`
Source: `rtl_cells/VLSIT_CELL_SYNC_DFF_RN.sv:18`

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `CK` | input | 1 | wire | clock | 20 |
| `RN` | input | 1 | wire | active-low asynchronous reset | 21 |
| `D` | input | 1 | wire | data input | 24 |
| `Q` | output | 1 | logic | data output | 25 |

### 5.14 `VLSIT_CELL_SYNC_DFF_SN`
Source: `rtl_cells/VLSIT_CELL_SYNC_DFF_SN.sv:18`

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `CK` | input | 1 | wire | clock | 20 |
| `SN` | input | 1 | wire | active-low asynchronous set | 21 |
| `D` | input | 1 | wire | data input | 24 |
| `Q` | output | 1 | logic | data output | 25 |

### 5.15 `VLSIT_CELL_TIEH`
Source: `rtl_cells/VLSIT_CELL_TIEH.sv:16`

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `Z` | output | 1 | logic | output | 18 |

### 5.16 `VLSIT_CELL_TIEL`
Source: `rtl_cells/VLSIT_CELL_TIEL.sv:16`

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `Z` | output | 1 | logic | output | 18 |

### 5.17 `m_ospi_apb_decode`
Source: `rtl/m_ospi_apb_decode.sv:12`

| Parameter | Default | Kind |
| --- | --- | --- |
| `LPARA_TX_FIFO_ADDR` | `32'h0000_1000` | parameter |
| `LPARA_RX_FIFO_ADDR` | `32'h0000_1004` | parameter |
| `LPARA_TGT_TX_HEAD_ADDR` | `32'h0000_1008` | parameter |
| `LPARA_FULL_STROBE` | `32'd15` | parameter |
| `LPARA_CTRL_ADDR` | `32'h0000_0000` | parameter |
| `LPARA_CTRL_ROLE_BIT` | `32'd1` | parameter |

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `i_clk_apb` | input | 1 | wire | APB clock and reset | 21 |
| `i_rst_n_apb` | input | 1 | wire | APB clock and reset | 22 |
| `i_apb_psel` | input | 1 | wire | APB4 input interface | 25 |
| `i_apb_penable` | input | 1 | wire | APB4 input interface | 26 |
| `i_apb_pwrite` | input | 1 | wire | APB4 input interface | 27 |
| `i_apb_paddr` | input | [15:0] | wire | APB4 input interface | 28 |
| `i_apb_pwdata` | input | [31:0] | wire | APB4 input interface | 29 |
| `i_apb_pstrb` | input | [3:0] | wire | APB4 input interface | 30 |
| `i_apb_pprot` | input | [2:0] | wire | APB4 input interface | 31 |
| `o_csr_psel` | output | 1 | logic | Generated CSR APB interface | 34 |
| `o_csr_penable` | output | 1 | logic | Generated CSR APB interface | 35 |
| `o_csr_pwrite` | output | 1 | logic | Generated CSR APB interface | 36 |
| `o_csr_paddr` | output | [15:0] | logic | Generated CSR APB interface | 37 |
| `o_csr_pwdata` | output | [31:0] | logic | Generated CSR APB interface | 38 |
| `o_csr_pstrb` | output | [3:0] | logic | Generated CSR APB interface | 39 |
| `o_csr_pprot` | output | [2:0] | logic | Generated CSR APB interface | 40 |
| `i_csr_pready` | input | 1 | wire | Generated CSR APB interface | 41 |
| `i_csr_prdata` | input | [31:0] | wire | Generated CSR APB interface | 42 |
| `i_csr_pslverr` | input | 1 | wire | Generated CSR APB interface | 43 |
| `i_tx_full` | input | 1 | wire | FIFO status and data | 46 |
| `i_rx_empty` | input | 1 | wire | FIFO status and data | 47 |
| `i_rx_data` | input | [31:0] | wire | FIFO status and data | 48 |
| `i_role_target` | input | 1 | wire | FIFO status and data | 49 |
| `i_tgt_cs_active` | input | 1 | wire | FIFO status and data | 50 |
| `i_tgt_tx_head_full` | input | 1 | wire | FIFO status and data | 51 |
| `i_role_lock` | input | 1 | wire | FIFO status and data | 52 |
| `o_tx_push` | output | 1 | logic | FIFO side effects | 55 |
| `o_tx_data` | output | [31:0] | logic | FIFO side effects | 56 |
| `o_rx_pop` | output | 1 | logic | FIFO side effects | 57 |
| `o_tgt_tx_head_push` | output | 1 | logic | FIFO side effects | 58 |
| `o_tgt_tx_head_data` | output | [31:0] | logic | FIFO side effects | 59 |
| `o_role_veto` | output | 1 | logic | FIFO side effects | 60 |
| `o_apb_pready` | output | 1 | logic | APB4 response interface | 63 |
| `o_apb_prdata` | output | [31:0] | logic | APB4 response interface | 64 |
| `o_apb_pslverr` | output | 1 | logic | APB4 response interface | 65 |

### 5.18 `m_ospi_arbiter`
Source: `rtl/m_ospi_arbiter.sv:14`

| Parameter | Default | Kind |
| --- | --- | --- |
| `PARA_CMD_DATA_W` | `32'd147` | parameter |

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `i_clk_serial` | input | 1 | wire | Controller clock and reset | 21 |
| `i_rst_n_serial` | input | 1 | wire | Controller clock and reset | 22 |
| `i_ctrl_en` | input | 1 | wire | Controller availability (synchronized CSR enable and role) | 25 |
| `i_target_role` | input | 1 | wire | Controller availability (synchronized CSR enable and role) | 26 |
| `i_xip_valid` | input | 1 | wire | Request sources | 29 |
| `o_xip_ready` | output | 1 | logic | Request sources | 30 |
| `i_xip_data` | input | [PARA_CMD_DATA_W-1:0] | wire | Request sources | 31 |
| `i_indirect_valid` | input | 1 | wire | Request sources | 32 |
| `o_indirect_ready` | output | 1 | logic | Request sources | 33 |
| `i_indirect_data` | input | [PARA_CMD_DATA_W-1:0] | wire | Request sources | 34 |
| `o_cmd_valid` | output | 1 | logic | Controller engine request and completion | 37 |
| `i_cmd_ready` | input | 1 | wire | Controller engine request and completion | 38 |
| `i_cmd_done` | input | 1 | wire | Controller engine request and completion | 39 |
| `i_cmd_err` | input | 1 | wire | Controller engine request and completion | 40 |
| `o_cmd_owner_xip` | output | 1 | logic | Controller engine request and completion | 41 |
| `o_cmd_data` | output | [PARA_CMD_DATA_W-1:0] | logic | Controller engine request and completion | 42 |
| `o_busy` | output | 1 | logic | Controller engine request and completion | 43 |
| `o_done_xip` | output | 1 | logic | Controller engine request and completion | 44 |
| `o_done_indirect` | output | 1 | logic | Controller engine request and completion | 45 |
| `o_err_xip` | output | 1 | logic | Controller engine request and completion | 46 |
| `o_err_indirect` | output | 1 | logic | Controller engine request and completion | 47 |
| `o_flush_indirect` | output | 1 | logic | Controller engine request and completion | 48 |

### 5.19 `m_ospi_async_fifo`
Source: `rtl/m_ospi_async_fifo.sv:12`

| Parameter | Default | Kind |
| --- | --- | --- |
| `PARA_FIFO_DEPTH` | `32'd16` | parameter |
| `PARA_FIFO_DATA_W` | `32'd32` | parameter |
| `PARA_WR_THR` | `32'd1` | parameter |
| `LPARA_AFIFO_SYNC_CELL` | `32'd2` | parameter |
| `LPARA_ADDR_W` | `$clog2(PARA_FIFO_DEPTH)` | parameter |
| `LPARA_PTR_W` | `LPARA_ADDR_W + 32'd1` | parameter |
| `LPARA_FULL_MSK` | `32'd3 << (LPARA_PTR_W - 32'd2)` | parameter |

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `i_clk_wr` | input | 1 | wire | Write clock and reset | 31 |
| `i_rst_n_wr` | input | 1 | wire | Write clock and reset | 32 |
| `i_wr_en` | input | 1 | wire | FIFO write interface | 35 |
| `i_wr_data` | input | [PARA_FIFO_DATA_W-1:0] | wire | FIFO write interface | 36 |
| `o_full` | output | 1 | logic | FIFO write interface | 37 |
| `o_overflow` | output | 1 | logic | FIFO write interface | 38 |
| `o_wr_thr` | output | 1 | logic | FIFO write interface | 39 |
| `i_clk_rd` | input | 1 | wire | Read clock and reset | 42 |
| `i_rst_n_rd` | input | 1 | wire | Read clock and reset | 43 |
| `i_rd_en` | input | 1 | wire | FIFO read interface | 46 |
| `o_rd_data` | output | [PARA_FIFO_DATA_W-1:0] | logic | FIFO read interface | 47 |
| `o_empty` | output | 1 | logic | FIFO read interface | 48 |
| `o_underflow` | output | 1 | logic | FIFO read interface | 49 |
| `o_rd_full` | output | 1 | logic | FIFO read interface | 50 |

### 5.20 `m_ospi_axi_xip`
Source: `rtl/m_ospi_axi_xip.sv:12`

| Parameter | Default | Kind |
| --- | --- | --- |
| `PARA_AXI_ADDR_W` | `32'd32` | parameter |
| `PARA_AXI_DATA_W` | `32'd32` | parameter |
| `PARA_AXI_ID_W` | `32'd1` | parameter |
| `PARA_AXI_MAX_BURST` | `32'd16` | parameter |
| `PARA_XIP_BASE_ADDR` | `32'd0` | parameter |
| `PARA_XIP_SIZE_BYTES` | `32'd0` | parameter |
| `LPARA_AXI_BURST_INCR` | `32'h0000_0001` | parameter |
| `LPARA_AXI_RESP_SLVERR` | `32'h0000_0002` | parameter |
| `LPARA_AXI_SIZE_BYTE` | `32'd0` | parameter |
| `LPARA_AXI_SIZE_HALF` | `32'd1` | parameter |
| `LPARA_AXI_SIZE_WORD` | `32'd2` | parameter |
| `LPARA_PAGE_LSB` | `32'd12` | parameter |
| `LPARA_SPAN_W` | `32'd17` | parameter |
| `LPARA_CMD_ADDR_LSB` | `32'd40` | parameter |
| `LPARA_AXI_ADDR_W_MINUS_ONE` | `32'd31` | parameter |
| `LPARA_CMD_DATA_W` | `32'd147` | parameter |
| `LPARA_XIP_WORD_LEN_M1` | `32'd7` | parameter |

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `i_clk_axi` | input | 1 | wire | AXI clock and reset | 51 |
| `i_rst_n_axi` | input | 1 | wire | AXI clock and reset | 52 |
| `i_axi_awaddr` | input | [PARA_AXI_ADDR_W-1:0] | wire | AXI4 write address channel | 55 |
| `i_axi_awid` | input | [PARA_AXI_ID_W-1:0] | wire | AXI4 write address channel | 56 |
| `i_axi_awlen` | input | [7:0] | wire | AXI4 write address channel | 57 |
| `i_axi_awsize` | input | [2:0] | wire | AXI4 write address channel | 58 |
| `i_axi_awburst` | input | [1:0] | wire | AXI4 write address channel | 59 |
| `i_axi_awlock` | input | 1 | wire | AXI4 write address channel | 60 |
| `i_axi_awcache` | input | [3:0] | wire | AXI4 write address channel | 61 |
| `i_axi_awprot` | input | [2:0] | wire | AXI4 write address channel | 62 |
| `i_axi_awqos` | input | [3:0] | wire | AXI4 write address channel | 63 |
| `i_axi_awregion` | input | [3:0] | wire | AXI4 write address channel | 64 |
| `i_axi_awvalid` | input | 1 | wire | AXI4 write address channel | 65 |
| `o_axi_awready` | output | 1 | logic | AXI4 write address channel | 66 |
| `i_axi_wdata` | input | [PARA_AXI_DATA_W-1:0] | wire | AXI4 write data channel | 69 |
| `i_axi_wstrb` | input | [PARA_AXI_DATA_W/8-1:0] | wire | AXI4 write data channel | 70 |
| `i_axi_wlast` | input | 1 | wire | AXI4 write data channel | 71 |
| `i_axi_wvalid` | input | 1 | wire | AXI4 write data channel | 72 |
| `o_axi_wready` | output | 1 | logic | AXI4 write data channel | 73 |
| `o_axi_bid` | output | [PARA_AXI_ID_W-1:0] | logic | AXI4 write response channel | 76 |
| `o_axi_bresp` | output | [1:0] | logic | AXI4 write response channel | 77 |
| `o_axi_bvalid` | output | 1 | logic | AXI4 write response channel | 78 |
| `i_axi_bready` | input | 1 | wire | AXI4 write response channel | 79 |
| `i_axi_araddr` | input | [PARA_AXI_ADDR_W-1:0] | wire | AXI4 read address channel | 82 |
| `i_axi_arid` | input | [PARA_AXI_ID_W-1:0] | wire | AXI4 read address channel | 83 |
| `i_axi_arlen` | input | [7:0] | wire | AXI4 read address channel | 84 |
| `i_axi_arsize` | input | [2:0] | wire | AXI4 read address channel | 85 |
| `i_axi_arburst` | input | [1:0] | wire | AXI4 read address channel | 86 |
| `i_axi_arlock` | input | 1 | wire | AXI4 read address channel | 87 |
| `i_axi_arcache` | input | [3:0] | wire | AXI4 read address channel | 88 |
| `i_axi_arprot` | input | [2:0] | wire | AXI4 read address channel | 89 |
| `i_axi_arqos` | input | [3:0] | wire | AXI4 read address channel | 90 |
| `i_axi_arregion` | input | [3:0] | wire | AXI4 read address channel | 91 |
| `i_axi_arvalid` | input | 1 | wire | AXI4 read address channel | 92 |
| `o_axi_arready` | output | 1 | logic | AXI4 read address channel | 93 |
| `o_axi_rid` | output | [PARA_AXI_ID_W-1:0] | logic | AXI4 read response channel | 96 |
| `o_axi_rdata` | output | [PARA_AXI_DATA_W-1:0] | logic | AXI4 read response channel | 97 |
| `o_axi_rresp` | output | [1:0] | logic | AXI4 read response channel | 98 |
| `o_axi_rlast` | output | 1 | logic | AXI4 read response channel | 99 |
| `o_axi_rvalid` | output | 1 | logic | AXI4 read response channel | 100 |
| `i_axi_rready` | input | 1 | wire | AXI4 read response channel | 101 |
| `i_xip_en` | input | 1 | wire | XIP configuration and controller availability | 104 |
| `i_ctrl_en` | input | 1 | wire | XIP configuration and controller availability | 105 |
| `i_controller_role` | input | 1 | wire | XIP configuration and controller availability | 106 |
| `i_tgt_cs_active` | input | 1 | wire | XIP configuration and controller availability | 107 |
| `i_ctrl_cpol` | input | 1 | wire | XIP configuration and controller availability | 108 |
| `i_ctrl_cpha` | input | 1 | wire | XIP configuration and controller availability | 109 |
| `i_ctrl_lsb_first` | input | 1 | wire | XIP configuration and controller availability | 110 |
| `i_ctrl_divisor` | input | [15:0] | wire | XIP configuration and controller availability | 111 |
| `i_cs_setup` | input | [7:0] | wire | XIP configuration and controller availability | 112 |
| `i_cs_hold` | input | [7:0] | wire | XIP configuration and controller availability | 113 |
| `i_cs_high` | input | [7:0] | wire | XIP configuration and controller availability | 114 |
| `i_cs_sel` | input | [3:0] | wire | XIP configuration and controller availability | 115 |
| `i_xip_cfg_ddr` | input | 1 | wire | XIP configuration and controller availability | 116 |
| `i_xip_cfg_octal` | input | 1 | wire | XIP configuration and controller availability | 117 |
| `i_xip_ext_en` | input | 1 | wire | XIP configuration and controller availability | 118 |
| `i_xip_ext` | input | [7:0] | wire | XIP configuration and controller availability | 119 |
| `i_xip_cfg_format` | input | [2:0] | wire | XIP configuration and controller availability | 120 |
| `i_xip_cfg_addr_bytes` | input | [1:0] | wire | XIP configuration and controller availability | 121 |
| `i_xip_cfg_dummy_cyc` | input | [7:0] | wire | XIP configuration and controller availability | 122 |
| `i_xip_cfg_opcode` | input | [7:0] | wire | XIP configuration and controller availability | 123 |
| `i_xip_mode_count` | input | [4:0] | wire | XIP configuration and controller availability | 124 |
| `i_xip_mode_value` | input | [7:0] | wire | XIP configuration and controller availability | 125 |
| `o_xip_req_valid` | output | 1 | logic | XIP request path to the controller-domain CDC | 128 |
| `i_xip_req_ready` | input | 1 | wire | XIP request path to the controller-domain CDC | 129 |
| `o_xip_req_addr` | output | [PARA_AXI_ADDR_W-1:0] | logic | XIP request path to the controller-domain CDC | 130 |
| `o_xip_req_len` | output | [7:0] | logic | XIP request path to the controller-domain CDC | 131 |
| `o_xip_req_size` | output | [2:0] | logic | XIP request path to the controller-domain CDC | 132 |
| `o_xip_req_id` | output | [PARA_AXI_ID_W-1:0] | logic | XIP request path to the controller-domain CDC | 133 |
| `o_xip_req_cmd_data` | output | [LPARA_CMD_DATA_W-1:0] | logic | XIP request path to the controller-domain CDC | 134 |
| `o_xip_rsp_lane` | output | [$clog2(PARA_AXI_DATA_W / 32'd8)-1:0] | logic | Accepted burst metadata for the AXI-side response packer | 137 |
| `o_xip_rsp_len` | output | [7:0] | logic | Accepted burst metadata for the AXI-side response packer | 138 |
| `o_xip_rsp_size` | output | [2:0] | logic | Accepted burst metadata for the AXI-side response packer | 139 |
| `o_xip_rsp_active` | output | 1 | logic | Accepted burst metadata for the AXI-side response packer | 140 |
| `i_xip_rsp_valid` | input | 1 | wire | XIP response path from the controller-domain CDC | 143 |
| `o_xip_rsp_ready` | output | 1 | logic | XIP response path from the controller-domain CDC | 144 |
| `i_xip_rsp_data` | input | [PARA_AXI_DATA_W-1:0] | wire | XIP response path from the controller-domain CDC | 145 |
| `i_xip_rsp_resp` | input | [1:0] | wire | XIP response path from the controller-domain CDC | 146 |
| `i_xip_rsp_last` | input | 1 | wire | XIP response path from the controller-domain CDC | 147 |

### 5.21 `m_ospi_cdc`
Source: `rtl/m_ospi_cdc.sv:12`

| Parameter | Default | Kind |
| --- | --- | --- |
| `PARA_AXI_ADDR_W` | `32'd32` | parameter |
| `PARA_AXI_ID_W` | `32'd1` | parameter |
| `PARA_FIFO_DEPTH` | `32'd16` | parameter |
| `LPARA_CMD_DATA_W` | `32'd147` | parameter |
| `LPARA_RSP_DATA_W` | `32'd2` | parameter |
| `LPARA_XIP_CMD_W` | `32'd147` | parameter |
| `LPARA_XIP_META_W` | `PARA_AXI_ADDR_W + 32'd8 + 32'd3 + PARA_AXI_ID_W` | parameter |
| `LPARA_XIP_REQ_DATA_W` | `LPARA_XIP_CMD_W + LPARA_XIP_META_W` | parameter |
| `LPARA_XIP_RSP_DATA_W` | `32'd36` | parameter |

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `i_clk_apb` | input | 1 | wire | Domain clocks and synchronized resets | 33 |
| `i_rst_n_apb` | input | 1 | wire | Domain clocks and synchronized resets | 34 |
| `i_clk_axi` | input | 1 | wire | Domain clocks and synchronized resets | 35 |
| `i_rst_n_axi` | input | 1 | wire | Domain clocks and synchronized resets | 36 |
| `i_clk_serial` | input | 1 | wire | Domain clocks and synchronized resets | 37 |
| `i_rst_n_serial` | input | 1 | wire | Domain clocks and synchronized resets | 38 |
| `i_ind_cmd_valid_apb` | input | 1 | wire | Indirect command APB-to-serial request mailbox | 41 |
| `o_ind_cmd_ready_apb` | output | 1 | logic | Indirect command APB-to-serial request mailbox | 42 |
| `i_ind_cmd_data_apb` | input | [LPARA_CMD_DATA_W-1:0] | wire | Indirect command APB-to-serial request mailbox | 43 |
| `o_ind_cmd_valid_serial` | output | 1 | logic | Indirect command APB-to-serial request mailbox | 44 |
| `i_ind_cmd_ready_serial` | input | 1 | wire | Indirect command APB-to-serial request mailbox | 45 |
| `o_ind_cmd_data_serial` | output | [LPARA_CMD_DATA_W-1:0] | logic | Indirect command APB-to-serial request mailbox | 46 |
| `i_ind_rsp_valid_serial` | input | 1 | wire | Indirect completion serial-to-APB response mailbox | 49 |
| `o_ind_rsp_ready_serial` | output | 1 | logic | Indirect completion serial-to-APB response mailbox | 50 |
| `i_ind_rsp_data_serial` | input | [LPARA_RSP_DATA_W-1:0] | wire | Indirect completion serial-to-APB response mailbox | 51 |
| `o_ind_rsp_valid_apb` | output | 1 | logic | Indirect completion serial-to-APB response mailbox | 52 |
| `i_ind_rsp_ready_apb` | input | 1 | wire | Indirect completion serial-to-APB response mailbox | 53 |
| `o_ind_rsp_data_apb` | output | [LPARA_RSP_DATA_W-1:0] | logic | Indirect completion serial-to-APB response mailbox | 54 |
| `i_xip_req_valid_axi` | input | 1 | wire | XIP request AXI-to-serial mailbox | 57 |
| `o_xip_req_ready_axi` | output | 1 | logic | XIP request AXI-to-serial mailbox | 58 |
| `i_xip_req_data_axi` | input | [LPARA_XIP_REQ_DATA_W-1:0] | wire | XIP request AXI-to-serial mailbox | 59 |
| `o_xip_req_valid_serial` | output | 1 | logic | XIP request AXI-to-serial mailbox | 60 |
| `i_xip_req_ready_serial` | input | 1 | wire | XIP request AXI-to-serial mailbox | 61 |
| `o_xip_req_data_serial` | output | [LPARA_XIP_REQ_DATA_W-1:0] | logic | XIP request AXI-to-serial mailbox | 62 |
| `i_xip_rsp_push_serial` | input | 1 | wire | XIP response serial-to-AXI asynchronous FIFO | 65 |
| `i_xip_rsp_data_serial` | input | [LPARA_XIP_RSP_DATA_W-1:0] | wire | XIP response serial-to-AXI asynchronous FIFO | 66 |
| `o_xip_rsp_full_serial` | output | 1 | logic | XIP response serial-to-AXI asynchronous FIFO | 67 |
| `o_xip_rsp_afull_serial` | output | 1 | logic | XIP response serial-to-AXI asynchronous FIFO | 68 |
| `i_xip_rsp_pop_axi` | input | 1 | wire | XIP response serial-to-AXI asynchronous FIFO | 69 |
| `o_xip_rsp_data_axi` | output | [LPARA_XIP_RSP_DATA_W-1:0] | logic | XIP response serial-to-AXI asynchronous FIFO | 70 |
| `o_xip_rsp_empty_axi` | output | 1 | logic | XIP response serial-to-AXI asynchronous FIFO | 71 |

### 5.22 `m_ospi_controller_engine`
Source: `rtl/m_ospi_controller_engine.sv:20`

| Parameter | Default | Kind |
| --- | --- | --- |
| `PARA_NUM_CS` | `32'd1` | parameter |
| `PARA_SPI_MODE` | `32'd2` | parameter |
| `LPARA_MULTI_EN` | `{31'd0, PARA_SPI_MODE >= 32'd1}` | parameter |
| `LPARA_OCTAL_EN` | `{31'd0, PARA_SPI_MODE >= 32'd2}` | parameter |
| `LPARA_FMT_STD` | `32'd0` | parameter |
| `LPARA_FMT_112` | `32'd1` | parameter |
| `LPARA_FMT_122` | `32'd2` | parameter |
| `LPARA_FMT_114` | `32'd3` | parameter |
| `LPARA_FMT_144` | `32'd4` | parameter |
| `LPARA_FMT_QPI` | `32'd5` | parameter |
| `LPARA_LANES_1` | `32'd1` | parameter |
| `LPARA_LANES_2` | `32'd2` | parameter |
| `LPARA_LANES_4` | `32'd4` | parameter |
| `LPARA_LANES_8` | `32'd8` | parameter |
| `LPARA_OPCODE_EXT_BITS` | `32'd16` | parameter |
| `LPARA_BITS_PER_BYTE` | `32'd8` | parameter |
| `LPARA_TX_WORD_BITS` | `32'd32` | parameter |
| `LPARA_BYTE_LAST_IDX` | `32'd3` | parameter |
| `LPARA_ADDR_3BYTE_BITS` | `32'd24` | parameter |
| `LPARA_ADDR_4BYTE_BITS` | `32'd32` | parameter |
| `LPARA_MODE_BITS_MAX` | `32'd8` | parameter |
| `LPARA_WORD_LEN_M1_MIN` | `32'd3` | parameter |
| `LPARA_WORD_LEN_M1_MAX` | `32'd31` | parameter |
| `LPARA_WORD_LEN_M1_BYTE` | `32'd7` | parameter |

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `i_clk_serial` | input | 1 | wire | Controller clock and reset | 54 |
| `i_rst_n_serial` | input | 1 | wire | Controller clock and reset | 55 |
| `i_en` | input | 1 | wire | Request control and phase fields | 58 |
| `i_target_role` | input | 1 | wire | Request control and phase fields | 59 |
| `i_idle_cpol` | input | 1 | wire | Request control and phase fields | 60 |
| `i_cmd_valid` | input | 1 | wire | Request control and phase fields | 61 |
| `o_cmd_ready` | output | 1 | logic | Request control and phase fields | 62 |
| `i_cmd_format` | input | [2:0] | wire | Request control and phase fields | 63 |
| `i_cmd_octal` | input | 1 | wire | Request control and phase fields | 64 |
| `i_cmd_ddr` | input | 1 | wire | Request control and phase fields | 65 |
| `i_cpol` | input | 1 | wire | Request control and phase fields | 66 |
| `i_cpha` | input | 1 | wire | Request control and phase fields | 67 |
| `i_lsb_first` | input | 1 | wire | Request control and phase fields | 68 |
| `i_clk_divisor` | input | [15:0] | wire | Request control and phase fields | 69 |
| `i_cs_setup` | input | [7:0] | wire | Request control and phase fields | 70 |
| `i_cs_hold` | input | [7:0] | wire | Request control and phase fields | 71 |
| `i_cs_high` | input | [7:0] | wire | Request control and phase fields | 72 |
| `i_cs_sel` | input | [3:0] | wire | Request control and phase fields | 73 |
| `i_cmd_opcode` | input | [7:0] | wire | Request control and phase fields | 74 |
| `i_cmd_ext_en` | input | 1 | wire | Request control and phase fields | 75 |
| `i_cmd_ext` | input | [7:0] | wire | Request control and phase fields | 76 |
| `i_cmd_addr` | input | [31:0] | wire | Request control and phase fields | 77 |
| `i_cmd_addr_bytes` | input | [1:0] | wire | Request control and phase fields | 78 |
| `i_cmd_mode_value` | input | [7:0] | wire | Request control and phase fields | 79 |
| `i_cmd_mode_count` | input | [4:0] | wire | Request control and phase fields | 80 |
| `i_cmd_dummy_cycles` | input | [7:0] | wire | Request control and phase fields | 81 |
| `i_cmd_rd` | input | 1 | wire | Request control and phase fields | 82 |
| `i_cmd_word_len_m1` | input | [5:0] | wire | Request control and phase fields | 83 |
| `i_cmd_byte_count` | input | [15:0] | wire | Request control and phase fields | 84 |
| `i_tx_data` | input | [31:0] | wire | Controller TX/RX FIFO interfaces | 87 |
| `i_tx_empty` | input | 1 | wire | Controller TX/RX FIFO interfaces | 88 |
| `o_tx_pop` | output | 1 | logic | Controller TX/RX FIFO interfaces | 89 |
| `i_rx_full` | input | 1 | wire | Controller TX/RX FIFO interfaces | 90 |
| `i_rx_stall` | input | 1 | wire | Controller TX/RX FIFO interfaces | 91 |
| `o_rx_data` | output | [31:0] | logic | Controller TX/RX FIFO interfaces | 92 |
| `o_rx_push` | output | 1 | logic | Controller TX/RX FIFO interfaces | 93 |
| `i_spi_io_i` | input | [7:0] | wire | Controller serial pads and status | 96 |
| `o_clk_spi_ctrl` | output | 1 | logic | Controller serial pads and status | 97 |
| `o_spi_cs_ctrl_n` | output | [PARA_NUM_CS-1:0] | logic | Controller serial pads and status | 98 |
| `o_spi_io_o` | output | [7:0] | logic | Controller serial pads and status | 99 |
| `o_spi_io_oe` | output | [7:0] | logic | Controller serial pads and status | 100 |
| `o_busy` | output | 1 | logic | Controller serial pads and status | 101 |
| `o_done` | output | 1 | logic | Controller serial pads and status | 102 |
| `o_fl_err` | output | 1 | logic | Controller serial pads and status | 103 |
| `o_tx_err` | output | 1 | logic | Controller serial pads and status | 104 |
| `o_rx_err` | output | 1 | logic | Controller serial pads and status | 105 |

### 5.23 `m_ospi_ctrl_core`
Source: `rtl/m_ospi_ctrl_core.sv:16`

| Parameter | Default | Kind |
| --- | --- | --- |
| `PARA_NUM_CS` | `32'd1` | parameter |
| `PARA_SPI_MODE` | `32'd2` | parameter |
| `LPARA_CMD_DATA_W` | `32'd147` | parameter |
| `LPARA_MODE_OSPI` | `32'd2` | parameter |

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `i_clk_serial` | input | 1 | wire | Controller clock and reset | 29 |
| `i_rst_n_serial` | input | 1 | wire | Controller clock and reset | 30 |
| `i_scan_mode` | input | 1 | wire | Scan test controls | 33 |
| `i_clk_scan` | input | 1 | wire | Scan test controls | 34 |
| `i_rst_n_scan` | input | 1 | wire | Scan test controls | 35 |
| `i_en` | input | 1 | wire | Controller availability | 38 |
| `i_target_role` | input | 1 | wire | Controller availability | 39 |
| `i_idle_cpol` | input | 1 | wire | Controller availability | 40 |
| `i_cmd_valid` | input | 1 | wire | Command bundle from the arbiter | 43 |
| `o_cmd_ready` | output | 1 | logic | Command bundle from the arbiter | 44 |
| `i_cmd_data` | input | [LPARA_CMD_DATA_W-1:0] | wire | Command bundle from the arbiter | 45 |
| `i_tx_data` | input | [31:0] | wire | Controller TX/RX FIFO interfaces | 48 |
| `i_tx_empty` | input | 1 | wire | Controller TX/RX FIFO interfaces | 49 |
| `o_tx_pop` | output | 1 | logic | Controller TX/RX FIFO interfaces | 50 |
| `i_rx_full` | input | 1 | wire | Controller TX/RX FIFO interfaces | 51 |
| `i_rx_stall` | input | 1 | wire | Controller TX/RX FIFO interfaces | 52 |
| `o_rx_data` | output | [31:0] | logic | Controller TX/RX FIFO interfaces | 53 |
| `o_rx_push` | output | 1 | logic | Controller TX/RX FIFO interfaces | 54 |
| `i_spi_io_i` | input | [7:0] | wire | Controller serial pads | 57 |
| `i_spi_dqs` | input | 1 | wire | Controller serial pads | 58 |
| `o_clk_spi_ctrl` | output | 1 | logic | Controller serial pads | 59 |
| `o_spi_cs_ctrl_n` | output | [PARA_NUM_CS-1:0] | logic | Controller serial pads | 60 |
| `o_spi_io_o` | output | [7:0] | logic | Controller serial pads | 61 |
| `o_spi_io_oe` | output | [7:0] | logic | Controller serial pads | 62 |
| `o_busy` | output | 1 | logic | Status | 65 |
| `o_done` | output | 1 | logic | Status | 66 |
| `o_fl_err` | output | 1 | logic | Status | 67 |
| `o_tx_err` | output | 1 | logic | Status | 68 |
| `o_rx_err` | output | 1 | logic | Status | 69 |

### 5.24 `m_ospi_ddr_engine`
Source: `rtl/m_ospi_ddr_engine.sv:19`

| Parameter | Default | Kind |
| --- | --- | --- |
| `PARA_NUM_CS` | `32'd1` | parameter |
| `LPARA_FMT_888` | `32'd5` | parameter |
| `LPARA_ADDR_NONE` | `32'd0` | parameter |
| `LPARA_ADDR_4BYTE` | `32'd2` | parameter |
| `LPARA_WORD_LEN_M1_BYTE` | `32'd7` | parameter |
| `LPARA_CMD_CYC` | `32'd1` | parameter |
| `LPARA_CMD_ADDR_CYC` | `32'd3` | parameter |
| `LPARA_CREDIT_MAX` | `32'd13` | parameter |
| `LPARA_PUSH_GAP` | `32'd6` | parameter |
| `LPARA_DQS_TIMEOUT` | `32'd255` | parameter |

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `i_clk_serial` | input | 1 | wire | Controller clock and reset | 39 |
| `i_rst_n_serial` | input | 1 | wire | Controller clock and reset | 40 |
| `i_en` | input | 1 | wire | Request control and phase fields | 43 |
| `i_target_role` | input | 1 | wire | Request control and phase fields | 44 |
| `i_cmd_valid` | input | 1 | wire | Request control and phase fields | 45 |
| `o_cmd_ready` | output | 1 | logic | Request control and phase fields | 46 |
| `i_cmd_format` | input | [2:0] | wire | Request control and phase fields | 47 |
| `i_cmd_octal` | input | 1 | wire | Request control and phase fields | 48 |
| `i_cpol` | input | 1 | wire | Request control and phase fields | 49 |
| `i_cpha` | input | 1 | wire | Request control and phase fields | 50 |
| `i_lsb_first` | input | 1 | wire | Request control and phase fields | 51 |
| `i_clk_divisor` | input | [15:0] | wire | Request control and phase fields | 52 |
| `i_cs_setup` | input | [7:0] | wire | Request control and phase fields | 53 |
| `i_cs_hold` | input | [7:0] | wire | Request control and phase fields | 54 |
| `i_cs_high` | input | [7:0] | wire | Request control and phase fields | 55 |
| `i_cs_sel` | input | [3:0] | wire | Request control and phase fields | 56 |
| `i_cmd_opcode` | input | [7:0] | wire | Request control and phase fields | 57 |
| `i_cmd_ext_en` | input | 1 | wire | Request control and phase fields | 58 |
| `i_cmd_ext` | input | [7:0] | wire | Request control and phase fields | 59 |
| `i_cmd_addr` | input | [31:0] | wire | Request control and phase fields | 60 |
| `i_cmd_addr_bytes` | input | [1:0] | wire | Request control and phase fields | 61 |
| `i_cmd_mode_count` | input | [4:0] | wire | Request control and phase fields | 62 |
| `i_cmd_dummy_cycles` | input | [7:0] | wire | Request control and phase fields | 63 |
| `i_cmd_rd` | input | 1 | wire | Request control and phase fields | 64 |
| `i_cmd_word_len_m1` | input | [5:0] | wire | Request control and phase fields | 65 |
| `i_cmd_byte_count` | input | [15:0] | wire | Request control and phase fields | 66 |
| `i_tx_data` | input | [31:0] | wire | Controller TX/RX FIFO interfaces | 69 |
| `i_tx_empty` | input | 1 | wire | Controller TX/RX FIFO interfaces | 70 |
| `o_tx_pop` | output | 1 | logic | Controller TX/RX FIFO interfaces | 71 |
| `i_rx_full` | input | 1 | wire | Controller TX/RX FIFO interfaces | 72 |
| `i_rx_stall` | input | 1 | wire | Controller TX/RX FIFO interfaces | 73 |
| `o_rx_data` | output | [31:0] | logic | Controller TX/RX FIFO interfaces | 74 |
| `o_rx_push` | output | 1 | logic | Controller TX/RX FIFO interfaces | 75 |
| `o_cap_en` | output | 1 | logic | Data-strobe capture buffer | 78 |
| `o_pair_pop` | output | 1 | logic | Data-strobe capture buffer | 79 |
| `i_pair_avail` | input | 1 | wire | Data-strobe capture buffer | 80 |
| `i_pair_data` | input | [15:0] | wire | Data-strobe capture buffer | 81 |
| `o_pad_sel` | output | 1 | logic | Controller serial pads and status | 84 |
| `o_clk_spi_ctrl` | output | 1 | logic | Controller serial pads and status | 85 |
| `o_spi_cs_ctrl_n` | output | [PARA_NUM_CS-1:0] | logic | Controller serial pads and status | 86 |
| `o_spi_io_o` | output | [7:0] | logic | Controller serial pads and status | 87 |
| `o_spi_io_oe` | output | [7:0] | logic | Controller serial pads and status | 88 |
| `o_busy` | output | 1 | logic | Controller serial pads and status | 89 |
| `o_done` | output | 1 | logic | Controller serial pads and status | 90 |
| `o_fl_err` | output | 1 | logic | Controller serial pads and status | 91 |
| `o_tx_err` | output | 1 | logic | Controller serial pads and status | 92 |
| `o_rx_err` | output | 1 | logic | Controller serial pads and status | 93 |

### 5.25 `m_ospi_dqs_capture`
Source: `rtl/m_ospi_dqs_capture.sv:18`

| Parameter | Default | Kind |
| --- | --- | --- |
| `PARA_PTR_W` | `32'd4` | parameter |
| `LPARA_DEPTH` | `32'd1 << PARA_PTR_W` | parameter |
| `LPARA_PAIR_W` | `32'd16` | parameter |

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `i_clk_serial` | input | 1 | wire | Controller clock and reset | 27 |
| `i_rst_n_serial` | input | 1 | wire | Controller clock and reset | 28 |
| `i_scan_mode` | input | 1 | wire | Scan test controls | 31 |
| `i_clk_scan` | input | 1 | wire | Scan test controls | 32 |
| `i_rst_n_scan` | input | 1 | wire | Scan test controls | 33 |
| `i_spi_dqs` | input | 1 | wire | Data strobe and data pads | 36 |
| `i_spi_io_i` | input | [7:0] | wire | Data strobe and data pads | 37 |
| `i_cap_en` | input | 1 | wire | Read side in the controller clock domain | 40 |
| `i_pair_pop` | input | 1 | wire | Read side in the controller clock domain | 41 |
| `o_pair_avail` | output | 1 | logic | Read side in the controller clock domain | 42 |
| `o_pair_data` | output | [LPARA_PAIR_W-1:0] | logic | Read side in the controller clock domain | 43 |

### 5.26 `m_ospi_event_sync`
Source: `rtl/m_ospi_event_sync.sv:11`

| Parameter | Default | Kind |
| --- | --- | --- |
| `PARA_EVENT_W` | `32'd1` | parameter |
| `LPARA_EVENT_SYNC_CELL_TYPE_2` | `32'd2` | parameter |

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `i_clk_src` | input | 1 | wire | Source event clock and reset | 19 |
| `i_rst_n_src` | input | 1 | wire | Source event clock and reset | 20 |
| `i_clk_dst` | input | 1 | wire | Destination event clock and reset | 23 |
| `i_rst_n_dst` | input | 1 | wire | Destination event clock and reset | 24 |
| `i_event_src` | input | [PARA_EVENT_W-1:0] | wire | Source pulse vector and destination pulse vector | 27 |
| `o_event_dst` | output | [PARA_EVENT_W-1:0] | logic | Source pulse vector and destination pulse vector | 28 |

### 5.27 `m_ospi_fifo_mem`
Source: `rtl/m_ospi_fifo_mem.sv:13`

| Parameter | Default | Kind |
| --- | --- | --- |
| `PARA_FIFO_DEPTH` | `32'd16` | parameter |
| `PARA_FIFO_DATA_W` | `32'd32` | parameter |
| `LPARA_ADDR_W` | `$clog2(PARA_FIFO_DEPTH)` | parameter |

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `i_clk_wr` | input | 1 | wire | Write port | 25 |
| `i_wr_en` | input | 1 | wire | Write port | 26 |
| `i_wr_addr` | input | [LPARA_ADDR_W-1:0] | wire | Write port | 27 |
| `i_wr_data` | input | [PARA_FIFO_DATA_W-1:0] | wire | Write port | 28 |
| `i_clk_rd` | input | 1 | wire | Read port: accepted pop of the pointer controller | 31 |
| `i_rst_n_rd` | input | 1 | wire | Read port: accepted pop of the pointer controller | 32 |
| `i_rd_acc` | input | 1 | wire | Read port: accepted pop of the pointer controller | 33 |
| `o_rd_data` | output | [PARA_FIFO_DATA_W-1:0] | logic | Read port: accepted pop of the pointer controller | 34 |

### 5.28 `m_ospi_indirect`
Source: `rtl/m_ospi_indirect.sv:12`

| Parameter | Default | Kind |
| --- | --- | --- |
| `LPARA_CMD_DATA_W` | `32'd147` | parameter |
| `LPARA_RSP_DATA_W` | `32'd2` | parameter |

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `i_clk_apb` | input | 1 | wire | APB command clock and reset | 17 |
| `i_rst_n_apb` | input | 1 | wire | APB command clock and reset | 18 |
| `i_cmd_start` | input | 1 | wire | APB-visible command and configuration | 21 |
| `i_ctrl_en` | input | 1 | wire | APB-visible command and configuration | 22 |
| `i_ctrl_role` | input | 1 | wire | APB-visible command and configuration | 23 |
| `i_tgt_cs_active` | input | 1 | wire | APB-visible command and configuration | 24 |
| `i_ctrl_cpol` | input | 1 | wire | APB-visible command and configuration | 25 |
| `i_ctrl_cpha` | input | 1 | wire | APB-visible command and configuration | 26 |
| `i_ctrl_lsb_first` | input | 1 | wire | APB-visible command and configuration | 27 |
| `i_ctrl_divisor` | input | [15:0] | wire | APB-visible command and configuration | 28 |
| `i_cs_setup` | input | [7:0] | wire | APB-visible command and configuration | 29 |
| `i_cs_hold` | input | [7:0] | wire | APB-visible command and configuration | 30 |
| `i_cs_high` | input | [7:0] | wire | APB-visible command and configuration | 31 |
| `i_cs_sel` | input | [3:0] | wire | APB-visible command and configuration | 32 |
| `i_frame_word_len_m1` | input | [5:0] | wire | APB-visible command and configuration | 33 |
| `i_cmd_ddr` | input | 1 | wire | APB-visible command and configuration | 34 |
| `i_cmd_octal` | input | 1 | wire | APB-visible command and configuration | 35 |
| `i_cmd_ext_en` | input | 1 | wire | APB-visible command and configuration | 36 |
| `i_cmd_ext` | input | [7:0] | wire | APB-visible command and configuration | 37 |
| `i_cmd_format` | input | [2:0] | wire | APB-visible command and configuration | 38 |
| `i_cmd_opcode` | input | [7:0] | wire | APB-visible command and configuration | 39 |
| `i_cmd_addr` | input | [31:0] | wire | APB-visible command and configuration | 40 |
| `i_cmd_addr_bytes` | input | [1:0] | wire | APB-visible command and configuration | 41 |
| `i_cmd_dummy_cycles` | input | [7:0] | wire | APB-visible command and configuration | 42 |
| `i_cmd_rd` | input | 1 | wire | APB-visible command and configuration | 43 |
| `i_cmd_byte_count` | input | [15:0] | wire | APB-visible command and configuration | 44 |
| `o_cmd_start_hw_we` | output | 1 | logic | Hardware clear for the APB start bit and APB status events | 47 |
| `o_cmd_start_hw_data` | output | 1 | logic | Hardware clear for the APB start bit and APB status events | 48 |
| `o_busy` | output | 1 | logic | Hardware clear for the APB start bit and APB status events | 49 |
| `o_done_event` | output | 1 | logic | Hardware clear for the APB start bit and APB status events | 50 |
| `o_err_event` | output | 1 | logic | Hardware clear for the APB start bit and APB status events | 51 |
| `o_cmd_src_valid` | output | 1 | logic | APB-side command mailbox interface | 54 |
| `i_cmd_src_ready` | input | 1 | wire | APB-side command mailbox interface | 55 |
| `o_cmd_src_data` | output | [LPARA_CMD_DATA_W-1:0] | logic | APB-side command mailbox interface | 56 |
| `i_clk_serial` | input | 1 | wire | Serial-side response mailbox interface | 59 |
| `i_rst_n_serial` | input | 1 | wire | Serial-side response mailbox interface | 60 |
| `i_serial_cmd_done` | input | 1 | wire | Serial-side response mailbox interface | 61 |
| `i_serial_cmd_err` | input | 1 | wire | Serial-side response mailbox interface | 62 |
| `i_serial_cmd_flush` | input | 1 | wire | Serial-side response mailbox interface | 63 |
| `o_rsp_src_valid` | output | 1 | logic | Serial-side response mailbox interface | 64 |
| `i_rsp_src_ready` | input | 1 | wire | Serial-side response mailbox interface | 65 |
| `o_rsp_src_data` | output | [LPARA_RSP_DATA_W-1:0] | logic | Serial-side response mailbox interface | 66 |
| `i_rsp_dst_valid` | input | 1 | wire | APB-side response mailbox interface | 69 |
| `i_rsp_dst_data` | input | [LPARA_RSP_DATA_W-1:0] | wire | APB-side response mailbox interface | 70 |
| `o_rsp_dst_ready` | output | 1 | logic | APB-side response mailbox interface | 71 |

### 5.29 `m_ospi_mailbox`
Source: `rtl/m_ospi_mailbox.sv:12`

| Parameter | Default | Kind |
| --- | --- | --- |
| `PARA_DATA_W` | `32'd64` | parameter |

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `i_clk_src` | input | 1 | wire | Source clock and reset | 19 |
| `i_rst_n_src` | input | 1 | wire | Source clock and reset | 20 |
| `i_src_valid` | input | 1 | wire | Source request interface | 23 |
| `o_src_ready` | output | 1 | logic | Source request interface | 24 |
| `i_src_data` | input | [PARA_DATA_W-1:0] | wire | Source request interface | 25 |
| `i_clk_dst` | input | 1 | wire | Destination clock and reset | 28 |
| `i_rst_n_dst` | input | 1 | wire | Destination clock and reset | 29 |
| `o_dst_valid` | output | 1 | logic | Destination request interface | 32 |
| `i_dst_ready` | input | 1 | wire | Destination request interface | 33 |
| `o_dst_data` | output | [PARA_DATA_W-1:0] | logic | Destination request interface | 34 |

### 5.30 `m_ospi_pin_mux`
Source: `rtl/m_ospi_pin_mux.sv:12`

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `i_role_target` | input | 1 | wire | Role selection | 14 |
| `i_ctrl_io_o` | input | [7:0] | wire | Controller drive group | 17 |
| `i_ctrl_io_oe` | input | [7:0] | wire | Controller drive group | 18 |
| `i_tgt_io_o` | input | [7:0] | wire | Target drive group | 21 |
| `i_tgt_io_oe` | input | [7:0] | wire | Target drive group | 22 |
| `o_spi_io_o` | output | [7:0] | logic | Shared pad output group | 25 |
| `o_spi_io_oe` | output | [7:0] | logic | Shared pad output group | 26 |

### 5.31 `m_ospi_reset_sync`
Source: `rtl/m_ospi_reset_sync.sv:13`

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `i_clk_apb` | input | 1 | wire | Clock and reset inputs | 15 |
| `i_rst_n_apb` | input | 1 | wire | Clock and reset inputs | 16 |
| `i_clk_axi` | input | 1 | wire | Clock and reset inputs | 17 |
| `i_rst_n_axi` | input | 1 | wire | Clock and reset inputs | 18 |
| `i_clk_serial` | input | 1 | wire | Clock and reset inputs | 19 |
| `i_rst_n_serial` | input | 1 | wire | Clock and reset inputs | 20 |
| `i_scan_mode` | input | 1 | wire | Scan mode select and scan reset | 23 |
| `i_rst_n_scan` | input | 1 | wire | Scan mode select and scan reset | 24 |
| `o_rst_n_apb` | output | 1 | logic | Domain-local reset outputs | 27 |
| `o_rst_n_axi` | output | 1 | logic | Domain-local reset outputs | 28 |
| `o_rst_n_serial` | output | 1 | logic | Domain-local reset outputs | 29 |
| `o_rst_n_spi_tgt` | output | 1 | logic | Domain-local reset outputs | 30 |

### 5.32 `m_ospi_sync_bus`
Source: `rtl/m_ospi_sync_bus.sv:12`

| Parameter | Default | Kind |
| --- | --- | --- |
| `PARA_SYNC_W` | `32'd1` | parameter |

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `i_clk_dst` | input | 1 | wire | Destination clock and reset | 19 |
| `i_rst_n_dst` | input | 1 | wire | Destination clock and reset | 20 |
| `i_data_src` | input | [PARA_SYNC_W-1:0] | wire | Stable source and synchronized destination configuration | 23 |
| `o_data_dst` | output | [PARA_SYNC_W-1:0] | logic | Stable source and synchronized destination configuration | 24 |

### 5.33 `m_ospi_target_engine`
Source: `rtl/m_ospi_target_engine.sv:12`

| Parameter | Default | Kind |
| --- | --- | --- |
| `LPARA_TX_ONES` | `32'hFFFF_FFFF` | parameter |
| `LPARA_MIN_WORD_BITS` | `32'd4` | parameter |
| `LPARA_MAX_WORD_BITS` | `32'd32` | parameter |

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `i_clk_apb` | input | 1 | wire | APB status clock and reset | 18 |
| `i_rst_n_apb` | input | 1 | wire | APB status clock and reset | 19 |
| `i_clk_tgt_sample` | input | 1 | wire | Selected target sample and shift clocks | 22 |
| `i_clk_tgt_shift` | input | 1 | wire | Selected target sample and shift clocks | 23 |
| `i_rst_n_tgt` | input | 1 | wire | Selected target sample and shift clocks | 24 |
| `i_scan_mode` | input | 1 | wire | Scan mode select and scan reset | 27 |
| `i_rst_n_scan` | input | 1 | wire | Scan mode select and scan reset | 28 |
| `i_target_en` | input | 1 | wire | Target enable, frame and word configuration | 31 |
| `i_spi_cs_tgt_n` | input | 1 | wire | Target enable, frame and word configuration | 32 |
| `i_cpha_cfg` | input | 1 | wire | Target enable, frame and word configuration | 33 |
| `i_lsb_first_cfg` | input | 1 | wire | Target enable, frame and word configuration | 34 |
| `i_word_bits_cfg` | input | [5:0] | wire | Target enable, frame and word configuration | 35 |
| `i_target_apb` | input | 1 | wire | APB-domain role/enable and word-length legality for frame events | 38 |
| `i_word_bits_ok_apb` | input | 1 | wire | APB-domain role/enable and word-length legality for frame events | 39 |
| `i_head_valid` | input | 1 | wire | First-word APB holding slot | 42 |
| `i_head_data` | input | [31:0] | wire | First-word APB holding slot | 43 |
| `i_head_token` | input | 1 | wire | First-word APB holding slot | 44 |
| `o_head_pop` | output | 1 | logic | First-word APB holding slot | 45 |
| `i_tx_data` | input | [31:0] | wire | Tail TX FIFO | 48 |
| `i_tx_empty` | input | 1 | wire | Tail TX FIFO | 49 |
| `o_tx_pop` | output | 1 | logic | Tail TX FIFO | 50 |
| `i_rx_full` | input | 1 | wire | RX FIFO | 53 |
| `o_rx_data` | output | [31:0] | logic | RX FIFO | 54 |
| `o_rx_push` | output | 1 | logic | RX FIFO | 55 |
| `i_spi_io_i` | input | [3:0] | wire | Shared target pads and status events | 58 |
| `o_spi_io_o` | output | [3:0] | logic | Shared target pads and status events | 59 |
| `o_spi_io_oe` | output | [3:0] | logic | Shared target pads and status events | 60 |
| `o_frame_done` | output | 1 | logic | Shared target pads and status events | 61 |
| `o_frame_cfg_err` | output | 1 | logic | Shared target pads and status events | 62 |
| `o_tx_err_tgl` | output | 1 | logic | Shared target pads and status events | 63 |
| `o_rx_full_err_tgl` | output | 1 | logic | Shared target pads and status events | 64 |
| `o_rx_partial_err` | output | 1 | logic | Shared target pads and status events | 65 |

### 5.34 `m_ospi_target_tx_head`
Source: `rtl/m_ospi_target_tx_head.sv:12`

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `i_clk_apb` | input | 1 | wire | APB source clock and reset | 14 |
| `i_rst_n_apb` | input | 1 | wire | APB source clock and reset | 15 |
| `i_head_push` | input | 1 | wire | APB write and status | 18 |
| `i_head_data` | input | [31:0] | wire | APB write and status | 19 |
| `o_head_full` | output | 1 | logic | APB write and status | 20 |
| `o_head_data` | output | [31:0] | logic | APB write and status | 21 |
| `o_head_token` | output | 1 | logic | APB write and status | 22 |
| `i_clk_tgt_sample` | input | 1 | wire | Target sample-edge clock and reset | 25 |
| `i_rst_n_tgt_sample` | input | 1 | wire | Target sample-edge clock and reset | 26 |
| `i_head_pop` | input | 1 | wire | Target consumption event | 29 |

### 5.35 `m_ospi_tgt_fifo_clock`
Source: `rtl/m_ospi_tgt_fifo_clock.sv:15`

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `i_clk_spi_tgt` | input | 1 | wire | External target SCLK and frame control | 17 |
| `i_spi_cs_tgt_n` | input | 1 | wire | External target SCLK and frame control | 18 |
| `i_rst_n_tgt` | input | 1 | wire | External target SCLK and frame control | 19 |
| `i_scan_mode` | input | 1 | wire | Scan mode select and scan clock | 22 |
| `i_clk_scan` | input | 1 | wire | Scan mode select and scan clock | 23 |
| `i_shift_edge_rise` | input | 1 | wire | Quasi-static edge selector from APB: 1 = shift on the rising SCLK edge | 26 |
| `i_head_valid` | input | 1 | wire | APB TX-head slot state, sampled at the CS-active edge | 29 |
| `i_head_token` | input | 1 | wire | APB TX-head slot state, sampled at the CS-active edge | 30 |
| `o_head_valid_cfg` | output | 1 | logic | APB TX-head slot state, sampled at the CS-active edge | 31 |
| `o_head_token_cfg` | output | 1 | logic | APB TX-head slot state, sampled at the CS-active edge | 32 |
| `o_clk_tgt_shift` | output | 1 | logic | Selected positive-edge target clocks | 35 |
| `o_clk_tgt_sample` | output | 1 | logic | Selected positive-edge target clocks | 36 |

### 5.36 `m_ospi_xip_rsp_pack`
Source: `rtl/m_ospi_xip_rsp_pack.sv:12`

| Parameter | Default | Kind |
| --- | --- | --- |
| `PARA_AXI_DATA_W` | `32'd32` | parameter |
| `LPARA_FIFO_DATA_W` | `32'd36` | parameter |
| `LPARA_BUS_BYTES` | `PARA_AXI_DATA_W / 32'd8` | parameter |
| `LPARA_BUS_BYTE_LSB` | `$clog2(LPARA_BUS_BYTES)` | parameter |
| `LPARA_BYTE_W` | `32'd8` | parameter |
| `LPARA_COUNT_W` | `32'd3` | parameter |
| `LPARA_FIFO_COUNT_LSB` | `32'd32` | parameter |
| `LPARA_RESP_OKAY` | `32'd0` | parameter |
| `LPARA_RESP_SLVERR` | `32'd2` | parameter |

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `i_clk_axi` | input | 1 | wire | AXI response clock and reset | 27 |
| `i_rst_n_axi` | input | 1 | wire | AXI response clock and reset | 28 |
| `i_burst_active` | input | 1 | wire | Current accepted burst metadata from the AXI XIP subordinate | 31 |
| `i_burst_lane` | input | [LPARA_BUS_BYTE_LSB-1:0] | wire | Current accepted burst metadata from the AXI XIP subordinate | 32 |
| `i_burst_len` | input | [7:0] | wire | Current accepted burst metadata from the AXI XIP subordinate | 33 |
| `i_burst_size` | input | [2:0] | wire | Current accepted burst metadata from the AXI XIP subordinate | 34 |
| `i_fifo_data` | input | [LPARA_FIFO_DATA_W-1:0] | wire | Asynchronous FIFO read side | 37 |
| `i_fifo_empty` | input | 1 | wire | Asynchronous FIFO read side | 38 |
| `o_fifo_pop` | output | 1 | logic | Asynchronous FIFO read side | 39 |
| `o_rsp_valid` | output | 1 | logic | AXI response stream toward the XIP subordinate | 42 |
| `i_rsp_ready` | input | 1 | wire | AXI response stream toward the XIP subordinate | 43 |
| `o_rsp_data` | output | [PARA_AXI_DATA_W-1:0] | logic | AXI response stream toward the XIP subordinate | 44 |
| `o_rsp_resp` | output | [1:0] | logic | AXI response stream toward the XIP subordinate | 45 |
| `o_rsp_last` | output | 1 | logic | AXI response stream toward the XIP subordinate | 46 |

### 5.37 `m_ospi_xip_serial`
Source: `rtl/m_ospi_xip_serial.sv:12`

| Parameter | Default | Kind |
| --- | --- | --- |
| `PARA_AXI_ADDR_W` | `32'd32` | parameter |
| `PARA_AXI_ID_W` | `32'd1` | parameter |
| `LPARA_CMD_DATA_W` | `32'd147` | parameter |
| `LPARA_REQ_LEN_W` | `32'd8` | parameter |
| `LPARA_REQ_SIZE_W` | `32'd3` | parameter |
| `LPARA_REQ_ADDR_LSB` | `LPARA_CMD_DATA_W` | parameter |
| `LPARA_REQ_LEN_LSB` | `LPARA_REQ_ADDR_LSB + PARA_AXI_ADDR_W` | parameter |
| `LPARA_REQ_SIZE_LSB` | `LPARA_REQ_LEN_LSB + LPARA_REQ_LEN_W` | parameter |
| `LPARA_REQ_ID_LSB` | `LPARA_REQ_SIZE_LSB + LPARA_REQ_SIZE_W` | parameter |
| `LPARA_REQ_DATA_W` | `LPARA_REQ_ID_LSB + PARA_AXI_ID_W` | parameter |
| `LPARA_BYTES_PER_WORD` | `32'd4` | parameter |
| `LPARA_RSP_DATA_W` | `32'd36` | parameter |

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `i_clk_serial` | input | 1 | wire | Controller clock and reset | 33 |
| `i_rst_n_serial` | input | 1 | wire | Controller clock and reset | 34 |
| `i_req_valid` | input | 1 | wire | XIP request received from the AXI-domain mailbox | 37 |
| `o_req_ready` | output | 1 | logic | XIP request received from the AXI-domain mailbox | 38 |
| `i_req_data` | input | [LPARA_REQ_DATA_W-1:0] | wire | XIP request received from the AXI-domain mailbox | 39 |
| `o_xip_cmd_valid` | output | 1 | logic | XIP request accepted by the serial-domain arbiter | 42 |
| `i_xip_cmd_ready` | input | 1 | wire | XIP request accepted by the serial-domain arbiter | 43 |
| `o_xip_cmd_data` | output | [LPARA_CMD_DATA_W-1:0] | logic | XIP request accepted by the serial-domain arbiter | 44 |
| `i_xip_cmd_done` | input | 1 | wire | XIP request accepted by the serial-domain arbiter | 45 |
| `i_xip_cmd_err` | input | 1 | wire | XIP request accepted by the serial-domain arbiter | 46 |
| `i_engine_rx_push` | input | 1 | wire | Controller RX stream and AXI-response FIFO write side | 49 |
| `i_engine_rx_data` | input | [31:0] | wire | Controller RX stream and AXI-response FIFO write side | 50 |
| `i_rsp_fifo_full` | input | 1 | wire | Controller RX stream and AXI-response FIFO write side | 51 |
| `i_rsp_fifo_afull` | input | 1 | wire | Controller RX stream and AXI-response FIFO write side | 52 |
| `o_engine_rx_stall` | output | 1 | logic | Controller RX stream and AXI-response FIFO write side | 53 |
| `o_rsp_fifo_push` | output | 1 | logic | Controller RX stream and AXI-response FIFO write side | 54 |
| `o_rsp_fifo_data` | output | [LPARA_RSP_DATA_W-1:0] | logic | Controller RX stream and AXI-response FIFO write side | 55 |

### 5.38 `m_vlsit_afifo_cell_sync`
Source: `rtl_lib/m_vlsit_afifo_cell_sync.sv:25`

| Parameter | Default | Kind |
| --- | --- | --- |
| `PARA_AFIFO_CELL_RST_VAL` | `0` | parameter |
| `PARA_AFIFO_CELL_TYPE` | `2` | parameter |
| `LPARA_TYPE_BYPASS` | `32'd0` | parameter |
| `LPARA_TYPE_DFF2` | `32'd1` | parameter |
| `LPARA_TYPE_SYNC2` | `32'd2` | parameter |
| `LPARA_TYPE_SYNC3` | `32'd3` | parameter |
| `SIM_STAGE` | `(PARA_AFIFO_CELL_TYPE == LPARA_TYPE_DFF2) ? 2 : (PARA_AFIFO_CELL_TYPE > 32'd4) ? 4 : int'(PARA_AFIFO_CELL_TYPE)` | localparam |

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `i_clk_dst` | input | 1 | wire | Destination clock and reset | 42 |
| `i_rst_n_dst` | input | 1 | wire | Destination clock and reset | 43 |
| `i_d` | input | 1 | wire | Cell data | 46 |
| `o_q` | output | 1 | logic | Cell data | 47 |

### 5.39 `m_vlsit_afifo_rd`
Source: `rtl/m_vlsit_afifo_rd.sv:22`

| Parameter | Default | Kind |
| --- | --- | --- |
| `PARA_AFIFO_DEPTH` | `8` | parameter |
| `PARA_AFIFO_DATA_W` | `32` | parameter |
| `PARA_AFIFO_CELL_TYPE` | `2` | parameter |
| `LPARA_ADDR_W` | `$clog2(PARA_AFIFO_DEPTH)` | parameter |
| `LPARA_PTR_W` | `LPARA_ADDR_W + 32'd1` | parameter |

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `i_clk_rd` | input | 1 | wire | Read clock and reset | 41 |
| `i_rst_n_rd` | input | 1 | wire | Read clock and reset | 42 |
| `i_rd_en` | input | 1 | wire | Read interface | 45 |
| `i_empty_thr` | input | [LPARA_PTR_W-1:0] | wire | Read interface | 46 |
| `o_rd_data` | output | [PARA_AFIFO_DATA_W-1:0] | logic | Read interface | 47 |
| `o_empty` | output | 1 | logic | Read interface | 48 |
| `o_empty_thr` | output | 1 | logic | Read interface | 49 |
| `o_underflow` | output | 1 | logic | Read interface | 50 |
| `o_rd_blk` | output | 1 | logic | Read interface | 51 |
| `i_req_wr` | input | 1 | wire | Software reset handshake with the write side | 54 |
| `o_ack_rd` | output | 1 | logic | Software reset handshake with the write side | 55 |
| `i_wr_gray` | input | [LPARA_PTR_W-1:0] | wire | Gray pointer crossing | 58 |
| `o_rd_gray` | output | [LPARA_PTR_W-1:0] | logic | Gray pointer crossing | 59 |
| `o_mem_rd_addr` | output | [LPARA_ADDR_W-1:0] | logic | Memory read port | 62 |
| `i_mem_rd_data` | input | [PARA_AFIFO_DATA_W-1:0] | wire | Memory read port | 63 |

### 5.40 `m_vlsit_afifo_sync`
Source: `rtl/m_vlsit_afifo_sync.sv:17`

| Parameter | Default | Kind |
| --- | --- | --- |
| `PARA_AFIFO_SYNC_W` | `1` | parameter |
| `PARA_AFIFO_SYNC_RST_VAL` | `0` | parameter |
| `PARA_AFIFO_CELL_TYPE` | `2` | parameter |

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `i_clk_dst` | input | 1 | wire | Destination clock and reset | 35 |
| `i_rst_n_dst` | input | 1 | wire | Destination clock and reset | 36 |
| `i_data` | input | [PARA_AFIFO_SYNC_W-1:0] | wire | Synchronized data | 39 |
| `o_data` | output | [PARA_AFIFO_SYNC_W-1:0] | logic | Synchronized data | 40 |

### 5.41 `m_vlsit_afifo_wr`
Source: `rtl/m_vlsit_afifo_wr.sv:21`

| Parameter | Default | Kind |
| --- | --- | --- |
| `PARA_AFIFO_DEPTH` | `8` | parameter |
| `PARA_AFIFO_DATA_W` | `32` | parameter |
| `PARA_AFIFO_CELL_TYPE` | `2` | parameter |
| `LPARA_ADDR_W` | `$clog2(PARA_AFIFO_DEPTH)` | parameter |
| `LPARA_PTR_W` | `LPARA_ADDR_W + 32'd1` | parameter |
| `LPARA_FULL_MSK` | `32'd3 << (LPARA_PTR_W - 32'd2)` | parameter |

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `i_clk_wr` | input | 1 | wire | Write clock and reset | 41 |
| `i_rst_n_wr` | input | 1 | wire | Write clock and reset | 42 |
| `i_wr_en` | input | 1 | wire | Write interface | 45 |
| `i_wr_data` | input | [PARA_AFIFO_DATA_W-1:0] | wire | Write interface | 46 |
| `i_full_thr` | input | [LPARA_PTR_W-1:0] | wire | Write interface | 47 |
| `o_full` | output | 1 | logic | Write interface | 48 |
| `o_full_thr` | output | 1 | logic | Write interface | 49 |
| `o_overflow` | output | 1 | logic | Write interface | 50 |
| `i_rst_n_sw` | input | 1 | wire | Software reset and handshake with the read side | 53 |
| `o_sw_rst_busy` | output | 1 | logic | Software reset and handshake with the read side | 54 |
| `o_req_wr` | output | 1 | logic | Software reset and handshake with the read side | 55 |
| `i_ack_rd` | input | 1 | wire | Software reset and handshake with the read side | 56 |
| `i_rd_gray` | input | [LPARA_PTR_W-1:0] | wire | Gray pointer crossing | 59 |
| `o_wr_gray` | output | [LPARA_PTR_W-1:0] | logic | Gray pointer crossing | 60 |
| `o_mem_wr_en` | output | 1 | logic | Memory write port | 63 |
| `o_mem_wr_addr` | output | [LPARA_ADDR_W-1:0] | logic | Memory write port | 64 |
| `o_mem_wr_data` | output | [PARA_AFIFO_DATA_W-1:0] | logic | Memory write port | 65 |

### 5.42 `m_vlsit_csr_ospi`
Source: `rtl/csr/m_vlsit_csr_ospi.sv:15`

| Parameter | Default | Kind |
| --- | --- | --- |
| `PARA_ASYNCHRONOUS` | `32'd0` | parameter |
| `LPARA_ADDR_W` | `32'd16` | parameter |
| `LPARA_DATA_W` | `32'd32` | parameter |
| `LPARA_STRB_W` | `32'd4` | parameter |
| `LPARA_SYNC_STAGES` | `32'd2` | parameter |
| `LPARA_OSPI_CTRL_OFFSET` | `32'h0000` | parameter |
| `LPARA_OSPI_CLKDIV_OFFSET` | `32'h0004` | parameter |
| `LPARA_OSPI_FRAME_OFFSET` | `32'h0008` | parameter |
| `LPARA_OSPI_XIP_CFG_OFFSET` | `32'h000c` | parameter |
| `LPARA_OSPI_XIP_MODE_OFFSET` | `32'h0010` | parameter |
| `LPARA_OSPI_CMD_OFFSET` | `32'h0014` | parameter |
| `LPARA_OSPI_ADDR_OFFSET` | `32'h0018` | parameter |
| `LPARA_OSPI_LEN_OFFSET` | `32'h001c` | parameter |
| `LPARA_OSPI_STS_OFFSET` | `32'h0020` | parameter |
| `LPARA_OSPI_IRQ_RAW_OFFSET` | `32'h0024` | parameter |
| `LPARA_OSPI_IRQ_EN_OFFSET` | `32'h0028` | parameter |
| `LPARA_OSPI_IRQ_INJ_OFFSET` | `32'h002c` | parameter |
| `LPARA_OSPI_IRQ_STS_OFFSET` | `32'h0030` | parameter |
| `LPARA_OSPI_CS_CFG_OFFSET` | `32'h0034` | parameter |
| `LPARA_OSPI_ID_OFFSET` | `32'h0038` | parameter |
| `LPARA_OSPI_OPEXT_OFFSET` | `32'h003c` | parameter |
| `LPARA_OSPI_CAP_OFFSET` | `32'h0040` | parameter |

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `i_clk_apb` | input | 1 | wire | APB clock and reset | 43 |
| `i_rst_n_apb` | input | 1 | wire | APB clock and reset | 44 |
| `i_clk_reg` | input | 1 | wire | Register clock and reset (used only in asynchronous mode) | 47 |
| `i_rst_n_reg` | input | 1 | wire | Register clock and reset (used only in asynchronous mode) | 48 |
| `i_apb_psel` | input | 1 | wire | APB slave interface | 51 |
| `i_apb_penable` | input | 1 | wire | APB slave interface | 52 |
| `i_apb_pwrite` | input | 1 | wire | APB slave interface | 53 |
| `i_apb_paddr` | input | [LPARA_ADDR_W-1:0] | wire | APB slave interface | 54 |
| `i_apb_pwdata` | input | [LPARA_DATA_W-1:0] | wire | APB slave interface | 55 |
| `i_apb_pstrb` | input | [LPARA_STRB_W-1:0] | wire | APB slave interface | 56 |
| `i_apb_pprot` | input | [2:0] | wire | APB slave interface | 57 |
| `o_apb_pready` | output | 1 | logic | APB slave interface | 58 |
| `o_apb_pslverr` | output | 1 | logic | APB slave interface | 59 |
| `o_apb_prdata` | output | [LPARA_DATA_W-1:0] | logic | APB slave interface | 60 |
| `i_protect_en` | input | 1 | wire | Access check control | 63 |
| `i_slverr_en` | input | 1 | wire | Access check control | 64 |
| `o_ospi_ctrl_lsb_first` | output | 1 | logic | Register ospi_ctrl | 67 |
| `o_ospi_ctrl_cpha` | output | 1 | logic | Register ospi_ctrl | 68 |
| `o_ospi_ctrl_cpol` | output | 1 | logic | Register ospi_ctrl | 69 |
| `o_ospi_ctrl_role` | output | 1 | logic | Register ospi_ctrl | 70 |
| `o_ospi_ctrl_en` | output | 1 | logic | Register ospi_ctrl | 71 |
| `o_ospi_clkdiv_divisor` | output | [15:0] | logic | Register ospi_clkdiv | 74 |
| `o_ospi_frame_word_len_m1` | output | [5:0] | logic | Register ospi_frame | 77 |
| `o_ospi_xip_cfg_ddr` | output | 1 | logic | Register ospi_xip_cfg | 80 |
| `o_ospi_xip_cfg_octal` | output | 1 | logic | Register ospi_xip_cfg | 81 |
| `o_ospi_xip_cfg_dummy_cyc` | output | [7:0] | logic | Register ospi_xip_cfg | 82 |
| `o_ospi_xip_cfg_format` | output | [2:0] | logic | Register ospi_xip_cfg | 83 |
| `o_ospi_xip_cfg_addr_bytes` | output | [1:0] | logic | Register ospi_xip_cfg | 84 |
| `o_ospi_xip_cfg_opcode` | output | [7:0] | logic | Register ospi_xip_cfg | 85 |
| `o_ospi_xip_cfg_en` | output | 1 | logic | Register ospi_xip_cfg | 86 |
| `o_ospi_xip_mode_mode_count` | output | [4:0] | logic | Register ospi_xip_mode | 89 |
| `o_ospi_xip_mode_mode_value` | output | [7:0] | logic | Register ospi_xip_mode | 90 |
| `o_ospi_cmd_start` | output | 1 | logic | Register ospi_cmd | 93 |
| `i_hw_wdata_ospi_cmd_start` | input | 1 | wire | Register ospi_cmd | 94 |
| `i_hw_we_ospi_cmd_start` | input | 1 | wire | Register ospi_cmd | 95 |
| `o_ospi_cmd_ddr` | output | 1 | logic | Register ospi_cmd | 96 |
| `o_ospi_cmd_octal` | output | 1 | logic | Register ospi_cmd | 97 |
| `o_ospi_cmd_rd` | output | 1 | logic | Register ospi_cmd | 98 |
| `o_ospi_cmd_dummy_cyc` | output | [7:0] | logic | Register ospi_cmd | 99 |
| `o_ospi_cmd_addr_bytes` | output | [1:0] | logic | Register ospi_cmd | 100 |
| `o_ospi_cmd_format` | output | [2:0] | logic | Register ospi_cmd | 101 |
| `o_ospi_cmd_opcode` | output | [7:0] | logic | Register ospi_cmd | 102 |
| `o_ospi_addr_addr` | output | [31:0] | logic | Register ospi_addr | 105 |
| `o_ospi_len_byte_count` | output | [15:0] | logic | Register ospi_len | 108 |
| `i_ospi_sts_err_code` | input | [2:0] | wire | Register ospi_sts | 111 |
| `i_ospi_sts_rx_empty` | input | 1 | wire | Register ospi_sts | 112 |
| `i_ospi_sts_rx_full` | input | 1 | wire | Register ospi_sts | 113 |
| `i_ospi_sts_tx_empty` | input | 1 | wire | Register ospi_sts | 114 |
| `i_ospi_sts_tx_full` | input | 1 | wire | Register ospi_sts | 115 |
| `i_ospi_sts_busy` | input | 1 | wire | Register ospi_sts | 116 |
| `o_ospi_irq_raw_fl_err` | output | 1 | logic | Register ospi_irq_raw | 119 |
| `i_hw_wdata_ospi_irq_raw_fl_err` | input | 1 | wire | Register ospi_irq_raw | 120 |
| `i_hw_we_ospi_irq_raw_fl_err` | input | 1 | wire | Register ospi_irq_raw | 121 |
| `o_ospi_irq_raw_rx_err` | output | 1 | logic | Register ospi_irq_raw | 122 |
| `i_hw_wdata_ospi_irq_raw_rx_err` | input | 1 | wire | Register ospi_irq_raw | 123 |
| `i_hw_we_ospi_irq_raw_rx_err` | input | 1 | wire | Register ospi_irq_raw | 124 |
| `o_ospi_irq_raw_tx_err` | output | 1 | logic | Register ospi_irq_raw | 125 |
| `i_hw_wdata_ospi_irq_raw_tx_err` | input | 1 | wire | Register ospi_irq_raw | 126 |
| `i_hw_we_ospi_irq_raw_tx_err` | input | 1 | wire | Register ospi_irq_raw | 127 |
| `o_ospi_irq_raw_done` | output | 1 | logic | Register ospi_irq_raw | 128 |
| `i_hw_wdata_ospi_irq_raw_done` | input | 1 | wire | Register ospi_irq_raw | 129 |
| `i_hw_we_ospi_irq_raw_done` | input | 1 | wire | Register ospi_irq_raw | 130 |
| `o_ospi_irq_en_fl_err` | output | 1 | logic | Register ospi_irq_en | 133 |
| `o_ospi_irq_en_rx_err` | output | 1 | logic | Register ospi_irq_en | 134 |
| `o_ospi_irq_en_tx_err` | output | 1 | logic | Register ospi_irq_en | 135 |
| `o_ospi_irq_en_done` | output | 1 | logic | Register ospi_irq_en | 136 |
| `o_ospi_irq_inj_fl_err` | output | 1 | logic | Register ospi_irq_inj | 139 |
| `o_ospi_irq_inj_rx_err` | output | 1 | logic | Register ospi_irq_inj | 140 |
| `o_ospi_irq_inj_tx_err` | output | 1 | logic | Register ospi_irq_inj | 141 |
| `o_ospi_irq_inj_done` | output | 1 | logic | Register ospi_irq_inj | 142 |
| `i_ospi_irq_sts_fl_err` | input | 1 | wire | Register ospi_irq_sts | 145 |
| `i_ospi_irq_sts_rx_err` | input | 1 | wire | Register ospi_irq_sts | 146 |
| `i_ospi_irq_sts_tx_err` | input | 1 | wire | Register ospi_irq_sts | 147 |
| `i_ospi_irq_sts_done` | input | 1 | wire | Register ospi_irq_sts | 148 |
| `o_ospi_cs_cfg_cs_high` | output | [7:0] | logic | Register ospi_cs_cfg | 151 |
| `o_ospi_cs_cfg_cs_hold` | output | [7:0] | logic | Register ospi_cs_cfg | 152 |
| `o_ospi_cs_cfg_cs_setup` | output | [7:0] | logic | Register ospi_cs_cfg | 153 |
| `o_ospi_cs_cfg_cs_sel` | output | [3:0] | logic | Register ospi_cs_cfg | 154 |
| `i_ospi_id_ip_id` | input | [15:0] | wire | Register ospi_id | 157 |
| `i_ospi_id_ver_major` | input | [7:0] | wire | Register ospi_id | 158 |
| `i_ospi_id_ver_minor` | input | [7:0] | wire | Register ospi_id | 159 |
| `o_ospi_opext_xip_ext_en` | output | 1 | logic | Register ospi_opext | 162 |
| `o_ospi_opext_xip_ext` | output | [7:0] | logic | Register ospi_opext | 163 |
| `o_ospi_opext_cmd_ext_en` | output | 1 | logic | Register ospi_opext | 164 |
| `o_ospi_opext_cmd_ext` | output | [7:0] | logic | Register ospi_opext | 165 |
| `i_ospi_cap_data_lanes` | input | [3:0] | wire | Register ospi_cap | 168 |
| `i_ospi_cap_ddr` | input | 1 | wire | Register ospi_cap | 169 |
| `i_ospi_cap_spi_mode` | input | [1:0] | wire | Register ospi_cap | 170 |

### 5.43 `m_vlsit_csr_sync`
Source: `rtl/csr/m_vlsit_csr_sync.sv:17`

| Parameter | Default | Kind |
| --- | --- | --- |
| `PARA_LEVELS` | `2` | parameter |

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `i_clk_dst` | input | 1 | wire | Destination clock and reset | 24 |
| `i_rst_n_dst` | input | 1 | wire | Destination clock and reset | 25 |
| `i_d` | input | 1 | wire | Synchronized bit | 28 |
| `o_q` | output | 1 | logic | Synchronized bit | 29 |

### 5.44 `m_vlsit_event_sync`
Source: `rtl_lib/m_vlsit_event_sync.sv:14`

| Parameter | Default | Kind |
| --- | --- | --- |
| `PARA_EVENT_SYNC_W` | `32'd1` | parameter |
| `PARA_EVENT_SYNC_CELL_TYPE` | `32'd2` | parameter |

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `i_clk_src` | input | 1 | wire | Source event clock and reset | 26 |
| `i_rst_n_src` | input | 1 | wire | Source event clock and reset | 27 |
| `i_clk_dst` | input | 1 | wire | Destination event clock and reset | 30 |
| `i_rst_n_dst` | input | 1 | wire | Destination event clock and reset | 31 |
| `i_event_src` | input | [PARA_EVENT_SYNC_W-1:0] | wire | Source pulse vector and destination pulse vector | 34 |
| `o_event_dst` | output | [PARA_EVENT_SYNC_W-1:0] | logic | Source pulse vector and destination pulse vector | 35 |

### 5.45 `m_vlsit_rst_sync`
Source: `rtl_lib/m_vlsit_rst_sync.sv:23`

| Parameter | Default | Kind |
| --- | --- | --- |
| `PARA_RST_SYNC_TYPE` | `2` | parameter |
| `LPARA_TYPE_DFF2` | `32'd1` | parameter |
| `LPARA_TYPE_SYNC2` | `32'd2` | parameter |
| `LPARA_TYPE_SYNC3` | `32'd3` | parameter |
| `SIM_STAGE` | `(PARA_RST_SYNC_TYPE == 32'd1) ? 2 : (PARA_RST_SYNC_TYPE > 32'd4) ? 4 : int'(PARA_RST_SYNC_TYPE)` | localparam |

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `i_clk_dst` | input | 1 | wire | Destination clock and source reset | 34 |
| `i_rst_n_src` | input | 1 | wire | Destination clock and source reset | 35 |
| `o_rst_n_dst` | output | 1 | logic | Synchronized reset | 38 |

### 5.46 `m_vlsit_tie`
Source: `rtl_lib/m_vlsit_tie.sv:17`

| Parameter | Default | Kind |
| --- | --- | --- |
| `PARA_TIE_WIDTH` | `1` | parameter |
| `PARA_TIE_VALUE` | `0` | parameter |

| Port | Direction | Width | Type | Function | Line |
| --- | --- | --- | --- | --- | --- |
| `o_tie` | output | [PARA_TIE_WIDTH-1:0] | logic | Tied output | 29 |

## 6. CSR map
Source: `spec/ospi_CSR_Specification_RTL.xlsx`, sheet CSR. The change adds registers (8.7), so the same workbook is updated after approval. Reserved fields are not listed.

| Offset | Register | Field | Bits | Access | Reset | Function | Evidence |
|---|---|---|---|---|---|---|---|
| 0x0 | `ospi_ctrl` | `lsb_first` | [4] | rw | 0x0 | Bit order. Selects whether the serial engine transfers the most or least significant bit first | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x0 | `ospi_ctrl` | `cpha` | [3] | rw | 0x0 | Clock phase. Selects the sampling edge relative to the configured SCLK polarity | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x0 | `ospi_ctrl` | `cpol` | [2] | rw | 0x0 | Clock polarity. Selects the idle level of SCLK in Standard SPI modes | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x0 | `ospi_ctrl` | `role` | [1] | rw | 0x0 | OSPI role. Selects controller or Standard SPI target operation for the shared engine | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x0 | `ospi_ctrl` | `en` | [0] | rw | 0x0 | OSPI enable. Allows the shared serial engine to accept a controller or target operation | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x4 | `ospi_clkdiv` | `divisor` | [15:0] | rw | 0xFFFF | SCLK divisor. Sets the controller clock period as two reference-clock periods times divisor plus one | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x8 | `ospi_frame` | `word_len_m1` | [5:0] | rw | 0x7 | Word length minus one. Encodes a Standard SPI transfer word from 4 through 32 bits | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0xC | `ospi_xip_cfg` | `ddr` | [30] | rw | 0x0 | Double data rate. Transfers opcode, address and data on both SCLK edges (8D-8D-8D) and samples read data with the data strobe i_spi_dqs | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0xC | `ospi_xip_cfg` | `octal` | [29] | rw | 0x0 | Octal lanes. Doubles every four-lane phase of the selected format to eight lanes: format 3 becomes 1-1-8, format 4 becomes 1-8-8 and format 5 becomes 8-8-8 | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0xC | `ospi_xip_cfg` | `dummy_cyc` | [28:21] | rw | 0x0 | Dummy-cycle count. Selects idle serial clock cycles between the address/mode phase and returned flash data | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0xC | `ospi_xip_cfg` | `format` | [20:18] | rw | 0x0 | XIP lane format. Selects the configured command/address/data lane pattern used for reads | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0xC | `ospi_xip_cfg` | `addr_bytes` | [17:16] | rw | 0x0 | Address byte count. Selects three-byte or four-byte flash addressing for XIP requests | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0xC | `ospi_xip_cfg` | `opcode` | [15:8] | rw | 0x03 | Read opcode. Selects the flash-specific instruction byte for XIP reads | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0xC | `ospi_xip_cfg` | `en` | [0] | rw | 0x0 | XIP enable. Allows AXI4 reads to be translated into flash read transactions | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x10 | `ospi_xip_mode` | `mode_count` | [12:8] | rw | 0x0 | Mode-bit count. Selects how many low-order mode_value bits are transmitted | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x10 | `ospi_xip_mode` | `mode_value` | [7:0] | rw | 0x0 | Mode-bit value. Supplies up to eight optional mode bits after the flash address phase | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x14 | `ospi_cmd` | `start` | [31] | rwi | 0x0 | Start request. Starts the programmed indirect transaction and is cleared by hardware when accepted | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x14 | `ospi_cmd` | `ddr` | [23] | rw | 0x0 | Double data rate. Transfers opcode, address and data on both SCLK edges (8D-8D-8D) and samples read data with the data strobe i_spi_dqs | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x14 | `ospi_cmd` | `octal` | [22] | rw | 0x0 | Octal lanes. Doubles every four-lane phase of the selected format to eight lanes: format 3 becomes 1-1-8, format 4 becomes 1-8-8 and format 5 becomes 8-8-8 | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x14 | `ospi_cmd` | `rd` | [21] | rw | 0x0 | Data direction. Selects whether the indirect operation receives or transmits data after the command/address phases | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x14 | `ospi_cmd` | `dummy_cyc` | [20:13] | rw | 0x0 | Indirect dummy-cycle count. Selects idle serial clock cycles after the opcode, address and mode phases | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x14 | `ospi_cmd` | `addr_bytes` | [12:11] | rw | 0x0 | Indirect address byte count. Selects no address, three-byte address or four-byte address | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x14 | `ospi_cmd` | `format` | [10:8] | rw | 0x0 | Indirect lane format. Selects one of the supported command/address/data lane patterns | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x14 | `ospi_cmd` | `opcode` | [7:0] | rw | 0x0 | Indirect opcode. Selects the flash instruction used by the software-started operation | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x18 | `ospi_addr` | `addr` | [31:0] | rw | 0x0 | Flash address. Selects the byte address used by an indirect command with an address phase | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x1C | `ospi_len` | `byte_count` | [15:0] | rw | 0x0 | Data count. Sets the length of an indirect data phase: payload bytes when ospi_frame.word_len_m1 is 7, otherwise words of word_len_m1 + 1 bits (format 1-1-1 only) | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x20 | `ospi_sts` | `err_code` | [7:5] | ro | 0x0 | Error code. Reports the last selected command-engine or FIFO error class | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x20 | `ospi_sts` | `rx_empty` | [4] | ro | 0x1 | Receive FIFO empty. Indicates that no received data word is available | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x20 | `ospi_sts` | `rx_full` | [3] | ro | 0x0 | Receive FIFO full. Indicates that no additional RX data word can be stored | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x20 | `ospi_sts` | `tx_empty` | [2] | ro | 0x1 | Transmit FIFO empty. Indicates that no queued TX data word is available | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x20 | `ospi_sts` | `tx_full` | [1] | ro | 0x0 | Transmit FIFO full. Indicates that no additional TX data word can be accepted | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x20 | `ospi_sts` | `busy` | [0] | ro | 0x0 | Engine busy. Software waits for zero before changing role or transfer configuration | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x24 | `ospi_irq_raw` | `fl_err` | [3] | w1c | 0x0 | Command or configuration error event. An indirect command was invalid, was started when the IP could not accept it, or was flushed; a role change was refused because the IP was busy; or a target frame used an illegal word length | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x24 | `ospi_irq_raw` | `rx_err` | [2] | w1c | 0x0 | Receive FIFO error event. A received word was lost because the RX FIFO was full, or a target frame ended in the middle of a word | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x24 | `ospi_irq_raw` | `tx_err` | [1] | w1c | 0x0 | Transmit FIFO error event. A transmit word was due in an indirect write or in a target frame and no data was available | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x24 | `ospi_irq_raw` | `done` | [0] | w1c | 0x0 | Command completion event. An indirect command finished without error; or, in target role, the target chip select rose after a frame with a legal word length | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x28 | `ospi_irq_en` | `fl_err` | [3] | rw | 0x0 | Command or configuration error event. An indirect command was invalid, was started when the IP could not accept it, or was flushed; a role change was refused because the IP was busy; or a target frame used an illegal word length | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x28 | `ospi_irq_en` | `rx_err` | [2] | rw | 0x0 | Receive FIFO error event. A received word was lost because the RX FIFO was full, or a target frame ended in the middle of a word | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x28 | `ospi_irq_en` | `tx_err` | [1] | rw | 0x0 | Transmit FIFO error event. A transmit word was due in an indirect write or in a target frame and no data was available | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x28 | `ospi_irq_en` | `done` | [0] | rw | 0x0 | Command completion event. An indirect command finished without error; or, in target role, the target chip select rose after a frame with a legal word length | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x2C | `ospi_irq_inj` | `fl_err` | [3] | rw | 0x0 | Command or configuration error event. An indirect command was invalid, was started when the IP could not accept it, or was flushed; a role change was refused because the IP was busy; or a target frame used an illegal word length | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x2C | `ospi_irq_inj` | `rx_err` | [2] | rw | 0x0 | Receive FIFO error event. A received word was lost because the RX FIFO was full, or a target frame ended in the middle of a word | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x2C | `ospi_irq_inj` | `tx_err` | [1] | rw | 0x0 | Transmit FIFO error event. A transmit word was due in an indirect write or in a target frame and no data was available | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x2C | `ospi_irq_inj` | `done` | [0] | rw | 0x0 | Command completion event. An indirect command finished without error; or, in target role, the target chip select rose after a frame with a legal word length | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x30 | `ospi_irq_sts` | `fl_err` | [3] | ro | 0x0 | Command or configuration error event. An indirect command was invalid, was started when the IP could not accept it, or was flushed; a role change was refused because the IP was busy; or a target frame used an illegal word length | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x30 | `ospi_irq_sts` | `rx_err` | [2] | ro | 0x0 | Receive FIFO error event. A received word was lost because the RX FIFO was full, or a target frame ended in the middle of a word | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x30 | `ospi_irq_sts` | `tx_err` | [1] | ro | 0x0 | Transmit FIFO error event. A transmit word was due in an indirect write or in a target frame and no data was available | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x30 | `ospi_irq_sts` | `done` | [0] | ro | 0x0 | Command completion event. An indirect command finished without error; or, in target role, the target chip select rose after a frame with a legal word length | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x34 | `ospi_cs_cfg` | `cs_high` | [27:20] | rw | 0x0 | Chip-select inactive delay. Sets the minimum reference-clock cycles between controller transactions | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x34 | `ospi_cs_cfg` | `cs_hold` | [19:12] | rw | 0x0 | Chip-select hold delay. Sets reference-clock cycles from the final SCLK edge to CS deassertion | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x34 | `ospi_cs_cfg` | `cs_setup` | [11:4] | rw | 0x0 | Chip-select setup delay. Sets reference-clock cycles from CS assertion to the first SCLK edge | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x34 | `ospi_cs_cfg` | `cs_sel` | [3:0] | rw | 0x0 | Controller chip-select index. Selects one of the parameterized controller CS outputs | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x38 | `ospi_id` | `ip_id` | [31:16] | ro | 0x4F53 | IP code. Identifies this IP to software | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x38 | `ospi_id` | `ver_major` | [15:8] | ro | 0x1 | Major version. Changes when software written for an older version may not work | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x38 | `ospi_id` | `ver_minor` | [7:0] | ro | 0x0 | Minor version. Changes for a software-compatible update | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x3C | `ospi_opext` | `xip_ext_en` | [24] | rw | 0x0 | XIP opcode extension enable. Sends xip_ext after the XIP opcode, so that the instruction phase is 16 bits | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x3C | `ospi_opext` | `xip_ext` | [23:16] | rw | 0x0 | XIP opcode extension. Second instruction byte of XIP reads | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x3C | `ospi_opext` | `cmd_ext_en` | [8] | rw | 0x0 | Indirect opcode extension enable. Sends cmd_ext after the indirect opcode, so that the instruction phase is 16 bits | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x3C | `ospi_opext` | `cmd_ext` | [7:0] | rw | 0x0 | Indirect opcode extension. Second instruction byte of the software-started command | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x40 | `ospi_cap` | `data_lanes` | [7:4] | ro | 0x8 | Largest number of data lanes. Follows PARA_SPI_MODE | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x40 | `ospi_cap` | `ddr` | [2] | ro | 0x1 | Octal DDR support. Reports whether 8D-8D-8D with a data strobe is built in | `rtl/csr/m_vlsit_csr_ospi.sv` |
| 0x40 | `ospi_cap` | `spi_mode` | [1:0] | ro | 0x2 | SPI mode of the build. Reports PARA_SPI_MODE | `rtl/csr/m_vlsit_csr_ospi.sv` |

## 7. Software sequence (basic configuration)
Source: specification sections 11.2 and 11.3.

| Step | Action | Register / offset | Value | Wait or condition | Purpose | Evidence |
|---|---|---|---|---|---|---|
| 1 | read | `ospi_id` (0x38), `ospi_cap` (0x40) | 0x4F530100, 0x86 | after the last reset release | identify the IP and its mode | `rtl/m_ospi.sv` |
| 2 | write | `ospi_clkdiv` (0x04), `ospi_cs_cfg` (0x34) | per flash data sheet | none | SCLK rate and chip-select timing | specification 11.3 |
| 3 | write | `ospi_ctrl` (0x00) | 0x01 | none | enable the controller role | specification 11.3 |
| 4 | write | `ospi_addr` (0x18), `ospi_len` (0x1C), `ospi_cmd` (0x14) with `start` | command | `ospi_irq_raw.done` | one indirect command; data through the FIFO windows | `rtl/m_ospi_indirect.sv` |
| 5 | write | `ospi_xip_mode` (0x10), `ospi_opext` (0x3C), `ospi_xip_cfg` (0x0C) with `en` | read profile | 12 APB cycles plus 12 cycles of the slower other clock | enable memory-mapped reads | specification 11.2 |
| 6 | read | XIP window, AXI | any address in the window | RRESP | normal operation | `rtl/m_ospi_axi_xip.sv` |

## 8. Requirement and modification analysis
### 8.1 Requirement
Add the parameter `PARA_ASIL_TARGET` to `m_ospi` and to the specification. It selects the safety mechanisms (SM) defined in `safety/ospi_asil_b_safety_spec.md` and `safety/ospi_asil_d_safety_spec.md` (requirements HSR-01 to HSR-16).

| Value | Meaning | Mechanisms in the IP |
|---|---|---|
| 0 (default) | no safety target | SM-01 to SM-03, which exist today |
| 1 | ASIL B set | SM-01 to SM-08, SM-12, SM-13 |
| 2 | ASIL D set | SM-01 to SM-07, SM-09 to SM-14 (SM-10 is SM-10A and SM-10B) |
| other | illegal | elaboration stops on `m_ospi_illegal_para_asil_target` |

Fixed constraints:

- A lockstep (DCLS) region has one clock. It holds no synchronizer, and every input and output belongs to that clock.
- Main and copy see the same inputs 2 cycles apart. The functional outputs are not delayed.
- The clock monitor (SM-15), the reset monitor (SM-16) and the start-up LBIST (SM-17) stay outside the IP. The specification shall state them as integration duties.
- No latch. Library synchronizer cells only.
- Behavior to preserve: with value 0 the IP is cycle for cycle the present RTL (HSR-15). The only visible difference is the version field `ospi_id.ver_minor` (see 8.7).

### 8.2 Mapping to the RTL
| Requirement item | Module | Code region | Why this location | Evidence |
|---|---|---|---|---|
| HSR-01, SM-04 | `m_ospi`, `m_ospi_cdc` | the controller TX and RX FIFO and the XIP response FIFO | the code must be made before and checked after the crossing | `rtl/m_ospi_cdc.sv` `u_xip_rsp_fifo` |
| HSR-02, SM-05 | `m_ospi`, `m_ospi_cdc`, `m_ospi_arbiter` | mailbox payloads; the arbiter holds the command before the engine takes it | last point before chip select falls; its flush path already refuses a command | `rtl/m_ospi_arbiter.sv` `p_com_arb_gnt` |
| HSR-03, HSR-04, SM-06 | serial blocks | inputs and outputs of the arbiter, the XIP serial block, both engines and the indirect response | all in `i_clk_serial` once the samplers and the APB part are outside | `rtl/m_ospi_indirect.sv` has two clocks today |
| HSR-03, SM-10A, SM-10B | `m_ospi_axi_xip`, `m_ospi_xip_rsp_pack`; `m_ospi_apb_decode`, `m_ospi_indirect` | module ports | each pair has one clock | `rtl/m_ospi_axi_xip.sv` |
| HSR-05, SM-13 | `m_ospi_ctrl_core` | DQS capture and SDR sampler | the pads enter the IP here | `rtl/m_ospi_ctrl_core.sv` `gen_ddr` |
| HSR-06, SM-07 | `m_ospi`, `m_ospi_xip_rsp_pack`, `m_ospi_indirect` | burst active, indirect busy | the pack block already answers SLVERR for the rest of a burst | `rtl/m_ospi_xip_rsp_pack.sv` `reg_stream_err` |
| HSR-07, SM-08, SM-09 | beside `u_csr_ospi` | CSR write bus and field outputs | the CSR file is generated and is not edited by hand | `rtl/m_ospi.sv` `u_csr_ospi` |
| HSR-08, SM-11 | `m_ospi` | AXI read address and data, APB address and data | module ports | `rtl/m_ospi.sv` port list |
| HSR-09, SM-14 | `m_ospi` | behind `u_pin_mux` | last logic before the pads | `rtl/m_ospi_pin_mux.sv` |
| HSR-10, HSR-16, SM-12 | `m_ospi` | new collector and injection controls | single owner of alarms and status | none today |

### 8.3 Strategies (at most three, ranked, one recommended)
| Strategy | Functional coverage | RTL change size | Software-flow impact | New module | Interface and compatibility | Risk |
|---|---|---|---|---|---|---|
| A (recommended): checkers and copies beside the present blocks | all mechanisms | about 2100 added code lines, about 1500 of them in new modules | none for value 0; optional start-up self-test for 1 and 2 | 14 small modules | present instance names stay, so the SDC, the scan checks and most benches stay valid | medium: about 500 lines change in present files |
| B: group each lockstep region in a new core module and place it twice | all mechanisms | similar size, more moved code | same as A | 14 modules plus 3 wrappers that replace the present hierarchy | instance paths change; SDC and benches must be rewritten | higher: value 0 changes its structure |
| C: safety wrapper around an unchanged `m_ospi` | not enough: FIFO, mailbox, CSR and capture faults are not visible from the ports | small | same as A | 3 modules | two complete IPs with several clocks in one compare | not acceptable: breaks the single-clock rule |

### 8.4 Affected files
| Module | File | Code region | Proposed change | Reason |
|---|---|---|---|---|
| `m_ospi` | `rtl/m_ospi.sv` | parameters, ports, generate checks, new `gen_asil` blocks, FIFO widths, mailbox widths | parameter, new ports, connections, watchdog and fail-stop gating | integration of all mechanisms |
| `m_ospi_cdc` | `rtl/m_ospi_cdc.sv` | payload widths | a width parameter for code bits; 0 keeps today's widths | SM-04, SM-05 |
| `m_ospi_ctrl_core` | `rtl/m_ospi_ctrl_core.sv` | engine and capture connections | place the sampler, bring out region signals, second capture | SM-06, SM-13, SM-14 |
| `m_ospi_controller_engine` | `rtl/m_ospi_controller_engine.sv` | `p_com_rx_map`, `p_ff_rx` | move the flop `reg_rx_acc` to the sampler module, same cycle | HSR-04 |
| `m_ospi_ddr_engine` | `rtl/m_ospi_ddr_engine.sv` | `p_ff_rx_byte` | use the pair register that moves to the capture block | HSR-04 |
| `m_ospi_dqs_capture` | `rtl/m_ospi_dqs_capture.sv` | read side | register the pair at the pop, same cycle | HSR-04 |
| `m_ospi_indirect` | `rtl/m_ospi_indirect.sv` | `p_ff_indirect_rsp_src` | move the serial process to its own module; watchdog end | single clock |
| `m_ospi_arbiter` | `rtl/m_ospi_arbiter.sv` | `p_com_arb_gnt` | two inputs, hold and refuse, tied to 0 for value 0 | SM-05 |
| `m_ospi_xip_rsp_pack` | `rtl/m_ospi_xip_rsp_pack.sv` | `w_fifo_word_err`, `reg_stream_err` | two inputs, bad word and end of burst, tied to 0 for value 0 | SM-04, SM-07 |
| `m_ospi_apb_decode` | `rtl/m_ospi_apb_decode.sv` | RX window | one input that adds PSLVERR for a bad word, tied to 0 for value 0 | SM-04 |
| `m_vlsit_csr_ospi` | `rtl/csr/m_vlsit_csr_ospi.sv` | generated | regenerated from the workbook, never edited by hand | new registers |
| filelist | `rtl/filelist.f` | list | new files | build |

Outside the RTL: `spec/VLSIT_OSPI_CONTROLLER_HDS.md` (version 1.4) with its figures, `spec/ospi_CSR_Specification_RTL.xlsx`, `sdc/m_ospi.sdc` (new ports, second capture), `Makefile` and test runners (parameter pass-through), `verification/`, `lint/`, `README.md`, and at the end `safety/` with values from the new RTL.

Deliberately unchanged: `m_ospi_axi_xip`, `m_ospi_xip_serial`, `m_ospi_mailbox`, `m_ospi_async_fifo`, `m_ospi_fifo_mem`, `m_ospi_pin_mux`, `m_ospi_reset_sync`, `m_ospi_event_sync`, `m_ospi_sync_bus`, all target-role blocks, `000_Common` and `001_AsyncGrayFIFO`.

### 8.5 Style profile
| Convention | Current RTL evidence | Rule applied to the change |
|---|---|---|
| Module and file naming | `rtl/m_ospi_mailbox.sv`, one module per file | `m_ospi_*`, one module per file |
| Reset and clock enable | `rtl/m_ospi_arbiter.sv` `p_ff_arb`, asynchronous active-low reset | keep |
| Signals and processes | `w_`, `reg_`, `p_ff_`, `p_com_`, `u_`, `gen_` | keep |
| Parameters | three-line description, `logic [31:0]` | keep |
| Header and indentation | project header, 2 spaces | keep |
| Hand-placed cells | `u_dont_touch_*` library cells | keep; the copies and the second capture also get names that synthesis must not merge |

Format change requested by the user: none.

### 8.6 Minimal-change rationale
The copies are placed beside the present blocks, so no present block is wrapped or renamed. Three pieces of code move to another file without a change of cycle behavior: the SDR sample register, the DDR pair register and the serial process of the indirect block. Without these moves a lockstep region would contain an asynchronous input or a second clock, which the fixed constraints forbid.

How each mechanism behaves:

| Mechanism | Hardware | Check | Reaction |
|---|---|---|---|
| SM-04 | CRC-8 over word, flags and an 8-bit push or pop count; the count is not sent | at the FIFO output while the word is valid | XIP: rest of the burst SLVERR. RX window: PSLVERR. TX: the word is not sent, the command ends with `tx_err`; the word stays in the FIFO, so a reset is needed |
| SM-05 | CRC-16 on both commands, on the full XIP request and on the AXI configuration; CRC-8 on the 3-bit control and 2-bit status bundles; refresh of the configuration every 32768 APB cycles | commands: registered check in front of the engine, 2 to 3 `i_clk_serial` cycles | command refused before chip select falls; XIP stopped while the configuration copy is wrong |
| SM-06, SM-10A, SM-10B | copy with inputs 2 cycles late; main outputs delayed 2 cycles for the compare; own reset release | every cycle; FIFO data only while valid | fail-stop |
| SM-07 | two 24-bit counters with programmable limits | while a burst or an indirect command runs | SLVERR for the rest of the burst, or `fl_err` and busy cleared; then fail-stop |
| SM-08 or SM-09 | parity per byte, or inverted copy, of every writable register, loaded from the write bus | every cycle | fail-stop |
| SM-11 | CRC-8 on AXI read address and read data, APB address and control, APB write and read data | at the ports | SLVERR or PSLVERR, access not executed |
| SM-13 | second DQS capture and second SDR sampler | in `i_clk_serial`, after both hold the word | word marked bad: SLVERR for XIP, `rx_err` for an indirect read |
| SM-14 | pad values behind the muxes sampled in `i_clk_serial` | while a command runs | fail-stop |
| SM-12 | alarm latch per domain, one synchronizer each, dual-rail output, injection controls | always | `o_safety_alarm_p` and `o_safety_alarm_n` |

Fail-stop means: chip selects high, output enables off, XIP reads answered with SLVERR and new indirect commands refused, until the IP is reset.

Points where the plan makes the safety specification more precise:

1. The register guard sits beside the generated CSR and takes the data from the write bus. It covers the access registers too, so SM-11 needs no second check behind them.
2. AXI write channels get no code. The IP never stores write data; every write is answered SLVERR.
3. The command check takes 2 to 3 cycles, not up to 12, because the CRC is computed in parallel.
4. Fail-stop is held until reset. Clearing the alarm status does not release it.

New ports, all unused or constant for value 0:

| Port | Direction | Used for | Function |
|---|---|---|---|
| `o_safety_alarm_p`, `o_safety_alarm_n` | output | 1, 2 | dual-rail alarm; 1/0 alarm, 0/1 no alarm, equal rails are a fault |
| `o_rst_n_apb_mon`, `o_rst_n_axi_mon`, `o_rst_n_serial_mon` | output | 1, 2 | synchronized resets for the external reset monitor |
| `i_axi_ar_code` [7:0] | input | 2 | code of the read address channel |
| `o_axi_r_code` [PARA_AXI_DATA_W/4-1:0] | output | 2 | code per 32-bit lane of read data, response, last and ID |
| `i_apb_a_code`, `i_apb_w_code` [7:0] | input | 2 | code of APB address with control, and of write data with strobes |
| `o_apb_r_code` [7:0] | output | 2 | code of read data and PSLVERR |

### 8.7 CSR delta
| Register | Baseline state | New state | Offset | Free-range evidence | Policy | Approval |
|---|---|---|---|---|---|---|
| `ospi_ctrl` to `ospi_cap` | present | same offsets, fields, access and reset values, except the next row | 0x00 to 0x40 | not applicable | unchanged | requested at this gate |
| `ospi_id.ver_minor` | 0 | 1; the register reads 0x4F530101 for every parameter value | 0x38 | not applicable | approved-change | requested at this gate |
| `ospi_safe_cap` | none | ro: `asil_target` [1:0], implemented mechanisms [28:16] | 0x44 | last used offset is 0x40 | added-free | requested at this gate |
| `ospi_alm` | none | w1c: one bit per mechanism alarm; ro: `fail_stop` [31] | 0x48 | same | added-free | requested at this gate |
| `ospi_err_key` | none | rw internal clear: `key` [15:0]; cleared after one injection request | 0x4C | same | added-free | requested at this gate |
| `ospi_err_inj` | none | rw internal clear: one bit per checker, one shot | 0x50 | same | added-free | requested at this gate |
| `ospi_err_inj_sts` | none | ro: `armed` [0], `refused` [1] | 0x54 | same | added-free | requested at this gate |
| `ospi_wdt_axi` | none | rw: `limit` [23:0], reset 1000000 cycles (5 ms at 200 MHz); 0 acts as the reset value | 0x58 | same | added-free | requested at this gate |
| `ospi_wdt_apb` | none | rw: `limit` [23:0], reset 500000 cycles (5 ms at 100 MHz); 0 acts as the reset value | 0x5C | same | added-free | requested at this gate |

For value 0 the addresses 0x44 to 0x5C answer exactly as today, as unmapped addresses. The new version is 1.1. The separate injection configuration register of the safety proposal is not needed, because each `ospi_err_inj` bit already names one checker.

### 8.8 Software-sequence delta
Unchanged for value 0. For values 1 and 2 the basic sequence also works unchanged. Added steps that the safety concept requires from the software:

1. After reset, set both watchdog limits for the real clock frequencies (5 ms at most).
2. For each checker: write the key, set one injection bit, run one short transfer, read the alarm bit, clear it.
3. An injection into a fail-stop checker tests the alarm path without entering fail-stop.

### 8.9 Pre-existing defects
None found. This change needed a reading of the blocks it touches, not a new defect review of the whole IP.

### 8.10 Test plan
| Test | Kind | What it checks | Requirement item | Expected on baseline | Expected on modified | Source of the expected value |
|---|---|---|---|---|---|---|
| `TEST-001..020` | basic | reset, CSR read, all present functions, value 0, modes 0, 1 and 2 | HSR-14, HSR-15 | pass | pass | specification 1.3 |
| `TC_BUG_SET` | basic | the 48 bug testcases per mode, value 0 | HSR-15 | pass | pass | bug report |
| `TC_MITER_T0` | basic | old and new top side by side with random traffic; every present output compared each cycle, except the version read | HSR-15 | pass | pass | baseline RTL |
| `TEST-021` | feature | parameter values, illegal value, `ospi_safe_cap`, reset values and access of the new registers | 8.1, 8.7 | fail | pass | this plan |
| `TEST-022` | feature | TEST-001 to TEST-020 with values 1 and 2; no alarm in any run (false-alarm check) | all mechanisms | fail | pass | specification 1.3 and this plan |
| `TEST-023` | feature | bit, order, loss and repeat faults forced in each of the three FIFOs | HSR-01 | fail | pass | HSR-01 |
| `TEST-024` | feature | faults in each mailbox; chip select never falls for a refused command | HSR-02 | fail | pass | HSR-02 |
| `TEST-025` | feature | one fault in each compared output group and in state flops of each lockstep region; alarm latency | HSR-03 | fail | pass | HSR-03 |
| `TEST-026` | feature | faults in one capture or one sampler; strobe phase and clock-ratio sweep without false alarm | HSR-05 | fail | pass | HSR-05 |
| `TEST-027` | feature | stalled burst and stalled command; limit, error answer, fail-stop | HSR-06 | fail | pass | HSR-06 |
| `TEST-028` | feature | flip of every writable register bit, parity and inverted copy | HSR-07 | fail | pass | HSR-07 |
| `TEST-029` | feature | wrong AXI and APB codes; read codes against an independent model | HSR-08 | fail | pass | HSR-08 |
| `TEST-030` | feature | pad faults on SCLK, CS, IO and OE | HSR-09 | fail | pass | HSR-09 |
| `TEST-031` | feature | software injection per checker: key, one shot, refusal while busy, data never changed, dual-rail output | HSR-10, HSR-16 | fail | pass | HSR-16 |
| `TC_DCLS_STRUCT` | feature | netlist check: one clock per region, no synchronizer inside, each input starts at a flop or a port of the same clock | HSR-04 | fail | pass | user constraint |

Validation commands: `make lint`, `make rule`, `make verify`, `make bugs`, `make syn` (each for parameter values 0, 1 and 2), the CDC and RDC reviews of the new crossings, and the skill commands `vlsit_ip_verify.py lint-diff`, `vlsit_ip_verify.py matrix` and `vlsit_rtl_change_metrics.py compare`.

Order of work: first the specification and the workbook; then the moved code with value 0 and its miter test; then the ASIL B set; then the ASIL D set; then the full regression and the update of the safety analysis.

### 8.11 Budget and approval
| Item | Value |
|---|---|
| Change budget | version 1: 45 %; version 2: 60 % of the baseline RTL code lines, generated CSR code included |
| Baseline RTL code lines | 5781 |
| Maximum files changed | version 1: 12 present and 14 new RTL files; version 2: 14 present and 14 new RTL files |
| New modules | the 14 modules below; no present module can hold them without mixing clocks or functions |
| Register policy | existing registers unchanged; new registers at free addresses; minor version 0 to 1 |
| Expected area | +51 % (value 1), +84 % (value 2), an estimate of the safety analysis; no added functional logic for value 0 |
| Timing goal | 600 MHz in the present synthesis check, for all three values |

| New module | Unavoidable because |
|---|---|
| `m_ospi_crc` | one CRC function for all codes |
| `m_ospi_edc_seq` | code with sequence count, used on both sides of three FIFOs |
| `m_ospi_dcls_cmp` | delay, compare and alarm latch, used by three regions |
| `m_ospi_dcls_serial` | copy of the serial region; `i_clk_serial` only |
| `m_ospi_dcls_axi` | copy of the AXI region; `i_clk_axi` only |
| `m_ospi_dcls_apb` | copy of the APB region; `i_clk_apb` only |
| `m_ospi_sdr_sampler` | moved code: the pad sampler must be outside the lockstep |
| `m_ospi_indirect_rsp` | moved code: the serial process must leave the APB block |
| `m_ospi_capture_dup` | second capture and sampler with the word compare |
| `m_ospi_csr_guard` | parity or inverted copy; the generated CSR must not be edited |
| `m_ospi_watchdog` | counter and limit, used twice |
| `m_ospi_pad_mon` | pad compare |
| `m_ospi_fault` | alarm collector and dual-rail output |
| `m_ospi_err_inj` | key, one-shot control and transfer to each domain |

**Changes of plan version 2**

| Item | Version 1 | Version 2 | Reason |
|---|---|---|---|
| Change budget | 45 % | 60 % | Measured now: 2903 added and 134 deleted lines on 5781, 52.5 %. The estimate was 2100 added lines. The larger parts are the connections in `m_ospi` (1044 lines) and the generated CSR (325 lines) |
| Present files that may change | 12 | 14: also `m_ospi_axi_xip` and `m_ospi_xip_serial` | With value 2, seven end points in the serial and AXI logic have 16 or 17 cells on a path; the limit is 15. The delay is met: 1251 ps against 1667 ps. Two of these end points are in the added files. The change moves logic across flops without a change of cycle behavior |
| APB transfers with value 2 | not mentioned | one more wait state for each transfer | The bus code is checked before the transfer reaches the registers |
| RX window with value 2 | not mentioned | a new word is visible one `i_clk_apb` cycle later | The registered result of the word check is used |
| Register names | `ospi_alm_sts`, `ospi_err_inj_key` | `ospi_alm`, `ospi_err_key` | Port names of the generated CSR are limited to 30 characters; addresses and fields are as planned |

Not changed: new modules, ports, register addresses, mechanisms, tests and validation commands.

Known open item, not part of version 2: the rule HIE-02 (no logic in the top module) reports 100 errors in `m_ospi`, 50 of them in the old code and 50 in the safety section. Clearing them needs further modules and moves old code. It was done later; see section 9.5.

Do you approve plan version 2, including the listed RTL files, the defect decisions, the proposed behavior, the tests and
the validation commands? Reply APPROVE, REVISE, or STOP.

## 9. Implementation results

### 9.1 Traceability and changed files
| Requirement item | Module | `file:line` | Summary of the change |
|---|---|---|---|
| HSR-01 | `m_ospi_edc_seq`, `m_ospi_crc` | `m_ospi.sv:1706` | CRC-8 with a sequence count on both sides of three FIFOs |
| HSR-02 | `m_ospi`, `m_ospi_arbiter` | `m_ospi.sv:1907` | CRC with commands, requests, configuration, control bundle and completion |
| HSR-03, HSR-04 | `m_ospi_dcls_serial`, `m_ospi_dcls_axi`, `m_ospi_dcls_apb`, `m_ospi_dcls_cmp` | `m_ospi.sv:2129` | Lockstep copy of each region; one clock and no synchronizer inside; inputs of the copy and compared outputs 2 cycles late |
| HSR-04 (moved code) | `m_ospi_indirect_rsp`, `m_ospi_sdr_sampler` | `m_ospi_indirect_rsp.sv:13` | Serial process and pad sampler taken out of the regions |
| HSR-05 | `m_ospi_capture_dup` | `m_ospi.sv:2216` | Second capture and word compare |
| HSR-06 | `m_ospi_watchdog` | `m_ospi.sv:2146` | Time limit of an XIP burst and of an indirect command |
| HSR-07 | `m_ospi_csr_guard` | `m_ospi.sv:2195` | Parity or inverted copy of the registers |
| HSR-08 | `m_ospi`, `m_ospi_crc` | `m_ospi.sv:2253` | Codes of the AXI and APB ports |
| HSR-09 | `m_ospi_pad_mon` | `m_ospi.sv:2472` | Pad signals against the engine flops |
| HSR-10 | `m_ospi_fault` | `m_ospi.sv:2509` | Alarm latches, fail-stop, dual-rail output |
| HSR-16 | `m_ospi_err_inj` | `m_ospi.sv:2545` | Key, one-shot injection into each checker |
| 8.7 | `m_vlsit_csr_ospi` | `csr/m_vlsit_csr_ospi.sv:183` | Generated registers 0x44 to 0x5C, minor version 1 |
| Timing goal | `m_ospi_ddr_engine`, `m_ospi_controller_engine`, `m_ospi_xip_serial`, `m_ospi_axi_xip` | `m_ospi_ddr_engine.sv:208` | Logic moved across flops without a change of cycle behavior |

### 9.2 Change metrics
| Metric | Value |
|---|---|
| Baseline RTL code lines | 5781 |
| Added code lines | 3014 |
| Deleted code lines | 155 |
| Change percentage | 54.82 % (approved: 60 %) |
| Changed files | 14 of 14 approved: `csr/m_vlsit_csr_ospi.sv`, `m_ospi.sv`, `m_ospi_apb_decode.sv`, `m_ospi_arbiter.sv`, `m_ospi_axi_xip.sv`, `m_ospi_cdc.sv`, `m_ospi_controller_engine.sv`, `m_ospi_ctrl_core.sv`, `m_ospi_ddr_engine.sv`, `m_ospi_dqs_capture.sv`, `m_ospi_indirect.sv`, `m_ospi_xip_rsp_pack.sv`, `m_ospi_xip_serial.sv`, and one comment line in `csr/m_vlsit_csr_sync.sv` |
| New modules | 14 of 14 approved: `m_ospi_capture_dup.sv`, `m_ospi_crc.sv`, `m_ospi_csr_guard.sv`, `m_ospi_dcls_apb.sv`, `m_ospi_dcls_axi.sv`, `m_ospi_dcls_cmp.sv`, `m_ospi_dcls_serial.sv`, `m_ospi_edc_seq.sv`, `m_ospi_err_inj.sv`, `m_ospi_fault.sv`, `m_ospi_indirect_rsp.sv`, `m_ospi_pad_mon.sv`, `m_ospi_sdr_sampler.sv`, `m_ospi_watchdog.sv` |

### 9.3 Checks
| Check | Command | Result | Log |
|---|---|---|---|
| Lint, nine builds | `make lint` | PASS: 0 errors | `lint/LINT_REPORT_2026-12-26.md` |
| Lint, diagnostics added by the change | `vlsit_ip_verify.py lint-diff` with the shared cells | FAIL by the tool: 0 errors, 44 more warnings (23 PINCONNECTEMPTY, 21 UNUSEDSIGNAL), from outputs and ports that value 0 does not use | reasons in `lint/LINT_REPORT_2026-12-26.md` |
| VLSIT rule check | `make rule` | FAIL: 106 errors, all HIE-02; 50 in the baseline. Now 0 errors, see 9.5 | `lint/LINT_REPORT_2026-12-26.md` |
| Tests, baseline and modified | `vlsit_ip_verify.py matrix` | PASS (21 test(s), 0 expectation(s) not met, simulator iverilog) | table below |
| Specification tests, nine builds | `run_req_tests.sh` | PASS: 1446 runs, 0 failed, 0 empty bins | `verification/docs/VERIFICATION_REPORT_2026-12-26.md` |
| `TC_BUG_SET`, `TC_DCLS_STRUCT` | `run_bug_tests.sh` | PASS: 429 of 429; `TC_TIMING_600` is the next row | same report |
| `TC_TIMING_600`, 27 builds | `run_syn.sh` | FAIL: 600 MHz met in all builds; more than 15 cells per path in 10 of 27 builds | `syn/SYN_REPORT_2026-12-26.md` |
| `TC_MITER_T0` | `run_req_tests.sh -a 0 -x OLD_RTL_DIR` | PASS: 0 differences in 34830932 cycles | same report |
| CDC and RDC review | by hand and structural check | no open violation; no commercial tool | `cdc/CDC_REPORT_2026-12-26.md`, `rdc/RDC_REPORT_2026-12-26.md` |
| Safety analysis against the RTL | `vlsit_fusa_rtl.py verify` | PASS for both targets | `safety/` |

Test matrix (default configuration, reduced random part):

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

### 9.4 Remaining risks and completion

**Not met**

- Timing goal: the limit of 15 cells per path is missed in 10 of 27 builds, with 16 or 17 cells. The delay limit is met everywhere. The designer raised the limit to 17 cells on 2026-12-27; see 9.5.
- HIE-02: 106 errors, not part of plan version 2. Closed on 2026-12-27, see 9.5.
- The strict count of the safety analysis, over the functional logic alone, is below the limit of both targets (`safety/`, section 8).

**Deviations from the plan**

| Item | Reason |
|---|---|
| `ospi_alm` and `ospi_err_key` instead of the names of version 1 | Approved with version 2 |
| Value 2: one more APB wait state; an RX word visible one `i_clk_apb` cycle later | Approved with version 2 |
| The bench has its own reference model and takes no expected value from inside the design | Requested by the user before the final regression |
| The mapping script aims at 1200 ps and maps in two rounds | Fewer cells on a path; the limits are unchanged |

**Remaining risks**

- The held APB address of value 2 (`reg_apb_paddr`) is compared with the bus address since 2026-12-29 (REC-16). The comparison detects a fault but does not correct the access.
- The clock monitor, the reset monitor and the LBIST are outside the IP. REC-22 and REC-23 changed value 2 on 2026-12-31 (`safety/RTL_CHANGE_REC22_REC23_2026-12-31.md`). With the duties of section 18.3 done by the SoC, value 2 reaches 99.43 % for permanent and 99.71 % for transient faults; the ASIL D limit is 99 %. A careful count over the last two campaigns gives 99.28 %, and 98.92 % without the SoC part, which is below the limit. This is an FMEDA estimate and not evidence for certification.
- Failure rates are assumptions with a source, not foundry data. Diagnostic coverages are assumed values, corrected with the fault injection where it was worse.
- The RTL of value 2 after REC-17 to REC-20 passed the 534 specification tests and the nine timing builds (`syn/SYN_REPORT_2026-12-30.md`). The commit of the shared FIFO in `rtl/filelist.f` was updated on 2026-12-31; the FIFO RTL is identical. Nguyen Quan approved it on 2026-12-31.
- The RTL of value 2 after REC-22 and REC-23 passed 546 of 546 specification tests and the nine timing builds (`syn/SYN_REPORT_2026-12-31.md`). Nguyen Quan approved this run on 2027-01-01.
- Code coverage was measured for one build of nine (`verification/docs/COVERAGE_REPORT_2026-12-31.md`). No gate-level simulation with delays, formal proof or sign-off tool was run. Nguyen Quan approved the test results of `verification/docs/VERIFICATION_REPORT_2026-12-29.md` on 2026-12-29.

Completion: all items of plan version 2 are implemented, except the depth part of the timing goal.

### 9.5 Later change: logic taken out of the top module (2026-12-27)

Requested by the user: remove the 106 HIE-02 errors without a change of function.

- `m_ospi` holds only connections and instances. Its logic is in 14 new modules, and seven present modules took over small gates at their ports. The list is in `lint/LINT_REPORT_2026-12-27.md` and in section 14.2 of the specification (version 1.5).
- Ports of `m_ospi`, registers, instance names, lockstep regions and cycle behavior are unchanged. The version register is also unchanged.

| Check | Result |
|---|---|
| VLSIT rule check | PASS: 0 errors, 50 warnings as before |
| Lint, nine builds | PASS: 0 errors |
| Formal equivalence with commit `790ae82`, 27 builds | PASS: all proven; three faults added on purpose were found |
| Specification tests on this RTL | PASS: nine builds, 1446 runs, 0 failed, no empty coverage bin, `verification/docs/VERIFICATION_REPORT_2026-12-29.md` |
| Comparison of value 0 with version 1.0 on this RTL | PASS: equal outputs in 34 830 932 compared cycles of 390 runs |
| `TC_BUG_SET`, `TC_DCLS_STRUCT`, nine builds | PASS: 429 of 429 |
| Synthesis estimate, 27 builds | PASS: 600 MHz and the new limit of 17 cells per path met in all, worst path 1301 ps, `syn/SYN_REPORT_2026-12-27.md` |
| Safety analysis against the RTL | PASS for both targets; flop counts and metrics unchanged |
