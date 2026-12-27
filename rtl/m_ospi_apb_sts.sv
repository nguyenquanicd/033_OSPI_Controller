/*
 * Project      : OSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-27
 * Description  : Selects the status and the read data of the active role for the APB side and
 *                decodes the role, frame and activity state. Combinational, all signals are in the
 *                APB clock domain.
 */
`timescale 1ns/1ps

module m_ospi_apb_sts #(
  // Parameter Description: set of safety mechanisms in the build.
  // Parameter values: 0 none, 1 ASIL B set, 2 ASIL D set; default is 0.
  // Parameter unit: none
  parameter logic [31:0] PARA_ASIL_TARGET = 32'd0,
  localparam logic [31:0] LPARA_ASIL_D = 32'd2,
  localparam logic [31:0] LPARA_WORD_LEN_M1_MIN = 32'd3,
  localparam logic [31:0] LPARA_WORD_LEN_M1_MAX = 32'd31
) (
  // Role and frame configuration, and its decoded form
  input  wire         i_ctrl_en,
  input  wire         i_ctrl_role,
  input  wire  [5:0]  i_word_len_m1,
  output logic        o_target,
  output logic        o_word_len_ok,
  output logic [5:0]  o_word_bits,

  // FIFO status and read data of the controller and of the target
  input  wire         i_ctrl_tx_full,
  input  wire         i_ctrl_tx_nonempty,
  input  wire         i_ctrl_rx_full,
  input  wire         i_ctrl_rx_empty,
  input  wire  [31:0] i_ctrl_rx_data,
  input  wire         i_tgt_tx_full,
  input  wire         i_tgt_tx_nonempty,
  input  wire         i_tgt_rx_full,
  input  wire         i_tgt_rx_empty,
  input  wire  [31:0] i_tgt_rx_data,

  // Check of the controller receive word: result of the same cycle, and the registered result
  input  wire         i_rx_bad,
  input  wire         i_rx_chk_valid,
  input  wire         i_rx_chk_bad,

  // Status and read data of the active role
  output logic        o_tx_full,
  output logic        o_tx_empty,
  output logic        o_rx_full,
  output logic        o_rx_empty,
  output logic [31:0] o_rx_data,
  output logic        o_rx_bad,

  // Activity of the domains, and the busy and role-lock state
  input  wire         i_ctrl_busy,
  input  wire         i_ind_busy,
  input  wire         i_xip_active,
  input  wire         i_tgt_cs_active,
  output logic        o_busy,
  output logic        o_role_lock
);

  logic w_ctrl_rx_none;
  logic w_ctrl_rx_bad;

  // Target mode, and the frame length of a target word.
  assign o_target = i_ctrl_en & i_ctrl_role;
  assign o_word_bits = i_word_len_m1 + 6'd1;
  assign o_word_len_ok = (i_word_len_m1 >= LPARA_WORD_LEN_M1_MIN[5:0]) &
                         (i_word_len_m1 <= LPARA_WORD_LEN_M1_MAX[5:0]);

  // With bus codes the result of the word check joins the code of the read data, so that build uses
  // the registered result and shows a word one cycle later.
  assign w_ctrl_rx_none = (PARA_ASIL_TARGET == LPARA_ASIL_D) ? ~i_rx_chk_valid : i_ctrl_rx_empty;
  assign w_ctrl_rx_bad = (PARA_ASIL_TARGET == LPARA_ASIL_D) ? i_rx_chk_bad : i_rx_bad;

  // Select the APB-visible role-specific queue status and read data.
  assign o_tx_full = i_ctrl_role ? i_tgt_tx_full : i_ctrl_tx_full;
  assign o_rx_empty = i_ctrl_role ? i_tgt_rx_empty : w_ctrl_rx_none;
  assign o_rx_data = i_ctrl_role ? i_tgt_rx_data : i_ctrl_rx_data;
  assign o_rx_bad = ~i_ctrl_role & w_ctrl_rx_bad;
  // FIFO status comes from the APB-side ports of each FIFO; busy from registered sources (BUG-022).
  assign o_tx_empty = i_ctrl_role ? ~i_tgt_tx_nonempty : ~i_ctrl_tx_nonempty;
  assign o_rx_full = i_ctrl_role ? i_tgt_rx_full : i_ctrl_rx_full;

  // Role changes are vetoed while any work is in flight or target CS is active (BUG-008).
  assign o_busy = i_ind_busy | i_ctrl_busy | (o_target & i_tgt_cs_active) | i_xip_active;
  assign o_role_lock = o_busy | i_tgt_cs_active;

endmodule
