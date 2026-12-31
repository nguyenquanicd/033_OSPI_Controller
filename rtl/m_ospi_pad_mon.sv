/*
 * Project      : OSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-26
 * Description  : Monitor of the serial outputs (SM-14). It rebuilds SCLK, chip select, data and
 *                output enable from the engine flops and compares them with the signals behind the
 *                multiplexers while a command runs, and without the data in idle too.
 */
`timescale 1ns/1ps

module m_ospi_pad_mon #(
  // Parameter Description: number of controller chip-select outputs.
  // Parameter values: 1 through 16; default is 1.
  // Parameter unit: count
  parameter logic [31:0] PARA_NUM_CS = 32'd1,
  // Parameter Description: number of serial data pads of the build.
  // Parameter values: 2, 4 or 8; default is 8.
  // Parameter unit: bit
  parameter logic [31:0] PARA_IO_W = 32'd8,
  localparam logic [31:0] LPARA_ENG_W = PARA_NUM_CS + 32'd17,
  localparam logic [31:0] LPARA_PADS_W = PARA_NUM_CS + 32'd1 + 32'd2 * PARA_IO_W,
  localparam logic [31:0] LPARA_SEL_W = 32'd3,
  localparam logic [31:0] LPARA_INJ_W = 32'd3
) (
  // Controller clock and reset
  input  wire                    i_clk_serial,
  input  wire                    i_rst_n_serial,

  // Engine flops as {SCLK, CS, IO, OE} of each engine, and the engine select
  input  wire  [LPARA_ENG_W-1:0] i_sdr_pads,
  input  wire  [LPARA_ENG_W-1:0] i_ddr_pads,
  input  wire                    i_ddr_sel,

  // Signals that go to the pads
  input  wire                    i_clk_spi_ctrl,
  input  wire  [PARA_NUM_CS-1:0] i_spi_cs_ctrl_n,
  input  wire  [PARA_IO_W-1:0]   i_spi_io_o,
  input  wire  [PARA_IO_W-1:0]   i_spi_io_oe,

  // Target role as the pin mux selects it, synchronized to i_clk_serial
  input  wire                    i_tgt_sel,

  // Compare window (a command runs and no fail-stop) and self-test
  input  wire                    i_busy,
  input  wire                    i_fail,
  input  wire                    i_inject,
  input  wire                    i_inject_idle,

  // Result: every mismatch, and a mismatch that was not injected
  output logic                   o_alarm,
  output logic                   o_fatal
);

  logic [PARA_IO_W-1:0] w_exp_io;
  logic [PARA_IO_W-1:0] w_exp_oe;
  logic [LPARA_PADS_W-1:0] reg_exp;
  logic [LPARA_PADS_W-1:0] reg_pads;
  logic reg_en;
  logic reg_bad;
  logic reg_bad_inj;
  logic w_idle_diff;
  logic reg_idle_en;
  logic reg_idle_d1;
  logic reg_idle_d2;
  logic reg_idle_bad;
  logic [LPARA_SEL_W-1:0] reg_sel_d;
  logic [LPARA_INJ_W-1:0] reg_inj_idle_d;

  // Expected data and output enables of the pads that exist.
  assign w_exp_io = i_ddr_sel ? i_ddr_pads[8 +: PARA_IO_W] : i_sdr_pads[8 +: PARA_IO_W];
  assign w_exp_oe = i_sdr_pads[0 +: PARA_IO_W] | i_ddr_pads[0 +: PARA_IO_W];

  // Sample both sides, then compare.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_pad_mon
    if (!i_rst_n_serial) begin
      reg_exp <= '0;
      reg_pads <= '0;
      reg_en <= 1'b0;
      reg_bad <= 1'b0;
      reg_bad_inj <= 1'b0;
    end else begin
      reg_exp <= {i_ddr_sel ? i_ddr_pads[LPARA_ENG_W-1] : i_sdr_pads[LPARA_ENG_W-1],
                  i_sdr_pads[16 +: PARA_NUM_CS] & i_ddr_pads[16 +: PARA_NUM_CS],
                  w_exp_io, w_exp_oe};
      reg_pads <= {i_clk_spi_ctrl, i_spi_cs_ctrl_n, i_spi_io_o, i_spi_io_oe};
      reg_en <= i_busy & ~i_fail;
      reg_bad <= reg_en & ((reg_exp != reg_pads) | i_inject);
      reg_bad_inj <= i_inject;
    end
  end

  // While no command runs, the clock, the chip selects and the output enables must still follow the
  // engine flops. The data have no meaning then, because no output is enabled.
  assign w_idle_diff = (reg_exp[LPARA_PADS_W-1 -: PARA_NUM_CS+32'd1] !=
                        reg_pads[LPARA_PADS_W-1 -: PARA_NUM_CS+32'd1]) |
                       (reg_exp[PARA_IO_W-1:0] != reg_pads[PARA_IO_W-1:0]);

  // In the target role the pads belong to the target engine. Its select reaches this clock domain
  // later than the pads change, so the result waits two cycles before the select decides on it,
  // and it stays masked for the same time after the select has ended.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_idle_mon
    if (!i_rst_n_serial) begin
      reg_idle_en <= 1'b0;
      reg_idle_d1 <= 1'b0;
      reg_idle_d2 <= 1'b0;
      reg_idle_bad <= 1'b0;
      reg_sel_d <= '0;
      reg_inj_idle_d <= '0;
    end else begin
      reg_idle_en <= ~i_busy & ~i_fail;
      reg_idle_d1 <= reg_idle_en & (w_idle_diff ^ i_inject_idle);
      reg_idle_d2 <= reg_idle_d1;
      reg_idle_bad <= reg_idle_d2 & ~i_tgt_sel & ~(|reg_sel_d);
      reg_sel_d <= {reg_sel_d[LPARA_SEL_W-2:0], i_tgt_sel};
      reg_inj_idle_d <= {reg_inj_idle_d[LPARA_INJ_W-2:0], i_inject_idle};
    end
  end

  // Mismatch, and mismatch without an injected error.
  assign o_alarm = reg_bad | reg_idle_bad;
  assign o_fatal = (reg_bad & ~reg_bad_inj) |
                   (reg_idle_bad & ~reg_inj_idle_d[LPARA_INJ_W-1]);

endmodule
