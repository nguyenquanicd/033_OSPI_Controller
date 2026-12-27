/*
 * Project      : OSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-27
 * Description  : Holds the quasi-static target configuration. The flops are clocked by the APB
 *                clock and change only while the target cannot use them.
 */
`timescale 1ns/1ps

module m_ospi_tgt_cfg #(
  localparam logic [31:0] LPARA_WORD_BITS_RST = 32'd8
) (
  // APB clock, APB reset, and the target reset, which is released on the APB clock
  input  wire        i_clk_apb,
  input  wire        i_rst_n_apb,
  input  wire        i_rst_n_tgt,

  // Configuration registers and target state
  input  wire        i_target,
  input  wire        i_tgt_cs_active,
  input  wire        i_cpol,
  input  wire        i_cpha,
  input  wire        i_lsb_first,
  input  wire  [5:0] i_word_bits,

  // Quasi-static configuration for the target domain
  output logic       o_shift_rise,
  output logic       o_cpha,
  output logic       o_en,
  output logic       o_lsb_first,
  output logic [5:0] o_word_bits
);

  logic reg_tgt_shift_rise_apb;
  logic reg_tgt_cpha_apb;
  logic reg_tgt_en_apb;
  logic reg_tgt_lsb_first_apb;
  logic [5:0] reg_tgt_word_bits_apb;

  // Target clock mode follows the CSR only while the target is disabled, so a mode change
  // cannot make an edge on an active generated clock (BUG-024). These flops replace the frame
  // latches (BUG-036): they are quasi-static for the target domain.
  always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_tgt_clk_sel
    if (!i_rst_n_apb) begin
      reg_tgt_shift_rise_apb <= 1'b0;
      reg_tgt_cpha_apb       <= 1'b0;
    end else if (!i_target) begin
      reg_tgt_shift_rise_apb <= i_cpol ^ i_cpha;
      reg_tgt_cpha_apb       <= i_cpha;
    end
  end

  // Target enable and framing follow the CSR only while the synchronized target CS is inactive,
  // so they stay stable across an external frame (BUG-036). They use the target reset, which is
  // also released on i_clk_apb: the enable is then 0 when the target flops leave reset, so a frame
  // that is already running is ignored (BUG-051).
  always_ff @(posedge i_clk_apb, negedge i_rst_n_tgt) begin : p_ff_tgt_frame_cfg
    if (!i_rst_n_tgt) begin
      reg_tgt_en_apb        <= 1'b0;
      reg_tgt_lsb_first_apb <= 1'b0;
      reg_tgt_word_bits_apb <= LPARA_WORD_BITS_RST[5:0];
    end else if (!i_tgt_cs_active) begin
      reg_tgt_en_apb        <= i_target;
      reg_tgt_lsb_first_apb <= i_lsb_first;
      reg_tgt_word_bits_apb <= i_word_bits;
    end
  end

  // Quasi-static target configuration.
  assign o_shift_rise = reg_tgt_shift_rise_apb;
  assign o_cpha = reg_tgt_cpha_apb;
  assign o_en = reg_tgt_en_apb;
  assign o_lsb_first = reg_tgt_lsb_first_apb;
  assign o_word_bits = reg_tgt_word_bits_apb;

endmodule
