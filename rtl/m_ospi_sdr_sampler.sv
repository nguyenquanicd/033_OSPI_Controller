/*
 * Project      : OSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-26
 * Description  : Receive shift register of the single data rate engine. It samples the serial pads,
 *                so it stays outside the lockstep region (HSR-04); the engine and its copy use this
 *                one value. Bits enter from the right for MSB first and from the left for LSB
 *                first.
 */
`timescale 1ns/1ps

module m_ospi_sdr_sampler #(
  localparam logic [31:0] LPARA_LANES_2 = 32'd2,
  localparam logic [31:0] LPARA_LANES_4 = 32'd4,
  localparam logic [31:0] LPARA_LANES_8 = 32'd8
) (
  // Controller clock and reset
  input  wire         i_clk_serial,
  input  wire         i_rst_n_serial,

  // Controls from the engine
  input  wire         i_clr,
  input  wire         i_sample,
  input  wire  [3:0]  i_lanes,
  input  wire         i_lsb_first,

  // Serial pads and the collected bits
  input  wire  [7:0]  i_spi_io_i,
  output logic [31:0] o_rx_acc
);

  logic [31:0] reg_rx_acc;
  logic [31:0] w_rx_acc_nxt;
  logic [7:0]  w_in_bits;

  // Select the active lanes and shift them in.
  always_comb begin : p_com_rx_acc
    w_in_bits = 8'd0;
    w_rx_acc_nxt = reg_rx_acc;
    case (i_lanes)
      LPARA_LANES_2[3:0]: w_in_bits = {6'd0, i_spi_io_i[1:0]};
      LPARA_LANES_4[3:0]: w_in_bits = {4'd0, i_spi_io_i[3:0]};
      LPARA_LANES_8[3:0]: w_in_bits = i_spi_io_i;
      default:            w_in_bits = {7'd0, i_spi_io_i[1]};
    endcase
    case (i_lanes)
      LPARA_LANES_2[3:0]: w_rx_acc_nxt = i_lsb_first ? {w_in_bits[1:0], reg_rx_acc[31:2]} :
                                                       {reg_rx_acc[29:0], w_in_bits[1:0]};
      LPARA_LANES_4[3:0]: w_rx_acc_nxt = i_lsb_first ? {w_in_bits[3:0], reg_rx_acc[31:4]} :
                                                       {reg_rx_acc[27:0], w_in_bits[3:0]};
      LPARA_LANES_8[3:0]: w_rx_acc_nxt = i_lsb_first ? {w_in_bits, reg_rx_acc[31:8]} :
                                                       {reg_rx_acc[23:0], w_in_bits};
      default:            w_rx_acc_nxt = i_lsb_first ? {w_in_bits[0], reg_rx_acc[31:1]} :
                                                       {reg_rx_acc[30:0], w_in_bits[0]};
    endcase
    o_rx_acc = reg_rx_acc;
  end

  // Collected bits of the current unit.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_rx_acc
    if (!i_rst_n_serial)
      reg_rx_acc <= 32'd0;
    else if (i_clr)
      reg_rx_acc <= 32'd0;
    else if (i_sample)
      reg_rx_acc <= w_rx_acc_nxt;
  end

endmodule
