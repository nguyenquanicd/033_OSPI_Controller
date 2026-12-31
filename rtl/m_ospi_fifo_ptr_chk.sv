/*
 * Project      : OSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-31
 * Description  : Second pointer of one side of an asynchronous FIFO (SM-04). It counts the accepted
 *                accesses again and compares the pointer, the stop flag (full or empty) and the
 *                occupancy flag of this side. Everything is in one clock domain; the pointer of the
 *                other side comes from a synchronizer outside of this module.
 */
`timescale 1ns/1ps

module m_ospi_fifo_ptr_chk #(
  // Parameter Description: width of the Gray pointers, one bit more than the entry address.
  // Parameter values: 2 or greater; default is 5.
  // Parameter unit: bit
  parameter logic [31:0] PARA_PTR_W = 32'd5,
  // Parameter Description: side of the FIFO on which the instance works.
  // Parameter values: 0 write side, the stop flag is full; 1 read side, it is empty; default is 0.
  // Parameter unit: none
  parameter logic [31:0] PARA_RD_SIDE = 32'd0,
  // Parameter Description: occupancy threshold of the write side.
  // Parameter values: 1 (not empty) through the FIFO depth; default is 1.
  // Parameter unit: count
  parameter logic [31:0] PARA_WR_THR = 32'd1,
  localparam logic [31:0] LPARA_HIST_W = 32'd3,
  localparam logic [31:0] LPARA_TURN_MSK = 32'd3 << (PARA_PTR_W - 32'd2)
) (
  // Clock and reset of this side
  input  wire                   i_clk_dom,
  input  wire                   i_rst_n_dom,

  // Access of this side; the FIFO ignores it while i_stop (full or empty) is 1
  input  wire                   i_access,
  input  wire                   i_stop,

  // Pointer and occupancy flag of the FIFO, and the synchronized pointer of the other side
  input  wire  [PARA_PTR_W-1:0] i_own_gray,
  input  wire  [PARA_PTR_W-1:0] i_other_gray,
  input  wire                   i_level_flag,

  // Self-test, and the registered result
  input  wire                   i_inject,
  output logic                  o_bad
);

  logic [PARA_PTR_W-1:0] reg_bin;
  logic [PARA_PTR_W-1:0] reg_gray;
  logic [PARA_PTR_W-1:0] w_bin_nxt;
  logic [PARA_PTR_W-1:0] w_turn_gray;
  logic [LPARA_HIST_W-1:0] reg_stop_hist;
  logic reg_inject;
  logic w_inj_edge;
  logic w_turn;
  logic w_exp_stop;
  logic w_exp_level;
  logic w_ptr_diff;
  logic w_stop_diff;
  logic w_stop_bad;
  logic w_level_diff;
  logic reg_bad;

  // Second binary and Gray pointer of this side.
  assign w_bin_nxt = reg_bin + {{(PARA_PTR_W-32'd1){1'b0}}, i_access & ~i_stop};

  // Registers of the second pointer.
  always_ff @(posedge i_clk_dom, negedge i_rst_n_dom) begin : p_ff_ptr
    if (!i_rst_n_dom) begin
      reg_bin <= '0;
      reg_gray <= '0;
    end else begin
      reg_bin <= w_bin_nxt;
      reg_gray <= w_bin_nxt ^ (w_bin_nxt >> 1);
    end
  end

  // Pointers one full turn apart differ in the two upper Gray bits only.
  assign w_turn_gray = reg_gray ^ LPARA_TURN_MSK[PARA_PTR_W-1:0];
  assign w_turn = (w_turn_gray == i_other_gray);

  generate
    if (PARA_RD_SIDE == 32'd1) begin : gen_rd_side
      // Empty, and the read-side full flag.
      assign w_exp_stop = (reg_gray == i_other_gray);
      assign w_exp_level = w_turn;
    end else begin : gen_wr_side
      // Full.
      assign w_exp_stop = w_turn;

      if (PARA_WR_THR > 32'd1) begin : gen_level
        logic [PARA_PTR_W-1:0] w_thr;
        logic [PARA_PTR_W-1:0] w_own_bin;
        logic [PARA_PTR_W-1:0] w_other_bin;
        logic [PARA_PTR_W-1:0] reg_own_bin;
        logic [PARA_PTR_W-1:0] reg_other_bin;
        logic [PARA_PTR_W-1:0] reg_level;
        logic reg_thr;

        // Level at which the threshold flag rises.
        assign w_thr = PARA_WR_THR[PARA_PTR_W-1:0];

        // Gray to binary conversion of both pointers.
        always_comb begin : p_com_level
          w_own_bin = '0;
          w_other_bin = '0;
          for (int idx = 0; idx < PARA_PTR_W; idx++) begin
            w_own_bin[idx] = ^(reg_gray >> idx);
            w_other_bin[idx] = ^(i_other_gray >> idx);
          end
        end

        // Same steps as in the FIFO, so the two flags are equal in every cycle.
        always_ff @(posedge i_clk_dom, negedge i_rst_n_dom) begin : p_ff_level
          if (!i_rst_n_dom) begin
            reg_own_bin <= '0;
            reg_other_bin <= '0;
            reg_level <= '0;
            reg_thr <= 1'b0;
          end else begin
            reg_own_bin <= w_own_bin;
            reg_other_bin <= w_other_bin;
            reg_level <= reg_own_bin - reg_other_bin;
            reg_thr <= (reg_level >= w_thr);
          end
        end

        // Registered threshold flag.
        assign w_exp_level = reg_thr;
      end else begin : gen_not_empty
        // Not empty.
        assign w_exp_level = (reg_gray != i_other_gray);
      end
    end
  endgenerate

  // The pointer and the occupancy flag come from the same flops as their copies, so each difference
  // is an error. The injected error changes all three compares.
  assign w_ptr_diff = (reg_gray != i_own_gray) ^ i_inject;
  assign w_level_diff = (w_exp_level != i_level_flag) ^ i_inject;

  // The FIFO makes its stop flag from its own synchronizer. The two synchronizers can differ by one
  // cycle, so only a difference that stays for four cycles is an error. A user that accesses the
  // FIFO in at most every second cycle cannot prolong a difference that comes from the crossing.
  assign w_stop_diff = (w_exp_stop != i_stop) ^ i_inject;
  assign w_stop_bad = w_stop_diff & (&reg_stop_hist) & ~w_inj_edge;

  // The history starts again when an injection begins or ends, so injected and real differences do
  // not add up.
  assign w_inj_edge = reg_inject ^ i_inject;

  // An injected error must be seen by all three compares.
  always_ff @(posedge i_clk_dom, negedge i_rst_n_dom) begin : p_ff_result
    if (!i_rst_n_dom) begin
      reg_inject <= 1'b0;
      reg_stop_hist <= '0;
      reg_bad <= 1'b0;
    end else begin
      reg_inject <= i_inject;
      reg_stop_hist <= w_inj_edge ? '0 : {reg_stop_hist[LPARA_HIST_W-2:0], w_stop_diff};
      reg_bad <= i_inject ? (w_ptr_diff & w_level_diff & w_stop_bad) :
                            (w_ptr_diff | w_level_diff | w_stop_bad);
    end
  end

  // Registered result.
  assign o_bad = reg_bad;

endmodule
