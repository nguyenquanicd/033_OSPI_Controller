/*
 * Project      : OSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-31
 * Description  : Alarm of the FIFO checks in one clock domain (SM-04): the word check and the
 *                pointer checks of all FIFO sides in this domain.
 */
`timescale 1ns/1ps

module m_ospi_fifo_alarm #(
  // Parameter Description: number of pointer checks in this clock domain.
  // Parameter values: 1 or greater; default is 1.
  // Parameter unit: count
  parameter logic [31:0] PARA_CHK_W = 32'd1
) (
  // Clock and reset of the domain
  input  wire                   i_clk_dom,
  input  wire                   i_rst_n_dom,

  // Results of the word check and of the pointer checks, and the self-test of the pointer checks
  input  wire                   i_word_bad,
  input  wire  [PARA_CHK_W-1:0] i_ptr_bad,
  input  wire                   i_inject,

  // Alarm of the domain
  output logic                  o_alarm
);

  logic w_ptr_alarm;
  logic reg_inject;

  // The results of the pointer checks come one cycle after the injected error.
  always_ff @(posedge i_clk_dom, negedge i_rst_n_dom) begin : p_ff_inject
    if (!i_rst_n_dom)
      reg_inject <= 1'b0;
    else
      reg_inject <= i_inject;
  end

  // An injected error must be reported by every pointer check, so one dead check is not hidden by
  // the others.
  assign w_ptr_alarm = reg_inject ? (&i_ptr_bad) : (|i_ptr_bad);

  // Any check of the domain.
  assign o_alarm = i_word_bad | w_ptr_alarm;

endmodule
