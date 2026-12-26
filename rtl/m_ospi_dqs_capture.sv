/*
 * Project      : OSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-23
 * Description  : Source-synchronous capture of octal DDR read data. The rising edge of the data
 *                strobe takes the first byte of a pair and the falling edge writes both bytes
 *                into a small flop buffer. The write pointer crosses to the controller clock in
 *                Gray code through library synchronizers. The SoC delivers the strobe centred in
 *                the data eye. The buffer has no full flag: the engine never has more SCLK cycles
 *                outstanding than the buffer has entries. Outside a DDR read the strobe domain is
 *                held in reset, so edges of an undriven strobe have no effect. In scan mode both
 *                strobe clocks are i_clk_scan and the reset is i_rst_n_scan.
 */
`timescale 1ns/1ps

module m_ospi_dqs_capture #(
  // Parameter Description: address width of the capture buffer; it holds 2**width byte pairs.
  // Parameter values: 3 through 6; default is 4.
  // Parameter unit: bit
  parameter logic [31:0] PARA_PTR_W = 32'd4,
  localparam logic [31:0] LPARA_DEPTH = 32'd1 << PARA_PTR_W,
  localparam logic [31:0] LPARA_PAIR_W = 32'd16
) (
  // Controller clock and reset
  input  wire                     i_clk_serial,
  input  wire                     i_rst_n_serial,

  // Scan test controls
  input  wire                     i_scan_mode,
  input  wire                     i_clk_scan,
  input  wire                     i_rst_n_scan,

  // Data strobe and data pads
  input  wire                     i_spi_dqs,
  input  wire  [7:0]              i_spi_io_i,

  // Read side in the controller clock domain
  input  wire                     i_cap_en,
  input  wire                     i_pair_pop,
  output logic                    o_pair_avail,
  output logic [LPARA_PAIR_W-1:0] o_pair_data
);

  logic [LPARA_PAIR_W-1:0] reg_pair_data;

  // Strobe-domain clocks and reset.
  logic w_dqs_n;
  logic w_clk_dqs_rise;
  logic w_clk_dqs_fall;
  logic w_rst_n_dqs;

  // Strobe-domain storage and write pointer.
  logic [7:0] reg_rise_byte;
  logic [LPARA_PAIR_W-1:0] reg_mem [LPARA_DEPTH-1:0];
  logic [PARA_PTR_W:0] reg_wr_ptr;
  logic [PARA_PTR_W:0] reg_wr_gray;
  logic [PARA_PTR_W:0] w_wr_ptr_nxt;

  // Controller-domain read pointer.
  logic [PARA_PTR_W:0] reg_rd_ptr;
  logic [PARA_PTR_W:0] reg_rd_gray;
  logic [PARA_PTR_W:0] w_rd_ptr_nxt;
  logic [PARA_PTR_W:0] w_wr_gray_sync;

  // Pointer arithmetic and availability.
  assign w_wr_ptr_nxt = reg_wr_ptr + {{PARA_PTR_W{1'b0}}, 1'b1};
  assign w_rd_ptr_nxt = reg_rd_ptr + {{PARA_PTR_W{1'b0}}, 1'b1};
  assign o_pair_avail = (w_wr_gray_sync != reg_rd_gray);

  // The first byte of a pair arrives with the rising strobe edge. It has no reset: it is used only
  // by the falling edge that follows.
  always_ff @(posedge w_clk_dqs_rise) begin : p_ff_rise_byte
    reg_rise_byte <= i_spi_io_i;
  end

  // The falling edge completes the pair. The buffer has no reset: an entry is read only after the
  // write pointer has passed it.
  always_ff @(posedge w_clk_dqs_fall) begin : p_ff_mem
    reg_mem[reg_wr_ptr[PARA_PTR_W-1:0]] <= {i_spi_io_i, reg_rise_byte};
  end

  // Write pointer in binary and Gray code; the Gray register is the only signal that crosses.
  always_ff @(posedge w_clk_dqs_fall, negedge w_rst_n_dqs) begin : p_ff_wr_ptr
    if (!w_rst_n_dqs) begin
      reg_wr_ptr  <= '0;
      reg_wr_gray <= '0;
    end else begin
      reg_wr_ptr  <= w_wr_ptr_nxt;
      reg_wr_gray <= w_wr_ptr_nxt ^ (w_wr_ptr_nxt >> 1);
    end
  end

  // Read pointer; it returns to zero together with the write pointer between reads.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_rd_ptr
    if (!i_rst_n_serial) begin
      reg_rd_ptr  <= '0;
      reg_rd_gray <= '0;
    end else if (!i_cap_en) begin
      reg_rd_ptr  <= '0;
      reg_rd_gray <= '0;
    end else if (i_pair_pop) begin
      reg_rd_ptr  <= w_rd_ptr_nxt;
      reg_rd_gray <= w_rd_ptr_nxt ^ (w_rd_ptr_nxt >> 1);
    end
  end

  // The popped pair enters the controller clock here and stays until the next pop, so the engine
  // and its lockstep copy use one captured value (HSR-04).
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_pair_data
    if (!i_rst_n_serial)
      reg_pair_data <= '0;
    else if (i_pair_pop)
      reg_pair_data <= reg_mem[reg_rd_ptr[PARA_PTR_W-1:0]];
  end

  m_ospi_sync_bus #(
    .PARA_SYNC_W (PARA_PTR_W + 32'd1)
  ) u_wr_ptr_sync (
    .i_clk_dst   (i_clk_serial),
    .i_rst_n_dst (i_rst_n_serial),
    .i_data_src  (reg_wr_gray),
    .o_data_dst  (w_wr_gray_sync)
  );

  // Strobe clocks: true and inverted strobe, each followed by the scan clock mux.
  VLSIT_CELL_CKINV u_dont_touch_dqs_inv (
    .I  (i_spi_dqs),
    .ZN (w_dqs_n)
  );

  VLSIT_CELL_CKMUX2 u_dont_touch_scan_dqs_rise (
    .I0 (i_spi_dqs),
    .I1 (i_clk_scan),
    .S  (i_scan_mode),
    .Z  (w_clk_dqs_rise)
  );

  VLSIT_CELL_CKMUX2 u_dont_touch_scan_dqs_fall (
    .I0 (w_dqs_n),
    .I1 (i_clk_scan),
    .S  (i_scan_mode),
    .Z  (w_clk_dqs_fall)
  );

  // The capture enable is a flop that changes only while the strobe is quiet, so its release needs
  // no synchronizer in the strobe domain.
  VLSIT_CELL_MUX2 u_dont_touch_scan_dqs_rst (
    .I0 (i_cap_en),
    .I1 (i_rst_n_scan),
    .S  (i_scan_mode),
    .Z  (w_rst_n_dqs)
  );

  // Registered pair.
  assign o_pair_data = reg_pair_data;

endmodule
