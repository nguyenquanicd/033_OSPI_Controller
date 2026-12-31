/*
 * Project      : OSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-26
 * Description  : Protection of the writable registers. It follows the register write bus and keeps,
 *                for each register, one parity bit per byte (SM-08) or an inverted copy (SM-09),
 *                and compares it with the register outputs in every cycle. The data come from the
 *                bus and not from the register block, so the access flops of that block are covered
 *                too. With PARA_RD_CHECK it also builds the read data, the ready and the error
 *                response a second time and compares them, and it keeps a copy of the start bit and
 *                of the interrupt causes, which hardware changes as well.
 */
`timescale 1ns/1ps

module m_ospi_csr_guard #(
  // Parameter Description: kind of protection.
  // Parameter values: 0 parity per byte, 1 inverted copy; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_COPY = 32'd1,
  // Parameter Description: check of the read data, of the response and of the event bits.
  // Parameter values: 0 no check, 1 check; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_RD_CHECK = 32'd1,
  localparam logic [31:0] LPARA_REGS = 32'd14,
  localparam logic [31:0] LPARA_REG_W = 32'd32,
  localparam logic [31:0] LPARA_BYTE_W = 32'd8,
  localparam logic [31:0] LPARA_BITS = LPARA_REGS * LPARA_REG_W,
  localparam logic [31:0] LPARA_STS_REGS = 32'd10,
  localparam logic [31:0] LPARA_STS_BITS = LPARA_STS_REGS * LPARA_REG_W,
  localparam logic [31:0] LPARA_RD_REGS = LPARA_REGS + LPARA_STS_REGS,
  localparam logic [31:0] LPARA_CMD_POS = 32'd4,
  localparam logic [31:0] LPARA_START_BIT = 32'd31,
  localparam logic [31:0] LPARA_IRQ_RAW_POS = 32'd1,
  localparam logic [31:0] LPARA_IRQ_W = 32'd4,
  localparam logic [31:0] LPARA_CMD_ADDR = 32'h0000_0014,
  localparam logic [31:0] LPARA_IRQ_RAW_ADDR = 32'h0000_0024
) (
  // APB clock and reset
  input  wire                       i_clk_apb,
  input  wire                       i_rst_n_apb,

  // Register write bus behind the address decode
  input  wire                       i_psel,
  input  wire                       i_penable,
  input  wire                       i_pwrite,
  input  wire  [15:0]               i_paddr,
  input  wire  [31:0]               i_pwdata,
  input  wire  [3:0]                i_pstrb,
  input  wire                       i_pready,
  input  wire                       i_pslverr,
  input  wire  [31:0]               i_prdata,

  // Register outputs in the order of LPARA_OFFSET; bits outside LPARA_MASK are 0
  input  wire  [LPARA_BITS-1:0]     i_regs,

  // Read values of the other registers in the order of w_sts_offset, and the start bit of cmd
  input  wire  [LPARA_STS_BITS-1:0] i_sts_regs,
  input  wire                       i_cmd_start,

  // Hardware updates of the start bit and of the interrupt causes
  input  wire                       i_start_we,
  input  wire                       i_start_data,
  input  wire  [LPARA_IRQ_W-1:0]    i_irq_set,

  // Self-test: invert one compared bit
  input  wire                       i_inject,
  input  wire                       i_inject_rd,

  // Result: every mismatch, and a mismatch that was not injected
  output logic                      o_alarm,
  output logic                      o_fatal
);

  logic [LPARA_REGS-1:0][LPARA_BYTE_W-1:0] w_offset;
  logic [LPARA_REGS-1:0][LPARA_REG_W-1:0] w_wr_mask;
  logic [LPARA_REGS-1:0][LPARA_REG_W-1:0] w_rst_all;
  logic w_wr;
  logic [LPARA_REGS-1:0] w_sel;
  logic [LPARA_REGS-1:0] w_bad;
  logic [LPARA_REGS-1:0] reg_bad;
  logic w_rd_bad;
  logic reg_rd_bad;
  logic reg_bad_inj;
  logic w_rd_inj;

  // Constants from the register workbook: offset, writable bits and reset value. The start bit of
  // cmd is left out because hardware clears it.
  assign w_offset = {
    8'h5C,  // wdt_apb
    8'h58,  // wdt_axi
    8'h3C,  // opext
    8'h34,  // cs_cfg
    8'h2C,  // irq_inj
    8'h28,  // irq_en
    8'h1C,  // len
    8'h18,  // addr
    8'h14,  // cmd
    8'h10,  // xip_mode
    8'h0C,  // xip_cfg
    8'h08,  // frame
    8'h04,  // clkdiv
    8'h00   // ctrl
  };

  // Writable bits.
  assign w_wr_mask = {
    32'h00FF_FFFF,  // wdt_apb
    32'h00FF_FFFF,  // wdt_axi
    32'h01FF_01FF,  // opext
    32'h0FFF_FFFF,  // cs_cfg
    32'h0000_000F,  // irq_inj
    32'h0000_000F,  // irq_en
    32'h0000_FFFF,  // len
    32'hFFFF_FFFF,  // addr
    32'h00FF_FFFF,  // cmd
    32'h0000_1FFF,  // xip_mode
    32'h7FFF_FF01,  // xip_cfg
    32'h0000_003F,  // frame
    32'h0000_FFFF,  // clkdiv
    32'h0000_001F   // ctrl
  };

  // Reset values.
  assign w_rst_all = {
    32'h0007_A120,  // wdt_apb
    32'h000F_4240,  // wdt_axi
    32'h0000_0000,  // opext
    32'h0000_0000,  // cs_cfg
    32'h0000_0000,  // irq_inj
    32'h0000_0000,  // irq_en
    32'h0000_0000,  // len
    32'h0000_0000,  // addr
    32'h0000_0000,  // cmd
    32'h0000_0000,  // xip_mode
    32'h0000_0300,  // xip_cfg
    32'h0000_0007,  // frame
    32'h0000_FFFF,  // clkdiv
    32'h0000_0000   // ctrl
  };

  // An accepted write. The register already has the new value in this cycle and the guard gets it
  // at the end of it, so the compare of this register pauses for this one cycle.
  assign w_wr = i_psel & i_penable & i_pwrite & i_pready & ~i_pslverr;

  generate
    for (genvar gen_reg = 0; gen_reg < LPARA_REGS; gen_reg++) begin : gen_guard
      logic [31:0] w_mask;
      logic [31:0] w_rst_val;

      // Writable bits and reset value of this register; both are constants.
      assign w_mask = w_wr_mask[gen_reg];
      assign w_rst_val = w_rst_all[gen_reg];

      // Write to this register.
      assign w_sel[gen_reg] = w_wr & (i_paddr == {8'h00, w_offset[gen_reg]});

      if (PARA_COPY == 32'd1) begin : gen_copy
        logic [31:0] reg_copy_n;

        // Inverted copy of the register.
        always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_copy
          if (!i_rst_n_apb)
            reg_copy_n <= ~w_rst_val;
          else if (w_sel[gen_reg])
            reg_copy_n <= ~(i_pwdata & w_mask);
        end

        // Compare the register with its copy.
        assign w_bad[gen_reg] = (i_regs[gen_reg*LPARA_REG_W +: LPARA_REG_W] != ~reg_copy_n);
      end else begin : gen_par
        logic [3:0] w_par_new;
        logic [3:0] w_par_reg;
        logic [3:0] reg_par;

        // Parity of the bus data and of the register, one bit per byte.
        always_comb begin : p_com_par
          w_par_new = 4'd0;
          w_par_reg = 4'd0;
          for (int lane = 0; lane < 4; lane++) begin
            w_par_new[lane] = ^(i_pwdata[lane*LPARA_BYTE_W +: LPARA_BYTE_W] &
                                w_mask[lane*LPARA_BYTE_W +: LPARA_BYTE_W]);
            w_par_reg[lane] = ^i_regs[(gen_reg*LPARA_REG_W + lane*LPARA_BYTE_W) +: LPARA_BYTE_W];
          end
        end

        // Stored parity.
        always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_par
          if (!i_rst_n_apb)
            reg_par <= {^w_rst_val[31:24], ^w_rst_val[23:16], ^w_rst_val[15:8],
                        ^w_rst_val[7:0]};
          else if (w_sel[gen_reg])
            reg_par <= w_par_new;
        end

        // Compare the parity.
        assign w_bad[gen_reg] = (w_par_reg != reg_par);
      end
    end
  endgenerate

  generate
    if (PARA_RD_CHECK == 32'd1) begin : gen_rd_check
      logic [LPARA_STS_REGS-1:0][LPARA_BYTE_W-1:0] w_sts_offset;
      logic [LPARA_RD_REGS-1:0][LPARA_BYTE_W-1:0] w_rd_offset;
      logic [LPARA_RD_REGS-1:0][LPARA_REG_W-1:0] w_rd_all;
      logic w_setup;
      logic w_refuse;
      logic [LPARA_REG_W-1:0] w_exp;
      logic w_ready_bad;
      logic w_data_bad;
      logic w_wr_cmd;
      logic w_wr_irq;
      logic w_start_nxt;
      logic [LPARA_IRQ_W-1:0] w_irq_nxt;
      logic reg_ok_d1;
      logic reg_ok_d2;
      logic reg_refuse;
      logic reg_wr;
      logic reg_rd;
      logic [15:0] reg_addr;
      logic [LPARA_REG_W-1:0] reg_exp;
      logic reg_start_n;
      logic [LPARA_IRQ_W-1:0] reg_irq_n;

      // Offsets of the registers that hardware writes or that are constant.
      assign w_sts_offset = {
        8'h54,  // err_inj_sts
        8'h50,  // err_inj
        8'h4C,  // err_key
        8'h48,  // alm
        8'h44,  // safe_cap
        8'h40,  // cap
        8'h38,  // id
        8'h30,  // irq_sts
        8'h24,  // irq_raw
        8'h20   // sts
      };

      // All read values with their offsets; the start bit completes the value of cmd.
      assign w_rd_offset = {w_sts_offset, w_offset};
      // Read values, sts and the other status registers behind the writable ones.
      always_comb begin : p_com_rd_all
        w_rd_all = {i_sts_regs, i_regs};
        w_rd_all[LPARA_CMD_POS][LPARA_START_BIT] = i_cmd_start;
      end

      // SETUP phase of an access. A wrong alignment is refused, and so is a write that does not
      // change all four bytes.
      assign w_setup = i_psel & ~i_penable;
      // Access that the register block refuses.
      assign w_refuse = (|i_paddr[1:0]) | (i_pwrite & ~(&i_pstrb));

      // Second access state. It is independent of the access flops in the register block and has
      // the same latency: the answer comes one cycle after SETUP for a refused access and two
      // cycles after it for the others.
      always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_access
        if (!i_rst_n_apb) begin
          reg_ok_d1 <= 1'b0;
          reg_ok_d2 <= 1'b0;
          reg_refuse <= 1'b0;
          reg_wr <= 1'b0;
          reg_rd <= 1'b0;
          reg_addr <= 16'd0;
        end else begin
          reg_ok_d1 <= w_setup & ~w_refuse;
          reg_ok_d2 <= reg_ok_d1;
          reg_refuse <= w_setup & w_refuse;
          reg_rd <= reg_ok_d1 & ~reg_wr;
          if (w_setup) begin
            reg_wr <= i_pwrite;
            reg_addr <= i_paddr;
          end
        end
      end

      // Expected read value from the register outputs; an address without a register reads as 0.
      always_comb begin : p_com_exp
        w_exp = '0;
        for (int idx = 0; idx < LPARA_RD_REGS; idx++)
          w_exp = w_exp | (w_rd_all[idx] & {LPARA_REG_W{reg_addr == {8'h00, w_rd_offset[idx]}}});
      end

      // The expected value is taken in the same cycle as in the register block.
      always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_exp
        if (!i_rst_n_apb)
          reg_exp <= '0;
        else if (reg_ok_d1)
          reg_exp <= w_exp;
      end

      // Accepted writes to the start bit and to the interrupt causes.
      assign w_wr_cmd = reg_ok_d1 & reg_wr & (reg_addr == LPARA_CMD_ADDR[15:0]);
      assign w_wr_irq = reg_ok_d1 & reg_wr & (reg_addr == LPARA_IRQ_RAW_ADDR[15:0]);

      // Next value of the copies; the hardware update has priority, and a written 1 clears a cause.
      assign w_start_nxt = i_start_we ? i_start_data :
                           w_wr_cmd ? i_pwdata[LPARA_START_BIT] : ~reg_start_n;
      // Next value of the interrupt causes.
      assign w_irq_nxt = i_irq_set |
                         (~reg_irq_n & ~(i_pwdata[LPARA_IRQ_W-1:0] & {LPARA_IRQ_W{w_wr_irq}}));

      // Inverted copies of the bits that hardware and software change.
      always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_event_copy
        if (!i_rst_n_apb) begin
          reg_start_n <= 1'b1;
          reg_irq_n <= '1;
        end else begin
          reg_start_n <= ~w_start_nxt;
          reg_irq_n <= ~w_irq_nxt;
        end
      end

      // Wrong time or wrong kind of the answer.
      assign w_ready_bad = (i_pready != (reg_ok_d2 | reg_refuse)) |
                           (i_pready & (i_pslverr != reg_refuse));
      // Wrong read data. The injected error changes one expected bit of the next read.
      assign w_rd_inj = reg_rd & i_inject_rd;
      assign w_data_bad = reg_rd & (i_prdata != (reg_exp ^ {{(LPARA_REG_W-32'd1){1'b0}}, w_rd_inj}));

      // Any difference of the access or of the copies.
      assign w_rd_bad = w_ready_bad | w_data_bad | (i_cmd_start == reg_start_n) |
        (i_sts_regs[LPARA_IRQ_RAW_POS*LPARA_REG_W +: LPARA_IRQ_W] != ~reg_irq_n);
    end else begin : gen_no_rd_check
      // The parity build has no check of the read path.
      assign w_rd_bad = 1'b0;
      assign w_rd_inj = 1'b0;
    end
  endgenerate

  // Registered result; the injected error changes the check of the first register only.
  always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_result
    if (!i_rst_n_apb) begin
      reg_bad <= '0;
      reg_rd_bad <= 1'b0;
      reg_bad_inj <= 1'b0;
    end else begin
      reg_bad <= (w_bad & ~w_sel) ^ {{(LPARA_REGS-32'd1){1'b0}}, i_inject};
      reg_rd_bad <= w_rd_bad;
      reg_bad_inj <= i_inject | w_rd_inj;
    end
  end

  // Any register, and any register without an injected error.
  assign o_alarm = (|reg_bad) | reg_rd_bad;
  assign o_fatal = o_alarm & ~reg_bad_inj;

endmodule
