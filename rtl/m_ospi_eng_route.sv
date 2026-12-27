/*
 * Project      : OSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-27
 * Description  : Routes the words and events of the controller engine to the owner of the command,
 *                the indirect path or XIP. All logic is in the controller clock domain.
 */
`timescale 1ns/1ps

module m_ospi_eng_route #(
  localparam logic [31:0] LPARA_EVENT_W = 32'd3
) (
  // Controller clock and reset
  input  wire        i_clk_serial,
  input  wire        i_rst_n_serial,

  // Owner of the command, and the activity of the engine and the arbiter
  input  wire        i_owner_xip,
  input  wire        i_eng_busy,
  input  wire        i_arb_busy,
  output logic       o_busy,

  // Receive words of the engine
  input  wire        i_eng_rx_push,
  input  wire        i_ctrl_rx_full,
  input  wire        i_xip_rx_stall,
  output logic       o_eng_rx_full,
  output logic       o_eng_rx_stall,
  output logic       o_ctrl_rx_push,

  // Errors of the engine: result for the arbiter, and events {fl, rx, tx} of the indirect path
  input  wire        i_eng_fl_err,
  input  wire        i_eng_rx_err,
  input  wire        i_eng_tx_err,
  output logic       o_cmd_err,
  output logic [2:0] o_ind_event,

  // Error flag of an XIP response word, also set for unreliable data
  input  wire        i_xip_rsp_err,
  input  wire        i_xip_rsp_poison,
  output logic       o_xip_rsp_err
);

  logic reg_busy;

  // Route controller receive words to the owner-specific destination. XIP never overflows: its
  // response FIFO stalls SCLK instead (BUG-020).
  assign o_eng_rx_full = ~i_owner_xip & i_ctrl_rx_full;
  assign o_eng_rx_stall = i_owner_xip & i_xip_rx_stall;
  assign o_ctrl_rx_push = i_eng_rx_push & ~i_owner_xip;

  // XIP-owned engine events never reach the sticky causes (BUG-013); indirect done is taken from
  // the response mailbox only (BUG-026).
  assign o_ind_event = {i_eng_fl_err, i_eng_rx_err, i_eng_tx_err} & {LPARA_EVENT_W{~i_owner_xip}};
  assign o_cmd_err = i_eng_fl_err | i_eng_tx_err | i_eng_rx_err;
  assign o_xip_rsp_err = i_xip_rsp_err | i_xip_rsp_poison;

  // Controller busy is registered in the serial domain before it is synchronized (BUG-022).
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_ctrl_busy
    if (!i_rst_n_serial)
      reg_busy <= 1'b0;
    else
      reg_busy <= i_eng_busy | i_arb_busy;
  end

  // Registered activity.
  assign o_busy = reg_busy;

endmodule
