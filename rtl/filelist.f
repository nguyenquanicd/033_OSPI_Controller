// Master filelist: union of active synthesizable RTL profiles for this IP.
// Select the required top module and profile-specific defines at the tool invocation.
// Paths are relative to this file; invoke the simulator from this directory.
// Shared FIFO version OSPI is verified with (BUG-037): show-ahead read, o_rd_blk output.
// Changing it needs TC_AFIFO_CONTRACT and the full bug regression to pass before the pin moves.
// DEPENDENCY 001_AsyncGrayFIFO 2bac4392cb94602ca4c3a3d1eb478b71a13cfb05
// Synthesis must define VLSIT_SYNTHESIS: it replaces the simulation models of the shared
// synchronizers (delays, random metastability) by library cells. Simulation leaves it undefined.
../../000_Common/rtl_cells/VLSIT_CELL_CKINV.sv
../../000_Common/rtl_cells/VLSIT_CELL_CKMUX2.sv
../../000_Common/rtl_cells/VLSIT_CELL_DFF_RN.sv
../../000_Common/rtl_cells/VLSIT_CELL_INV.sv
../../000_Common/rtl_cells/VLSIT_CELL_MUX2.sv
../../000_Common/rtl_cells/VLSIT_CELL_SYNC_DFF_RN.sv
../../000_Common/rtl_cells/VLSIT_CELL_SYNC_DFF_SN.sv
../../000_Common/rtl_cells/VLSIT_CELL_SYNC_2FF_RN.sv
../../000_Common/rtl_cells/VLSIT_CELL_SYNC_2FF_SN.sv
../../000_Common/rtl_cells/VLSIT_CELL_SYNC_3FF_RN.sv
../../000_Common/rtl_cells/VLSIT_CELL_SYNC_3FF_SN.sv
../../000_Common/rtl_cells/VLSIT_CELL_SYNC_4FF_RN.sv
../../000_Common/rtl_cells/VLSIT_CELL_SYNC_4FF_SN.sv
../../000_Common/rtl_cells/VLSIT_CELL_TIEH.sv
../../000_Common/rtl_cells/VLSIT_CELL_TIEL.sv
../../000_Common/rtl_lib/m_vlsit_afifo_cell_sync.sv
../../000_Common/rtl_lib/m_vlsit_event_sync.sv
../../000_Common/rtl_lib/m_vlsit_rst_sync.sv
../../000_Common/rtl_lib/m_vlsit_tie.sv
m_ospi_apb_decode.sv
m_ospi_arbiter.sv
../../001_AsyncGrayFIFO/rtl/m_vlsit_afifo_mem.sv
../../001_AsyncGrayFIFO/rtl/m_vlsit_afifo_sync.sv
../../001_AsyncGrayFIFO/rtl/m_vlsit_afifo_rd.sv
../../001_AsyncGrayFIFO/rtl/m_vlsit_afifo_wr.sv
../../001_AsyncGrayFIFO/rtl/m_vlsit_afifo_top.sv
m_ospi_fifo_mem.sv
m_ospi_fifo_ptr_chk.sv
m_ospi_async_fifo.sv
m_ospi_axi_xip.sv
m_ospi_mailbox.sv
m_ospi_cdc.sv
m_ospi_controller_engine.sv
m_ospi_ddr_engine.sv
m_ospi_dqs_capture.sv
m_ospi_ctrl_core.sv
m_ospi_event_sync.sv
m_ospi_indirect.sv
m_ospi_pin_mux.sv
m_ospi_reset_sync.sv
m_ospi_sync_bus.sv
m_ospi_target_engine.sv
m_ospi_target_tx_head.sv
m_ospi_tgt_fifo_clock.sv
m_ospi_xip_rsp_pack.sv
m_ospi_xip_serial.sv
m_ospi_pad_if.sv
m_ospi_eng_route.sv
m_ospi_apb_sts.sv
m_ospi_irq.sv
m_ospi_cfg_send.sv
m_ospi_fifo_strobe.sv
m_ospi_tgt_cfg.sv
m_ospi_csr_map.sv
m_ospi_crc.sv
m_ospi_edc_seq.sv
m_ospi_fifo_alarm.sv
m_ospi_xip_guard.sv
m_ospi_code_axi.sv
m_ospi_code_serial.sv
m_ospi_code_apb.sv
m_ospi_bus_code_axi.sv
m_ospi_bus_code_apb.sv
m_ospi_dcls_cmp.sv
m_ospi_sdr_sampler.sv
m_ospi_indirect_rsp.sv
m_ospi_capture_dup.sv
m_ospi_csr_guard.sv
m_ospi_watchdog.sv
m_ospi_pad_mon.sv
m_ospi_fault.sv
m_ospi_err_inj.sv
m_ospi_dcls_serial.sv
m_ospi_dcls_axi.sv
m_ospi_event_chk.sv
m_ospi_dcls_apb.sv
csr/m_vlsit_csr_sync.sv
csr/m_vlsit_csr_ospi.sv
m_ospi.sv
