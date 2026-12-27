/*
 * Project      : OSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-26
 * Description  : Second capture of the read data (SM-13): a second pad sampler for single data rate
 *                and a second strobe capture for double data rate. This is not a lockstep. The
 *                words are compared in i_clk_serial after both captures hold them.
 */
`timescale 1ns/1ps

module m_ospi_capture_dup #(
  // Parameter Description: serial interface type; the strobe capture exists only for the value 2.
  // Parameter values: 0 SPI, 1 QSPI, 2 OSPI; default is 2.
  // Parameter unit: none
  parameter logic [31:0] PARA_SPI_MODE = 32'd2,
  localparam logic [31:0] LPARA_MODE_OSPI = 32'd2
) (
  // Controller clock and reset
  input  wire         i_clk_serial,
  input  wire         i_rst_n_serial,

  // Scan test controls
  input  wire         i_scan_mode,
  input  wire         i_clk_scan,
  input  wire         i_rst_n_scan,

  // Data strobe and data pads
  input  wire         i_spi_dqs,
  input  wire  [7:0]  i_spi_io_i,

  // Engine controls {clear, sample, lanes, LSB first} and {capture enable, pair pop}
  input  wire  [6:0]  i_smp_ctl,
  input  wire  [1:0]  i_cap_ctl,

  // Values of the first capture
  input  wire  [31:0] i_rx_acc,
  input  wire  [15:0] i_pair_data,

  // Start of a command, its owner, and self-test
  input  wire         i_cmd_valid,
  input  wire         i_cmd_ready,
  input  wire         i_owner_xip,
  input  wire         i_inject,

  // Result: mismatch; first real mismatch of an indirect command; data are bad until the next one
  output logic        o_alarm,
  output logic        o_ind_first,
  output logic        o_poison
);

  logic reg_alarm;

  logic [31:0] w_dup_acc;
  logic w_sdr_bad;
  logic w_ddr_bad;
  logic w_ddr_cmp;
  logic w_bad;
  logic reg_sampled;
  logic reg_poison;

  m_ospi_sdr_sampler u_sdr_sampler_dup (
    .i_clk_serial   (i_clk_serial),
    .i_rst_n_serial (i_rst_n_serial),
    .i_clr          (i_smp_ctl[6]),
    .i_sample       (i_smp_ctl[5]),
    .i_lanes        (i_smp_ctl[4:1]),
    .i_lsb_first    (i_smp_ctl[0]),
    .i_spi_io_i     (i_spi_io_i),
    .o_rx_acc       (w_dup_acc)
  );

  // Both samplers work in the same cycle, so their values are compared in every cycle.
  assign w_sdr_bad = (w_dup_acc != i_rx_acc);

  generate
    if (PARA_SPI_MODE == LPARA_MODE_OSPI) begin : gen_ddr
      logic w_dup_avail;
      logic w_dup_pop;
      logic [15:0] w_dup_data;
      logic reg_dup_valid;
      logic reg_main_valid;
      logic [1:0] reg_wait;

      // The second capture releases a pair as soon as its place is free; the pointers of the two
      // captures cross on their own, so the pairs may arrive one or two cycles apart.
      assign w_dup_pop = i_cap_ctl[1] & w_dup_avail & ~reg_dup_valid;

      m_ospi_dqs_capture u_dqs_capture_dup (
        .i_clk_serial   (i_clk_serial),
        .i_rst_n_serial (i_rst_n_serial),
        .i_scan_mode    (i_scan_mode),
        .i_clk_scan     (i_clk_scan),
        .i_rst_n_scan   (i_rst_n_scan),
        .i_spi_dqs      (i_spi_dqs),
        .i_spi_io_i     (i_spi_io_i),
        .i_cap_en       (i_cap_ctl[1]),
        .i_pair_pop     (w_dup_pop),
        .o_pair_avail   (w_dup_avail),
        .o_pair_data    (w_dup_data)
      );

      // Pairs that wait for their partner.
      always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_pair_wait
        if (!i_rst_n_serial) begin
          reg_dup_valid <= 1'b0;
          reg_main_valid <= 1'b0;
          reg_wait <= 2'b00;
        end else begin
          if (w_dup_pop)
            reg_dup_valid <= 1'b1;
          else if (w_ddr_cmp || !i_cap_ctl[1])
            reg_dup_valid <= 1'b0;
          if (i_cap_ctl[0])
            reg_main_valid <= 1'b1;
          else if (w_ddr_cmp || !i_cap_ctl[1])
            reg_main_valid <= 1'b0;
          if (!reg_main_valid || w_ddr_cmp || i_cap_ctl[0])
            reg_wait <= 2'b00;
          else
            reg_wait <= {reg_wait[0], 1'b1};
        end
      end

      // Compare when both are valid. The partner comes at most one cycle late, so a pair of the
      // first capture that still has none two cycles later, or when the next one comes, is an
      // error.
      assign w_ddr_cmp = reg_main_valid & reg_dup_valid;
      assign w_ddr_bad = (w_ddr_cmp & (w_dup_data != i_pair_data)) |
                         (reg_main_valid & ~reg_dup_valid & (i_cap_ctl[0] | reg_wait[1]));
    end else begin : gen_sdr
      // No strobe capture in this build.
      assign w_ddr_cmp = 1'b0;
      assign w_ddr_bad = 1'b0;
    end
  endgenerate

  // Mismatch of either capture.
  assign w_bad = w_sdr_bad | w_ddr_bad;

  // An injected error acts when data arrive. It raises the alarm but does not mark the data.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_result
    if (!i_rst_n_serial) begin
      reg_sampled <= 1'b0;
      reg_poison <= 1'b0;
      reg_alarm <= 1'b0;
    end else begin
      reg_sampled <= i_smp_ctl[5];
      reg_alarm <= w_bad | (i_inject & (reg_sampled | w_ddr_cmp));
      if (w_bad)
        reg_poison <= 1'b1;
      else if (i_cmd_valid && i_cmd_ready)
        reg_poison <= 1'b0;
    end
  end

  // First mismatch of an indirect command, and the mark of unreliable data.
  assign o_ind_first = w_bad & ~reg_poison & ~i_owner_xip;
  assign o_poison = reg_poison | w_bad;

  // Registered alarm.
  assign o_alarm = reg_alarm;

endmodule
