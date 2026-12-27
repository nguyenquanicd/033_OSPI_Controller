/*
 * Project      : OSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-27
 * Description  : Collects the events of both roles into the sticky interrupt causes and drives the
 *                combined interrupt. All logic is in the APB clock domain. Cause order: {fl_err,
 *                rx_err, tx_err, done}.
 */
`timescale 1ns/1ps

module m_ospi_irq #(
  localparam logic [31:0] LPARA_ERR_CODE_CMD = 32'd1,
  localparam logic [31:0] LPARA_ERR_CODE_TX = 32'd2,
  localparam logic [31:0] LPARA_ERR_CODE_RX = 32'd3
) (
  // APB clock and reset
  input  wire        i_clk_apb,
  input  wire        i_rst_n_apb,

  // Event pulses of the controller {fl, rx, tx} and of the indirect path
  input  wire  [2:0] i_ctrl_event,
  input  wire        i_ind_done,
  input  wire        i_ind_err,

  // Target events; the two error toggles {tx, rx} change once for each error
  input  wire  [1:0] i_tgt_err_tgl,
  input  wire        i_tgt_rx_partial_err,
  input  wire        i_tgt_frame_cfg_err,
  input  wire        i_tgt_frame_done,

  // Refused role change, and a receive error found by the safety checks
  input  wire        i_role_veto,
  input  wire        i_safe_rx_err,

  // Interrupt registers: injection, raw cause and enable; set pulses and masked status
  input  wire  [3:0] i_irq_inj,
  input  wire  [3:0] i_irq_raw,
  input  wire  [3:0] i_irq_en,
  output logic [3:0] o_irq_set,
  output logic [3:0] o_irq_sts,
  output logic [2:0] o_err_code,

  // Combined enabled interrupt
  output logic       o_int
);

  logic [3:0] reg_irq_inj_d;
  logic [1:0] reg_tgt_err_tgl_d;
  logic [1:0] w_tgt_err;
  logic [3:0] w_event;

  // Previous value of the injection bits and of the target error toggles.
  always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_edge
    if (!i_rst_n_apb) begin
      reg_irq_inj_d <= 4'd0;
      reg_tgt_err_tgl_d <= 2'd0;
    end else begin
      reg_irq_inj_d <= i_irq_inj;
      reg_tgt_err_tgl_d <= i_tgt_err_tgl;
    end
  end

  // Each change of a toggle is one event (BUG-017).
  assign w_tgt_err = i_tgt_err_tgl ^ reg_tgt_err_tgl_d;

  // Sticky events by cause. Indirect done comes only from the response mailbox; XIP has no sticky
  // cause (BUG-013, BUG-026).
  assign w_event[3] = i_ctrl_event[2] | i_ind_err | i_role_veto | i_tgt_frame_cfg_err;
  assign w_event[2] = i_ctrl_event[1] | w_tgt_err[0] | i_tgt_rx_partial_err | i_safe_rx_err;
  assign w_event[1] = i_ctrl_event[0] | w_tgt_err[1];
  assign w_event[0] = i_tgt_frame_done | i_ind_done;

  // A 0 to 1 change of an injection bit is an event like the hardware ones: it sets the raw cause
  // once and W1C clears it, also while the injection bit stays 1 (BUG-046).
  assign o_irq_set = w_event | (i_irq_inj & ~reg_irq_inj_d);

  // Each raw cause drives the interrupt while it is enabled.
  assign o_irq_sts = i_irq_raw & i_irq_en;
  assign o_int = |o_irq_sts;

  // Present sticky event causes using the workbook's error class encodings.
  assign o_err_code = i_irq_raw[3] ? LPARA_ERR_CODE_CMD[2:0] :
                      i_irq_raw[1] ? LPARA_ERR_CODE_TX[2:0] :
                      i_irq_raw[2] ? LPARA_ERR_CODE_RX[2:0] : 3'd0;

endmodule
