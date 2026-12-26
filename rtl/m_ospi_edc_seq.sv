/*
 * Project      : OSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-26
 * Description  : Error detection code of one side of a FIFO (SM-04). The code covers the word and a
 *                count of the words that passed this side. The count itself is not sent, so a lost,
 *                repeated or swapped word gives a wrong code. The same module makes the code on the
 *                write side and checks it on the read side.
 */
`timescale 1ns/1ps

module m_ospi_edc_seq #(
  // Parameter Description: number of FIFO data bits covered by the code.
  // Parameter values: 1 or greater; default is 32.
  // Parameter unit: bit
  parameter logic [31:0] PARA_DATA_W = 32'd32,
  localparam logic [31:0] LPARA_SEQ_W = 32'd8,
  localparam logic [31:0] LPARA_CODE_W = 32'd8,
  localparam logic [31:0] LPARA_POLY = 32'h0000_0007,
  localparam logic [31:0] LPARA_XOR_OUT = 32'h0000_00FF
) (
  // Clock and reset of this side of the FIFO
  input  wire                     i_clk_dom,
  input  wire                     i_rst_n_dom,

  // Word at this side; i_step is 1 in the cycle in which the FIFO accepts or releases it
  input  wire  [PARA_DATA_W-1:0]  i_data,
  input  wire                     i_step,
  output logic [LPARA_CODE_W-1:0] o_code,

  // Read side only: the word is valid, its received code, self-test, and the check result
  input  wire                     i_valid,
  input  wire  [LPARA_CODE_W-1:0] i_code,
  input  wire                     i_inject,
  output logic                    o_bad,
  output logic                    o_chk_valid,
  output logic                    o_chk_bad
);

  logic reg_chk_valid;
  logic reg_chk_bad;

  logic [LPARA_SEQ_W-1:0] reg_seq;

  m_ospi_crc #(
    .PARA_DATA_W  (PARA_DATA_W + LPARA_SEQ_W),
    .PARA_CRC_W   (LPARA_CODE_W),
    .PARA_POLY    (LPARA_POLY),
    .PARA_XOR_OUT (LPARA_XOR_OUT)
  ) u_crc (
    .i_data ({reg_seq, i_data}),
    .o_crc  (o_code)
  );

  // Result in the same cycle, for a reader that has time for it.
  assign o_bad = i_valid & ((i_code ^ {7'd0, i_inject}) != o_code);

  // Word count, and the registered result for a reader that waits for it. The result is dropped
  // with the word, so it never belongs to the next one.
  always_ff @(posedge i_clk_dom, negedge i_rst_n_dom) begin : p_ff_edc
    if (!i_rst_n_dom) begin
      reg_seq <= '0;
      reg_chk_valid <= 1'b0;
      reg_chk_bad <= 1'b0;
    end else begin
      if (i_step)
        reg_seq <= reg_seq + 8'd1;
      reg_chk_valid <= i_valid & ~i_step;
      reg_chk_bad <= o_bad & ~i_step;
    end
  end

  // Registered check result.
  assign o_chk_valid = reg_chk_valid;
  assign o_chk_bad = reg_chk_bad;

endmodule
