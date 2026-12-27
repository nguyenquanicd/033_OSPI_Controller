/*
 * Project      : OSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-27
 * Description  : Sends the configuration and control bundles through their mailboxes whenever they
 *                change, and lets an indirect command follow only a completed control transfer. APB
 *                clock domain.
 */
`timescale 1ns/1ps

module m_ospi_cfg_send #(
  // Parameter Description: width of the configuration bundle for the AXI domain.
  // Parameter values: 1 or greater; default is 119.
  // Parameter unit: bit
  parameter logic [31:0] PARA_CFG_W = 32'd119,
  // Parameter Description: width of the control bundle for the serial domain.
  // Parameter values: 1 or greater; default is 3.
  // Parameter unit: bit
  parameter logic [31:0] PARA_CTRL_W = 32'd3
) (
  // APB clock and reset
  input  wire                    i_clk_apb,
  input  wire                    i_rst_n_apb,

  // Configuration bundle for the AXI domain
  input  wire  [PARA_CFG_W-1:0]  i_cfg,
  input  wire                    i_cfg_refresh,
  input  wire                    i_cfg_ready,
  output logic                   o_cfg_valid,

  // Control bundle {cpol, en, role} for the serial domain
  input  wire  [PARA_CTRL_W-1:0] i_ctrl,
  input  wire                    i_ctrl_refresh,
  input  wire                    i_ctrl_ready,
  output logic                   o_ctrl_valid,

  // Indirect command handshake, from the indirect block and to the command mailbox
  input  wire                    i_cmd_valid,
  output logic                   o_cmd_ready,
  output logic                   o_mbx_valid,
  input  wire                    i_mbx_ready
);

  logic [PARA_CFG_W-1:0] reg_cfg_sent;
  logic reg_cfg_init;
  logic [PARA_CTRL_W-1:0] reg_ctrl_sent;
  logic reg_ctrl_init;
  logic w_ctrl_idle;

  // The XIP profile crosses APB->AXI as one bundle and is re-sent whenever it changes, so an
  // AXI read never sees a mixture of old and new fields (BUG-015).
  assign o_cfg_valid = reg_cfg_init | (i_cfg != reg_cfg_sent) | i_cfg_refresh;

  // Remember the last value sent through the configuration mailbox.
  always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_cfg_mbx_src
    if (!i_rst_n_apb) begin
      reg_cfg_sent <= '0;
      reg_cfg_init <= 1'b1;
    end else if (o_cfg_valid && i_cfg_ready) begin
      reg_cfg_sent <= i_cfg;
      reg_cfg_init <= 1'b0;
    end
  end

  // CTRL {cpol, en, role} crosses APB->SERIAL as one bundle through the library-cell mailbox and
  // is re-sent whenever it changes, so the serial domain never sees a mixed value (BUG-034).
  assign o_ctrl_valid = reg_ctrl_init | (i_ctrl != reg_ctrl_sent) | i_ctrl_refresh;

  // Remember the last value sent through the control mailbox.
  always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_ctrl_mbx_src
    if (!i_rst_n_apb) begin
      reg_ctrl_sent <= '0;
      reg_ctrl_init <= 1'b1;
    end else if (o_ctrl_valid && i_ctrl_ready) begin
      reg_ctrl_sent <= i_ctrl;
      reg_ctrl_init <= 1'b0;
    end
  end

  // A command enters its own mailbox only when the serial domain has acknowledged the newest CTRL
  // value, so it cannot overtake the enable or role it depends on (BUG-052).
  assign w_ctrl_idle = i_ctrl_ready & ~o_ctrl_valid;
  assign o_mbx_valid = i_cmd_valid & w_ctrl_idle;
  assign o_cmd_ready = i_mbx_ready & w_ctrl_idle;

endmodule
