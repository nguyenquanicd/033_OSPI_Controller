/*
 * Project      : OSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-26
 * Description  : Lockstep copy of the serial domain (SM-06): arbiter, XIP serial block, indirect
 *                response and both engines, all in i_clk_serial. The pad sampler and the strobe
 *                capture stay outside, so no synchronizer and no other clock is in the region.
 */
`timescale 1ns/1ps

module m_ospi_dcls_serial #(
  // Parameter Description: AXI address width.
  // Parameter values: 32 through 64; default is 32.
  // Parameter unit: bit
  parameter logic [31:0] PARA_AXI_ADDR_W = 32'd32,
  // Parameter Description: AXI ID width.
  // Parameter values: 1 through 16; default is 1.
  // Parameter unit: bit
  parameter logic [31:0] PARA_AXI_ID_W = 32'd1,
  // Parameter Description: number of chip-select outputs.
  // Parameter values: 1 through 16; default is 1.
  // Parameter unit: count
  parameter logic [31:0] PARA_NUM_CS = 32'd1,
  // Parameter Description: serial interface type.
  // Parameter values: 0 SPI, 1 QSPI, 2 OSPI; default is 2.
  // Parameter unit: none
  parameter logic [31:0] PARA_SPI_MODE = 32'd2,
  localparam logic [31:0] LPARA_CMD_W = 32'd147,
  localparam logic [31:0] LPARA_REQ_W = 32'd158 + PARA_AXI_ADDR_W + PARA_AXI_ID_W,
  localparam logic [31:0] LPARA_ENG_W = PARA_NUM_CS + 32'd17,
  localparam logic [31:0] LPARA_IN_W = 32'd240 + LPARA_REQ_W,
  localparam logic [31:0] LPARA_OUT_W = 32'd92 + 32'd2 * LPARA_ENG_W
) (
  // Clock and reset of the region; no other clock enters
  input  wire                    i_clk_serial,
  input  wire                    i_rst_n_serial,

  // Scan test controls
  input  wire                    i_scan_mode,
  input  wire                    i_rst_n_scan,

  // Inputs of the region and outputs of the main logic, packed as listed below
  input  wire  [LPARA_IN_W-1:0]  i_in,
  input  wire  [LPARA_OUT_W-1:0] i_main_out,

  // Self-test and result
  input  wire                    i_inject,
  output logic                   o_alarm,
  output logic                   o_fatal
);

  // Delayed inputs of the copy.
  logic w_i_en;
  logic w_i_role;
  logic w_i_idle_cpol;
  logic w_i_cmd_hold;
  logic w_i_cmd_bad;
  logic w_i_ind_valid;
  logic [146:0] w_i_ind_data;
  logic w_i_req_valid;
  logic [LPARA_REQ_W-1:0] w_i_req_data;
  logic w_i_rsp_ready;
  logic w_i_xip_full;
  logic w_i_xip_afull;
  logic [31:0] w_i_tx_data;
  logic w_i_tx_empty;
  logic w_i_rx_full;
  logic [31:0] w_i_rx_acc;
  logic w_i_pair_avail;
  logic [15:0] w_i_pair_data;

  // Outputs of the copy.
  logic w_o_ind_ready;
  logic w_o_req_ready;
  logic w_o_owner_xip;
  logic w_o_arb_busy;
  logic w_o_rsp_valid;
  logic [1:0] w_o_rsp_data;
  logic w_o_xip_push;
  logic [35:0] w_o_xip_data;
  logic w_o_tx_pop;
  logic w_o_eng_rx_push;
  logic [31:0] w_o_eng_rx_data;
  logic [6:0] w_o_smp_ctl;
  logic [1:0] w_o_cap_ctl;
  logic [LPARA_ENG_W-1:0] w_o_sdr_pads;
  logic [LPARA_ENG_W-1:0] w_o_ddr_pads;
  logic w_o_ddr_sel;
  logic w_o_eng_busy;
  logic w_o_eng_fl_err;
  logic w_o_eng_tx_err;
  logic w_o_eng_rx_err;

  logic [LPARA_IN_W-1:0] w_in_dly;
  logic [LPARA_OUT_W-1:0] w_copy_out;
  logic w_rst_n_copy;

  // Unpack the inputs and pack the outputs in the order used by the top module.
  assign {
    w_i_en, w_i_role, w_i_idle_cpol, w_i_cmd_hold, w_i_cmd_bad, w_i_ind_valid, w_i_ind_data,
    w_i_req_valid, w_i_req_data, w_i_rsp_ready, w_i_xip_full, w_i_xip_afull, w_i_tx_data,
    w_i_tx_empty, w_i_rx_full, w_i_rx_acc, w_i_pair_avail, w_i_pair_data
  } = w_in_dly;
  // Outputs of the copy, in the same order as the main outputs.
  assign w_copy_out = {
    w_o_ind_ready, w_o_req_ready, w_o_owner_xip, w_o_arb_busy, w_o_rsp_valid, w_o_rsp_data,
    w_o_xip_push, w_o_xip_data, w_o_tx_pop, w_o_eng_rx_push, w_o_eng_rx_data, w_o_smp_ctl,
    w_o_cap_ctl, w_o_sdr_pads, w_o_ddr_pads, w_o_ddr_sel, w_o_eng_busy, w_o_eng_fl_err,
    w_o_eng_tx_err, w_o_eng_rx_err
  };

  m_ospi_dcls_cmp #(
    .PARA_IN_W  (LPARA_IN_W),
    .PARA_OUT_W (LPARA_OUT_W)
  ) u_dcls_cmp (
    .i_clk_dom    (i_clk_serial),
    .i_rst_n_dom  (i_rst_n_serial),
    .i_scan_mode  (i_scan_mode),
    .i_rst_n_scan (i_rst_n_scan),
    .i_inject     (i_inject),
    .i_in         (i_in),
    .o_in_dly     (w_in_dly),
    .o_rst_n_copy (w_rst_n_copy),
    .i_main_out   (i_main_out),
    .i_copy_out   (w_copy_out),
    .o_alarm      (o_alarm),
    .o_fatal      (o_fatal)
  );

  // Nets between the copied blocks.
  logic w_eng_rx_full;
  logic w_eng_rx_stall;
  logic w_xip_stall;
  logic w_xip_valid;
  logic w_xip_ready;
  logic [146:0] w_xip_data;
  logic w_cmd_valid;
  logic w_cmd_ready;
  logic [146:0] w_cmd_data;
  logic w_eng_done;
  logic w_done_xip;
  logic w_err_xip;
  logic w_done_ind;
  logic w_err_ind;
  logic w_flush_ind;

  // Copies of the glue between the blocks, as in the top module.
  assign w_eng_rx_full = ~w_o_owner_xip & w_i_rx_full;
  assign w_eng_rx_stall = w_o_owner_xip & w_xip_stall;

  m_ospi_xip_serial #(
    .PARA_AXI_ADDR_W (PARA_AXI_ADDR_W),
    .PARA_AXI_ID_W   (PARA_AXI_ID_W)
  ) u_xip_serial (
    .i_clk_serial      (i_clk_serial),
    .i_rst_n_serial    (w_rst_n_copy),
    .i_req_valid       (w_i_req_valid),
    .o_req_ready       (w_o_req_ready),
    .i_req_data        (w_i_req_data),
    .o_xip_cmd_valid   (w_xip_valid),
    .i_xip_cmd_ready   (w_xip_ready),
    .o_xip_cmd_data    (w_xip_data),
    .i_xip_cmd_done    (w_done_xip),
    .i_xip_cmd_err     (w_err_xip),
    .i_engine_rx_push  (w_o_eng_rx_push),
    .i_engine_rx_data  (w_o_eng_rx_data),
    .i_rsp_fifo_full   (w_i_xip_full),
    .i_rsp_fifo_afull  (w_i_xip_afull),
    .o_engine_rx_stall (w_xip_stall),
    .o_rsp_fifo_push   (w_o_xip_push),
    .o_rsp_fifo_data   (w_o_xip_data)
  );

  m_ospi_arbiter #(
    .PARA_CMD_DATA_W (LPARA_CMD_W)
  ) u_arb (
    .i_clk_serial     (i_clk_serial),
    .i_rst_n_serial   (w_rst_n_copy),
    .i_ctrl_en        (w_i_en),
    .i_target_role    (w_i_role),
    .i_cmd_hold       (w_i_cmd_hold),
    .i_cmd_bad        (w_i_cmd_bad),
    .i_xip_valid      (w_xip_valid),
    .o_xip_ready      (w_xip_ready),
    .i_xip_data       (w_xip_data),
    .i_indirect_valid (w_i_ind_valid),
    .o_indirect_ready (w_o_ind_ready),
    .i_indirect_data  (w_i_ind_data),
    .o_cmd_valid      (w_cmd_valid),
    .i_cmd_ready      (w_cmd_ready),
    .i_cmd_done       (w_eng_done),
    .i_cmd_err        (w_o_eng_fl_err | w_o_eng_tx_err | w_o_eng_rx_err),
    .o_cmd_owner_xip  (w_o_owner_xip),
    .o_cmd_data       (w_cmd_data),
    .o_busy           (w_o_arb_busy),
    .o_done_xip       (w_done_xip),
    .o_done_indirect  (w_done_ind),
    .o_err_xip        (w_err_xip),
    .o_err_indirect   (w_err_ind),
    .o_flush_indirect (w_flush_ind)
  );

  m_ospi_indirect_rsp u_indirect_rsp (
    .i_clk_serial       (i_clk_serial),
    .i_rst_n_serial     (w_rst_n_copy),
    .i_serial_cmd_done  (w_done_ind),
    .i_serial_cmd_err   (w_err_ind),
    .i_serial_cmd_flush (w_flush_ind),
    .o_rsp_src_valid    (w_o_rsp_valid),
    .i_rsp_src_ready    (w_i_rsp_ready),
    .o_rsp_src_data     (w_o_rsp_data)
  );

  // Both engines without the pad sampler and the strobe capture; the pad inputs are not used.
  m_ospi_ctrl_core #(
    .PARA_NUM_CS   (PARA_NUM_CS),
    .PARA_SPI_MODE (PARA_SPI_MODE),
    .PARA_COPY     (32'd1)
  ) u_ctrl_core (
    .i_clk_serial    (i_clk_serial),
    .i_rst_n_serial  (w_rst_n_copy),
    .i_scan_mode     (1'b0),
    .i_clk_scan      (1'b0),
    .i_rst_n_scan    (1'b0),
    .i_en            (w_i_en),
    .i_target_role   (w_i_role),
    .i_idle_cpol     (w_i_idle_cpol),
    .i_cmd_valid     (w_cmd_valid),
    .o_cmd_ready     (w_cmd_ready),
    .i_cmd_data      (w_cmd_data),
    .i_tx_data       (w_i_tx_data),
    .i_tx_empty      (w_i_tx_empty),
    .o_tx_pop        (w_o_tx_pop),
    .i_rx_full       (w_eng_rx_full),
    .i_rx_stall      (w_eng_rx_stall),
    .o_rx_data       (w_o_eng_rx_data),
    .o_rx_push       (w_o_eng_rx_push),
    .i_spi_io_i      (8'h00),
    .i_spi_dqs       (1'b0),
    .o_clk_spi_ctrl  (),
    .o_spi_cs_ctrl_n (),
    .o_spi_io_o      (),
    .o_spi_io_oe     (),
    .o_busy          (w_o_eng_busy),
    .o_done          (w_eng_done),
    .o_fl_err        (w_o_eng_fl_err),
    .o_tx_err        (w_o_eng_tx_err),
    .o_rx_err        (w_o_eng_rx_err),
    .o_smp_ctl       (w_o_smp_ctl),
    .o_cap_ctl       (w_o_cap_ctl),
    .o_rx_acc        (),
    .o_pair_avail    (),
    .o_pair_data     (),
    .i_rx_acc        (w_i_rx_acc),
    .i_pair_avail    (w_i_pair_avail),
    .i_pair_data     (w_i_pair_data),
    .o_sdr_pads      (w_o_sdr_pads),
    .o_ddr_pads      (w_o_ddr_pads),
    .o_ddr_sel       (w_o_ddr_sel)
  );
endmodule
