/*
 * Project      : OSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-23
 * Description  : Structural top for the APB-configured OSPI controller/target, AXI XIP path,
 *                CDC queues, role-specific engines, and shared serial pads (DEC-014, DEC-018).
 *                It holds connections and instances only.
 *                PARA_SPI_MODE builds it as a plain SPI, a QSPI or an OSPI controller. BUG numbers
 *                in this IP refer to the bug report of 017_QSPI_Controller, its origin.
 *                PARA_ASIL_TARGET adds the safety mechanisms SM-04 to SM-14 of the safety concept.
 */
`timescale 1ns/1ps

module m_ospi #(
  // Parameter Description: serial interface type. It sets the pad count and the accepted formats; a
  //                        higher mode also accepts every command of the lower ones.
  // Parameter values: 0 SPI, two pads, format 1-1-1; 1 QSPI, four pads, adds the two-lane and
  //                   four-lane formats; 2 OSPI, eight pads, adds the eight-lane formats, 16-bit
  //                   opcodes and 8D-8D-8D with a data strobe; default is 2.
  // Parameter unit: none
  parameter logic [31:0] PARA_SPI_MODE = 32'd2,
  // Parameter Description: AXI4 address width for the memory-mapped XIP interface.
  // Parameter values: 32 through 64; default is 32.
  // Parameter unit: bit
  parameter logic [31:0] PARA_AXI_ADDR_W = 32'd32,
  // Parameter Description: AXI4 data width for the memory-mapped XIP interface.
  // Parameter values: 32, 64, or 128; default is 32.
  // Parameter unit: bit
  parameter logic [31:0] PARA_AXI_DATA_W = 32'd32,
  // Parameter Description: AXI4 transaction ID width.
  // Parameter values: 1 through 16; default is 1.
  // Parameter unit: bit
  parameter logic [31:0] PARA_AXI_ID_W = 32'd1,
  // Parameter Description: maximum number of beats in one accepted XIP read burst.
  // Parameter values: 1 through 16; default is 16.
  // Parameter unit: beat count
  parameter logic [31:0] PARA_AXI_MAX_BURST = 32'd16,
  // Parameter Description: byte address at the base of the XIP window.
  // Parameter values: 32-bit byte address; default is 0.
  // Parameter unit: byte address
  parameter logic [31:0] PARA_XIP_BASE_ADDR = 32'd0,
  // Parameter Description: number of byte addresses exposed in the XIP window; zero disables it.
  // Parameter values: 0 through 0xFFFFFFFF; default is 0.
  // Parameter unit: byte
  parameter logic [31:0] PARA_XIP_SIZE_BYTES = 32'd0,
  // Parameter Description: number of controller chip-select outputs.
  // Parameter values: 1 through 16; default is 1.
  // Parameter unit: count
  parameter logic [31:0] PARA_NUM_CS = 32'd1,
  // Parameter Description: entries in each TX, RX, and XIP response FIFO.
  // Parameter values: power of two, minimum 2; default is 16.
  // Parameter unit: count
  parameter logic [31:0] PARA_FIFO_DEPTH = 32'd16,
  // Parameter Description: set of safety mechanisms in the build.
  // Parameter values: 0 none, the IP behaves as version 1.0; 1 ASIL B set; 2 ASIL D set;
  //                   default is 0.
  // Parameter unit: none
  parameter logic [31:0] PARA_ASIL_TARGET = 32'd0,
  localparam logic [31:0] LPARA_ASIL_NONE = 32'd0,
  localparam logic [31:0] LPARA_ASIL_D = 32'd2,
  localparam logic [31:0] LPARA_SAFE = {31'd0, PARA_ASIL_TARGET != LPARA_ASIL_NONE},
  localparam logic [31:0] LPARA_MODE_SPI = 32'd0,
  localparam logic [31:0] LPARA_MODE_QSPI = 32'd1,
  localparam logic [31:0] LPARA_MODE_OSPI = 32'd2,
  // Serial data pads: IO0 and IO1 for SPI, IO0 to IO3 for QSPI, IO0 to IO7 for OSPI.
  localparam logic [31:0] LPARA_IO_W = (PARA_SPI_MODE == LPARA_MODE_SPI) ? 32'd2 :
                                       (PARA_SPI_MODE == LPARA_MODE_QSPI) ? 32'd4 : 32'd8,
  localparam logic [31:0] LPARA_DATA_LANES = (PARA_SPI_MODE == LPARA_MODE_SPI) ? 32'd1 : LPARA_IO_W,
  localparam logic [31:0] LPARA_DDR_EN = {31'd0, PARA_SPI_MODE == LPARA_MODE_OSPI},
  localparam logic [31:0] LPARA_XIP_LEN_W = 32'd8,
  localparam logic [31:0] LPARA_XIP_SIZE_W = 32'd3,
  localparam logic [31:0] LPARA_CMD_DATA_W = 32'd147,
  localparam logic [31:0] LPARA_XIP_REQ_DATA_W = LPARA_CMD_DATA_W + PARA_AXI_ADDR_W +
                                                LPARA_XIP_LEN_W + LPARA_XIP_SIZE_W + PARA_AXI_ID_W,
  localparam logic [31:0] LPARA_CFG_AXI_W = 32'd95,
  localparam logic [31:0] LPARA_CTRL_CFG_W = 32'd3,
  // Bundles that cross between the clock domains; the safety builds add codes at the upper end.
  localparam logic [31:0] LPARA_CRC16_W = LPARA_SAFE * 32'd16,
  localparam logic [31:0] LPARA_CRC8_W = LPARA_SAFE * 32'd8,
  localparam logic [31:0] LPARA_CFG_BUS_W = LPARA_CFG_AXI_W + LPARA_SAFE * 32'd24,
  localparam logic [31:0] LPARA_CFG_MBX_W = LPARA_CFG_BUS_W + LPARA_CRC16_W,
  localparam logic [31:0] LPARA_CTRL_MBX_W = LPARA_CTRL_CFG_W + LPARA_CRC8_W,
  localparam logic [31:0] LPARA_CMD_BUS_W = LPARA_CMD_DATA_W + LPARA_CRC16_W,
  localparam logic [31:0] LPARA_XIP_REQ_BUS_W = LPARA_XIP_REQ_DATA_W + 32'd2 * LPARA_CRC16_W,
  localparam logic [31:0] LPARA_IND_RSP_BUS_W = 32'd2 + LPARA_CRC8_W,
  localparam logic [31:0] LPARA_XIP_RSP_BUS_W = 32'd36 + LPARA_CRC8_W,
  localparam logic [31:0] LPARA_FIFO_BUS_W = 32'd32 + LPARA_CRC8_W,
  localparam logic [31:0] LPARA_ENG_PADS_W = PARA_NUM_CS + 32'd17,
  // Safety mechanisms: checkers of each domain, mechanisms and checkers of the build (the ASIL B
  // set has no SM-09, 10A, 10B, 11 and 14), and the widths of the lockstep regions.
  localparam logic [31:0] LPARA_CHK_SER_W = 32'd7,
  localparam logic [31:0] LPARA_CHK_AXI_W = 32'd5,
  localparam logic [31:0] LPARA_CHK_APB_W = 32'd6,
  localparam logic [31:0] LPARA_GUARD_COPY = {31'd0, PARA_ASIL_TARGET == LPARA_ASIL_D},
  localparam logic [31:0] LPARA_MECHANISMS = (PARA_ASIL_TARGET == LPARA_ASIL_D) ? 32'h0000_0FEF :
                                             32'h0000_061F,
  localparam logic [31:0] LPARA_PRESENT = (PARA_ASIL_TARGET == LPARA_ASIL_D) ? 32'h0003_FFFF :
                                             32'h0001_B5BF,
  localparam logic [31:0] LPARA_WDT_AXI_DEF = 32'd1000000,
  localparam logic [31:0] LPARA_WDT_APB_DEF = 32'd500000,
  localparam logic [31:0] LPARA_SER_IN_W = 32'd240 + LPARA_XIP_REQ_DATA_W,
  localparam logic [31:0] LPARA_SER_OUT_W = 32'd92 + 32'd2 * LPARA_ENG_PADS_W,
  localparam logic [31:0] LPARA_AXI_IN_W = 32'd165 + 32'd2 * PARA_AXI_ID_W + PARA_AXI_ADDR_W,
  localparam logic [31:0] LPARA_AXI_OUT_W = 32'd171 + 32'd3 * PARA_AXI_ID_W + PARA_AXI_DATA_W +
                                             PARA_AXI_ADDR_W,
  localparam logic [31:0] LPARA_APB_IN_W = 32'd495,
  localparam logic [31:0] LPARA_APB_OUT_W = 32'd412,
  localparam logic [31:0] LPARA_CTRL_EVENT_W = 32'd3,
  localparam logic [31:0] LPARA_TGT_ERR_W = 32'd2,
  localparam logic [31:0] LPARA_FIFO_DATA_W = 32'd32,
  // Identification register: ASCII "OS" and the RTL version major.minor.
  localparam logic [31:0] LPARA_ID_CODE = 32'h4F53,
  localparam logic [31:0] LPARA_VER_MAJOR = 32'd1,
  localparam logic [31:0] LPARA_VER_MINOR = 32'd1
) (
  // APB, AXI, controller, and target clocks/resets
  input  wire                          i_clk_apb,
  input  wire                          i_rst_n_apb,
  input  wire                          i_clk_axi,
  input  wire                          i_rst_n_axi,
  input  wire                          i_clk_serial,
  input  wire                          i_rst_n_serial,

  // Scan test controls: tie i_scan_mode to 0 in functional use (BUG-043)
  input  wire                          i_scan_mode,
  input  wire                          i_clk_scan,
  input  wire                          i_rst_n_scan,

  // APB4 CSR and data-window subordinate interface
  input  wire                          i_apb_psel,
  input  wire                          i_apb_penable,
  input  wire                          i_apb_pwrite,
  input  wire  [15:0]                  i_apb_paddr,
  input  wire  [31:0]                  i_apb_pwdata,
  input  wire  [3:0]                   i_apb_pstrb,
  input  wire  [2:0]                   i_apb_pprot,
  output logic                         o_apb_pready,
  output logic [31:0]                  o_apb_prdata,
  output logic                         o_apb_pslverr,

  // AXI4 XIP write-address channel
  input  wire  [PARA_AXI_ADDR_W-1:0]   i_axi_awaddr,
  input  wire  [PARA_AXI_ID_W-1:0]     i_axi_awid,
  input  wire  [7:0]                   i_axi_awlen,
  input  wire  [2:0]                   i_axi_awsize,
  input  wire  [1:0]                   i_axi_awburst,
  input  wire                          i_axi_awlock,
  input  wire  [3:0]                   i_axi_awcache,
  input  wire  [2:0]                   i_axi_awprot,
  input  wire  [3:0]                   i_axi_awqos,
  input  wire  [3:0]                   i_axi_awregion,
  input  wire                          i_axi_awvalid,
  output logic                         o_axi_awready,

  // AXI4 XIP write-data and response channels
  input  wire  [PARA_AXI_DATA_W-1:0]   i_axi_wdata,
  input  wire  [PARA_AXI_DATA_W/8-1:0] i_axi_wstrb,
  input  wire                          i_axi_wlast,
  input  wire                          i_axi_wvalid,
  output logic                         o_axi_wready,
  output logic [PARA_AXI_ID_W-1:0]     o_axi_bid,
  output logic [1:0]                   o_axi_bresp,
  output logic                         o_axi_bvalid,
  input  wire                          i_axi_bready,

  // AXI4 XIP read-address channel
  input  wire  [PARA_AXI_ADDR_W-1:0]   i_axi_araddr,
  input  wire  [PARA_AXI_ID_W-1:0]     i_axi_arid,
  input  wire  [7:0]                   i_axi_arlen,
  input  wire  [2:0]                   i_axi_arsize,
  input  wire  [1:0]                   i_axi_arburst,
  input  wire                          i_axi_arlock,
  input  wire  [3:0]                   i_axi_arcache,
  input  wire  [2:0]                   i_axi_arprot,
  input  wire  [3:0]                   i_axi_arqos,
  input  wire  [3:0]                   i_axi_arregion,
  input  wire                          i_axi_arvalid,
  output logic                         o_axi_arready,

  // AXI4 XIP read-response channel
  output logic [PARA_AXI_ID_W-1:0]     o_axi_rid,
  output logic [PARA_AXI_DATA_W-1:0]   o_axi_rdata,
  output logic [1:0]                   o_axi_rresp,
  output logic                         o_axi_rlast,
  output logic                         o_axi_rvalid,
  input  wire                          i_axi_rready,

  // Controller and target SPI pins
  output logic                         o_clk_spi_ctrl,
  input  wire                          i_clk_spi_tgt,
  input  wire                          i_spi_cs_tgt_n,
  input  wire  [LPARA_IO_W-1:0]        i_spi_io_i,
  output logic [LPARA_IO_W-1:0]        o_spi_io_o,
  output logic [LPARA_IO_W-1:0]        o_spi_io_oe,
  output logic [PARA_NUM_CS-1:0]       o_spi_cs_ctrl_n,

  // Octal DDR read data strobe, centred in the data eye by the SoC; not used below mode 2
  input  wire                          i_spi_dqs,

  // Combined enabled interrupt output
  output logic                         o_int_ospi,

  // Safety alarm to the SoC as a dual-rail signal: 1/0 alarm, 0/1 no alarm, equal rails a fault
  output logic                         o_safety_alarm_p,
  output logic                         o_safety_alarm_n,

  // Synchronized internal resets for the reset monitor of the SoC; 0 without safety mechanisms
  output logic                         o_rst_n_apb_mon,
  output logic                         o_rst_n_axi_mon,
  output logic                         o_rst_n_serial_mon,

  // Bus codes, used only by the ASIL D set: CRC-8 of the AXI read address and read beat, and of the
  // APB address, write data and read data
  input  wire  [7:0]                   i_axi_ar_code,
  output logic [PARA_AXI_DATA_W/4-1:0] o_axi_r_code,
  input  wire  [7:0]                   i_apb_a_code,
  input  wire  [7:0]                   i_apb_w_code,
  output logic [7:0]                   o_apb_r_code
);

  // Interconnect declarations: synchronized local resets.
  logic w_rst_n_apb;
  logic w_rst_n_axi;
  logic w_rst_n_serial;
  logic w_rst_n_target;

  // Interconnect declarations: APB decode and generated CSR interface.
  logic w_csr_psel;
  logic w_csr_penable;
  logic w_csr_pwrite;
  logic [15:0] w_csr_paddr;
  logic [31:0] w_csr_pwdata;
  logic [3:0] w_csr_pstrb;
  logic [2:0] w_csr_pprot;
  logic w_csr_pready;
  logic [31:0] w_csr_prdata;
  logic w_csr_pslverr;
  logic w_apb_tx_push;
  logic [31:0] w_apb_tx_data;
  logic w_apb_rx_pop;
  logic w_apb_tgt_head_push;
  logic [31:0] w_apb_tgt_head_data;
  logic [31:0] w_apb_rx_data;
  logic w_apb_tx_full;
  logic w_apb_rx_empty;
  logic w_tgt_cs_active_apb;

  // Interconnect declarations: CSR configuration, command, status, and interrupts.
  logic w_ospi_ctrl_lsb_first;
  logic w_ospi_ctrl_cpha;
  logic w_ospi_ctrl_cpol;
  logic w_ospi_ctrl_role;
  logic w_ospi_ctrl_en;
  logic [15:0] w_ospi_clkdiv_divisor;
  logic [5:0] w_ospi_frame_word_len_m1;
  logic [7:0] w_ospi_xip_cfg_dummy_cyc;
  logic w_ospi_xip_cfg_ddr;
  logic w_ospi_xip_cfg_octal;
  logic [2:0] w_ospi_xip_cfg_format;
  logic [1:0] w_ospi_xip_cfg_addr_bytes;
  logic [7:0] w_ospi_xip_cfg_opcode;
  logic w_ospi_xip_cfg_en;
  logic [4:0] w_ospi_xip_mode_count;
  logic [7:0] w_ospi_xip_mode_value;
  logic w_ospi_cmd_start;
  logic w_ospi_cmd_rd;
  logic [7:0] w_ospi_cmd_dummy_cyc;
  logic [1:0] w_ospi_cmd_addr_bytes;
  logic w_ospi_cmd_ddr;
  logic w_ospi_cmd_octal;
  logic [2:0] w_ospi_cmd_format;
  logic [7:0] w_ospi_cmd_opcode;
  logic [31:0] w_ospi_addr_addr;
  logic [15:0] w_ospi_len_byte_count;
  logic w_opext_xip_ext_en;
  logic [7:0] w_opext_xip_ext;
  logic w_opext_cmd_ext_en;
  logic [7:0] w_opext_cmd_ext;
  logic [2:0] w_ospi_sts_err_code;
  logic w_ospi_sts_rx_empty;
  logic w_ospi_sts_rx_full;
  logic w_ospi_sts_tx_empty;
  logic w_ospi_sts_tx_full;
  logic w_ospi_sts_busy;
  logic [3:0] w_irq_raw;
  logic [3:0] w_irq_en;
  logic [3:0] w_irq_inj;
  logic [3:0] w_irq_set;
  logic [3:0] w_irq_sts;
  logic [7:0] w_cs_cfg_cs_high;
  logic [7:0] w_cs_cfg_cs_hold;
  logic [7:0] w_cs_cfg_cs_setup;
  logic [3:0] w_cs_cfg_cs_sel;
  logic w_tie_protect_en;
  logic w_tie_slverr_en;

  // Interconnect declarations: role-specific TX and RX asynchronous FIFOs.
  logic w_ctrl_tx_full;
  logic w_ctrl_tx_empty;
  logic [31:0] w_ctrl_tx_data;
  logic w_ctrl_rx_full;
  logic w_ctrl_rx_empty;
  logic [31:0] w_ctrl_rx_data;
  logic w_tgt_tx_full;
  logic w_tgt_tx_empty;
  logic [31:0] w_tgt_tx_data;
  logic w_tgt_rx_full;
  logic w_tgt_rx_empty;
  logic [31:0] w_tgt_rx_data;
  logic w_tgt_head_full;
  logic [31:0] w_tgt_head_data;
  logic w_tgt_head_token;
  logic w_ctrl_tx_pop;
  logic w_ctrl_rx_push;
  logic [31:0] w_ctrl_rx_push_data;
  logic w_tgt_tx_pop;
  logic w_tgt_rx_push;
  logic [31:0] w_tgt_rx_push_data;
  logic w_tgt_head_pop;

  // Interconnect declarations: synchronized role and status configuration.
  logic [LPARA_CFG_BUS_W-1:0] w_cfg_csr_bus;
  logic [LPARA_CFG_MBX_W-1:0] w_cfg_axi_bus;
  logic [LPARA_CTRL_CFG_W-1:0] w_cfg_serial_bus;
  logic [LPARA_CTRL_MBX_W-1:0] w_cfg_serial_bus_sync;
  logic w_tgt_cs_active_pad;
  logic w_xip_active_apb;
  logic w_ctrl_en_serial;
  logic w_ctrl_role_serial;
  logic w_ctrl_cpol_serial;
  logic w_ctrl_tx_push;
  logic w_tgt_tx_push;
  logic w_ctrl_rx_pop;
  logic w_tgt_rx_pop;
  logic w_role_veto_event;
  logic [LPARA_FIFO_DATA_W-1:0] w_tx_push_data;
  logic w_ctrl_busy_serial;
  logic w_ctrl_busy_apb;
  logic w_ctrl_tx_nonempty_apb;
  logic w_ctrl_rx_full_apb;
  logic w_tgt_tx_nonempty_apb;
  logic w_tgt_rx_full_apb;
  logic w_target_apb;
  logic w_tgt_word_len_ok_apb;
  logic w_role_lock;
  logic w_role_veto;
  logic w_tgt_frame_cfg_err;
  logic w_tgt_head_valid_cfg;
  logic w_tgt_head_token_cfg;
  logic w_tgt_cs_active_axi;
  logic w_cfg_mbx_valid;
  logic w_cfg_mbx_ready;
  logic w_ctrl_mbx_valid;
  logic w_ctrl_mbx_ready;
  logic [LPARA_TGT_ERR_W-1:0] w_tgt_err_tgl_apb;
  logic w_tgt_shift_rise_cfg;
  logic w_tgt_en_cfg;
  logic w_tgt_cpha_cfg;
  logic w_tgt_lsb_first_cfg;
  logic [5:0] w_tgt_word_bits_cfg;
  logic w_clk_tgt_sample;
  logic w_clk_tgt_shift;
  logic [5:0] w_frame_word_bits;

  // Interconnect declarations: indirect request and completion CDC.
  logic w_ind_cmd_start_hw_we;
  logic w_ind_cmd_start_hw_data;
  logic w_ind_busy_apb;
  logic w_ind_done_event_apb;
  logic w_ind_err_event_apb;
  logic w_ind_cmd_valid_apb;
  logic w_ind_cmd_ready_apb;
  logic w_ind_mbx_valid_apb;
  logic w_ind_mbx_ready_apb;
  logic [LPARA_CMD_DATA_W-1:0] w_ind_cmd_data_apb;
  logic w_ind_cmd_valid_serial;
  logic w_ind_cmd_ready_serial;
  logic w_ind_rsp_valid_serial;
  logic w_ind_rsp_ready_serial;
  logic [1:0] w_ind_rsp_data_serial;
  logic w_ind_rsp_valid_apb;
  logic w_ind_rsp_ready_apb;
  logic [1:0] w_ind_rsp_data_apb;

  // Interconnect declarations: AXI XIP request and response CDC.
  logic w_xip_req_valid_axi;
  logic w_xip_req_ready_axi;
  logic [PARA_AXI_ADDR_W-1:0] w_xip_req_addr_axi;
  logic [LPARA_XIP_LEN_W-1:0] w_xip_req_len_axi;
  logic [LPARA_XIP_SIZE_W-1:0] w_xip_req_size_axi;
  logic [PARA_AXI_ID_W-1:0] w_xip_req_id_axi;
  logic [LPARA_CMD_DATA_W-1:0] w_xip_req_cmd_axi;
  logic [LPARA_XIP_REQ_DATA_W-1:0] w_xip_req_bundle_axi;
  logic [$clog2(PARA_AXI_DATA_W / 32'd8)-1:0] w_xip_rsp_lane_axi;
  logic [LPARA_XIP_LEN_W-1:0] w_xip_rsp_len_axi;
  logic [LPARA_XIP_SIZE_W-1:0] w_xip_rsp_size_axi;
  logic w_xip_rsp_active_axi;
  logic w_xip_rsp_valid_axi;
  logic w_xip_rsp_ready_axi;
  logic [PARA_AXI_DATA_W-1:0] w_xip_rsp_data_axi;
  logic [1:0] w_xip_rsp_resp_axi;
  logic w_xip_rsp_last_axi;
  logic w_xip_req_valid_serial;
  logic w_xip_req_ready_serial;
  logic [LPARA_XIP_REQ_DATA_W-1:0] w_xip_req_bundle_serial;
  logic w_xip_rsp_push_serial;
  logic [35:0] w_xip_rsp_data_serial;
  logic w_xip_rsp_err_serial;
  logic w_xip_rsp_full_serial;
  logic [35:0] w_xip_rsp_fifo_data_axi;
  logic w_xip_rsp_empty_axi;
  logic w_xip_rsp_fifo_pop_axi;

  // Interconnect declarations: serial arbiter and controller engine.
  logic w_arb_xip_valid;
  logic w_arb_xip_ready;
  logic [LPARA_CMD_DATA_W-1:0] w_arb_xip_data;
  logic w_arb_cmd_valid;
  logic w_arb_cmd_ready;
  logic w_arb_owner_xip;
  logic [LPARA_CMD_DATA_W-1:0] w_arb_cmd_data;
  logic w_arb_busy;
  logic w_arb_done_xip;
  logic w_arb_done_ind;
  logic w_arb_err_xip;
  logic w_arb_err_ind;
  logic w_eng_busy;
  logic w_eng_done;
  logic w_eng_cmd_err;
  logic w_eng_fl_err;
  logic w_eng_tx_err;
  logic w_eng_rx_err;
  logic w_eng_rx_push;
  logic [31:0] w_eng_rx_data;
  logic w_eng_rx_full;
  logic w_xip_engine_rx_stall;
  logic w_xip_rsp_afull_serial;
  logic w_eng_rx_stall;
  logic w_arb_flush_ind;
  logic [7:0] w_ctrl_io_o;
  logic [7:0] w_ctrl_io_oe;
  logic [7:0] w_pad_io_i;
  logic [7:0] w_pad_io_o;
  logic [7:0] w_pad_io_oe;
  logic [3:0] w_tgt_io_o;
  logic [3:0] w_tgt_io_oe;
  logic w_tgt_frame_done;
  logic w_tgt_tx_err_tgl;
  logic w_tgt_rx_err_tgl;
  logic w_tgt_rx_partial_err;
  logic [LPARA_CTRL_EVENT_W-1:0] w_ctrl_event_src;
  logic [LPARA_CTRL_EVENT_W-1:0] w_ctrl_event_apb;

  // Interconnect declarations: bundles with their codes (SM-04, SM-05).
  logic [LPARA_CFG_MBX_W-1:0] w_cfg_mbx_data;
  logic w_cfg_dst_valid;
  logic w_cfg_refresh;
  logic [LPARA_CTRL_MBX_W-1:0] w_ctrl_mbx_data;
  logic w_ctrl_dst_valid;
  logic w_ctrl_refresh;
  logic [LPARA_CMD_BUS_W-1:0] w_ind_cmd_bus_apb;
  logic [LPARA_CMD_BUS_W-1:0] w_ind_cmd_bus_serial;
  logic [LPARA_IND_RSP_BUS_W-1:0] w_ind_rsp_bus_serial;
  logic [LPARA_IND_RSP_BUS_W-1:0] w_ind_rsp_bus_apb;
  logic [1:0] w_ind_rsp_chk_apb;
  logic [LPARA_XIP_REQ_BUS_W-1:0] w_xip_req_bus_axi;
  logic [LPARA_XIP_REQ_BUS_W-1:0] w_xip_req_bus_serial;
  logic [LPARA_CMD_BUS_W-1:0] w_arb_xip_bus;
  logic [LPARA_CMD_BUS_W-1:0] w_arb_cmd_bus;
  logic [LPARA_FIFO_BUS_W-1:0] w_ctrl_tx_wr_bus;
  logic [LPARA_FIFO_BUS_W-1:0] w_ctrl_tx_rd_bus;
  logic [LPARA_FIFO_BUS_W-1:0] w_ctrl_rx_wr_bus;
  logic [LPARA_FIFO_BUS_W-1:0] w_ctrl_rx_rd_bus;
  logic [LPARA_XIP_RSP_BUS_W-1:0] w_xip_rsp_wr_bus;
  logic [LPARA_XIP_RSP_BUS_W-1:0] w_xip_rsp_rd_bus;

  // Interconnect declarations: results of the safety checks used by the functional blocks. They are
  // constant without safety mechanisms.
  logic w_fail_serial;
  logic w_fail_axi;
  logic w_fail_apb;
  logic w_cmd_hold;
  logic w_cmd_bad;
  logic w_ctrl_tx_none;
  logic w_rx_bad;
  logic w_rx_chk_valid;
  logic w_rx_chk_bad;
  logic w_apb_rx_bad;
  logic w_xip_word_bad;
  logic w_xip_rsp_none_axi;
  logic w_xip_rsp_take_axi;
  logic w_xip_rsp_poison;
  logic w_xip_req_send_axi;
  logic w_xip_req_take_axi;
  logic w_xip_en_axi;
  logic w_ind_ctrl_en;
  logic w_safe_rx_err_apb;
  logic [15:0] w_apb_paddr;
  logic w_apb_psel;
  logic [15:0] w_csr_paddr_map;

  // Interconnect declarations: controller core signals for the safety checks.
  logic [6:0] w_smp_ctl;
  logic [1:0] w_cap_ctl;
  logic [31:0] w_rx_acc;
  logic w_pair_avail;
  logic [15:0] w_pair_data;
  logic [LPARA_ENG_PADS_W-1:0] w_sdr_pads;
  logic [LPARA_ENG_PADS_W-1:0] w_ddr_pads;
  logic w_ddr_sel;
  logic [PARA_NUM_CS-1:0] w_ctrl_cs_n;

  // Interconnect declarations: safety registers.
  logic [17:0] w_alm_sts;
  logic [17:0] w_alm_set;
  logic [15:0] w_err_inj_key;
  logic [17:0] w_err_inj_sel;
  logic w_err_inj_clr;
  logic w_err_inj_armed;
  logic w_err_inj_refused;
  logic [23:0] w_wdt_axi_limit;
  logic [23:0] w_wdt_apb_limit;
  logic [11:0] w_safe_mechanisms;

  // Configuration buses remain stable until software enables or starts the related operation.
  assign w_cfg_csr_bus[LPARA_CFG_AXI_W-1:0] = {
    w_ospi_xip_cfg_ddr,
    w_ospi_xip_cfg_octal,
    w_opext_xip_ext_en,
    w_opext_xip_ext,
    w_ospi_ctrl_en,
    w_ospi_ctrl_role,
    w_ospi_ctrl_cpol,
    w_ospi_ctrl_cpha,
    w_ospi_ctrl_lsb_first,
    w_ospi_clkdiv_divisor,
    w_cs_cfg_cs_setup,
    w_cs_cfg_cs_hold,
    w_cs_cfg_cs_high,
    w_cs_cfg_cs_sel,
    w_ospi_xip_cfg_en,
    w_ospi_xip_cfg_format,
    w_ospi_xip_cfg_addr_bytes,
    w_ospi_xip_cfg_dummy_cyc,
    w_ospi_xip_cfg_opcode,
    w_ospi_xip_mode_count,
    w_ospi_xip_mode_value
  };
  // Control bundle for the serial domain, and its synchronized fields.
  assign w_cfg_serial_bus = {w_ospi_ctrl_cpol, w_ospi_ctrl_en, w_ospi_ctrl_role};
  assign w_ctrl_cpol_serial = w_cfg_serial_bus_sync[2];
  assign w_ctrl_en_serial = w_cfg_serial_bus_sync[1];
  assign w_ctrl_role_serial = w_cfg_serial_bus_sync[0];

  // AXI-to-serial request metadata is kept with its command in one mailbox payload.
  assign w_xip_req_bundle_axi = {
    w_xip_req_id_axi,
    w_xip_req_size_axi,
    w_xip_req_len_axi,
    w_xip_req_addr_axi,
    w_xip_req_cmd_axi
  };

  // Functional part of the crossing bundles; the safety section below adds the codes.
  assign w_cfg_mbx_data[LPARA_CFG_BUS_W-1:0] = w_cfg_csr_bus;
  assign w_ctrl_mbx_data[LPARA_CTRL_CFG_W-1:0] = w_cfg_serial_bus;
  assign w_ind_cmd_bus_apb[LPARA_CMD_DATA_W-1:0] = w_ind_cmd_data_apb;
  assign w_ind_rsp_bus_serial[1:0] = w_ind_rsp_data_serial;
  assign w_ind_rsp_data_apb = w_ind_rsp_bus_apb[1:0];
  assign w_xip_req_bus_axi[LPARA_XIP_REQ_DATA_W-1:0] = w_xip_req_bundle_axi;
  assign w_xip_req_bundle_serial = w_xip_req_bus_serial[LPARA_XIP_REQ_DATA_W-1:0];
  assign w_arb_xip_bus[LPARA_CMD_DATA_W-1:0] = w_arb_xip_data;
  assign w_arb_cmd_data = w_arb_cmd_bus[LPARA_CMD_DATA_W-1:0];
  assign w_ctrl_tx_wr_bus[LPARA_FIFO_DATA_W-1:0] = w_tx_push_data;
  assign w_ctrl_tx_data = w_ctrl_tx_rd_bus[LPARA_FIFO_DATA_W-1:0];
  assign w_ctrl_rx_wr_bus[LPARA_FIFO_DATA_W-1:0] = w_ctrl_rx_push_data;
  assign w_ctrl_rx_data = w_ctrl_rx_rd_bus[LPARA_FIFO_DATA_W-1:0];
  assign w_xip_rsp_wr_bus[35:0] = {w_xip_rsp_err_serial, w_xip_rsp_data_serial[34:0]};
  // Functional part of the response word on the AXI side.
  assign w_xip_rsp_fifo_data_axi = w_xip_rsp_rd_bus[35:0];

  // Route the words and events of the controller engine to the owner of the command.
  assign w_ctrl_rx_push_data = w_eng_rx_data;
  m_ospi_eng_route u_eng_route (
    .i_clk_serial     (i_clk_serial),
    .i_rst_n_serial   (w_rst_n_serial),
    .i_owner_xip      (w_arb_owner_xip),
    .i_eng_busy       (w_eng_busy),
    .i_arb_busy       (w_arb_busy),
    .o_busy           (w_ctrl_busy_serial),
    .i_eng_rx_push    (w_eng_rx_push),
    .i_ctrl_rx_full   (w_ctrl_rx_full),
    .i_xip_rx_stall   (w_xip_engine_rx_stall),
    .o_eng_rx_full    (w_eng_rx_full),
    .o_eng_rx_stall   (w_eng_rx_stall),
    .o_ctrl_rx_push   (w_ctrl_rx_push),
    .i_eng_fl_err     (w_eng_fl_err),
    .i_eng_rx_err     (w_eng_rx_err),
    .i_eng_tx_err     (w_eng_tx_err),
    .o_cmd_err        (w_eng_cmd_err),
    .o_ind_event      (w_ctrl_event_src),
    .i_xip_rsp_err    (w_xip_rsp_data_serial[35]),
    .i_xip_rsp_poison (w_xip_rsp_poison),
    .o_xip_rsp_err    (w_xip_rsp_err_serial)
  );

  // Connect the eight-lane internal data path to the pads of the build.
  m_ospi_pad_if #(
    .PARA_NUM_CS (PARA_NUM_CS),
    .PARA_IO_W   (LPARA_IO_W)
  ) u_pad_if (
    .i_fail          (w_fail_serial),
    .o_lane_i        (w_pad_io_i),
    .i_lane_o        (w_pad_io_o),
    .i_lane_oe       (w_pad_io_oe),
    .i_cs_ctrl_n     (w_ctrl_cs_n),
    .o_tgt_cs_active (w_tgt_cs_active_pad),
    .i_spi_io_i      (i_spi_io_i),
    .o_spi_io_o      (o_spi_io_o),
    .o_spi_io_oe     (o_spi_io_oe),
    .o_spi_cs_ctrl_n (o_spi_cs_ctrl_n),
    .i_spi_cs_tgt_n  (i_spi_cs_tgt_n)
  );

  // Select the APB-visible status and read data of the active role.
  m_ospi_apb_sts #(
    .PARA_ASIL_TARGET (PARA_ASIL_TARGET)
  ) u_apb_sts (
    .i_ctrl_en          (w_ospi_ctrl_en),
    .i_ctrl_role        (w_ospi_ctrl_role),
    .i_word_len_m1      (w_ospi_frame_word_len_m1),
    .o_target           (w_target_apb),
    .o_word_len_ok      (w_tgt_word_len_ok_apb),
    .o_word_bits        (w_frame_word_bits),
    .i_ctrl_tx_full     (w_ctrl_tx_full),
    .i_ctrl_tx_nonempty (w_ctrl_tx_nonempty_apb),
    .i_ctrl_rx_full     (w_ctrl_rx_full_apb),
    .i_ctrl_rx_empty    (w_ctrl_rx_empty),
    .i_ctrl_rx_data     (w_ctrl_rx_data),
    .i_tgt_tx_full      (w_tgt_tx_full),
    .i_tgt_tx_nonempty  (w_tgt_tx_nonempty_apb),
    .i_tgt_rx_full      (w_tgt_rx_full_apb),
    .i_tgt_rx_empty     (w_tgt_rx_empty),
    .i_tgt_rx_data      (w_tgt_rx_data),
    .i_rx_bad           (w_rx_bad),
    .i_rx_chk_valid     (w_rx_chk_valid),
    .i_rx_chk_bad       (w_rx_chk_bad),
    .o_tx_full          (w_apb_tx_full),
    .o_tx_empty         (w_ospi_sts_tx_empty),
    .o_rx_full          (w_ospi_sts_rx_full),
    .o_rx_empty         (w_apb_rx_empty),
    .o_rx_data          (w_apb_rx_data),
    .o_rx_bad           (w_apb_rx_bad),
    .i_ctrl_busy        (w_ctrl_busy_apb),
    .i_ind_busy         (w_ind_busy_apb),
    .i_xip_active       (w_xip_active_apb),
    .i_tgt_cs_active    (w_tgt_cs_active_apb),
    .o_busy             (w_ospi_sts_busy),
    .o_role_lock        (w_role_lock)
  );

  // The FIFO flags of the APB decode are the status fields as well.
  assign w_ospi_sts_rx_empty = w_apb_rx_empty;
  assign w_ospi_sts_tx_full = w_apb_tx_full;

  // Collect the events of both roles into the sticky interrupt causes and drive the interrupt.
  m_ospi_irq u_irq (
    .i_clk_apb            (i_clk_apb),
    .i_rst_n_apb          (w_rst_n_apb),
    .i_ctrl_event         (w_ctrl_event_apb),
    .i_ind_done           (w_ind_done_event_apb),
    .i_ind_err            (w_ind_err_event_apb),
    .i_tgt_err_tgl        (w_tgt_err_tgl_apb),
    .i_tgt_rx_partial_err (w_tgt_rx_partial_err),
    .i_tgt_frame_cfg_err  (w_tgt_frame_cfg_err),
    .i_tgt_frame_done     (w_tgt_frame_done),
    .i_role_veto          (w_role_veto_event),
    .i_safe_rx_err        (w_safe_rx_err_apb),
    .i_irq_inj            (w_irq_inj),
    .i_irq_raw            (w_irq_raw),
    .i_irq_en             (w_irq_en),
    .o_irq_set            (w_irq_set),
    .o_irq_sts            (w_irq_sts),
    .o_err_code           (w_ospi_sts_err_code),
    .o_int                (o_int_ospi)
  );

  // Elaboration-time checks of every section 8 parameter range (BUG-029).
  // An illegal value selects a module that does not exist on purpose, so every tool stops with
  // an unknown-module error that names the parameter. Do not add these modules to a filelist.
  generate
    if (PARA_SPI_MODE > LPARA_MODE_OSPI) begin : gen_err_spi_mode
      // PARA_SPI_MODE must be 0 (SPI), 1 (QSPI) or 2 (OSPI).
      m_ospi_illegal_para_spi_mode u_illegal_para_spi_mode ();
    end
    if ((PARA_AXI_ADDR_W < 32'd32) || (PARA_AXI_ADDR_W > 32'd64)) begin : gen_err_addr_w
      // PARA_AXI_ADDR_W must be 32 through 64.
      m_ospi_illegal_para_axi_addr_w u_illegal_para_axi_addr_w ();
    end
    if ((PARA_AXI_DATA_W != 32'd32) && (PARA_AXI_DATA_W != 32'd64) &&
        (PARA_AXI_DATA_W != 32'd128)) begin : gen_err_data_w
      // PARA_AXI_DATA_W must be 32, 64 or 128.
      m_ospi_illegal_para_axi_data_w u_illegal_para_axi_data_w ();
    end
    if ((PARA_AXI_ID_W < 32'd1) || (PARA_AXI_ID_W > 32'd16)) begin : gen_err_id_w
      // PARA_AXI_ID_W must be 1 through 16.
      m_ospi_illegal_para_axi_id_w u_illegal_para_axi_id_w ();
    end
    if ((PARA_AXI_MAX_BURST < 32'd1) || (PARA_AXI_MAX_BURST > 32'd16)) begin : gen_err_burst
      // PARA_AXI_MAX_BURST must be 1 through 16.
      m_ospi_illegal_para_axi_max_burst u_illegal_para_axi_max_burst ();
    end
    if ((PARA_NUM_CS < 32'd1) || (PARA_NUM_CS > 32'd16)) begin : gen_err_num_cs
      // PARA_NUM_CS must be 1 through 16.
      m_ospi_illegal_para_num_cs u_illegal_para_num_cs ();
    end
    if ((PARA_FIFO_DEPTH < 32'd2) ||
        ((PARA_FIFO_DEPTH & (PARA_FIFO_DEPTH - 32'd1)) != 32'd0)) begin : gen_err_fifo_depth
      // PARA_FIFO_DEPTH must be a power of two, 2 or greater.
      m_ospi_illegal_para_fifo_depth u_illegal_para_fifo_depth ();
    end
    if (({1'b0, PARA_XIP_BASE_ADDR} + {1'b0, PARA_XIP_SIZE_BYTES}) > 33'h1_0000_0000)
    begin : gen_err_xip_window
      // PARA_XIP_BASE_ADDR + PARA_XIP_SIZE_BYTES must not exceed 2^32.
      m_ospi_illegal_para_xip_size_bytes u_illegal_para_xip_size_bytes ();
    end
    if (PARA_ASIL_TARGET > LPARA_ASIL_D) begin : gen_err_asil_target
      // PARA_ASIL_TARGET must be 0 (none), 1 (ASIL B set) or 2 (ASIL D set).
      m_ospi_illegal_para_asil_target u_illegal_para_asil_target ();
    end
  endgenerate

  // Synchronize local resets and stable control/status fields into each receiving domain.
  m_ospi_reset_sync u_rst_sync (
    .i_clk_apb      (i_clk_apb),
    .i_rst_n_apb    (i_rst_n_apb),
    .i_clk_axi      (i_clk_axi),
    .i_rst_n_axi    (i_rst_n_axi),
    .i_clk_serial   (i_clk_serial),
    .i_rst_n_serial (i_rst_n_serial),
    .i_scan_mode    (i_scan_mode),
    .i_rst_n_scan   (i_rst_n_scan),
    .o_rst_n_apb    (w_rst_n_apb),
    .o_rst_n_axi    (w_rst_n_axi),
    .o_rst_n_serial (w_rst_n_serial),
    .o_rst_n_spi_tgt(w_rst_n_target)
  );

  // Send the configuration and control bundles whenever they change (BUG-015, BUG-034), and let an
  // indirect command follow only a completed control transfer (BUG-052).
  m_ospi_cfg_send #(
    .PARA_CFG_W  (LPARA_CFG_BUS_W),
    .PARA_CTRL_W (LPARA_CTRL_CFG_W)
  ) u_cfg_send (
    .i_clk_apb      (i_clk_apb),
    .i_rst_n_apb    (w_rst_n_apb),
    .i_cfg          (w_cfg_csr_bus),
    .i_cfg_refresh  (w_cfg_refresh),
    .i_cfg_ready    (w_cfg_mbx_ready),
    .o_cfg_valid    (w_cfg_mbx_valid),
    .i_ctrl         (w_cfg_serial_bus),
    .i_ctrl_refresh (w_ctrl_refresh),
    .i_ctrl_ready   (w_ctrl_mbx_ready),
    .o_ctrl_valid   (w_ctrl_mbx_valid),
    .i_cmd_valid    (w_ind_cmd_valid_apb),
    .o_cmd_ready    (w_ind_cmd_ready_apb),
    .o_mbx_valid    (w_ind_mbx_valid_apb),
    .i_mbx_ready    (w_ind_mbx_ready_apb)
  );

  // The XIP profile crosses APB->AXI as one bundle.
  m_ospi_mailbox #(
    .PARA_DATA_W (LPARA_CFG_MBX_W)
  ) u_cfg_mailbox_axi (
    .i_clk_src   (i_clk_apb),
    .i_rst_n_src (w_rst_n_apb),
    .i_src_valid (w_cfg_mbx_valid),
    .o_src_ready (w_cfg_mbx_ready),
    .i_src_data  (w_cfg_mbx_data),
    .i_clk_dst   (i_clk_axi),
    .i_rst_n_dst (w_rst_n_axi),
    .o_dst_valid (w_cfg_dst_valid),
    .i_dst_ready (1'b1),
    .o_dst_data  (w_cfg_axi_bus)
  );

  // Target CS activity blocks XIP like the indirect path (BUG-025).
  m_ospi_sync_bus #(
    .PARA_SYNC_W (32'd1)
  ) u_tgt_cs_sync_axi (
    .i_clk_dst   (i_clk_axi),
    .i_rst_n_dst (w_rst_n_axi),
    .i_data_src  (w_tgt_cs_active_pad),
    .o_data_dst  (w_tgt_cs_active_axi)
  );

  // CTRL {cpol, en, role} crosses APB->SERIAL as one bundle. The mailbox output resets to 0, the
  // CSR reset value of all three fields.
  m_ospi_mailbox #(
    .PARA_DATA_W (LPARA_CTRL_MBX_W)
  ) u_ctrl_mailbox_serial (
    .i_clk_src   (i_clk_apb),
    .i_rst_n_src (w_rst_n_apb),
    .i_src_valid (w_ctrl_mbx_valid),
    .o_src_ready (w_ctrl_mbx_ready),
    .i_src_data  (w_ctrl_mbx_data),
    .i_clk_dst   (i_clk_serial),
    .i_rst_n_dst (w_rst_n_serial),
    .o_dst_valid (w_ctrl_dst_valid),
    .i_dst_ready (1'b1),
    .o_dst_data  (w_cfg_serial_bus_sync)
  );

  m_ospi_sync_bus #(
    .PARA_SYNC_W (32'd1)
  ) u_tgt_cs_sync_apb (
    .i_clk_dst   (i_clk_apb),
    .i_rst_n_dst (w_rst_n_apb),
    .i_data_src  (w_tgt_cs_active_pad),
    .o_data_dst  (w_tgt_cs_active_apb)
  );

  // Activity of the controller and of the XIP path as seen by the APB domain.
  m_ospi_sync_bus #(
    .PARA_SYNC_W (32'd1)
  ) u_ctrl_sts_sync_apb (
    .i_clk_dst   (i_clk_apb),
    .i_rst_n_dst (w_rst_n_apb),
    .i_data_src  (w_ctrl_busy_serial),
    .o_data_dst  (w_ctrl_busy_apb)
  );

  m_ospi_sync_bus #(
    .PARA_SYNC_W (32'd1)
  ) u_xip_sts_sync_apb (
    .i_clk_dst   (i_clk_apb),
    .i_rst_n_dst (w_rst_n_apb),
    .i_data_src  (w_xip_rsp_active_axi),
    .o_data_dst  (w_xip_active_apb)
  );

  // Synchronize controller pulses and target error toggles to APB sticky-event inputs.
  m_ospi_event_sync #(
    .PARA_EVENT_W (LPARA_CTRL_EVENT_W)
  ) u_ctrl_event_sync (
    .i_clk_src    (i_clk_serial),
    .i_rst_n_src  (w_rst_n_serial),
    .i_clk_dst    (i_clk_apb),
    .i_rst_n_dst  (w_rst_n_apb),
    .i_event_src  (w_ctrl_event_src),
    .o_event_dst  (w_ctrl_event_apb)
  );

  // Target error toggles are sampled directly by APB, so delivery does not need later SCLK
  // edges (BUG-017); each toggle flips at most once per frame.
  m_ospi_sync_bus #(
    .PARA_SYNC_W (LPARA_TGT_ERR_W)
  ) u_tgt_err_sync_apb (
    .i_clk_dst   (i_clk_apb),
    .i_rst_n_dst (w_rst_n_apb),
    .i_data_src  ({w_tgt_tx_err_tgl, w_tgt_rx_err_tgl}),
    .o_data_dst  (w_tgt_err_tgl_apb)
  );

  // Decode CSR, FIFO-data, and target-head APB accesses into one subordinate response.
  m_ospi_apb_decode u_apb_decode (
    .i_clk_apb           (i_clk_apb),
    .i_rst_n_apb         (w_rst_n_apb),
    .i_apb_psel          (w_apb_psel),
    .i_apb_penable       (i_apb_penable),
    .i_apb_pwrite        (i_apb_pwrite),
    .i_apb_paddr         (w_apb_paddr),
    .i_apb_pwdata        (i_apb_pwdata),
    .i_apb_pstrb         (i_apb_pstrb),
    .i_apb_pprot         (i_apb_pprot),
    .o_csr_psel          (w_csr_psel),
    .o_csr_penable       (w_csr_penable),
    .o_csr_pwrite        (w_csr_pwrite),
    .o_csr_paddr         (w_csr_paddr),
    .o_csr_pwdata        (w_csr_pwdata),
    .o_csr_pstrb         (w_csr_pstrb),
    .o_csr_pprot         (w_csr_pprot),
    .i_csr_pready        (w_csr_pready),
    .i_csr_prdata        (w_csr_prdata),
    .i_csr_pslverr       (w_csr_pslverr),
    .i_tx_full           (w_apb_tx_full),
    .i_rx_empty          (w_apb_rx_empty),
    .i_rx_data           (w_apb_rx_data),
    .i_rx_bad            (w_apb_rx_bad),
    .i_role_target       (w_ospi_ctrl_role),
    .i_tgt_cs_active     (w_tgt_cs_active_apb),
    .i_tgt_tx_head_full  (w_tgt_head_full),
    .i_role_lock         (w_role_lock),
    .o_tx_push           (w_apb_tx_push),
    .o_tx_data           (w_apb_tx_data),
    .o_rx_pop            (w_apb_rx_pop),
    .o_tgt_tx_head_push  (w_apb_tgt_head_push),
    .o_tgt_tx_head_data  (w_apb_tgt_head_data),
    .o_role_veto         (w_role_veto),
    .o_apb_pready        (o_apb_pready),
    .o_apb_prdata        (o_apb_prdata),
    .o_apb_pslverr       (o_apb_pslverr)
  );

  // Register the FIFO strobes of the decode and steer them to the FIFOs of the role (BUG-039).
  m_ospi_fifo_strobe u_fifo_strobe (
    .i_clk_apb      (i_clk_apb),
    .i_rst_n_apb    (w_rst_n_apb),
    .i_apb_psel     (i_apb_psel),
    .i_role_target  (w_ospi_ctrl_role),
    .i_tx_push      (w_apb_tx_push),
    .i_tx_data      (w_apb_tx_data),
    .i_rx_pop       (w_apb_rx_pop),
    .i_role_veto    (w_role_veto),
    .o_ctrl_tx_push (w_ctrl_tx_push),
    .o_ctrl_rx_pop  (w_ctrl_rx_pop),
    .o_tgt_tx_push  (w_tgt_tx_push),
    .o_tgt_rx_pop   (w_tgt_rx_pop),
    .o_tx_data      (w_tx_push_data),
    .o_role_veto    (w_role_veto_event)
  );

  // The registers of the safety section do not exist without safety mechanisms.
  m_ospi_csr_map #(
    .PARA_ASIL_TARGET (PARA_ASIL_TARGET)
  ) u_csr_map (
    .i_paddr (w_csr_paddr),
    .o_paddr (w_csr_paddr_map)
  );

  // Tie off the CSR access-policy controls using the shared ASIC tie wrapper.
  m_vlsit_tie #(
    .PARA_TIE_WIDTH (32'd1),
    .PARA_TIE_VALUE (32'd0)
  ) u_tie_protect_en (
    .o_tie (w_tie_protect_en)
  );

  m_vlsit_tie #(
    .PARA_TIE_WIDTH (32'd1),
    .PARA_TIE_VALUE (32'd1)
  ) u_tie_slverr_en (
    .o_tie (w_tie_slverr_en)
  );

  // The generated APB CSR is the single register implementation from the approved workbook.
  m_vlsit_csr_ospi u_csr_ospi (
    .i_clk_apb                  (i_clk_apb),
    .i_rst_n_apb                (w_rst_n_apb),
    .i_clk_reg                  (i_clk_apb),
    .i_rst_n_reg                (w_rst_n_apb),
    .i_apb_psel                 (w_csr_psel),
    .i_apb_penable              (w_csr_penable),
    .i_apb_pwrite               (w_csr_pwrite),
    .i_apb_paddr                (w_csr_paddr_map),
    .i_apb_pwdata               (w_csr_pwdata),
    .i_apb_pstrb                (w_csr_pstrb),
    .i_apb_pprot                (w_csr_pprot),
    .o_apb_pready               (w_csr_pready),
    .o_apb_pslverr              (w_csr_pslverr),
    .o_apb_prdata               (w_csr_prdata),
    .i_protect_en               (w_tie_protect_en),
    .i_slverr_en                (w_tie_slverr_en),
    .o_ospi_ctrl_lsb_first      (w_ospi_ctrl_lsb_first),
    .o_ospi_ctrl_cpha           (w_ospi_ctrl_cpha),
    .o_ospi_ctrl_cpol           (w_ospi_ctrl_cpol),
    .o_ospi_ctrl_role           (w_ospi_ctrl_role),
    .o_ospi_ctrl_en             (w_ospi_ctrl_en),
    .o_ospi_clkdiv_divisor      (w_ospi_clkdiv_divisor),
    .o_ospi_frame_word_len_m1   (w_ospi_frame_word_len_m1),
    .o_ospi_xip_cfg_ddr         (w_ospi_xip_cfg_ddr),
    .o_ospi_xip_cfg_octal       (w_ospi_xip_cfg_octal),
    .o_ospi_xip_cfg_dummy_cyc   (w_ospi_xip_cfg_dummy_cyc),
    .o_ospi_xip_cfg_format      (w_ospi_xip_cfg_format),
    .o_ospi_xip_cfg_addr_bytes  (w_ospi_xip_cfg_addr_bytes),
    .o_ospi_xip_cfg_opcode      (w_ospi_xip_cfg_opcode),
    .o_ospi_xip_cfg_en          (w_ospi_xip_cfg_en),
    .o_ospi_xip_mode_mode_count (w_ospi_xip_mode_count),
    .o_ospi_xip_mode_mode_value (w_ospi_xip_mode_value),
    .o_ospi_cmd_start           (w_ospi_cmd_start),
    .i_hw_wdata_ospi_cmd_start  (w_ind_cmd_start_hw_data),
    .i_hw_we_ospi_cmd_start     (w_ind_cmd_start_hw_we),
    .o_ospi_cmd_ddr             (w_ospi_cmd_ddr),
    .o_ospi_cmd_octal           (w_ospi_cmd_octal),
    .o_ospi_cmd_rd              (w_ospi_cmd_rd),
    .o_ospi_cmd_dummy_cyc       (w_ospi_cmd_dummy_cyc),
    .o_ospi_cmd_addr_bytes      (w_ospi_cmd_addr_bytes),
    .o_ospi_cmd_format          (w_ospi_cmd_format),
    .o_ospi_cmd_opcode          (w_ospi_cmd_opcode),
    .o_ospi_addr_addr           (w_ospi_addr_addr),
    .o_ospi_len_byte_count      (w_ospi_len_byte_count),
    .i_ospi_sts_err_code        (w_ospi_sts_err_code),
    .i_ospi_sts_rx_empty        (w_ospi_sts_rx_empty),
    .i_ospi_sts_rx_full         (w_ospi_sts_rx_full),
    .i_ospi_sts_tx_empty        (w_ospi_sts_tx_empty),
    .i_ospi_sts_tx_full         (w_ospi_sts_tx_full),
    .i_ospi_sts_busy            (w_ospi_sts_busy),
    .o_ospi_irq_raw_fl_err      (w_irq_raw[3]),
    .i_hw_wdata_ospi_irq_raw_fl_err(w_irq_set[3]),
    .i_hw_we_ospi_irq_raw_fl_err(w_irq_set[3]),
    .o_ospi_irq_raw_rx_err      (w_irq_raw[2]),
    .i_hw_wdata_ospi_irq_raw_rx_err(w_irq_set[2]),
    .i_hw_we_ospi_irq_raw_rx_err(w_irq_set[2]),
    .o_ospi_irq_raw_tx_err      (w_irq_raw[1]),
    .i_hw_wdata_ospi_irq_raw_tx_err(w_irq_set[1]),
    .i_hw_we_ospi_irq_raw_tx_err(w_irq_set[1]),
    .o_ospi_irq_raw_done        (w_irq_raw[0]),
    .i_hw_wdata_ospi_irq_raw_done(w_irq_set[0]),
    .i_hw_we_ospi_irq_raw_done (w_irq_set[0]),
    .o_ospi_irq_en_fl_err       (w_irq_en[3]),
    .o_ospi_irq_en_rx_err       (w_irq_en[2]),
    .o_ospi_irq_en_tx_err       (w_irq_en[1]),
    .o_ospi_irq_en_done         (w_irq_en[0]),
    .o_ospi_irq_inj_fl_err      (w_irq_inj[3]),
    .o_ospi_irq_inj_rx_err      (w_irq_inj[2]),
    .o_ospi_irq_inj_tx_err      (w_irq_inj[1]),
    .o_ospi_irq_inj_done        (w_irq_inj[0]),
    .i_ospi_irq_sts_fl_err      (w_irq_sts[3]),
    .i_ospi_irq_sts_rx_err      (w_irq_sts[2]),
    .i_ospi_irq_sts_tx_err      (w_irq_sts[1]),
    .i_ospi_irq_sts_done        (w_irq_sts[0]),
    .o_ospi_cs_cfg_cs_high      (w_cs_cfg_cs_high),
    .o_ospi_cs_cfg_cs_hold      (w_cs_cfg_cs_hold),
    .o_ospi_cs_cfg_cs_setup     (w_cs_cfg_cs_setup),
    .o_ospi_cs_cfg_cs_sel       (w_cs_cfg_cs_sel),
    .i_ospi_id_ip_id            (LPARA_ID_CODE[15:0]),
    .i_ospi_id_ver_major        (LPARA_VER_MAJOR[7:0]),
    .i_ospi_id_ver_minor        (LPARA_VER_MINOR[7:0]),
    .o_ospi_opext_xip_ext_en    (w_opext_xip_ext_en),
    .o_ospi_opext_xip_ext       (w_opext_xip_ext),
    .o_ospi_opext_cmd_ext_en    (w_opext_cmd_ext_en),
    .o_ospi_opext_cmd_ext       (w_opext_cmd_ext),
    .i_ospi_cap_data_lanes      (LPARA_DATA_LANES[3:0]),
    .i_ospi_cap_ddr             (LPARA_DDR_EN[0]),
    .i_ospi_cap_spi_mode        (PARA_SPI_MODE[1:0]),
    .i_ospi_safe_cap_mechanisms (w_safe_mechanisms),
    .i_ospi_safe_cap_asil_target(PARA_ASIL_TARGET[1:0]),
    .i_ospi_alm_fail_stop   (w_fail_apb),
    .o_ospi_alm_pad (w_alm_sts[17]),
    .i_hw_wdata_ospi_alm_pad (w_alm_set[17]),
    .i_hw_we_ospi_alm_pad (w_alm_set[17]),
    .o_ospi_alm_capture (w_alm_sts[16]),
    .i_hw_wdata_ospi_alm_capture (w_alm_set[16]),
    .i_hw_we_ospi_alm_capture (w_alm_set[16]),
    .o_ospi_alm_bus_apb (w_alm_sts[15]),
    .i_hw_wdata_ospi_alm_bus_apb (w_alm_set[15]),
    .i_hw_we_ospi_alm_bus_apb (w_alm_set[15]),
    .o_ospi_alm_bus_axi (w_alm_sts[14]),
    .i_hw_wdata_ospi_alm_bus_axi (w_alm_set[14]),
    .i_hw_we_ospi_alm_bus_axi (w_alm_set[14]),
    .o_ospi_alm_csr (w_alm_sts[13]),
    .i_hw_wdata_ospi_alm_csr (w_alm_set[13]),
    .i_hw_we_ospi_alm_csr (w_alm_set[13]),
    .o_ospi_alm_wdt_apb (w_alm_sts[12]),
    .i_hw_wdata_ospi_alm_wdt_apb (w_alm_set[12]),
    .i_hw_we_ospi_alm_wdt_apb (w_alm_set[12]),
    .o_ospi_alm_wdt_axi (w_alm_sts[11]),
    .i_hw_wdata_ospi_alm_wdt_axi (w_alm_set[11]),
    .i_hw_we_ospi_alm_wdt_axi (w_alm_set[11]),
    .o_ospi_alm_dcls_apb (w_alm_sts[10]),
    .i_hw_wdata_ospi_alm_dcls_apb (w_alm_set[10]),
    .i_hw_we_ospi_alm_dcls_apb (w_alm_set[10]),
    .o_ospi_alm_dcls_axi (w_alm_sts[9]),
    .i_hw_wdata_ospi_alm_dcls_axi (w_alm_set[9]),
    .i_hw_we_ospi_alm_dcls_axi (w_alm_set[9]),
    .o_ospi_alm_dcls_ser (w_alm_sts[8]),
    .i_hw_wdata_ospi_alm_dcls_ser (w_alm_set[8]),
    .i_hw_we_ospi_alm_dcls_ser (w_alm_set[8]),
    .o_ospi_alm_crc_rsp (w_alm_sts[7]),
    .i_hw_wdata_ospi_alm_crc_rsp (w_alm_set[7]),
    .i_hw_we_ospi_alm_crc_rsp (w_alm_set[7]),
    .o_ospi_alm_crc_ctrl (w_alm_sts[6]),
    .i_hw_wdata_ospi_alm_crc_ctrl (w_alm_set[6]),
    .i_hw_we_ospi_alm_crc_ctrl (w_alm_set[6]),
    .o_ospi_alm_crc_cfg (w_alm_sts[5]),
    .i_hw_wdata_ospi_alm_crc_cfg (w_alm_set[5]),
    .i_hw_we_ospi_alm_crc_cfg (w_alm_set[5]),
    .o_ospi_alm_crc_req (w_alm_sts[4]),
    .i_hw_wdata_ospi_alm_crc_req (w_alm_set[4]),
    .i_hw_we_ospi_alm_crc_req (w_alm_set[4]),
    .o_ospi_alm_crc_cmd (w_alm_sts[3]),
    .i_hw_wdata_ospi_alm_crc_cmd (w_alm_set[3]),
    .i_hw_we_ospi_alm_crc_cmd (w_alm_set[3]),
    .o_ospi_alm_edc_xip (w_alm_sts[2]),
    .i_hw_wdata_ospi_alm_edc_xip (w_alm_set[2]),
    .i_hw_we_ospi_alm_edc_xip (w_alm_set[2]),
    .o_ospi_alm_edc_rx (w_alm_sts[1]),
    .i_hw_wdata_ospi_alm_edc_rx (w_alm_set[1]),
    .i_hw_we_ospi_alm_edc_rx (w_alm_set[1]),
    .o_ospi_alm_edc_tx (w_alm_sts[0]),
    .i_hw_wdata_ospi_alm_edc_tx (w_alm_set[0]),
    .i_hw_we_ospi_alm_edc_tx (w_alm_set[0]),
    .o_ospi_err_key_key     (w_err_inj_key),
    .i_hw_wdata_ospi_err_key_key (16'd0),
    .i_hw_we_ospi_err_key_key (w_err_inj_clr),
    .o_ospi_err_inj_sel         (w_err_inj_sel),
    .i_hw_wdata_ospi_err_inj_sel (18'd0),
    .i_hw_we_ospi_err_inj_sel   (w_err_inj_clr),
    .i_ospi_err_inj_sts_refused (w_err_inj_refused),
    .i_ospi_err_inj_sts_armed   (w_err_inj_armed),
    .o_ospi_wdt_axi_limit       (w_wdt_axi_limit),
    .o_ospi_wdt_apb_limit       (w_wdt_apb_limit)
  );

  // Results and self-test of the FIFO pointer checks (SM-04); only the ASIL D set has them. The
  // order is {TX, RX} in the APB domain and {TX, RX, XIP} in the serial domain.
  logic [1:0] w_ptr_bad_apb;
  logic [2:0] w_ptr_bad_serial;
  logic w_ptr_bad_axi;
  logic w_ptr_inj_apb;
  logic w_ptr_inj_serial;
  logic w_ptr_inj_axi;

  // Buffer controller TX/RX data between APB and the serial-engine clock.
  m_ospi_async_fifo #(
    .PARA_FIFO_DEPTH (PARA_FIFO_DEPTH),
    .PARA_FIFO_DATA_W(LPARA_FIFO_BUS_W),
    .PARA_PTR_CHECK  (LPARA_GUARD_COPY)
  ) u_ctrl_tx_fifo (
    .i_clk_wr   (i_clk_apb),
    .i_rst_n_wr (w_rst_n_apb),
    .i_wr_en    (w_ctrl_tx_push),
    .i_wr_data  (w_ctrl_tx_wr_bus),
    .o_full     (w_ctrl_tx_full),
    .o_overflow (),
    .o_wr_thr   (w_ctrl_tx_nonempty_apb),
    .i_inject_wr  (w_ptr_inj_apb),
    .o_ptr_bad_wr (w_ptr_bad_apb[1]),
    .i_clk_rd   (i_clk_serial),
    .i_rst_n_rd (w_rst_n_serial),
    .i_rd_en    (w_ctrl_tx_pop),
    .o_rd_data  (w_ctrl_tx_rd_bus),
    .o_empty    (w_ctrl_tx_empty),
    .o_underflow(),
    .o_rd_full  (),
    .i_inject_rd  (w_ptr_inj_serial),
    .o_ptr_bad_rd (w_ptr_bad_serial[2])
  );

  m_ospi_async_fifo #(
    .PARA_FIFO_DEPTH (PARA_FIFO_DEPTH),
    .PARA_FIFO_DATA_W(LPARA_FIFO_BUS_W),
    .PARA_PTR_CHECK  (LPARA_GUARD_COPY)
  ) u_ctrl_rx_fifo (
    .i_clk_wr   (i_clk_serial),
    .i_rst_n_wr (w_rst_n_serial),
    .i_wr_en    (w_ctrl_rx_push),
    .i_wr_data  (w_ctrl_rx_wr_bus),
    .o_full     (w_ctrl_rx_full),
    .o_overflow (),
    .o_wr_thr   (),
    .i_inject_wr  (w_ptr_inj_serial),
    .o_ptr_bad_wr (w_ptr_bad_serial[1]),
    .i_clk_rd   (i_clk_apb),
    .i_rst_n_rd (w_rst_n_apb),
    .i_rd_en    (w_ctrl_rx_pop),
    .o_rd_data  (w_ctrl_rx_rd_bus),
    .o_empty    (w_ctrl_rx_empty),
    .o_underflow(),
    .o_rd_full  (w_ctrl_rx_full_apb),
    .i_inject_rd  (w_ptr_inj_apb),
    .o_ptr_bad_rd (w_ptr_bad_apb[0])
  );

  // Buffer target TX/RX words on their independently selected serial phase clocks.
  m_ospi_async_fifo #(
    .PARA_FIFO_DEPTH (PARA_FIFO_DEPTH),
    .PARA_FIFO_DATA_W(LPARA_FIFO_DATA_W)
  ) u_tgt_tx_fifo (
    .i_clk_wr   (i_clk_apb),
    .i_rst_n_wr (w_rst_n_apb),
    .i_wr_en    (w_tgt_tx_push),
    .i_wr_data  (w_tx_push_data),
    .o_full     (w_tgt_tx_full),
    .o_overflow (),
    .o_wr_thr   (w_tgt_tx_nonempty_apb),
    .i_inject_wr  (1'b0),
    .o_ptr_bad_wr (),
    .i_clk_rd   (w_clk_tgt_shift),
    .i_rst_n_rd (w_rst_n_target),
    .i_rd_en    (w_tgt_tx_pop),
    .o_rd_data  (w_tgt_tx_data),
    .o_empty    (w_tgt_tx_empty),
    .o_underflow(),
    .o_rd_full  (),
    .i_inject_rd  (1'b0),
    .o_ptr_bad_rd ()
  );

  m_ospi_async_fifo #(
    .PARA_FIFO_DEPTH (PARA_FIFO_DEPTH),
    .PARA_FIFO_DATA_W(LPARA_FIFO_DATA_W)
  ) u_tgt_rx_fifo (
    .i_clk_wr   (w_clk_tgt_sample),
    .i_rst_n_wr (w_rst_n_target),
    .i_wr_en    (w_tgt_rx_push),
    .i_wr_data  (w_tgt_rx_push_data),
    .o_full     (w_tgt_rx_full),
    .o_overflow (),
    .o_wr_thr   (),
    .i_inject_wr  (1'b0),
    .o_ptr_bad_wr (),
    .i_clk_rd   (i_clk_apb),
    .i_rst_n_rd (w_rst_n_apb),
    .i_rd_en    (w_tgt_rx_pop),
    .o_rd_data  (w_tgt_rx_data),
    .o_empty    (w_tgt_rx_empty),
    .o_underflow(),
    .o_rd_full  (w_tgt_rx_full_apb),
    .i_inject_rd  (1'b0),
    .o_ptr_bad_rd ()
  );

  // Keep the first target TX word stable until its completed RX word is acknowledged.
  m_ospi_target_tx_head u_target_tx_head (
    .i_clk_apb         (i_clk_apb),
    .i_rst_n_apb       (w_rst_n_apb),
    .i_head_push       (w_apb_tgt_head_push),
    .i_head_data       (w_apb_tgt_head_data),
    .o_head_full       (w_tgt_head_full),
    .o_head_data       (w_tgt_head_data),
    .o_head_token      (w_tgt_head_token),
    .i_clk_tgt_sample  (w_clk_tgt_sample),
    .i_rst_n_tgt_sample(w_rst_n_target),
    .i_head_pop        (w_tgt_head_pop)
  );

  // Quasi-static target configuration: it changes only while the target cannot use it (BUG-024,
  // BUG-036, BUG-051).
  m_ospi_tgt_cfg u_tgt_cfg (
    .i_clk_apb       (i_clk_apb),
    .i_rst_n_apb     (w_rst_n_apb),
    .i_rst_n_tgt     (w_rst_n_target),
    .i_target        (w_target_apb),
    .i_tgt_cs_active (w_tgt_cs_active_apb),
    .i_cpol          (w_ospi_ctrl_cpol),
    .i_cpha          (w_ospi_ctrl_cpha),
    .i_lsb_first     (w_ospi_ctrl_lsb_first),
    .i_word_bits     (w_frame_word_bits),
    .o_shift_rise    (w_tgt_shift_rise_cfg),
    .o_cpha          (w_tgt_cpha_cfg),
    .o_en            (w_tgt_en_cfg),
    .o_lsb_first     (w_tgt_lsb_first_cfg),
    .o_word_bits     (w_tgt_word_bits_cfg)
  );

  // Freeze the TX-head state at CS fall and derive separate positive-edge clocks.
  m_ospi_tgt_fifo_clock u_tgt_fifo_clk (
    .i_clk_spi_tgt    (i_clk_spi_tgt),
    .i_spi_cs_tgt_n   (i_spi_cs_tgt_n),
    .i_rst_n_tgt      (w_rst_n_target),
    .i_scan_mode      (i_scan_mode),
    .i_clk_scan       (i_clk_scan),
    .i_shift_edge_rise(w_tgt_shift_rise_cfg),
    .i_head_valid     (w_tgt_head_full),
    .i_head_token     (w_tgt_head_token),
    .o_head_valid_cfg (w_tgt_head_valid_cfg),
    .o_head_token_cfg (w_tgt_head_token_cfg),
    .o_clk_tgt_shift  (w_clk_tgt_shift),
    .o_clk_tgt_sample (w_clk_tgt_sample)
  );

  // Standard target RX samples on the sample clock and TX shifts on the opposite clock.
  m_ospi_target_engine u_target_engine (
    .i_clk_apb         (i_clk_apb),
    .i_rst_n_apb       (w_rst_n_apb),
    .i_clk_tgt_sample  (w_clk_tgt_sample),
    .i_clk_tgt_shift   (w_clk_tgt_shift),
    .i_rst_n_tgt       (w_rst_n_target),
    .i_scan_mode       (i_scan_mode),
    .i_rst_n_scan      (i_rst_n_scan),
    .i_target_en       (w_tgt_en_cfg),
    .i_spi_cs_tgt_n    (i_spi_cs_tgt_n),
    .i_cpha_cfg        (w_tgt_cpha_cfg),
    .i_lsb_first_cfg   (w_tgt_lsb_first_cfg),
    .i_word_bits_cfg   (w_tgt_word_bits_cfg),
    .i_target_apb      (w_target_apb),
    .i_word_bits_ok_apb(w_tgt_word_len_ok_apb),
    .i_head_valid      (w_tgt_head_valid_cfg),
    .i_head_data       (w_tgt_head_data),
    .i_head_token      (w_tgt_head_token_cfg),
    .o_head_pop        (w_tgt_head_pop),
    .i_tx_data         (w_tgt_tx_data),
    .i_tx_empty        (w_tgt_tx_empty),
    .o_tx_pop          (w_tgt_tx_pop),
    .i_rx_full         (w_tgt_rx_full),
    .o_rx_data         (w_tgt_rx_push_data),
    .o_rx_push         (w_tgt_rx_push),
    .i_spi_io_i        (w_pad_io_i[3:0]),
    .o_spi_io_o        (w_tgt_io_o),
    .o_spi_io_oe       (w_tgt_io_oe),
    .o_frame_done      (w_tgt_frame_done),
    .o_frame_cfg_err   (w_tgt_frame_cfg_err),
    .o_tx_err_tgl      (w_tgt_tx_err_tgl),
    .o_rx_full_err_tgl (w_tgt_rx_err_tgl),
    .o_rx_partial_err  (w_tgt_rx_partial_err)
  );

  // Select one role-specific output driver for the shared serial IO pad group.
  m_ospi_pin_mux u_pin_mux (
    .i_role_target (w_tgt_en_cfg),
    .i_ctrl_io_o   (w_ctrl_io_o),
    .i_ctrl_io_oe  (w_ctrl_io_oe),
    .i_tgt_io_o    ({4'h0, w_tgt_io_o}),
    .i_tgt_io_oe   ({4'h0, w_tgt_io_oe}),
    .o_spi_io_o    (w_pad_io_o),
    .o_spi_io_oe   (w_pad_io_oe)
  );

  // Capture indirect command fields in APB and exchange complete requests/responses with serial.
  m_ospi_indirect u_indirect (
    .i_clk_apb          (i_clk_apb),
    .i_rst_n_apb        (w_rst_n_apb),
    .i_cmd_start        (w_ospi_cmd_start),
    .i_ctrl_en          (w_ind_ctrl_en),
    .i_ctrl_role        (w_ospi_ctrl_role),
    .i_tgt_cs_active    (w_tgt_cs_active_apb),
    .i_ctrl_cpol        (w_ospi_ctrl_cpol),
    .i_ctrl_cpha        (w_ospi_ctrl_cpha),
    .i_ctrl_lsb_first   (w_ospi_ctrl_lsb_first),
    .i_ctrl_divisor     (w_ospi_clkdiv_divisor),
    .i_cs_setup         (w_cs_cfg_cs_setup),
    .i_cs_hold          (w_cs_cfg_cs_hold),
    .i_cs_high          (w_cs_cfg_cs_high),
    .i_cs_sel           (w_cs_cfg_cs_sel),
    .i_frame_word_len_m1(w_ospi_frame_word_len_m1),
    .i_cmd_ddr          (w_ospi_cmd_ddr),
    .i_cmd_octal        (w_ospi_cmd_octal),
    .i_cmd_ext_en       (w_opext_cmd_ext_en),
    .i_cmd_ext          (w_opext_cmd_ext),
    .i_cmd_format       (w_ospi_cmd_format),
    .i_cmd_opcode       (w_ospi_cmd_opcode),
    .i_cmd_addr         (w_ospi_addr_addr),
    .i_cmd_addr_bytes   (w_ospi_cmd_addr_bytes),
    .i_cmd_dummy_cycles (w_ospi_cmd_dummy_cyc),
    .i_cmd_rd           (w_ospi_cmd_rd),
    .i_cmd_byte_count   (w_ospi_len_byte_count),
    .o_cmd_start_hw_we  (w_ind_cmd_start_hw_we),
    .o_cmd_start_hw_data(w_ind_cmd_start_hw_data),
    .o_busy             (w_ind_busy_apb),
    .o_done_event       (w_ind_done_event_apb),
    .o_err_event        (w_ind_err_event_apb),
    .o_cmd_src_valid    (w_ind_cmd_valid_apb),
    .i_cmd_src_ready    (w_ind_cmd_ready_apb),
    .o_cmd_src_data     (w_ind_cmd_data_apb),
    .i_rsp_dst_valid    (w_ind_rsp_valid_apb),
    .i_rsp_dst_data     (w_ind_rsp_chk_apb),
    .o_rsp_dst_ready    (w_ind_rsp_ready_apb),
    .i_abort            (w_fail_apb)
  );

  // Hold the result of an indirect command in the serial domain until its mailbox takes it.
  m_ospi_indirect_rsp u_indirect_rsp (
    .i_clk_serial       (i_clk_serial),
    .i_rst_n_serial     (w_rst_n_serial),
    .i_serial_cmd_done  (w_arb_done_ind),
    .i_serial_cmd_err   (w_arb_err_ind),
    .i_serial_cmd_flush (w_arb_flush_ind),
    .o_rsp_src_valid    (w_ind_rsp_valid_serial),
    .i_rsp_src_ready    (w_ind_rsp_ready_serial),
    .o_rsp_src_data     (w_ind_rsp_data_serial)
  );

  // Translate AXI XIP traffic to one flash-read command and collect AXI response metadata.
  m_ospi_axi_xip #(
    .PARA_AXI_ADDR_W    (PARA_AXI_ADDR_W),
    .PARA_AXI_DATA_W    (PARA_AXI_DATA_W),
    .PARA_AXI_ID_W      (PARA_AXI_ID_W),
    .PARA_AXI_MAX_BURST (PARA_AXI_MAX_BURST),
    .PARA_XIP_BASE_ADDR (PARA_XIP_BASE_ADDR),
    .PARA_XIP_SIZE_BYTES(PARA_XIP_SIZE_BYTES)
  ) u_axi_xip (
    .i_clk_axi          (i_clk_axi),
    .i_rst_n_axi        (w_rst_n_axi),
    .i_axi_awaddr       (i_axi_awaddr),
    .i_axi_awid         (i_axi_awid),
    .i_axi_awlen        (i_axi_awlen),
    .i_axi_awsize       (i_axi_awsize),
    .i_axi_awburst      (i_axi_awburst),
    .i_axi_awlock       (i_axi_awlock),
    .i_axi_awcache      (i_axi_awcache),
    .i_axi_awprot       (i_axi_awprot),
    .i_axi_awqos        (i_axi_awqos),
    .i_axi_awregion     (i_axi_awregion),
    .i_axi_awvalid      (i_axi_awvalid),
    .o_axi_awready      (o_axi_awready),
    .i_axi_wdata        (i_axi_wdata),
    .i_axi_wstrb        (i_axi_wstrb),
    .i_axi_wlast        (i_axi_wlast),
    .i_axi_wvalid       (i_axi_wvalid),
    .o_axi_wready       (o_axi_wready),
    .o_axi_bid          (o_axi_bid),
    .o_axi_bresp        (o_axi_bresp),
    .o_axi_bvalid       (o_axi_bvalid),
    .i_axi_bready       (i_axi_bready),
    .i_axi_araddr       (i_axi_araddr),
    .i_axi_arid         (i_axi_arid),
    .i_axi_arlen        (i_axi_arlen),
    .i_axi_arsize       (i_axi_arsize),
    .i_axi_arburst      (i_axi_arburst),
    .i_axi_arlock       (i_axi_arlock),
    .i_axi_arcache      (i_axi_arcache),
    .i_axi_arprot       (i_axi_arprot),
    .i_axi_arqos        (i_axi_arqos),
    .i_axi_arregion     (i_axi_arregion),
    .i_axi_arvalid      (i_axi_arvalid),
    .o_axi_arready      (o_axi_arready),
    .o_axi_rid          (o_axi_rid),
    .o_axi_rdata        (o_axi_rdata),
    .o_axi_rresp        (o_axi_rresp),
    .o_axi_rlast        (o_axi_rlast),
    .o_axi_rvalid       (o_axi_rvalid),
    .i_axi_rready       (i_axi_rready),
    .i_xip_en           (w_xip_en_axi),
    .i_ctrl_en          (w_cfg_axi_bus[83]),
    .i_target_role      (w_cfg_axi_bus[82]),
    .i_tgt_cs_active    (w_tgt_cs_active_axi),
    .i_ctrl_cpol        (w_cfg_axi_bus[81]),
    .i_ctrl_cpha        (w_cfg_axi_bus[80]),
    .i_ctrl_lsb_first   (w_cfg_axi_bus[79]),
    .i_ctrl_divisor     (w_cfg_axi_bus[78:63]),
    .i_cs_setup         (w_cfg_axi_bus[62:55]),
    .i_cs_hold          (w_cfg_axi_bus[54:47]),
    .i_cs_high          (w_cfg_axi_bus[46:39]),
    .i_cs_sel           (w_cfg_axi_bus[38:35]),
    .i_xip_cfg_ddr      (w_cfg_axi_bus[94]),
    .i_xip_cfg_octal    (w_cfg_axi_bus[93]),
    .i_xip_ext_en       (w_cfg_axi_bus[92]),
    .i_xip_ext          (w_cfg_axi_bus[91:84]),
    .i_xip_cfg_format   (w_cfg_axi_bus[33:31]),
    .i_xip_cfg_addr_bytes(w_cfg_axi_bus[30:29]),
    .i_xip_cfg_dummy_cyc(w_cfg_axi_bus[28:21]),
    .i_xip_cfg_opcode   (w_cfg_axi_bus[20:13]),
    .i_xip_mode_count   (w_cfg_axi_bus[12:8]),
    .i_xip_mode_value   (w_cfg_axi_bus[7:0]),
    .o_xip_req_valid    (w_xip_req_valid_axi),
    .i_xip_req_ready    (w_xip_req_take_axi),
    .o_xip_req_addr     (w_xip_req_addr_axi),
    .o_xip_req_len      (w_xip_req_len_axi),
    .o_xip_req_size     (w_xip_req_size_axi),
    .o_xip_req_id       (w_xip_req_id_axi),
    .o_xip_req_cmd_data (w_xip_req_cmd_axi),
    .o_xip_rsp_lane     (w_xip_rsp_lane_axi),
    .o_xip_rsp_len      (w_xip_rsp_len_axi),
    .o_xip_rsp_size     (w_xip_rsp_size_axi),
    .o_xip_rsp_active   (w_xip_rsp_active_axi),
    .i_xip_rsp_valid    (w_xip_rsp_valid_axi),
    .o_xip_rsp_ready    (w_xip_rsp_ready_axi),
    .i_xip_rsp_data     (w_xip_rsp_data_axi),
    .i_xip_rsp_resp     (w_xip_rsp_resp_axi),
    .i_xip_rsp_last     (w_xip_rsp_last_axi)
  );

  // Pack serial bytes into AXI-sized beats, retaining response fields during R backpressure.
  m_ospi_xip_rsp_pack #(
    .PARA_AXI_DATA_W(PARA_AXI_DATA_W)
  ) u_xip_rsp_pack (
    .i_clk_axi       (i_clk_axi),
    .i_rst_n_axi     (w_rst_n_axi),
    .i_burst_active  (w_xip_rsp_active_axi),
    .i_burst_lane    (w_xip_rsp_lane_axi),
    .i_burst_len     (w_xip_rsp_len_axi),
    .i_burst_size    (w_xip_rsp_size_axi),
    .i_fifo_data     (w_xip_rsp_fifo_data_axi),
    .i_fifo_empty    (w_xip_rsp_none_axi),
    .o_fifo_pop      (w_xip_rsp_fifo_pop_axi),
    .i_word_bad      (w_xip_word_bad),
    .i_abort         (w_fail_axi),
    .o_rsp_valid     (w_xip_rsp_valid_axi),
    .i_rsp_ready     (w_xip_rsp_ready_axi),
    .o_rsp_data      (w_xip_rsp_data_axi),
    .o_rsp_resp      (w_xip_rsp_resp_axi),
    .o_rsp_last      (w_xip_rsp_last_axi)
  );

  // Cross indirect and XIP command bundles plus the XIP return stream between clock domains.
  m_ospi_cdc #(
    .PARA_AXI_ADDR_W(PARA_AXI_ADDR_W),
    .PARA_AXI_ID_W  (PARA_AXI_ID_W),
    .PARA_FIFO_DEPTH(PARA_FIFO_DEPTH),
    .PARA_CMD_CODE_W(LPARA_CRC16_W),
    .PARA_REQ_CODE_W(32'd2 * LPARA_CRC16_W),
    .PARA_STS_CODE_W(LPARA_CRC8_W),
    .PARA_WORD_CODE_W(LPARA_CRC8_W),
    .PARA_PTR_CHECK (LPARA_GUARD_COPY)
  ) u_cdc (
    .i_clk_apb             (i_clk_apb),
    .i_rst_n_apb           (w_rst_n_apb),
    .i_clk_axi             (i_clk_axi),
    .i_rst_n_axi           (w_rst_n_axi),
    .i_clk_serial          (i_clk_serial),
    .i_rst_n_serial        (w_rst_n_serial),
    .i_ind_cmd_valid_apb   (w_ind_mbx_valid_apb),
    .o_ind_cmd_ready_apb   (w_ind_mbx_ready_apb),
    .i_ind_cmd_data_apb    (w_ind_cmd_bus_apb),
    .o_ind_cmd_valid_serial(w_ind_cmd_valid_serial),
    .i_ind_cmd_ready_serial(w_ind_cmd_ready_serial),
    .o_ind_cmd_data_serial (w_ind_cmd_bus_serial),
    .i_ind_rsp_valid_serial(w_ind_rsp_valid_serial),
    .o_ind_rsp_ready_serial(w_ind_rsp_ready_serial),
    .i_ind_rsp_data_serial (w_ind_rsp_bus_serial),
    .o_ind_rsp_valid_apb   (w_ind_rsp_valid_apb),
    .i_ind_rsp_ready_apb   (w_ind_rsp_ready_apb),
    .o_ind_rsp_data_apb    (w_ind_rsp_bus_apb),
    .i_xip_req_valid_axi   (w_xip_req_send_axi),
    .o_xip_req_ready_axi   (w_xip_req_ready_axi),
    .i_xip_req_data_axi    (w_xip_req_bus_axi),
    .o_xip_req_valid_serial(w_xip_req_valid_serial),
    .i_xip_req_ready_serial(w_xip_req_ready_serial),
    .o_xip_req_data_serial (w_xip_req_bus_serial),
    .i_xip_rsp_push_serial (w_xip_rsp_push_serial),
    .i_xip_rsp_data_serial (w_xip_rsp_wr_bus),
    .o_xip_rsp_full_serial (w_xip_rsp_full_serial),
    .o_xip_rsp_afull_serial(w_xip_rsp_afull_serial),
    .i_xip_rsp_pop_axi     (w_xip_rsp_take_axi),
    .o_xip_rsp_data_axi    (w_xip_rsp_rd_bus),
    .o_xip_rsp_empty_axi   (w_xip_rsp_empty_axi),
    .i_ptr_inject_serial   (w_ptr_inj_serial),
    .o_ptr_bad_serial      (w_ptr_bad_serial[0]),
    .i_ptr_inject_axi      (w_ptr_inj_axi),
    .o_ptr_bad_axi         (w_ptr_bad_axi)
  );

  // Convert accepted AXI burst metadata into one controller-domain XIP command.
  m_ospi_xip_serial #(
    .PARA_AXI_ADDR_W(PARA_AXI_ADDR_W),
    .PARA_AXI_ID_W  (PARA_AXI_ID_W)
  ) u_xip_serial (
    .i_clk_serial       (i_clk_serial),
    .i_rst_n_serial     (w_rst_n_serial),
    .i_req_valid        (w_xip_req_valid_serial),
    .o_req_ready        (w_xip_req_ready_serial),
    .i_req_data         (w_xip_req_bundle_serial),
    .o_xip_cmd_valid    (w_arb_xip_valid),
    .i_xip_cmd_ready    (w_arb_xip_ready),
    .o_xip_cmd_data     (w_arb_xip_data),
    .i_xip_cmd_done     (w_arb_done_xip),
    .i_xip_cmd_err      (w_arb_err_xip),
    .i_engine_rx_push   (w_eng_rx_push),
    .i_engine_rx_data   (w_eng_rx_data),
    .i_rsp_fifo_full    (w_xip_rsp_full_serial),
    .i_rsp_fifo_afull   (w_xip_rsp_afull_serial),
    .o_engine_rx_stall  (w_xip_engine_rx_stall),
    .o_rsp_fifo_push    (w_xip_rsp_push_serial),
    .o_rsp_fifo_data    (w_xip_rsp_data_serial)
  );

  // Give the controller engine exclusive ownership to XIP or indirect work, never target mode.
  m_ospi_arbiter #(
    .PARA_CMD_DATA_W (LPARA_CMD_BUS_W)
  ) u_arb (
    .i_clk_serial      (i_clk_serial),
    .i_rst_n_serial    (w_rst_n_serial),
    .i_ctrl_en         (w_ctrl_en_serial),
    .i_target_role     (w_ctrl_role_serial),
    .i_cmd_hold        (w_cmd_hold),
    .i_cmd_bad         (w_cmd_bad),
    .i_xip_valid       (w_arb_xip_valid),
    .o_xip_ready       (w_arb_xip_ready),
    .i_xip_data        (w_arb_xip_bus),
    .i_indirect_valid  (w_ind_cmd_valid_serial),
    .o_indirect_ready  (w_ind_cmd_ready_serial),
    .i_indirect_data   (w_ind_cmd_bus_serial),
    .o_cmd_valid       (w_arb_cmd_valid),
    .i_cmd_ready       (w_arb_cmd_ready),
    .i_cmd_done        (w_eng_done),
    .i_cmd_err         (w_eng_cmd_err),
    .o_cmd_owner_xip   (w_arb_owner_xip),
    .o_cmd_data        (w_arb_cmd_bus),
    .o_busy            (w_arb_busy),
    .o_done_xip        (w_arb_done_xip),
    .o_done_indirect   (w_arb_done_ind),
    .o_err_xip         (w_arb_err_xip),
    .o_err_indirect    (w_arb_err_ind),
    .o_flush_indirect  (w_arb_flush_ind)
  );

  // Execute controller commands from the round-robin arbiter and return FIFO/error events.
  m_ospi_ctrl_core #(
    .PARA_NUM_CS   (PARA_NUM_CS),
    .PARA_SPI_MODE (PARA_SPI_MODE)
  ) u_ctrl_core (
    .i_clk_serial    (i_clk_serial),
    .i_rst_n_serial  (w_rst_n_serial),
    .i_scan_mode     (i_scan_mode),
    .i_clk_scan      (i_clk_scan),
    .i_rst_n_scan    (i_rst_n_scan),
    .i_en            (w_ctrl_en_serial),
    .i_target_role   (w_ctrl_role_serial),
    .i_idle_cpol     (w_ctrl_cpol_serial),
    .i_cmd_valid     (w_arb_cmd_valid),
    .o_cmd_ready     (w_arb_cmd_ready),
    .i_cmd_data      (w_arb_cmd_data),
    .i_tx_data       (w_ctrl_tx_data),
    .i_tx_empty      (w_ctrl_tx_none),
    .o_tx_pop        (w_ctrl_tx_pop),
    .i_rx_full       (w_eng_rx_full),
    .i_rx_stall      (w_eng_rx_stall),
    .o_rx_data       (w_eng_rx_data),
    .o_rx_push       (w_eng_rx_push),
    .i_spi_io_i      (w_pad_io_i),
    .i_spi_dqs       (i_spi_dqs),
    .o_clk_spi_ctrl  (o_clk_spi_ctrl),
    .o_spi_cs_ctrl_n (w_ctrl_cs_n),
    .o_spi_io_o      (w_ctrl_io_o),
    .o_spi_io_oe     (w_ctrl_io_oe),
    .o_busy          (w_eng_busy),
    .o_done          (w_eng_done),
    .o_fl_err        (w_eng_fl_err),
    .o_tx_err        (w_eng_tx_err),
    .o_rx_err        (w_eng_rx_err),
    .o_smp_ctl       (w_smp_ctl),
    .o_cap_ctl       (w_cap_ctl),
    .o_rx_acc        (w_rx_acc),
    .o_pair_avail    (w_pair_avail),
    .o_pair_data     (w_pair_data),
    .i_rx_acc        (32'd0),
    .i_pair_avail    (1'b0),
    .i_pair_data     (16'd0),
    .o_sdr_pads      (w_sdr_pads),
    .o_ddr_pads      (w_ddr_pads),
    .o_ddr_sel       (w_ddr_sel)
  );

  // Safety mechanisms SM-04 to SM-14. The checks stand beside the functional blocks; the outputs of
  // those blocks do not pass through them. Vectors of detectors are ordered as follows:
  //   serial {pad, capture, dcls_ser, crc_ctrl, crc_req, crc_cmd, edc_tx}
  //   AXI    {bus_axi, wdt_axi, dcls_axi, crc_cfg, edc_xip}
  //   APB    {bus_apb, csr, wdt_apb, dcls_apb, crc_rsp, edc_rx}
  generate
    if (PARA_ASIL_TARGET != LPARA_ASIL_NONE) begin : gen_safe

      logic [LPARA_CHK_SER_W-1:0] w_alarm_serial;
      logic [LPARA_CHK_AXI_W-1:0] w_alarm_axi;
      logic [LPARA_CHK_APB_W-1:0] w_alarm_apb;
      logic [LPARA_CHK_SER_W-1:0] w_inj_serial;
      logic [LPARA_CHK_AXI_W-1:0] w_inj_axi;
      logic [LPARA_CHK_APB_W-1:0] w_inj_apb;
      logic w_inj_pad_idle;
      logic w_inj_csr_rd;
      logic w_inj_event;
      logic [LPARA_CHK_SER_W-1:0] w_set_serial;
      logic [LPARA_CHK_AXI_W-1:0] w_set_axi;
      logic [LPARA_CHK_APB_W-1:0] w_set_apb;
      logic w_fatal_dcls_ser;
      logic w_fatal_pad;
      logic w_fatal_dcls_axi;
      logic w_fatal_wdt_axi;
      logic w_fatal_dcls_apb;
      logic w_fatal_wdt_apb;
      logic w_fatal_csr;
      logic w_ar_code_bad;

      // Register value of the mechanisms and the resets for the monitor of the SoC.
      assign w_safe_mechanisms = LPARA_MECHANISMS[11:0];
      assign o_rst_n_apb_mon = w_rst_n_apb;
      assign o_rst_n_axi_mon = w_rst_n_axi;
      assign o_rst_n_serial_mon = w_rst_n_serial;

      // ---------------------------------------------------------------- SM-04: controller FIFOs
      logic w_tx_chk_valid;
      logic w_tx_chk_bad;
      logic w_xip_chk_valid;
      logic w_xip_chk_bad;

      m_ospi_edc_seq #(
        .PARA_DATA_W (LPARA_FIFO_DATA_W),
        .PARA_CHECK  (32'd0)
      ) u_edc_tx_gen (
        .i_clk_dom   (i_clk_apb),
        .i_rst_n_dom (w_rst_n_apb),
        .i_data      (w_tx_push_data),
        .i_access    (w_ctrl_tx_push),
        .i_stop      (w_ctrl_tx_full),
        .o_code      (w_ctrl_tx_wr_bus[LPARA_FIFO_DATA_W +: 8]),
        .i_code      (8'd0),
        .i_inject    (1'b0),
        .o_bad       (),
        .o_chk_valid (),
        .o_chk_bad   ()
      );

      m_ospi_edc_seq #(
        .PARA_DATA_W (LPARA_FIFO_DATA_W),
        .PARA_CHECK  (32'd1)
      ) u_edc_tx_chk (
        .i_clk_dom   (i_clk_serial),
        .i_rst_n_dom (w_rst_n_serial),
        .i_data      (w_ctrl_tx_data),
        .i_access    (w_ctrl_tx_pop),
        .i_stop      (w_ctrl_tx_empty),
        .o_code      (),
        .i_code      (w_ctrl_tx_rd_bus[LPARA_FIFO_DATA_W +: 8]),
        .i_inject    (w_inj_serial[0]),
        .o_bad       (),
        .o_chk_valid (w_tx_chk_valid),
        .o_chk_bad   (w_tx_chk_bad)
      );

      m_ospi_edc_seq #(
        .PARA_DATA_W (LPARA_FIFO_DATA_W),
        .PARA_CHECK  (32'd0)
      ) u_edc_rx_gen (
        .i_clk_dom   (i_clk_serial),
        .i_rst_n_dom (w_rst_n_serial),
        .i_data      (w_ctrl_rx_push_data),
        .i_access    (w_ctrl_rx_push),
        .i_stop      (w_ctrl_rx_full),
        .o_code      (w_ctrl_rx_wr_bus[LPARA_FIFO_DATA_W +: 8]),
        .i_code      (8'd0),
        .i_inject    (1'b0),
        .o_bad       (),
        .o_chk_valid (),
        .o_chk_bad   ()
      );

      m_ospi_edc_seq #(
        .PARA_DATA_W (LPARA_FIFO_DATA_W),
        .PARA_CHECK  (32'd1)
      ) u_edc_rx_chk (
        .i_clk_dom   (i_clk_apb),
        .i_rst_n_dom (w_rst_n_apb),
        .i_data      (w_ctrl_rx_data),
        .i_access    (w_ctrl_rx_pop),
        .i_stop      (w_ctrl_rx_empty),
        .o_code      (),
        .i_code      (w_ctrl_rx_rd_bus[LPARA_FIFO_DATA_W +: 8]),
        .i_inject    (w_inj_apb[0]),
        .o_bad       (w_rx_bad),
        .o_chk_valid (w_rx_chk_valid),
        .o_chk_bad   (w_rx_chk_bad)
      );

      m_ospi_edc_seq #(
        .PARA_DATA_W (32'd36),
        .PARA_CHECK  (32'd0)
      ) u_edc_xip_gen (
        .i_clk_dom   (i_clk_serial),
        .i_rst_n_dom (w_rst_n_serial),
        .i_data      (w_xip_rsp_wr_bus[35:0]),
        .i_access    (w_xip_rsp_push_serial),
        .i_stop      (w_xip_rsp_full_serial),
        .o_code      (w_xip_rsp_wr_bus[36 +: 8]),
        .i_code      (8'd0),
        .i_inject    (1'b0),
        .o_bad       (),
        .o_chk_valid (),
        .o_chk_bad   ()
      );

      m_ospi_edc_seq #(
        .PARA_DATA_W (32'd36),
        .PARA_CHECK  (32'd1)
      ) u_edc_xip_chk (
        .i_clk_dom   (i_clk_axi),
        .i_rst_n_dom (w_rst_n_axi),
        .i_data      (w_xip_rsp_fifo_data_axi),
        .i_access    (w_xip_rsp_take_axi),
        .i_stop      (w_xip_rsp_empty_axi),
        .o_code      (),
        .i_code      (w_xip_rsp_rd_bus[36 +: 8]),
        .i_inject    (w_inj_axi[0]),
        .o_bad       (),
        .o_chk_valid (w_xip_chk_valid),
        .o_chk_bad   (w_xip_chk_bad)
      );

      // After a wrong or unreliable word the rest of the burst is removed; the next request waits.
      logic w_wdt_axi_run;

      // The packer sees the check result of the word.
      assign w_xip_word_bad = w_xip_chk_bad;

      m_ospi_xip_guard u_xip_guard (
        .i_clk_axi      (i_clk_axi),
        .i_rst_n_axi    (w_rst_n_axi),
        .i_fail         (w_fail_axi),
        .i_req_valid    (w_xip_req_valid_axi),
        .i_req_len      (w_xip_req_len_axi),
        .i_req_size     (w_xip_req_size_axi),
        .o_req_ready    (w_xip_req_take_axi),
        .o_req_send     (w_xip_req_send_axi),
        .i_mbx_ready    (w_xip_req_ready_axi),
        .i_chk_valid    (w_xip_chk_valid),
        .i_chk_bad      (w_xip_chk_bad),
        .i_word_flags   (w_xip_rsp_fifo_data_axi[35:32]),
        .i_pack_pop     (w_xip_rsp_fifo_pop_axi),
        .o_word_none    (w_xip_rsp_none_axi),
        .o_word_take    (w_xip_rsp_take_axi),
        .i_burst_active (w_xip_rsp_active_axi),
        .i_axi_rvalid   (o_axi_rvalid),
        .i_axi_rready   (i_axi_rready),
        .o_wdt_run      (w_wdt_axi_run)
      );

      // ---------------------------------------------------------------- SM-05: crossing bundles
      logic [15:0] w_xip_cmd_code;
      logic [15:0] w_xip_req_code;

      // The AXI watchdog limit crosses with the XIP profile. The two codes of a request follow its
      // data, and the command code goes with the command to the arbiter.
      assign w_cfg_csr_bus[LPARA_CFG_AXI_W +: 24] = w_wdt_axi_limit;
      assign w_xip_req_bus_axi[LPARA_XIP_REQ_DATA_W +: 32] = {w_xip_req_code, w_xip_cmd_code};
      assign w_arb_xip_bus[LPARA_CMD_DATA_W +: 16] = w_xip_req_bus_serial[LPARA_XIP_REQ_DATA_W +: 16];

      // Codes and checks of the APB side.
      m_ospi_code_apb #(
        .PARA_CFG_W  (LPARA_CFG_BUS_W),
        .PARA_CTRL_W (LPARA_CTRL_CFG_W),
        .PARA_CMD_W  (LPARA_CMD_DATA_W)
      ) u_code_apb (
        .i_clk_apb      (i_clk_apb),
        .i_rst_n_apb    (w_rst_n_apb),
        .i_cfg          (w_cfg_csr_bus),
        .o_cfg_code     (w_cfg_mbx_data[LPARA_CFG_BUS_W +: 16]),
        .i_ctrl         (w_cfg_serial_bus),
        .o_ctrl_code    (w_ctrl_mbx_data[LPARA_CTRL_CFG_W +: 8]),
        .i_cmd          (w_ind_cmd_data_apb),
        .o_cmd_code     (w_ind_cmd_bus_apb[LPARA_CMD_DATA_W +: 16]),
        .i_cfg_ready    (w_cfg_mbx_ready),
        .i_ctrl_ready   (w_ctrl_mbx_ready),
        .o_cfg_refresh  (w_cfg_refresh),
        .o_ctrl_refresh (w_ctrl_refresh),
        .i_rsp_valid    (w_ind_rsp_valid_apb),
        .i_rsp          (w_ind_rsp_data_apb),
        .i_rsp_code     (w_ind_rsp_bus_apb[2 +: 8]),
        .o_rsp          (w_ind_rsp_chk_apb),
        .i_ctrl_en      (w_ospi_ctrl_en),
        .i_fail         (w_fail_apb),
        .o_ind_en       (w_ind_ctrl_en),
        .i_inject       (w_inj_apb[1]),
        .o_alarm        (w_alarm_apb[1])
      );

      // Codes and checks of the AXI side.
      m_ospi_code_axi #(
        .PARA_CFG_W (LPARA_CFG_BUS_W),
        .PARA_CMD_W (LPARA_CMD_DATA_W),
        .PARA_REQ_W (LPARA_XIP_REQ_DATA_W)
      ) u_code_axi (
        .i_clk_axi     (i_clk_axi),
        .i_rst_n_axi   (w_rst_n_axi),
        .i_cfg_valid   (w_cfg_dst_valid),
        .i_cfg         (w_cfg_axi_bus[LPARA_CFG_BUS_W-1:0]),
        .i_cfg_code    (w_cfg_axi_bus[LPARA_CFG_BUS_W +: 16]),
        .i_cmd         (w_xip_req_cmd_axi),
        .i_req         (w_xip_req_bundle_axi),
        .o_cmd_code    (w_xip_cmd_code),
        .o_req_code    (w_xip_req_code),
        .i_xip_en      (w_cfg_axi_bus[34]),
        .i_ar_code_bad (w_ar_code_bad),
        .i_fail        (w_fail_axi),
        .o_xip_en      (w_xip_en_axi),
        .i_inject      (w_inj_axi[1]),
        .o_alarm       (w_alarm_axi[1])
      );

      // Codes and checks of the serial side.
      m_ospi_code_serial #(
        .PARA_CMD_W  (LPARA_CMD_DATA_W),
        .PARA_REQ_W  (LPARA_XIP_REQ_DATA_W),
        .PARA_CTRL_W (LPARA_CTRL_CFG_W)
      ) u_code_serial (
        .i_clk_serial   (i_clk_serial),
        .i_rst_n_serial (w_rst_n_serial),
        .i_ctrl_valid   (w_ctrl_dst_valid),
        .i_ctrl         (w_cfg_serial_bus_sync[LPARA_CTRL_CFG_W-1:0]),
        .i_ctrl_code    (w_cfg_serial_bus_sync[LPARA_CTRL_CFG_W +: 8]),
        .i_cmd          (w_arb_cmd_data),
        .i_cmd_code     (w_arb_cmd_bus[LPARA_CMD_DATA_W +: 16]),
        .i_req          (w_xip_req_bundle_serial),
        .i_req_code     (w_xip_req_bus_serial[(LPARA_XIP_REQ_DATA_W + 32'd16) +: 16]),
        .i_xip_valid    (w_arb_xip_valid),
        .i_xip_ready    (w_arb_xip_ready),
        .i_ind_valid    (w_ind_cmd_valid_serial),
        .i_ind_ready    (w_ind_cmd_ready_serial),
        .i_owner_xip    (w_arb_owner_xip),
        .i_fail         (w_fail_serial),
        .o_cmd_hold     (w_cmd_hold),
        .o_cmd_bad      (w_cmd_bad),
        .i_tx_chk_valid (w_tx_chk_valid),
        .i_tx_chk_bad   (w_tx_chk_bad),
        .o_tx_none      (w_ctrl_tx_none),
        .i_rsp          (w_ind_rsp_data_serial),
        .o_rsp_code     (w_ind_rsp_bus_serial[2 +: 8]),
        .i_inject       (w_inj_serial[3:1]),
        .o_alarm        (w_alarm_serial[3:1])
      );

      // ---------------------------------------------------------------- SM-06: serial lockstep
      if (1'b1) begin : gen_dcls_serial
        logic [LPARA_SER_IN_W-1:0] w_ser_in;
        logic [LPARA_SER_OUT_W-1:0] w_ser_out;

        // Inputs and outputs of the region, in the order of the ports in m_ospi_dcls_serial.
        assign w_ser_in = {
          w_ctrl_en_serial, w_ctrl_role_serial, w_ctrl_cpol_serial, w_cmd_hold, w_cmd_bad,
          w_ind_cmd_valid_serial, w_ind_cmd_bus_serial[LPARA_CMD_DATA_W-1:0],
          w_xip_req_valid_serial, w_xip_req_bus_serial[LPARA_XIP_REQ_DATA_W-1:0],
          w_ind_rsp_ready_serial, w_xip_rsp_full_serial, w_xip_rsp_afull_serial, w_ctrl_tx_data,
          w_ctrl_tx_none, w_ctrl_rx_full, w_rx_acc, w_pair_avail, w_pair_data
        };
        // Outputs of the main logic, in the port order of the region.
        assign w_ser_out = {
          w_ind_cmd_ready_serial, w_xip_req_ready_serial, w_arb_owner_xip, w_arb_busy,
          w_ind_rsp_valid_serial, w_ind_rsp_data_serial, w_xip_rsp_push_serial,
          w_xip_rsp_data_serial, w_ctrl_tx_pop, w_eng_rx_push, w_eng_rx_data, w_smp_ctl, w_cap_ctl,
          w_sdr_pads, w_ddr_pads, w_ddr_sel, w_eng_busy, w_eng_fl_err, w_eng_tx_err, w_eng_rx_err
        };

        m_ospi_dcls_serial #(
          .PARA_AXI_ADDR_W (PARA_AXI_ADDR_W),
          .PARA_AXI_ID_W (PARA_AXI_ID_W),
          .PARA_NUM_CS (PARA_NUM_CS),
          .PARA_SPI_MODE (PARA_SPI_MODE)
        ) u_dcls_serial (
          .i_clk_serial (i_clk_serial),
          .i_rst_n_serial (w_rst_n_serial),
          .i_scan_mode  (i_scan_mode),
          .i_rst_n_scan (i_rst_n_scan),
          .i_in         (w_ser_in),
          .i_main_out   (w_ser_out),
          .i_inject     (w_inj_serial[4]),
          .o_alarm      (w_alarm_serial[4]),
          .o_fatal      (w_fatal_dcls_ser)
        );
      end

      // ---------------------------------------------------------------- SM-07: watchdogs
      // The AXI count runs while a burst waits for the IP, the APB count while a command runs.
      m_ospi_watchdog #(
        .PARA_LIMIT_DEF (LPARA_WDT_AXI_DEF)
      ) u_wdt_axi (
        .i_clk_dom  (i_clk_axi),
        .i_rst_n_dom (w_rst_n_axi),
        .i_run    (w_wdt_axi_run),
        .i_limit  (w_cfg_axi_bus[LPARA_CFG_AXI_W +: 24]),
        .i_inject (w_inj_axi[3]),
        .o_alarm  (w_alarm_axi[3]),
        .o_fatal  (w_fatal_wdt_axi)
      );

      m_ospi_watchdog #(
        .PARA_LIMIT_DEF (LPARA_WDT_APB_DEF)
      ) u_wdt_apb (
        .i_clk_dom  (i_clk_apb),
        .i_rst_n_dom (w_rst_n_apb),
        .i_run    (w_ind_busy_apb),
        .i_limit  (w_wdt_apb_limit),
        .i_inject (w_inj_apb[3]),
        .o_alarm  (w_alarm_apb[3]),
        .o_fatal  (w_fatal_wdt_apb)
      );

      // ---------------------------------------------------------------- SM-08, SM-09: registers
      logic [447:0] w_guard_regs;
      logic [319:0] w_guard_sts;

      // Register fields at their register positions, first register at the right.
      assign w_guard_regs = {
        8'd0, w_wdt_apb_limit,
        8'd0, w_wdt_axi_limit,
        7'd0, w_opext_xip_ext_en, w_opext_xip_ext, 7'd0, w_opext_cmd_ext_en, w_opext_cmd_ext,
        4'd0, w_cs_cfg_cs_high, w_cs_cfg_cs_hold, w_cs_cfg_cs_setup, w_cs_cfg_cs_sel,
        28'd0, w_irq_inj,
        28'd0, w_irq_en,
        16'd0, w_ospi_len_byte_count,
        w_ospi_addr_addr,
        8'd0, w_ospi_cmd_ddr, w_ospi_cmd_octal, w_ospi_cmd_rd, w_ospi_cmd_dummy_cyc,
        w_ospi_cmd_addr_bytes, w_ospi_cmd_format, w_ospi_cmd_opcode,
        19'd0, w_ospi_xip_mode_count, w_ospi_xip_mode_value,
        1'b0, w_ospi_xip_cfg_ddr, w_ospi_xip_cfg_octal, w_ospi_xip_cfg_dummy_cyc,
        w_ospi_xip_cfg_format, w_ospi_xip_cfg_addr_bytes, w_ospi_xip_cfg_opcode, 7'd0,
        w_ospi_xip_cfg_en,
        26'd0, w_ospi_frame_word_len_m1,
        16'd0, w_ospi_clkdiv_divisor,
        27'd0, w_ospi_ctrl_lsb_first, w_ospi_ctrl_cpha, w_ospi_ctrl_cpol, w_ospi_ctrl_role,
        w_ospi_ctrl_en
      };

      // Read values of the registers that hardware writes or that are constant, sts at the right.
      assign w_guard_sts = {
        30'd0, w_err_inj_refused, w_err_inj_armed,
        14'd0, w_err_inj_sel,
        16'd0, w_err_inj_key,
        w_fail_apb, 13'd0, w_alm_sts,
        4'd0, w_safe_mechanisms, 14'd0, PARA_ASIL_TARGET[1:0],
        24'd0, LPARA_DATA_LANES[3:0], 1'b0, LPARA_DDR_EN[0], PARA_SPI_MODE[1:0],
        LPARA_ID_CODE[15:0], LPARA_VER_MAJOR[7:0], LPARA_VER_MINOR[7:0],
        28'd0, w_irq_sts,
        28'd0, w_irq_raw,
        24'd0, w_ospi_sts_err_code, w_ospi_sts_rx_empty, w_ospi_sts_rx_full, w_ospi_sts_tx_empty,
        w_ospi_sts_tx_full, w_ospi_sts_busy
      };

      m_ospi_csr_guard #(
        .PARA_COPY     (LPARA_GUARD_COPY),
        .PARA_RD_CHECK (LPARA_GUARD_COPY)
      ) u_csr_guard (
        .i_clk_apb   (i_clk_apb),
        .i_rst_n_apb (w_rst_n_apb),
        .i_psel      (w_csr_psel),
        .i_penable   (w_csr_penable),
        .i_pwrite    (w_csr_pwrite),
        .i_paddr     (w_csr_paddr_map),
        .i_pwdata    (w_csr_pwdata),
        .i_pstrb     (w_csr_pstrb),
        .i_pready    (w_csr_pready),
        .i_pslverr   (w_csr_pslverr),
        .i_prdata    (w_csr_prdata),
        .i_regs      (w_guard_regs),
        .i_sts_regs  (w_guard_sts),
        .i_cmd_start (w_ospi_cmd_start),
        .i_start_we  (w_ind_cmd_start_hw_we),
        .i_start_data(w_ind_cmd_start_hw_data),
        .i_irq_set   (w_irq_set),
        .i_inject    (w_inj_apb[4]),
        .i_inject_rd (w_inj_csr_rd),
        .o_alarm     (w_alarm_apb[4]),
        .o_fatal     (w_fatal_csr)
      );

      // ---------------------------------------------------------------- SM-13: second capture
      logic w_cap_ind_first;

      m_ospi_capture_dup #(
        .PARA_SPI_MODE (PARA_SPI_MODE)
      ) u_capture_dup (
        .i_clk_serial   (i_clk_serial),
        .i_rst_n_serial (w_rst_n_serial),
        .i_scan_mode    (i_scan_mode),
        .i_clk_scan     (i_clk_scan),
        .i_rst_n_scan   (i_rst_n_scan),
        .i_spi_dqs      (i_spi_dqs),
        .i_spi_io_i     (w_pad_io_i),
        .i_smp_ctl      (w_smp_ctl),
        .i_cap_ctl      (w_cap_ctl),
        .i_rx_acc       (w_rx_acc),
        .i_pair_data    (w_pair_data),
        .i_cmd_valid    (w_arb_cmd_valid),
        .i_cmd_ready    (w_arb_cmd_ready),
        .i_owner_xip    (w_arb_owner_xip),
        .i_inject       (w_inj_serial[5]),
        .o_alarm        (w_alarm_serial[5]),
        .o_ind_first    (w_cap_ind_first),
        .o_poison       (w_xip_rsp_poison)
      );

      // An indirect read with a wrong capture reports rx_err; an XIP read gets SLVERR by the word.
      m_ospi_event_sync #(
        .PARA_EVENT_W (32'd1)
      ) u_cap_event_sync (
        .i_clk_src   (i_clk_serial),
        .i_rst_n_src (w_rst_n_serial),
        .i_clk_dst   (i_clk_apb),
        .i_rst_n_dst (w_rst_n_apb),
        .i_event_src (w_cap_ind_first),
        .o_event_dst (w_safe_rx_err_apb)
      );

      // -------------------------------------------------------------- mechanisms of the ASIL D set
      if (PARA_ASIL_TARGET == LPARA_ASIL_D) begin : gen_asil_d
        // SM-04: alarms of the word checks and of the pointer checks of each clock domain.
        m_ospi_fifo_alarm #(
          .PARA_CHK_W (32'd3)
        ) u_fifo_alarm_serial (
          .i_clk_dom   (i_clk_serial),
          .i_rst_n_dom (w_rst_n_serial),
          .i_word_bad  (w_tx_chk_bad),
          .i_ptr_bad   (w_ptr_bad_serial),
          .i_inject    (w_ptr_inj_serial),
          .o_alarm     (w_alarm_serial[0])
        );

        m_ospi_fifo_alarm #(
          .PARA_CHK_W (32'd1)
        ) u_fifo_alarm_axi (
          .i_clk_dom   (i_clk_axi),
          .i_rst_n_dom (w_rst_n_axi),
          .i_word_bad  (w_xip_chk_bad),
          .i_ptr_bad   (w_ptr_bad_axi),
          .i_inject    (w_ptr_inj_axi),
          .o_alarm     (w_alarm_axi[0])
        );

        m_ospi_fifo_alarm #(
          .PARA_CHK_W (32'd2)
        ) u_fifo_alarm_apb (
          .i_clk_dom   (i_clk_apb),
          .i_rst_n_dom (w_rst_n_apb),
          .i_word_bad  (w_rx_chk_bad),
          .i_ptr_bad   (w_ptr_bad_apb),
          .i_inject    (w_ptr_inj_apb),
          .o_alarm     (w_alarm_apb[0])
        );

        logic [133:0] w_ind_cfg_bus;

        // SM-10A: AXI lockstep.
        logic [LPARA_AXI_IN_W-1:0] w_axi_in;
        logic [LPARA_AXI_OUT_W-1:0] w_axi_out;

        // Inputs and outputs of the region, in the order of the ports in m_ospi_dcls_axi.
        assign w_axi_in = {
          i_axi_awid, i_axi_awlen, i_axi_awvalid, i_axi_wlast, i_axi_wvalid, i_axi_bready,
          i_axi_araddr, i_axi_arid, i_axi_arlen, i_axi_arsize, i_axi_arburst, i_axi_arlock,
          i_axi_arvalid, i_axi_rready, w_cfg_axi_bus[LPARA_CFG_AXI_W-1:0], w_xip_en_axi,
          w_tgt_cs_active_axi, w_xip_req_take_axi, w_xip_rsp_fifo_data_axi, w_xip_rsp_none_axi,
          w_xip_word_bad, w_fail_axi
        };
        // Outputs of the main logic, in the port order of the region.
        assign w_axi_out = {
          o_axi_awready, o_axi_wready, o_axi_bid, o_axi_bresp, o_axi_bvalid, o_axi_arready,
          o_axi_rid, o_axi_rdata, o_axi_rresp, o_axi_rlast, o_axi_rvalid, w_xip_req_valid_axi,
          w_xip_req_addr_axi, w_xip_req_len_axi, w_xip_req_size_axi, w_xip_req_id_axi,
          w_xip_req_cmd_axi, w_xip_rsp_active_axi, w_xip_rsp_fifo_pop_axi
        };

        m_ospi_dcls_axi #(
          .PARA_AXI_ADDR_W (PARA_AXI_ADDR_W),
          .PARA_AXI_DATA_W (PARA_AXI_DATA_W),
          .PARA_AXI_ID_W (PARA_AXI_ID_W),
          .PARA_AXI_MAX_BURST (PARA_AXI_MAX_BURST),
          .PARA_XIP_BASE_ADDR (PARA_XIP_BASE_ADDR),
          .PARA_XIP_SIZE_BYTES (PARA_XIP_SIZE_BYTES)
        ) u_dcls_axi (
          .i_clk_axi    (i_clk_axi),
          .i_rst_n_axi  (w_rst_n_axi),
          .i_scan_mode  (i_scan_mode),
          .i_rst_n_scan (i_rst_n_scan),
          .i_in         (w_axi_in),
          .i_main_out   (w_axi_out),
          .i_inject     (w_inj_axi[2]),
          .o_alarm      (w_alarm_axi[2]),
          .o_fatal      (w_fatal_dcls_axi)
        );

        // SM-10B: APB lockstep.
        assign w_ind_cfg_bus = {
          w_ospi_ctrl_cpol, w_ospi_ctrl_cpha, w_ospi_ctrl_lsb_first, w_ospi_clkdiv_divisor,
          w_cs_cfg_cs_setup, w_cs_cfg_cs_hold, w_cs_cfg_cs_high, w_cs_cfg_cs_sel,
          w_ospi_frame_word_len_m1, w_ospi_cmd_ddr, w_ospi_cmd_octal, w_opext_cmd_ext_en,
          w_opext_cmd_ext, w_ospi_cmd_format, w_ospi_cmd_opcode, w_ospi_addr_addr,
          w_ospi_cmd_addr_bytes, w_ospi_cmd_dummy_cyc, w_ospi_cmd_rd, w_ospi_len_byte_count
        };
        logic [LPARA_APB_IN_W-1:0] w_apb_in;
        logic [LPARA_APB_OUT_W-1:0] w_apb_out;

        // Inputs and outputs of the region, in the order of the ports in m_ospi_dcls_apb.
        assign w_apb_in = {
          i_apb_psel, w_ospi_ctrl_en, w_ctrl_tx_full, w_ctrl_tx_nonempty_apb, w_ctrl_rx_full_apb,
          w_ctrl_rx_empty, w_ctrl_rx_data, w_tgt_tx_full, w_tgt_tx_nonempty_apb, w_tgt_rx_full_apb,
          w_tgt_rx_empty, w_tgt_rx_data, w_rx_chk_valid, w_rx_chk_bad, w_ctrl_busy_apb,
          w_xip_active_apb, w_ctrl_event_apb, w_tgt_err_tgl_apb, w_tgt_rx_partial_err,
          w_tgt_frame_cfg_err, w_tgt_frame_done, w_safe_rx_err_apb, w_irq_inj, w_irq_raw, w_irq_en,
          w_cfg_csr_bus, w_cfg_refresh, w_cfg_mbx_ready, w_ctrl_refresh, w_ctrl_mbx_ready,
          w_ind_mbx_ready_apb,
          w_apb_psel, i_apb_penable, i_apb_pwrite, w_apb_paddr, i_apb_pwdata, i_apb_pstrb,
          i_apb_pprot, w_csr_pready, w_csr_prdata, w_csr_pslverr, w_apb_tx_full, w_apb_rx_empty,
          w_apb_rx_data, w_apb_rx_bad, w_ospi_ctrl_role, w_tgt_cs_active_apb, w_tgt_head_full,
          w_role_lock, w_ospi_cmd_start, w_ind_ctrl_en, w_ind_cfg_bus, w_ind_cmd_ready_apb,
          w_ind_rsp_valid_apb, w_ind_rsp_chk_apb, w_fail_apb
        };
        // Outputs of the main logic, in the port order of the region.
        assign w_apb_out = {
          w_target_apb, w_tgt_word_len_ok_apb, w_frame_word_bits, w_apb_tx_full, w_ospi_sts_tx_empty,
          w_ospi_sts_rx_full, w_apb_rx_empty, w_apb_rx_data, w_apb_rx_bad, w_ospi_sts_busy,
          w_role_lock, w_irq_set, w_irq_sts, w_ospi_sts_err_code, o_int_ospi, w_ctrl_tx_push,
          w_ctrl_rx_pop, w_tgt_tx_push, w_tgt_rx_pop, w_role_veto_event, w_tx_push_data,
          w_cfg_mbx_valid, w_ctrl_mbx_valid, w_ind_cmd_ready_apb, w_ind_mbx_valid_apb,
          w_csr_psel, w_csr_penable, w_csr_pwrite, w_csr_paddr, w_csr_pwdata, w_csr_pstrb,
          w_csr_pprot, w_apb_tx_push, w_apb_tx_data, w_apb_rx_pop, w_apb_tgt_head_push,
          w_apb_tgt_head_data, w_role_veto, o_apb_pready, o_apb_prdata,
          o_apb_pslverr, w_ind_cmd_start_hw_we, w_ind_busy_apb, w_ind_done_event_apb,
          w_ind_err_event_apb, w_ind_cmd_valid_apb, w_ind_cmd_data_apb
        };

        // Second crossing of the controller events. It has synchronizers, so it stays outside of
        // the lockstep region, which gets the pulses of both crossings in the APB domain.
        logic [LPARA_CTRL_EVENT_W-1:0] w_ctrl_event_dup;

        m_ospi_event_sync #(
          .PARA_EVENT_W (LPARA_CTRL_EVENT_W)
        ) u_ctrl_event_sync_dup (
          .i_clk_src   (i_clk_serial),
          .i_rst_n_src (w_rst_n_serial),
          .i_clk_dst   (i_clk_apb),
          .i_rst_n_dst (w_rst_n_apb),
          .i_event_src (w_ctrl_event_src),
          .o_event_dst (w_ctrl_event_dup)
        );

        m_ospi_dcls_apb u_dcls_apb (
          .i_clk_apb    (i_clk_apb),
          .i_rst_n_apb  (w_rst_n_apb),
          .i_scan_mode  (i_scan_mode),
          .i_rst_n_scan (i_rst_n_scan),
          .i_in         (w_apb_in),
          .i_main_out   (w_apb_out),
          .i_event_main (w_ctrl_event_apb),
          .i_event_dup  (w_ctrl_event_dup),
          .i_inject     (w_inj_apb[2]),
          .i_inject_event (w_inj_event),
          .o_alarm      (w_alarm_apb[2]),
          .o_fatal      (w_fatal_dcls_apb)
        );

        // SM-11: codes of the bus ports. A read address with a wrong code is refused with SLVERR
        // like a disabled window; an APB access with a wrong code ends with PSLVERR and changes
        // nothing.
        m_ospi_bus_code_axi #(
          .PARA_AXI_ADDR_W (PARA_AXI_ADDR_W),
          .PARA_AXI_DATA_W (PARA_AXI_DATA_W),
          .PARA_AXI_ID_W   (PARA_AXI_ID_W)
        ) u_bus_code_axi (
          .i_clk_axi     (i_clk_axi),
          .i_rst_n_axi   (w_rst_n_axi),
          .i_axi_araddr  (i_axi_araddr),
          .i_axi_arid    (i_axi_arid),
          .i_axi_arlen   (i_axi_arlen),
          .i_axi_arsize  (i_axi_arsize),
          .i_axi_arburst (i_axi_arburst),
          .i_axi_arlock  (i_axi_arlock),
          .i_axi_arvalid (i_axi_arvalid),
          .i_axi_arready (o_axi_arready),
          .i_axi_ar_code (i_axi_ar_code),
          .i_axi_rid     (o_axi_rid),
          .i_axi_rdata   (o_axi_rdata),
          .i_axi_rresp   (o_axi_rresp),
          .i_axi_rlast   (o_axi_rlast),
          .o_axi_r_code  (o_axi_r_code),
          .i_inject      (w_inj_axi[4]),
          .o_ar_code_bad (w_ar_code_bad),
          .o_alarm       (w_alarm_axi[4])
        );

        m_ospi_bus_code_apb u_bus_code_apb (
          .i_clk_apb       (i_clk_apb),
          .i_rst_n_apb     (w_rst_n_apb),
          .i_apb_psel      (i_apb_psel),
          .i_apb_penable   (i_apb_penable),
          .i_apb_pwrite    (i_apb_pwrite),
          .i_apb_paddr     (i_apb_paddr),
          .i_apb_pwdata    (i_apb_pwdata),
          .i_apb_pstrb     (i_apb_pstrb),
          .i_apb_pprot     (i_apb_pprot),
          .i_apb_a_code    (i_apb_a_code),
          .i_apb_w_code    (i_apb_w_code),
          .i_apb_pready    (o_apb_pready),
          .i_apb_pslverr   (o_apb_pslverr),
          .o_apb_r_code    (o_apb_r_code),
          .o_psel          (w_apb_psel),
          .o_paddr         (w_apb_paddr),
          .i_csr_psel      (w_csr_psel),
          .i_csr_prdata    (w_csr_prdata),
          .i_rx_data       (w_apb_rx_data),
          .i_tgt_head_full (w_tgt_head_full),
          .i_inject        (w_inj_apb[5]),
          .o_alarm         (w_alarm_apb[5])
        );

        // SM-14: pad monitor. All pads are compared while an engine runs a command. The clock, the
        // chip selects and the output enables are compared in idle too, except in the target role.
        logic w_tgt_sel_serial;

        m_ospi_sync_bus #(
          .PARA_SYNC_W (32'd1)
        ) u_tgt_sel_sync (
          .i_clk_dst   (i_clk_serial),
          .i_rst_n_dst (w_rst_n_serial),
          .i_data_src  (w_tgt_en_cfg),
          .o_data_dst  (w_tgt_sel_serial)
        );

        m_ospi_pad_mon #(
          .PARA_NUM_CS (PARA_NUM_CS),
          .PARA_IO_W   (LPARA_IO_W)
        ) u_pad_mon (
          .i_clk_serial    (i_clk_serial),
          .i_rst_n_serial  (w_rst_n_serial),
          .i_sdr_pads      (w_sdr_pads),
          .i_ddr_pads      (w_ddr_pads),
          .i_ddr_sel       (w_ddr_sel),
          .i_clk_spi_ctrl  (o_clk_spi_ctrl),
          .i_spi_cs_ctrl_n (o_spi_cs_ctrl_n),
          .i_spi_io_o      (o_spi_io_o),
          .i_spi_io_oe     (o_spi_io_oe),
          .i_tgt_sel       (w_tgt_sel_serial),
          .i_busy          (w_eng_busy),
          .i_fail          (w_fail_serial),
          .i_inject        (w_inj_serial[6]),
          .i_inject_idle   (w_inj_pad_idle),
          .o_alarm         (w_alarm_serial[6]),
          .o_fatal         (w_fatal_pad)
        );
      end else begin : gen_asil_b
        // The ASIL B set has the word checks of SM-04 only, and none of the other checkers.
        assign w_alarm_serial[0] = w_tx_chk_bad;
        assign w_alarm_apb[0] = w_rx_chk_bad;
        assign w_alarm_axi[0] = w_xip_chk_bad;
        assign w_alarm_axi[2] = 1'b0;
        assign w_alarm_axi[4] = 1'b0;
        assign w_alarm_apb[2] = 1'b0;
        assign w_alarm_apb[5] = 1'b0;
        assign w_alarm_serial[6] = 1'b0;
        assign w_fatal_dcls_axi = 1'b0;
        assign w_fatal_dcls_apb = 1'b0;
        assign w_fatal_pad = 1'b0;
        assign w_ar_code_bad = 1'b0;
        assign w_apb_paddr = i_apb_paddr;
        assign w_apb_psel = i_apb_psel;
        assign o_axi_r_code = '0;
        assign o_apb_r_code = 8'd0;
      end

      // -------------------------------------------------------------- SM-12: alarms and self-test
      m_ospi_fault #(
        .PARA_SER_W (LPARA_CHK_SER_W),
        .PARA_AXI_W (LPARA_CHK_AXI_W),
        .PARA_APB_W (LPARA_CHK_APB_W)
      ) u_fault (
        .i_clk_apb        (i_clk_apb),
        .i_rst_n_apb      (w_rst_n_apb),
        .i_clk_axi        (i_clk_axi),
        .i_rst_n_axi      (w_rst_n_axi),
        .i_clk_serial     (i_clk_serial),
        .i_rst_n_serial   (w_rst_n_serial),
        .i_alarm_serial   (w_alarm_serial),
        .i_fatal_serial   ({w_fatal_dcls_ser, w_fatal_pad}),
        .i_alarm_axi      (w_alarm_axi),
        .i_fatal_axi      ({w_fatal_dcls_axi, w_fatal_wdt_axi}),
        .i_alarm_apb      (w_alarm_apb),
        .i_fatal_apb      ({w_fatal_dcls_apb, w_fatal_wdt_apb, w_fatal_csr}),
        .o_fail_serial    (w_fail_serial),
        .o_fail_axi       (w_fail_axi),
        .o_fail_apb       (w_fail_apb),
        .o_set_serial     (w_set_serial),
        .o_set_axi        (w_set_axi),
        .o_set_apb        (w_set_apb),
        .i_alm_sts        (w_alm_sts),
        .o_safety_alarm_p (o_safety_alarm_p),
        .o_safety_alarm_n (o_safety_alarm_n)
      );

      // Status register order of the detectors.
      assign w_alm_set = {w_set_serial[6], w_set_serial[5], w_set_apb[5], w_set_axi[4],
                          w_set_apb[4], w_set_apb[3], w_set_axi[3], w_set_apb[2], w_set_axi[2],
                          w_set_serial[4], w_set_apb[1], w_set_serial[3], w_set_axi[1],
                          w_set_serial[2], w_set_serial[1], w_set_axi[0], w_set_apb[0],
                          w_set_serial[0]};

      m_ospi_err_inj #(
        .PARA_SER_W   (LPARA_CHK_SER_W),
        .PARA_AXI_W   (LPARA_CHK_AXI_W),
        .PARA_APB_W   (LPARA_CHK_APB_W),
        .PARA_PRESENT (LPARA_PRESENT),
        .PARA_SECOND  (LPARA_GUARD_COPY)
      ) u_err_inj (
        .i_clk_apb      (i_clk_apb),
        .i_rst_n_apb    (w_rst_n_apb),
        .i_clk_axi      (i_clk_axi),
        .i_rst_n_axi    (w_rst_n_axi),
        .i_clk_serial   (i_clk_serial),
        .i_rst_n_serial (w_rst_n_serial),
        .i_key          (w_err_inj_key),
        .i_sel          ({w_err_inj_sel[15], w_err_inj_sel[13], w_err_inj_sel[12],
                          w_err_inj_sel[10], w_err_inj_sel[7], w_err_inj_sel[1],
                          w_err_inj_sel[14], w_err_inj_sel[11], w_err_inj_sel[9],
                          w_err_inj_sel[5], w_err_inj_sel[2],
                          w_err_inj_sel[17], w_err_inj_sel[16], w_err_inj_sel[8],
                          w_err_inj_sel[6], w_err_inj_sel[4], w_err_inj_sel[3],
                          w_err_inj_sel[0]}),
        .i_busy         (w_ospi_sts_busy),
        .o_clr          (w_err_inj_clr),
        .o_armed        (w_err_inj_armed),
        .o_refused      (w_err_inj_refused),
        .i_set          ({w_set_apb, w_set_axi, w_set_serial}),
        .i_alarm_serial (w_alarm_serial),
        .i_alarm_axi    (w_alarm_axi),
        .i_alarm_apb    (w_alarm_apb),
        .o_inj_serial   (w_inj_serial),
        .o_inj_axi      (w_inj_axi),
        .o_inj_apb      (w_inj_apb),
        .o_inj2_serial  ({w_inj_pad_idle, w_ptr_inj_serial}),
        .o_inj2_axi     (w_ptr_inj_axi),
        .o_inj2_apb     ({w_inj_csr_rd, w_inj_event, w_ptr_inj_apb})
      );

    end else begin : gen_no_safe
      // Without safety mechanisms the functional blocks see constant check results.
      assign w_ptr_inj_serial = 1'b0;
      assign w_ptr_inj_axi = 1'b0;
      assign w_ptr_inj_apb = 1'b0;
      assign w_fail_serial = 1'b0;
      assign w_fail_axi = 1'b0;
      assign w_fail_apb = 1'b0;
      assign w_cmd_hold = 1'b0;
      assign w_cmd_bad = 1'b0;
      assign w_ctrl_tx_none = w_ctrl_tx_empty;
      assign w_rx_bad = 1'b0;
      assign w_rx_chk_valid = 1'b0;
      assign w_rx_chk_bad = 1'b0;
      assign w_xip_word_bad = 1'b0;
      assign w_xip_rsp_none_axi = w_xip_rsp_empty_axi;
      assign w_xip_rsp_take_axi = w_xip_rsp_fifo_pop_axi;
      assign w_xip_rsp_poison = 1'b0;
      assign w_xip_req_send_axi = w_xip_req_valid_axi;
      assign w_xip_req_take_axi = w_xip_req_ready_axi;
      assign w_xip_en_axi = w_cfg_axi_bus[34];
      assign w_ind_ctrl_en = w_ospi_ctrl_en;
      assign w_ind_rsp_chk_apb = w_ind_rsp_data_apb;
      assign w_safe_rx_err_apb = 1'b0;
      assign w_cfg_refresh = 1'b0;
      assign w_ctrl_refresh = 1'b0;
      assign w_apb_paddr = i_apb_paddr;
      assign w_apb_psel = i_apb_psel;
      assign w_alm_set = 18'd0;
      assign w_err_inj_clr = 1'b0;
      assign w_err_inj_armed = 1'b0;
      assign w_err_inj_refused = 1'b0;
      assign w_safe_mechanisms = 12'd0;
      assign o_safety_alarm_p = 1'b0;
      assign o_safety_alarm_n = 1'b1;
      assign o_rst_n_apb_mon = 1'b0;
      assign o_rst_n_axi_mon = 1'b0;
      assign o_rst_n_serial_mon = 1'b0;
      assign o_axi_r_code = '0;
      assign o_apb_r_code = 8'd0;
    end
  endgenerate
endmodule
