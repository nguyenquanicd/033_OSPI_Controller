/*
 * Project      : OSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-29
 * Description  : Compares the event pulses of two independent crossings into one clock domain
 *                (SM-10B). The crossings can differ by some cycles and can merge close pulses in a
 *                different way, so the check asks only that each pulse has a partner near to it.
 *                Everything is in one clock domain; the synchronizers are outside.
 */
`timescale 1ns/1ps

module m_ospi_event_chk #(
  // Parameter Description: number of event bits.
  // Parameter values: 1 or greater; default is 3.
  // Parameter unit: bit
  parameter logic [31:0] PARA_EVENT_W = 32'd3,
  // Parameter Description: width of the slot counter; a slot has 2^PARA_SLOT_W clock cycles.
  // Parameter values: 4 through 16; default is 8.
  // Parameter unit: bit
  parameter logic [31:0] PARA_SLOT_W = 32'd8
) (
  // Clock and reset of the domain
  input  wire                     i_clk_dom,
  input  wire                     i_rst_n_dom,

  // Event pulses of the functional crossing and of the second crossing
  input  wire  [PARA_EVENT_W-1:0] i_event_main,
  input  wire  [PARA_EVENT_W-1:0] i_event_dup,

  // Self-test
  input  wire                     i_inject,

  // An event of one crossing has no partner in the other one
  output logic                    o_alarm
);

  logic [PARA_SLOT_W-1:0] reg_slot;
  logic w_slot_end;
  logic [PARA_EVENT_W-1:0] reg_main_now;
  logic [PARA_EVENT_W-1:0] reg_main_d1;
  logic [PARA_EVENT_W-1:0] reg_main_d2;
  logic [PARA_EVENT_W-1:0] reg_dup_now;
  logic [PARA_EVENT_W-1:0] reg_dup_d1;
  logic [PARA_EVENT_W-1:0] reg_dup_d2;
  logic [PARA_EVENT_W-1:0] w_main_any;
  logic [PARA_EVENT_W-1:0] w_dup_any;
  logic [PARA_EVENT_W-1:0] w_dup_lone;
  logic w_lone;
  logic reg_alarm;

  // End of a time slot.
  assign w_slot_end = &reg_slot;

  // Events seen in the running slot and in the two slots before it.
  always_ff @(posedge i_clk_dom, negedge i_rst_n_dom) begin : p_ff_slots
    if (!i_rst_n_dom) begin
      reg_slot <= '0;
      reg_main_now <= '0;
      reg_main_d1 <= '0;
      reg_main_d2 <= '0;
      reg_dup_now <= '0;
      reg_dup_d1 <= '0;
      reg_dup_d2 <= '0;
    end else begin
      reg_slot <= reg_slot + {{(PARA_SLOT_W-32'd1){1'b0}}, 1'b1};
      if (w_slot_end) begin
        reg_main_now <= i_event_main;
        reg_main_d1 <= reg_main_now;
        reg_main_d2 <= reg_main_d1;
        reg_dup_now <= i_event_dup;
        reg_dup_d1 <= reg_dup_now;
        reg_dup_d2 <= reg_dup_d1;
      end else begin
        reg_main_now <= reg_main_now | i_event_main;
        reg_dup_now <= reg_dup_now | i_event_dup;
      end
    end
  end

  // Any event in the three slots.
  assign w_main_any = reg_main_now | reg_main_d1 | reg_main_d2;
  assign w_dup_any = reg_dup_now | reg_dup_d1 | reg_dup_d2;

  // An event of the middle slot needs a partner in that slot or in a slot beside it. The injected
  // error adds an event of every kind to the second crossing at the compare, so nothing of it stays
  // in the slots, and every event bit must report it.
  assign w_dup_lone = (reg_dup_d1 | {PARA_EVENT_W{i_inject}}) & ~w_main_any;
  assign w_lone = i_inject ? (&w_dup_lone) : ((|(reg_main_d1 & ~w_dup_any)) | (|w_dup_lone));

  // Registered alarm at the end of a slot.
  always_ff @(posedge i_clk_dom, negedge i_rst_n_dom) begin : p_ff_alarm
    if (!i_rst_n_dom)
      reg_alarm <= 1'b0;
    else
      reg_alarm <= w_slot_end & w_lone;
  end

  // Registered result.
  assign o_alarm = reg_alarm;

endmodule
