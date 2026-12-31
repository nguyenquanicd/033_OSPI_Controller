/*
 * Project      : OSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-26
 * Description  : Error injection controls (SM-12, HSR-16). Software writes the key and then selects
 *                one checker while the IP is idle. The selected checker sees one error at its next
 *                check and the request ends when its alarm arrives. The error changes the check
 *                only. A second key selects the second check behind the same alarm bit.
 */
`timescale 1ns/1ps

module m_ospi_err_inj #(
  // Parameter Description: number of checkers in the serial domain.
  // Parameter values: 1 or greater; default is 7.
  // Parameter unit: count
  parameter logic [31:0] PARA_SER_W = 32'd7,
  // Parameter Description: number of checkers in the AXI domain.
  // Parameter values: 1 or greater; default is 5.
  // Parameter unit: count
  parameter logic [31:0] PARA_AXI_W = 32'd5,
  // Parameter Description: number of checkers in the APB domain.
  // Parameter values: 1 or greater; default is 6.
  // Parameter unit: count
  parameter logic [31:0] PARA_APB_W = 32'd6,
  // Parameter Description: checkers that the build contains, ordered {APB, AXI, serial}.
  // Parameter values: one bit for each checker, 1 when it exists; default is all ones.
  // Parameter unit: none
  parameter logic [31:0] PARA_PRESENT = 32'hFFFF_FFFF,
  // Parameter Description: second checks behind the alarm bits of the FIFO words (SM-04), the pads
  //                        (SM-14), the APB lockstep (SM-10B) and the registers (SM-09).
  // Parameter values: 0 without, 1 with; default is 0.
  // Parameter unit: none
  parameter logic [31:0] PARA_SECOND = 32'd0,
  localparam logic [31:0] LPARA_ALL_W = PARA_SER_W + PARA_AXI_W + PARA_APB_W,
  localparam logic [31:0] LPARA_KEY = 32'h0000_A55C,
  localparam logic [31:0] LPARA_KEY_SECOND = 32'h0000_5AA3,
  localparam logic [31:0] LPARA_SECOND_SER_W = 32'd2,
  localparam logic [31:0] LPARA_PAD_POS = PARA_SER_W - 32'd1,
  localparam logic [31:0] LPARA_AXI_POS = PARA_SER_W,
  localparam logic [31:0] LPARA_APB_POS = PARA_SER_W + PARA_AXI_W,
  localparam logic [31:0] LPARA_EVT_POS = LPARA_APB_POS + 32'd2,
  localparam logic [31:0] LPARA_CSR_POS = LPARA_APB_POS + 32'd4,
  localparam logic [31:0] LPARA_SECOND_MSK = 32'd1 | (32'd1 << LPARA_PAD_POS) |
                                             (32'd1 << LPARA_AXI_POS) | (32'd1 << LPARA_APB_POS) |
                                             (32'd1 << LPARA_EVT_POS) | (32'd1 << LPARA_CSR_POS)
) (
  // Clocks and synchronized resets
  input  wire                    i_clk_apb,
  input  wire                    i_rst_n_apb,
  input  wire                    i_clk_axi,
  input  wire                    i_rst_n_axi,
  input  wire                    i_clk_serial,
  input  wire                    i_rst_n_serial,

  // Register fields; selects are ordered {APB, AXI, serial}
  input  wire  [15:0]            i_key,
  input  wire  [LPARA_ALL_W-1:0] i_sel,
  input  wire                    i_busy,
  output logic                   o_clr,
  output logic                   o_armed,
  output logic                   o_refused,

  // Alarms in the APB domain end the request; alarms in the own domain end the error
  input  wire  [LPARA_ALL_W-1:0] i_set,
  input  wire  [PARA_SER_W-1:0]  i_alarm_serial,
  input  wire  [PARA_AXI_W-1:0]  i_alarm_axi,
  input  wire  [PARA_APB_W-1:0]  i_alarm_apb,

  // Error request to each checker
  output logic [PARA_SER_W-1:0]  o_inj_serial,
  output logic [PARA_AXI_W-1:0]  o_inj_axi,
  output logic [PARA_APB_W-1:0]  o_inj_apb,

  // Error requests to the second checks: {pads, FIFO pointers} in the serial domain, FIFO pointers
  // in the AXI domain, {register read, event crossing, FIFO pointers} in the APB domain
  output logic [1:0]             o_inj2_serial,
  output logic                   o_inj2_axi,
  output logic [2:0]             o_inj2_apb
);

  logic [LPARA_ALL_W-1:0] reg_arm;
  logic reg_refused;
  logic w_req;
  logic w_one_hot;
  logic w_exists;
  logic w_free;
  logic w_accept;
  logic w_accept2;
  logic w_arm2;
  logic [PARA_SER_W-1:0] w_arm_serial;
  logic [PARA_AXI_W-1:0] w_arm_axi;
  logic [PARA_SER_W-1:0] reg_fired_serial;
  logic [PARA_AXI_W-1:0] reg_fired_axi;
  logic [PARA_APB_W-1:0] reg_fired_apb;

  // Exactly one selected checker.
  always_comb begin : p_com_one_hot
    w_one_hot = 1'b0;
    for (int idx = 0; idx < LPARA_ALL_W; idx++)
      w_one_hot = w_one_hot | (i_sel == ({{(LPARA_ALL_W-32'd1){1'b0}}, 1'b1} << idx));
  end

  // A request needs the key, one selected checker that exists, an idle IP and no pending request.
  assign w_req = |i_sel;
  assign w_exists = ((i_sel & ~PARA_PRESENT[LPARA_ALL_W-1:0]) == '0);
  assign w_free = w_req & w_one_hot & ~i_busy & ~o_armed;
  assign w_accept = w_free & (i_key == LPARA_KEY[15:0]) & w_exists;

  // State for the register block.
  assign o_clr = w_req;
  assign o_armed = (|reg_arm) | w_arm2;
  assign o_refused = reg_refused;

  // Pending request; a second request cancels it.
  always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_arm
    if (!i_rst_n_apb) begin
      reg_arm <= '0;
      reg_refused <= 1'b0;
      reg_fired_apb <= '0;
    end else begin
      if (w_accept)
        reg_arm <= i_sel;
      else if (w_req || ((reg_arm & i_set) != '0))
        reg_arm <= '0;
      if (w_req)
        reg_refused <= ~(w_accept | w_accept2);
      reg_fired_apb <= reg_arm[PARA_SER_W+PARA_AXI_W +: PARA_APB_W] & (reg_fired_apb | i_alarm_apb);
    end
  end

  m_ospi_sync_bus #(.PARA_SYNC_W (PARA_SER_W)) u_arm_serial_sync (
    .i_clk_dst   (i_clk_serial),
    .i_rst_n_dst (i_rst_n_serial),
    .i_data_src  (reg_arm[0 +: PARA_SER_W]),
    .o_data_dst  (w_arm_serial)
  );

  m_ospi_sync_bus #(.PARA_SYNC_W (PARA_AXI_W)) u_arm_axi_sync (
    .i_clk_dst   (i_clk_axi),
    .i_rst_n_dst (i_rst_n_axi),
    .i_data_src  (reg_arm[PARA_SER_W +: PARA_AXI_W]),
    .o_data_dst  (w_arm_axi)
  );

  // The error stops in its own domain as soon as the checker has reported it.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_fired_serial
    if (!i_rst_n_serial)
      reg_fired_serial <= '0;
    else
      reg_fired_serial <= w_arm_serial & (reg_fired_serial | i_alarm_serial);
  end

  // The same for the AXI domain.
  always_ff @(posedge i_clk_axi, negedge i_rst_n_axi) begin : p_ff_fired_axi
    if (!i_rst_n_axi)
      reg_fired_axi <= '0;
    else
      reg_fired_axi <= w_arm_axi & (reg_fired_axi | i_alarm_axi);
  end

  // Error requests to the checkers, until the alarm.
  assign o_inj_serial = w_arm_serial & ~reg_fired_serial;
  assign o_inj_axi = w_arm_axi & ~reg_fired_axi;
  assign o_inj_apb = reg_arm[PARA_SER_W+PARA_AXI_W +: PARA_APB_W] & ~reg_fired_apb;

  // Requests to the second checks, with the same rules and the second key.
  generate
    if (PARA_SECOND == 32'd1) begin : gen_second
      logic [2:0] w_sel2_apb;
      logic [2:0] w_set2_apb;
      logic [2:0] w_alarm2_apb;
      logic [1:0] reg_arm2_serial;
      logic reg_arm2_axi;
      logic [2:0] reg_arm2_apb;
      logic w_done2;
      logic [1:0] w_arm2_serial;
      logic w_arm2_axi;
      logic [1:0] reg_fired2_serial;
      logic reg_fired2_axi;
      logic [2:0] reg_fired2_apb;

      // Selects, end of request and alarms of the checkers with a second check in the APB domain.
      assign w_sel2_apb = {i_sel[LPARA_CSR_POS], i_sel[LPARA_EVT_POS], i_sel[LPARA_APB_POS]};
      assign w_set2_apb = {i_set[LPARA_CSR_POS], i_set[LPARA_EVT_POS], i_set[LPARA_APB_POS]};
      assign w_alarm2_apb = {i_alarm_apb[4], i_alarm_apb[2], i_alarm_apb[0]};

      // The selected checker needs a second check.
      assign w_accept2 = w_free & (i_key == LPARA_KEY_SECOND[15:0]) &
                         ((i_sel & ~LPARA_SECOND_MSK[LPARA_ALL_W-1:0]) == '0);

      // The alarm of the selected bit ends the request.
      assign w_done2 = (reg_arm2_serial[0] & i_set[0]) | (reg_arm2_serial[1] & i_set[LPARA_PAD_POS]) |
                       (reg_arm2_axi & i_set[LPARA_AXI_POS]) | (|(reg_arm2_apb & w_set2_apb));

      // A request to a second check is pending.
      assign w_arm2 = (|reg_arm2_serial) | reg_arm2_axi | (|reg_arm2_apb);

      // Pending request, and the end of the error in the APB domain.
      always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_arm2
        if (!i_rst_n_apb) begin
          reg_arm2_serial <= '0;
          reg_arm2_axi <= 1'b0;
          reg_arm2_apb <= '0;
          reg_fired2_apb <= '0;
        end else begin
          if (w_accept2) begin
            reg_arm2_serial <= {i_sel[LPARA_PAD_POS], i_sel[0]};
            reg_arm2_axi <= i_sel[LPARA_AXI_POS];
            reg_arm2_apb <= w_sel2_apb;
          end else if (w_req || w_done2) begin
            reg_arm2_serial <= '0;
            reg_arm2_axi <= 1'b0;
            reg_arm2_apb <= '0;
          end
          reg_fired2_apb <= reg_arm2_apb & (reg_fired2_apb | w_alarm2_apb);
        end
      end

      m_ospi_sync_bus #(.PARA_SYNC_W (LPARA_SECOND_SER_W)) u_arm2_serial_sync (
        .i_clk_dst   (i_clk_serial),
        .i_rst_n_dst (i_rst_n_serial),
        .i_data_src  (reg_arm2_serial),
        .o_data_dst  (w_arm2_serial)
      );

      m_ospi_sync_bus #(.PARA_SYNC_W (32'd1)) u_arm2_axi_sync (
        .i_clk_dst   (i_clk_axi),
        .i_rst_n_dst (i_rst_n_axi),
        .i_data_src  (reg_arm2_axi),
        .o_data_dst  (w_arm2_axi)
      );

      // End of the error in the serial domain.
      always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_fired2_serial
        if (!i_rst_n_serial)
          reg_fired2_serial <= '0;
        else
          reg_fired2_serial <= w_arm2_serial &
                               (reg_fired2_serial | {i_alarm_serial[LPARA_PAD_POS], i_alarm_serial[0]});
      end

      // End of the error in the AXI domain.
      always_ff @(posedge i_clk_axi, negedge i_rst_n_axi) begin : p_ff_fired2_axi
        if (!i_rst_n_axi)
          reg_fired2_axi <= 1'b0;
        else
          reg_fired2_axi <= w_arm2_axi & (reg_fired2_axi | i_alarm_axi[0]);
      end

      // Error requests to the second checks, until the alarm.
      assign o_inj2_serial = w_arm2_serial & ~reg_fired2_serial;
      assign o_inj2_axi = w_arm2_axi & ~reg_fired2_axi;
      assign o_inj2_apb = reg_arm2_apb & ~reg_fired2_apb;
    end else begin : gen_no_second
      // The build has no second checks, so the second key is a wrong key.
      assign w_accept2 = 1'b0;
      assign w_arm2 = 1'b0;
      assign o_inj2_serial = 2'd0;
      assign o_inj2_axi = 1'b0;
      assign o_inj2_apb = 3'd0;
    end
  endgenerate

endmodule
