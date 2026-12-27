/*
 * Project      : OSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-27
 * Description  : Registers the FIFO strobes of the APB decode and steers them to the FIFOs of the
 *                active role. All logic is in the APB clock domain.
 */
`timescale 1ns/1ps

module m_ospi_fifo_strobe (
  // APB clock and reset
  input  wire         i_clk_apb,
  input  wire         i_rst_n_apb,

  // Strobes and write data of the APB decode
  input  wire         i_apb_psel,
  input  wire         i_role_target,
  input  wire         i_tx_push,
  input  wire  [31:0] i_tx_data,
  input  wire         i_rx_pop,
  input  wire         i_role_veto,

  // Registered strobes for the FIFOs of the controller and of the target
  output logic        o_ctrl_tx_push,
  output logic        o_ctrl_rx_pop,
  output logic        o_tgt_tx_push,
  output logic        o_tgt_rx_pop,
  output logic [31:0] o_tx_data,
  output logic        o_role_veto
);

  logic reg_ctrl_tx_push;
  logic reg_tgt_tx_push;
  logic reg_ctrl_rx_pop;
  logic reg_tgt_rx_pop;
  logic reg_role_veto;
  logic [31:0] reg_tx_push_data;

  // FIFO strobes leave the APB decode through flops (BUG-039). The access completes without a wait
  // state; the strobe acts in the next cycle, which is at the latest the SETUP phase of the next
  // transfer, so that transfer already sees the new data and flags.
  always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_apb_fifo_strobe
    if (!i_rst_n_apb) begin
      reg_ctrl_tx_push <= 1'b0;
      reg_tgt_tx_push  <= 1'b0;
      reg_ctrl_rx_pop  <= 1'b0;
      reg_tgt_rx_pop   <= 1'b0;
      reg_role_veto    <= 1'b0;
      reg_tx_push_data <= '0;
    end else begin
      reg_ctrl_tx_push <= i_tx_push & ~i_role_target;
      reg_tgt_tx_push  <= i_tx_push & i_role_target;
      reg_ctrl_rx_pop  <= i_rx_pop & ~i_role_target;
      reg_tgt_rx_pop   <= i_rx_pop & i_role_target;
      reg_role_veto    <= i_role_veto;
      if (i_apb_psel)
        reg_tx_push_data <= i_tx_data;
    end
  end

  // Registered strobes and write data.
  assign o_ctrl_tx_push = reg_ctrl_tx_push;
  assign o_tgt_tx_push = reg_tgt_tx_push;
  assign o_ctrl_rx_pop = reg_ctrl_rx_pop;
  assign o_tgt_rx_pop = reg_tgt_rx_pop;
  assign o_role_veto = reg_role_veto;
  assign o_tx_data = reg_tx_push_data;

endmodule
