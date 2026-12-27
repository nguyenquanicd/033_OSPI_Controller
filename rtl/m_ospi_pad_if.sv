/*
 * Project      : OSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-27
 * Description  : Connects the internal eight-lane data path to the pads of the build. Fail-stop
 *                releases chip select and turns the drivers off. Combinational.
 */
`timescale 1ns/1ps

module m_ospi_pad_if #(
  // Parameter Description: number of controller chip-select outputs.
  // Parameter values: 1 through 16; default is 1.
  // Parameter unit: count
  parameter logic [31:0] PARA_NUM_CS = 32'd1,
  // Parameter Description: number of serial data pads of the build.
  // Parameter values: 2, 4 or 8; default is 8.
  // Parameter unit: bit
  parameter logic [31:0] PARA_IO_W = 32'd8,
  localparam logic [31:0] LPARA_LANE_W = 32'd8
) (
  // Fail-stop level of the serial domain
  input  wire                     i_fail,

  // Internal side: pad data to the engines, and data, enables and chip selects from them
  output logic [LPARA_LANE_W-1:0] o_lane_i,
  input  wire  [LPARA_LANE_W-1:0] i_lane_o,
  input  wire  [LPARA_LANE_W-1:0] i_lane_oe,
  input  wire  [PARA_NUM_CS-1:0]  i_cs_ctrl_n,
  output logic                    o_tgt_cs_active,

  // Pads
  input  wire  [PARA_IO_W-1:0]    i_spi_io_i,
  output logic [PARA_IO_W-1:0]    o_spi_io_o,
  output logic [PARA_IO_W-1:0]    o_spi_io_oe,
  output logic [PARA_NUM_CS-1:0]  o_spi_cs_ctrl_n,
  input  wire                     i_spi_cs_tgt_n
);

  // The internal data path is eight lanes wide; pads that the build does not have read as zero.
  always_comb begin : p_com_pads
    o_lane_i = 8'h00;
    o_lane_i[PARA_IO_W-1:0] = i_spi_io_i;
  end

  // Output pads of the build.
  assign o_spi_io_o  = i_lane_o[PARA_IO_W-1:0];
  assign o_spi_io_oe = i_lane_oe[PARA_IO_W-1:0] & {PARA_IO_W{~i_fail}};
  assign o_spi_cs_ctrl_n = i_cs_ctrl_n | {PARA_NUM_CS{i_fail}};

  // Target chip select as an active-high level for the synchronizers.
  assign o_tgt_cs_active = ~i_spi_cs_tgt_n;

endmodule
