/*
 * Project      : OSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-27
 * Description  : Codes of the crossing bundles on the serial side (SM-05): checks command, request
 *                and control, holds a command until its check is ready, and codes the result.
 *                Controller clock domain.
 */
`timescale 1ns/1ps

module m_ospi_code_serial #(
  // Parameter Description: width of one serial command.
  // Parameter values: 1 or greater; default is 147.
  // Parameter unit: bit
  parameter logic [31:0] PARA_CMD_W = 32'd147,
  // Parameter Description: width of one XIP request with its command.
  // Parameter values: 1 or greater; default is 191.
  // Parameter unit: bit
  parameter logic [31:0] PARA_REQ_W = 32'd191,
  // Parameter Description: width of the control bundle for the serial domain.
  // Parameter values: 1 or greater; default is 3.
  // Parameter unit: bit
  parameter logic [31:0] PARA_CTRL_W = 32'd3,
  localparam logic [31:0] LPARA_CODE_W = 32'd16,
  localparam logic [31:0] LPARA_POLY = 32'h0000_1021,
  localparam logic [31:0] LPARA_XOR_OUT = 32'h0000_FFFF,
  localparam logic [31:0] LPARA_CODE8_W = 32'd8,
  localparam logic [31:0] LPARA_RSP_W = 32'd2
) (
  // Controller clock and reset
  input  wire                      i_clk_serial,
  input  wire                      i_rst_n_serial,

  // Control bundle with its code, and the transfer that delivers it
  input  wire                      i_ctrl_valid,
  input  wire  [PARA_CTRL_W-1:0]   i_ctrl,
  input  wire  [LPARA_CODE8_W-1:0] i_ctrl_code,

  // Command of the arbiter and XIP request, with their codes
  input  wire  [PARA_CMD_W-1:0]    i_cmd,
  input  wire  [LPARA_CODE_W-1:0]  i_cmd_code,
  input  wire  [PARA_REQ_W-1:0]    i_req,
  input  wire  [LPARA_CODE_W-1:0]  i_req_code,

  // Handshakes in which the arbiter takes a command, and its owner
  input  wire                      i_xip_valid,
  input  wire                      i_xip_ready,
  input  wire                      i_ind_valid,
  input  wire                      i_ind_ready,
  input  wire                      i_owner_xip,

  // Hold and result of the command check for the arbiter
  input  wire                      i_fail,
  output logic                     o_cmd_hold,
  output logic                     o_cmd_bad,

  // Transmit word check, and the empty state that the engine sees
  input  wire                      i_tx_chk_valid,
  input  wire                      i_tx_chk_bad,
  output logic                     o_tx_none,

  // Result of an indirect command, and its code
  input  wire  [1:0]               i_rsp,
  output logic [LPARA_CODE8_W-1:0] o_rsp_code,

  // Self-test and alarms {control, request, command}
  input  wire  [2:0]               i_inject,
  output logic [2:0]               o_alarm
);

  logic [LPARA_CODE8_W-1:0] w_ctrl_crc_chk;
  logic [LPARA_CODE_W-1:0] w_cmd_crc_chk;
  logic [LPARA_CODE_W-1:0] w_req_crc_chk;
  logic [LPARA_CODE_W-1:0] reg_cmd_synd;
  logic [LPARA_CODE_W-1:0] reg_req_synd;
  logic reg_cmd_bad;
  logic reg_req_bad;
  logic [1:0] reg_hold;
  logic reg_chk_done;
  logic reg_ctrl_seen;
  logic reg_ctrl_bad;

  // Codes of the received bundles, and of the result that is sent back.
  m_ospi_crc #(
    .PARA_DATA_W  (PARA_CTRL_W)
  ) u_crc_ctrl_chk (
    .i_data (i_ctrl),
    .o_crc  (w_ctrl_crc_chk)
  );

  m_ospi_crc #(
    .PARA_CRC_W   (LPARA_CODE_W),
    .PARA_POLY    (LPARA_POLY),
    .PARA_XOR_OUT (LPARA_XOR_OUT),
    .PARA_DATA_W  (PARA_CMD_W)
  ) u_crc_cmd_chk (
    .i_data (i_cmd),
    .o_crc  (w_cmd_crc_chk)
  );

  m_ospi_crc #(
    .PARA_CRC_W   (LPARA_CODE_W),
    .PARA_POLY    (LPARA_POLY),
    .PARA_XOR_OUT (LPARA_XOR_OUT),
    .PARA_DATA_W  (PARA_REQ_W)
  ) u_crc_req_chk (
    .i_data (i_req),
    .o_crc  (w_req_crc_chk)
  );

  m_ospi_crc #(
    .PARA_DATA_W  (LPARA_RSP_W)
  ) u_crc_rsp_gen (
    .i_data (i_rsp),
    .o_crc  (o_rsp_code)
  );

  // Command check: two cycles after the arbiter took a command its result is ready. The arbiter
  // holds the command that long and then starts or refuses it. The request bundle stays in its
  // mailbox, because the AXI side sends one request at a time.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_crc_serial
    if (!i_rst_n_serial) begin
      reg_cmd_synd <= 16'd0;
      reg_req_synd <= 16'd0;
      reg_cmd_bad <= 1'b0;
      reg_req_bad <= 1'b0;
      reg_hold <= 2'b00;
      reg_chk_done <= 1'b0;
      reg_ctrl_seen <= 1'b0;
      reg_ctrl_bad <= 1'b0;
    end else begin
      reg_cmd_synd <= w_cmd_crc_chk ^ i_cmd_code ^ {15'd0, i_inject[0]};
      reg_req_synd <= w_req_crc_chk ^ i_req_code ^ {15'd0, i_inject[1]};
      reg_cmd_bad <= |reg_cmd_synd;
      reg_req_bad <= |reg_req_synd;
      if ((i_xip_valid && i_xip_ready) || (i_ind_valid && i_ind_ready))
        reg_hold <= 2'b11;
      else
        reg_hold <= {1'b0, reg_hold[1]};
      reg_chk_done <= (reg_hold == 2'b01);
      // Continuous check of enable, role and polarity, from their first transfer on.
      reg_ctrl_seen <= reg_ctrl_seen | i_ctrl_valid;
      reg_ctrl_bad <= reg_ctrl_seen & (w_ctrl_crc_chk != (i_ctrl_code ^ {7'd0, i_inject[2]}));
    end
  end

  // Hold and result for the arbiter. The results of the last command are still in the check
  // registers while the command is held.
  assign o_cmd_hold = reg_hold[0];
  assign o_cmd_bad = (~reg_hold[0] & (reg_cmd_bad | (i_owner_xip & reg_req_bad))) |
                     reg_ctrl_bad | i_fail;

  // Alarms of the command, request and control checks.
  assign o_alarm[0] = reg_chk_done & reg_cmd_bad;
  assign o_alarm[1] = reg_chk_done & i_owner_xip & reg_req_bad;
  assign o_alarm[2] = reg_ctrl_bad;

  // The engine sees a transmit word only after its check, and never sees a wrong one: the
  // command then ends with the underflow error.
  assign o_tx_none = ~i_tx_chk_valid | i_tx_chk_bad;

endmodule
