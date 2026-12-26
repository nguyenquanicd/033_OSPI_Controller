/*
 * Project      : OSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-23
 * Description  : Controller timing engine for 8D-8D-8D commands: 16-bit opcode, optional 32-bit
 *                address, dummy cycles and data move on both SCLK edges, one byte per half
 *                period. A byte slot lasts divisor + 1 clocks. The byte changes at the slot start
 *                and SCLK toggles in the middle of the slot, so the flash sees centred data; the
 *                shortest slot is two clocks. Read data comes from the data-strobe capture
 *                buffer. SCLK pauses low between cycles when that buffer could overflow, and a
 *                read without strobe edges ends with a receive error. A flash word holds two
 *                bytes: a read may start and end at any byte, a write needs an even address and
 *                an even byte count.
 */
`timescale 1ns/1ps

module m_ospi_ddr_engine #(
  // Parameter Description: number of active-low controller chip-select outputs.
  // Parameter values: 1 through 16; default is 1.
  // Parameter unit: count
  parameter logic [31:0] PARA_NUM_CS = 32'd1,
  localparam logic [31:0] LPARA_FMT_888 = 32'd5,
  localparam logic [31:0] LPARA_ADDR_NONE = 32'd0,
  localparam logic [31:0] LPARA_ADDR_4BYTE = 32'd2,
  localparam logic [31:0] LPARA_WORD_LEN_M1_BYTE = 32'd7,
  // SCLK cycles of a command phase without and with an address.
  localparam logic [31:0] LPARA_CMD_CYC = 32'd1,
  localparam logic [31:0] LPARA_CMD_ADDR_CYC = 32'd3,
  // A new read cycle starts only with at most this many unread pairs; the buffer holds 16.
  localparam logic [31:0] LPARA_CREDIT_MAX = 32'd13,
  // Clocks between two receive words, so that the FIFO flags settle in between.
  localparam logic [31:0] LPARA_PUSH_GAP = 32'd6,
  // Clocks without a strobe edge, with SCLK stopped, after which a read is abandoned.
  localparam logic [31:0] LPARA_DQS_TIMEOUT = 32'd255
) (
  // Controller clock and reset
  input  wire                    i_clk_serial,
  input  wire                    i_rst_n_serial,

  // Request control and phase fields
  input  wire                    i_en,
  input  wire                    i_target_role,
  input  wire                    i_cmd_valid,
  output logic                   o_cmd_ready,
  input  wire  [2:0]             i_cmd_format,
  input  wire                    i_cmd_octal,
  input  wire                    i_cpol,
  input  wire                    i_cpha,
  input  wire                    i_lsb_first,
  input  wire  [15:0]            i_clk_divisor,
  input  wire  [7:0]             i_cs_setup,
  input  wire  [7:0]             i_cs_hold,
  input  wire  [7:0]             i_cs_high,
  input  wire  [3:0]             i_cs_sel,
  input  wire  [7:0]             i_cmd_opcode,
  input  wire                    i_cmd_ext_en,
  input  wire  [7:0]             i_cmd_ext,
  input  wire  [31:0]            i_cmd_addr,
  input  wire  [1:0]             i_cmd_addr_bytes,
  input  wire  [4:0]             i_cmd_mode_count,
  input  wire  [7:0]             i_cmd_dummy_cycles,
  input  wire                    i_cmd_rd,
  input  wire  [5:0]             i_cmd_word_len_m1,
  input  wire  [15:0]            i_cmd_byte_count,

  // Controller TX/RX FIFO interfaces
  input  wire  [31:0]            i_tx_data,
  input  wire                    i_tx_empty,
  output logic                   o_tx_pop,
  input  wire                    i_rx_full,
  input  wire                    i_rx_stall,
  output logic [31:0]            o_rx_data,
  output logic                   o_rx_push,

  // Data-strobe capture buffer; i_pair_data holds the pair from the cycle after o_pair_pop
  output logic                   o_cap_en,
  output logic                   o_pair_pop,
  input  wire                    i_pair_avail,
  input  wire  [15:0]            i_pair_data,

  // Controller serial pads and status
  output logic                   o_pad_sel,
  output logic                   o_clk_spi_ctrl,
  output logic [PARA_NUM_CS-1:0] o_spi_cs_ctrl_n,
  output logic [7:0]             o_spi_io_o,
  output logic [7:0]             o_spi_io_oe,
  output logic                   o_busy,
  output logic                   o_done,
  output logic                   o_fl_err,
  output logic                   o_tx_err,
  output logic                   o_rx_err
);

  // FSM states: CHECK decodes the captured command, LOAD accepts or refuses it with CS still high,
  // DRAIN waits for the read data that is still on its way after the last SCLK cycle.
  typedef enum logic [3:0] {
    ENUM_ST_IDLE  = 4'b0000,
    ENUM_ST_CHECK = 4'b0001,
    ENUM_ST_LOAD  = 4'b0010,
    ENUM_ST_SETUP = 4'b0011,
    ENUM_ST_CMD   = 4'b0100,
    ENUM_ST_DUMMY = 4'b0101,
    ENUM_ST_WR    = 4'b0110,
    ENUM_ST_RD    = 4'b0111,
    ENUM_ST_DRAIN = 4'b1000,
    ENUM_ST_HOLD  = 4'b1001,
    ENUM_ST_DONE  = 4'b1010,
    ENUM_ST_HIGH  = 4'b1011
  } ddr_state_type_def;

  ddr_state_type_def reg_fsm_ddr_current_state;
  ddr_state_type_def w_fsm_ddr_nxt_state;
  ddr_state_type_def w_data_state;

  // Captured command.
  logic [15:0] reg_clk_divisor;
  logic [7:0]  reg_cs_setup;
  logic [7:0]  reg_cs_hold;
  logic [7:0]  reg_cs_high;
  logic [3:0]  reg_cs_sel;
  logic [7:0]  reg_opcode;
  logic [7:0]  reg_ext;
  logic [31:0] reg_addr;
  logic [1:0]  reg_addr_bytes;
  logic [7:0]  reg_dummy_cycles;
  logic        reg_cmd_rd;
  logic [15:0] reg_byte_count;
  logic        reg_profile_ok;

  // Decoded command, stable from LOAD on.
  logic        reg_cmd_bad;
  logic        reg_has_addr;
  logic        reg_has_dummy;
  logic        reg_has_data;
  logic [15:0] reg_data_cycles;
  logic [15:0] reg_mid_val;
  logic        reg_mid_first;
  logic [PARA_NUM_CS-1:0] reg_cs_onehot_n;

  // Slot timing: divider, slot half and cycle count of the phase.
  logic        reg_run;
  logic [15:0] reg_div_left;
  logic        reg_tick;
  logic        reg_cyc_tick;
  logic        reg_phase_tick;
  logic        reg_nxt_data;
  logic        reg_nxt_dummy;
  logic        reg_mid;
  logic        reg_half;
  logic [15:0] reg_cyc_left;
  logic        reg_cyc_borrow;
  logic [15:0] w_cyc_left_dec;
  logic        reg_cyc_last;
  logic [7:0]  reg_delay_left;

  // Transmit path.
  logic [47:0] reg_cmd_shift;
  logic [31:0] reg_tx_load;
  logic        reg_tx_empty;
  logic [23:0] reg_tx_shift;
  logic [1:0]  reg_tx_idx;
  logic        reg_tx_pop;
  logic [7:0]  reg_io_o;
  logic        reg_io_oe;

  // Receive path.
  logic        reg_cap_en;
  logic [4:0]  reg_outst;
  logic        reg_credit_ok;
  logic [7:0]  reg_wait_cnt;
  logic        reg_timeout;
  logic        reg_pair_valid;
  logic        reg_pair_hi;
  logic        reg_skip;
  logic [15:0] reg_rx_left;
  logic        reg_rx_last;
  logic        reg_rx_active;
  logic [31:0] reg_rx_word;
  logic [1:0]  reg_rx_idx;
  logic        reg_word_full;
  logic        reg_word_last;
  logic [2:0]  reg_push_gap;
  logic        reg_rx_full;
  logic        reg_rx_stall;
  logic        reg_rx_push;
  logic [31:0] reg_rx_data;
  logic        reg_rx_done;

  // Pads and status.
  logic        reg_pad_sel;
  logic        reg_sclk;
  logic [PARA_NUM_CS-1:0] reg_cs_n;
  logic        reg_abort;
  logic        reg_busy;
  logic        reg_done_pulse;
  logic        reg_fl_err_pulse;
  logic        reg_tx_err_pulse;
  logic        reg_rx_err_pulse;

  // Combinational events.
  logic        w_cmd_accept;
  logic        w_slot_end;
  logic        w_cyc_end;
  logic        w_phase_end;
  logic        w_delay_done;
  logic        reg_delay_done;
  logic        w_to_data;
  logic        w_wr_start;
  logic        w_tx_word_end;
  logic        w_tx_need;
  logic        w_tx_take;
  logic        w_tx_underflow;
  logic        w_to_hold;
  logic        w_resume;
  logic        w_issue;
  logic        w_waiting;
  logic        w_pair_pop;
  logic        w_byte_take;
  logic        w_byte_keep;
  logic [7:0]  w_byte;
  logic        w_push_try;
  logic        w_rx_overflow;
  logic        w_rx_abort;
  logic [15:0] w_span_cycles;
  logic        w_span_inc;
  logic [4:0]  w_outst_pop;
  logic [4:0]  w_outst_keep;

  // The current-state register is isolated for FSM extraction and recoding.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_fsm_ddr
    if (!i_rst_n_serial)
      reg_fsm_ddr_current_state <= ENUM_ST_IDLE;
    else
      reg_fsm_ddr_current_state <= w_fsm_ddr_nxt_state;
  end

  // Slot, phase and data-word events; every compare used here is registered one cycle earlier.
  always_comb begin : p_com_events
    w_cmd_accept = i_cmd_valid & o_cmd_ready;
    w_slot_end = reg_tick;
    w_cyc_end = reg_cyc_tick;
    w_phase_end = reg_phase_tick;
    w_delay_done = reg_delay_done;
    // Data follows the last command cycle directly or after the dummy cycles.
    w_to_data = w_phase_end & reg_nxt_data;
    // A word is taken when the write data starts and when the previous word ends with data left.
    w_wr_start = w_to_data & ~reg_cmd_rd;
    w_tx_word_end = (reg_fsm_ddr_current_state == ENUM_ST_WR) & w_cyc_end & ~reg_cyc_last &
                    (reg_tx_idx == 2'd3);
    w_tx_need = w_wr_start | w_tx_word_end;
    w_tx_take = w_tx_need & ~reg_tx_empty;
    w_tx_underflow = w_tx_need & reg_tx_empty;
  end

  // Receive events: pairs leave the capture buffer into one holding register, bytes go one per
  // clock into the word, and a full word waits for the push gap and for XIP response space.
  always_comb begin : p_com_rx_events
    w_pair_pop = reg_rx_active & i_pair_avail & ~reg_pair_valid;
    w_byte_take = reg_rx_active & reg_pair_valid & ~reg_word_full;
    w_byte_keep = w_byte_take & ~reg_skip;
    w_byte = reg_pair_hi ? i_pair_data[15:8] : i_pair_data[7:0];
    w_push_try = reg_word_full & (reg_push_gap == 3'd0) & ~reg_rx_stall & ~reg_abort;
    w_rx_overflow = w_push_try & reg_rx_full;
    w_rx_abort = w_rx_overflow | reg_timeout;
    // One cycle is outstanding from the middle of its SCLK period to the pop of its pair.
    w_issue = (reg_fsm_ddr_current_state == ENUM_ST_RD) & w_slot_end & ~reg_half;
    w_waiting = ~reg_run & (reg_outst != 5'd0) & ~i_pair_avail & ~reg_pair_valid &
                ((reg_fsm_ddr_current_state == ENUM_ST_RD) |
                 (reg_fsm_ddr_current_state == ENUM_ST_DRAIN));
    w_resume = (reg_fsm_ddr_current_state == ENUM_ST_RD) & ~reg_run & reg_credit_ok & ~reg_abort;
    // Next outstanding count with and without a pop; the late pop event only selects one of them.
    w_outst_pop = w_issue ? reg_outst : (reg_outst - 5'd1);
    w_outst_keep = w_issue ? (reg_outst + 5'd1) : reg_outst;
    // SCLK cycles of the data phase: half of the bytes and the odd start byte, rounded up. That is
    // the upper byte count plus one if either is odd. The increment is made in three parts, so that
    // the carry does not run through 16 bits.
    w_span_inc = reg_byte_count[0] | (reg_addr[0] & reg_has_addr & reg_cmd_rd);
    w_span_cycles[6:0] = reg_byte_count[7:1] + {6'd0, w_span_inc};
    w_span_cycles[15:7] = {1'b0, reg_byte_count[15:8]};
    if (w_span_inc && (reg_byte_count[7:1] == 7'h7F)) begin
      w_span_cycles[10:7] = reg_byte_count[11:8] + 4'd1;
      if (reg_byte_count[11:8] == 4'hF)
        w_span_cycles[15:11] = {1'b0, reg_byte_count[15:12]} + 5'd1;
    end
  end

  // Next-state logic. SCLK is low at every cycle end, so each way out of a phase leaves it idle.
  always_comb begin : p_com_fsm_nxt
    w_data_state = ENUM_ST_WR;
    if (reg_cmd_rd)
      w_data_state = ENUM_ST_RD;
    w_fsm_ddr_nxt_state = reg_fsm_ddr_current_state;
    case (reg_fsm_ddr_current_state)
      ENUM_ST_IDLE: begin
        if (w_cmd_accept)
          w_fsm_ddr_nxt_state = ENUM_ST_CHECK;
      end
      ENUM_ST_CHECK: w_fsm_ddr_nxt_state = ENUM_ST_LOAD;
      ENUM_ST_LOAD: begin
        if (reg_cmd_bad)
          w_fsm_ddr_nxt_state = ENUM_ST_IDLE;
        else
          w_fsm_ddr_nxt_state = ENUM_ST_SETUP;
      end
      ENUM_ST_SETUP: begin
        if (w_delay_done)
          w_fsm_ddr_nxt_state = ENUM_ST_CMD;
      end
      ENUM_ST_CMD, ENUM_ST_DUMMY: begin
        casez ({w_phase_end, w_tx_underflow, w_to_data, reg_nxt_dummy})
          4'b11??: w_fsm_ddr_nxt_state = ENUM_ST_HOLD;
          4'b101?: w_fsm_ddr_nxt_state = w_data_state;
          4'b1001: w_fsm_ddr_nxt_state = ENUM_ST_DUMMY;
          4'b1000: w_fsm_ddr_nxt_state = ENUM_ST_HOLD;
          default: w_fsm_ddr_nxt_state = reg_fsm_ddr_current_state;
        endcase
      end
      ENUM_ST_WR: begin
        if (w_phase_end || w_tx_underflow)
          w_fsm_ddr_nxt_state = ENUM_ST_HOLD;
      end
      ENUM_ST_RD: begin
        // An abort waits for the end of the running SCLK cycle.
        if (reg_abort && (!reg_run || w_cyc_end))
          w_fsm_ddr_nxt_state = ENUM_ST_HOLD;
        else if (w_phase_end)
          w_fsm_ddr_nxt_state = ENUM_ST_DRAIN;
      end
      ENUM_ST_DRAIN: begin
        if (reg_abort || reg_rx_done)
          w_fsm_ddr_nxt_state = ENUM_ST_HOLD;
      end
      ENUM_ST_HOLD: begin
        if (w_delay_done)
          w_fsm_ddr_nxt_state = ENUM_ST_DONE;
      end
      ENUM_ST_DONE: w_fsm_ddr_nxt_state = ENUM_ST_HIGH;
      ENUM_ST_HIGH: begin
        if (w_delay_done)
          w_fsm_ddr_nxt_state = ENUM_ST_IDLE;
      end
      default: w_fsm_ddr_nxt_state = ENUM_ST_IDLE;
    endcase
  end

  // Entry into HOLD, the same condition as in the next-state logic, written out to keep it shallow:
  // no write data in time, last phase over, read abandoned, or read data complete.
  always_comb begin : p_com_to_hold
    w_to_hold = w_tx_underflow |
                (w_phase_end & ~reg_nxt_data & ~reg_nxt_dummy &
                 (reg_fsm_ddr_current_state != ENUM_ST_RD)) |
                ((reg_fsm_ddr_current_state == ENUM_ST_RD) & reg_abort & (~reg_run | w_cyc_end)) |
                ((reg_fsm_ddr_current_state == ENUM_ST_DRAIN) & (reg_abort | reg_rx_done));
  end

  // Capture the command at the handshake. The fields that only take part in the legality check are
  // reduced to one flag.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_cmd
    if (!i_rst_n_serial) begin
      reg_clk_divisor <= 16'd1;
      reg_cs_setup <= 8'd0;
      reg_cs_hold <= 8'd0;
      reg_cs_high <= 8'd0;
      reg_cs_sel <= 4'd0;
      reg_opcode <= 8'd0;
      reg_ext <= 8'd0;
      reg_addr <= 32'd0;
      reg_addr_bytes <= LPARA_ADDR_NONE[1:0];
      reg_dummy_cycles <= 8'd0;
      reg_cmd_rd <= 1'b0;
      reg_byte_count <= 16'd0;
      reg_profile_ok <= 1'b0;
    end else if (w_cmd_accept) begin
      reg_clk_divisor <= i_clk_divisor;
      reg_cs_setup <= i_cs_setup;
      reg_cs_hold <= i_cs_hold;
      reg_cs_high <= i_cs_high;
      reg_cs_sel <= i_cs_sel;
      reg_opcode <= i_cmd_opcode;
      reg_ext <= i_cmd_ext;
      reg_addr <= i_cmd_addr;
      reg_addr_bytes <= i_cmd_addr_bytes;
      reg_dummy_cycles <= i_cmd_dummy_cycles;
      reg_cmd_rd <= i_cmd_rd;
      reg_byte_count <= i_cmd_byte_count;
      reg_profile_ok <= (i_cmd_format == LPARA_FMT_888[2:0]) & i_cmd_octal & i_cmd_ext_en &
                        ~i_cpol & ~i_cpha & ~i_lsb_first & (i_cmd_mode_count == 5'd0) &
                        (i_cmd_word_len_m1 == LPARA_WORD_LEN_M1_BYTE[5:0]);
    end
  end

  // Decode the captured command in CHECK. A cycle moves two bytes, so the data cycles are the bytes
  // from the even start address rounded up to pairs.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_decode
    if (!i_rst_n_serial) begin
      reg_cmd_bad <= 1'b0;
      reg_has_addr <= 1'b0;
      reg_has_dummy <= 1'b0;
      reg_has_data <= 1'b0;
      reg_data_cycles <= 16'd0;
      reg_mid_val <= 16'd2;
      reg_mid_first <= 1'b1;
      reg_cs_onehot_n <= '1;
    end else begin
      reg_has_addr <= (reg_addr_bytes != LPARA_ADDR_NONE[1:0]);
      reg_has_dummy <= (reg_dummy_cycles != 8'd0);
      reg_has_data <= (reg_byte_count != 16'd0);
      reg_data_cycles <= w_span_cycles;
      // SCLK toggles after the first half of the slot, rounded up; the value is the divider count
      // two clocks before the toggle.
      reg_mid_val <= {1'b0, reg_clk_divisor[15:1]} + {15'd0, reg_clk_divisor[0]} + 16'd1;
      reg_mid_first <= (reg_clk_divisor == 16'd1);
      reg_cmd_bad <= ~reg_profile_ok | (reg_clk_divisor == 16'd0) |
                     ({1'b0, reg_cs_sel} >= PARA_NUM_CS[4:0]) |
                     ((reg_addr_bytes != LPARA_ADDR_NONE[1:0]) &
                      (reg_addr_bytes != LPARA_ADDR_4BYTE[1:0])) |
                     (reg_cmd_rd & (reg_byte_count != 16'd0) & (reg_dummy_cycles == 8'd0)) |
                     (~reg_cmd_rd & (reg_byte_count[0] |
                                     (reg_addr[0] & (reg_addr_bytes != LPARA_ADDR_NONE[1:0]))));
      for (int idx = 0; idx < PARA_NUM_CS; idx++)
        reg_cs_onehot_n[idx] <= (reg_cs_sel != idx[3:0]);
    end
  end

  // Slot divider: reg_mid is high in the clock before SCLK toggles, reg_tick in the last clock.
  // While stopped it rests in the state of the first clock of a slot. The ends of
  // slot, cycle and phase are registered flags, so the logic behind them stays shallow.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_slot
    if (!i_rst_n_serial) begin
      reg_div_left <= 16'd1;
      reg_tick <= 1'b0;
      reg_cyc_tick <= 1'b0;
      reg_phase_tick <= 1'b0;
      reg_mid <= 1'b0;
      reg_half <= 1'b0;
    end else if (!reg_run || reg_tick) begin
      reg_div_left <= reg_clk_divisor;
      reg_tick <= 1'b0;
      reg_cyc_tick <= 1'b0;
      reg_phase_tick <= 1'b0;
      reg_mid <= reg_mid_first;
      reg_half <= reg_run & ~reg_half;
    end else begin
      // Decrement in two bytes, so that the borrow does not run through 16 bits.
      reg_div_left[7:0] <= reg_div_left[7:0] - 8'd1;
      if (reg_div_left[7:0] == 8'd0)
        reg_div_left[15:8] <= reg_div_left[15:8] - 8'd1;
      reg_tick <= (reg_div_left == 16'd1);
      reg_cyc_tick <= (reg_div_left == 16'd1) & reg_half;
      reg_phase_tick <= (reg_div_left == 16'd1) & reg_half & reg_cyc_last;
      reg_mid <= (reg_div_left == reg_mid_val);
    end
  end

  // What follows the running phase. A phase lasts at least four clocks, so the flags are ready
  // at its end.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_nxt_phase
    if (!i_rst_n_serial) begin
      reg_nxt_data <= 1'b0;
      reg_nxt_dummy <= 1'b0;
    end else begin
      reg_nxt_data <= reg_has_data & ((reg_fsm_ddr_current_state == ENUM_ST_DUMMY) |
                                       ((reg_fsm_ddr_current_state == ENUM_ST_CMD) &
                                        ~reg_has_dummy));
      reg_nxt_dummy <= reg_has_dummy & (reg_fsm_ddr_current_state == ENUM_ST_CMD);
    end
  end

  // Cycle count minus one in two parts: the upper part steps when the lower part was 0.
  assign w_cyc_left_dec = {reg_cyc_borrow ? (reg_cyc_left[15:8] - 8'd1) : reg_cyc_left[15:8],
                           reg_cyc_left[7:0] - 8'd1};

  // SCLK runs from the start of the command to its last cycle and pauses only between read cycles.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_run
    if (!i_rst_n_serial) begin
      reg_run <= 1'b0;
      reg_cyc_left <= 16'd0;
      reg_cyc_last <= 1'b0;
      reg_cyc_borrow <= 1'b0;
    end else begin
      casez ({w_to_hold, (reg_fsm_ddr_current_state == ENUM_ST_SETUP) & w_delay_done, w_resume,
              (reg_fsm_ddr_current_state == ENUM_ST_RD) & w_cyc_end})
        4'b1???: reg_run <= 1'b0;
        4'b01??: reg_run <= 1'b1;
        4'b001?: reg_run <= 1'b1;
        4'b0001: reg_run <= ~reg_cyc_last & reg_credit_ok;
        default: reg_run <= reg_run;
      endcase
      // A cycle lasts at least four clocks, so the registered flags are ready at its end.
      reg_cyc_last <= (reg_cyc_left == 16'd1);
      reg_cyc_borrow <= (reg_cyc_left[7:0] == 8'd0);
      casez ({reg_fsm_ddr_current_state == ENUM_ST_SETUP, w_to_data, w_phase_end, w_cyc_end})
        4'b1???: reg_cyc_left <= reg_has_addr ? LPARA_CMD_ADDR_CYC[15:0] : LPARA_CMD_CYC[15:0];
        4'b01??: reg_cyc_left <= reg_data_cycles;
        4'b001?: reg_cyc_left <= {8'd0, reg_dummy_cycles};
        4'b0001: reg_cyc_left <= w_cyc_left_dec;
        default: reg_cyc_left <= reg_cyc_left;
      endcase
    end
  end

  // Command bytes, transmit words and the pad registers change only at slot starts.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_tx
    if (!i_rst_n_serial) begin
      reg_cmd_shift <= 48'd0;
      reg_tx_load <= 32'd0;
      reg_tx_empty <= 1'b1;
      reg_tx_shift <= 24'd0;
      reg_tx_idx <= 2'd0;
      reg_tx_pop <= 1'b0;
      reg_io_o <= 8'd0;
      reg_io_oe <= 1'b0;
    end else begin
      // The FIFO head and flag are registered. A word lasts eight clocks, so both are current again
      // when the next word is taken.
      reg_tx_load <= i_tx_data;
      reg_tx_empty <= i_tx_empty;
      reg_tx_pop <= w_tx_take;
      casez ({w_tx_take, (reg_fsm_ddr_current_state == ENUM_ST_WR) & w_slot_end})
        2'b1?: begin
          reg_tx_shift <= reg_tx_load[31:8];
          reg_tx_idx <= 2'd0;
        end
        2'b01: begin
          reg_tx_shift <= {8'd0, reg_tx_shift[23:8]};
          reg_tx_idx <= reg_tx_idx + 2'd1;
        end
        default: begin
          reg_tx_shift <= reg_tx_shift;
          reg_tx_idx <= reg_tx_idx;
        end
      endcase
      // Opcode, extension and address go out most significant byte first; the pair address is even.
      if (reg_fsm_ddr_current_state == ENUM_ST_LOAD)
        reg_cmd_shift <= {reg_opcode, reg_ext, reg_addr[31:1], 1'b0};
      else if (((reg_fsm_ddr_current_state == ENUM_ST_SETUP) && w_delay_done) ||
               ((reg_fsm_ddr_current_state == ENUM_ST_CMD) && w_slot_end))
        reg_cmd_shift <= {reg_cmd_shift[39:0], 8'd0};
      casez ({w_to_hold, w_tx_take,
              (reg_fsm_ddr_current_state == ENUM_ST_SETUP) & w_delay_done, w_phase_end, w_slot_end})
        5'b1????: begin
          reg_io_o <= 8'd0;
          reg_io_oe <= 1'b0;
        end
        5'b01???: begin
          reg_io_o <= reg_tx_load[7:0];
          reg_io_oe <= 1'b1;
        end
        5'b001??: begin
          reg_io_o <= reg_cmd_shift[47:40];
          reg_io_oe <= 1'b1;
        end
        5'b0001?: begin
          // Dummy cycles and read data: the bus belongs to the flash.
          reg_io_o <= 8'd0;
          reg_io_oe <= 1'b0;
        end
        5'b00001: begin
          reg_io_o <= (reg_fsm_ddr_current_state == ENUM_ST_WR) ? reg_tx_shift[7:0] :
                                                                     reg_cmd_shift[47:40];
          reg_io_oe <= reg_io_oe;
        end
        default: begin
          reg_io_o <= reg_io_o;
          reg_io_oe <= reg_io_oe;
        end
      endcase
    end
  end

  // Read flow control: the pairs that are under way or waiting in the capture buffer never exceed
  // its size, and a strobe that stays away is noticed once SCLK has stopped.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_credit
    if (!i_rst_n_serial) begin
      reg_cap_en <= 1'b0;
      reg_outst <= 5'd0;
      reg_credit_ok <= 1'b0;
      reg_wait_cnt <= 8'd0;
      reg_timeout <= 1'b0;
    end else begin
      // The capture domain leaves reset in the first dummy cycle, before the first strobe edge.
      if (w_to_hold)
        reg_cap_en <= 1'b0;
      else if ((reg_fsm_ddr_current_state == ENUM_ST_DUMMY) && reg_cmd_rd && reg_has_data)
        reg_cap_en <= 1'b1;
      if (!reg_cap_en)
        reg_outst <= 5'd0;
      else
        reg_outst <= w_pair_pop ? w_outst_pop : w_outst_keep;
      reg_credit_ok <= (reg_outst <= LPARA_CREDIT_MAX[4:0]);
      reg_wait_cnt <= w_waiting ? (reg_wait_cnt + 8'd1) : 8'd0;
      reg_timeout <= w_waiting & (reg_wait_cnt == LPARA_DQS_TIMEOUT[7:0]);
    end
  end

  // Receive packer: drops the byte before an odd start address and the pad byte after an odd end,
  // and builds little-endian words.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_rx_byte
    if (!i_rst_n_serial) begin
      reg_rx_active <= 1'b0;
      reg_pair_valid <= 1'b0;
      reg_pair_hi <= 1'b0;
      reg_skip <= 1'b0;
      reg_rx_left <= 16'd0;
      reg_rx_last <= 1'b0;
      reg_rx_idx <= 2'd0;
      reg_rx_word <= 32'd0;
      reg_word_full <= 1'b0;
      reg_word_last <= 1'b0;
    end else if (reg_fsm_ddr_current_state == ENUM_ST_SETUP) begin
      reg_rx_active <= reg_cmd_rd & reg_has_data;
      reg_pair_valid <= 1'b0;
      reg_pair_hi <= 1'b0;
      reg_skip <= reg_addr[0] & reg_has_addr;
      reg_rx_left <= reg_byte_count;
      reg_rx_last <= (reg_byte_count == 16'd1);
      reg_rx_idx <= 2'd0;
      reg_rx_word <= 32'd0;
      reg_word_full <= 1'b0;
      reg_word_last <= 1'b0;
    end else begin
      if (reg_abort || (w_byte_keep && reg_rx_last))
        reg_rx_active <= 1'b0;
      if (w_pair_pop)
        reg_pair_valid <= 1'b1;
      else if (w_byte_take && reg_pair_hi)
        reg_pair_valid <= 1'b0;
      if (w_byte_take) begin
        reg_pair_hi <= ~reg_pair_hi;
        reg_skip <= 1'b0;
      end
      if (w_byte_keep) begin
        reg_rx_left <= reg_rx_left - 16'd1;
        reg_rx_last <= (reg_rx_left == 16'd2);
        reg_rx_idx <= reg_rx_idx + 2'd1;
      end
      if (w_byte_keep) begin
        case (reg_rx_idx)
          2'd0:    reg_rx_word <= {24'd0, w_byte};
          2'd1:    reg_rx_word <= {16'd0, w_byte, reg_rx_word[7:0]};
          2'd2:    reg_rx_word <= {8'd0, w_byte, reg_rx_word[15:0]};
          default: reg_rx_word <= {w_byte, reg_rx_word[23:0]};
        endcase
        reg_word_last <= reg_rx_last;
      end
      if (w_byte_keep && (reg_rx_last || (reg_rx_idx == 2'd3)))
        reg_word_full <= 1'b1;
      else if (w_push_try || reg_abort)
        reg_word_full <= 1'b0;
    end
  end

  // Word delivery. The FIFO flags are registered; the push gap lets them settle after each word.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_rx_push
    if (!i_rst_n_serial) begin
      reg_push_gap <= 3'd0;
      reg_rx_full <= 1'b0;
      reg_rx_stall <= 1'b0;
      reg_rx_push <= 1'b0;
      reg_rx_data <= 32'd0;
      reg_rx_done <= 1'b0;
    end else begin
      reg_rx_full <= i_rx_full;
      reg_rx_stall <= i_rx_stall;
      reg_rx_push <= w_push_try & ~reg_rx_full;
      if (w_push_try)
        reg_rx_data <= reg_rx_word;
      if (w_push_try)
        reg_push_gap <= LPARA_PUSH_GAP[2:0];
      else if (reg_push_gap != 3'd0)
        reg_push_gap <= reg_push_gap - 3'd1;
      if (reg_fsm_ddr_current_state == ENUM_ST_SETUP)
        reg_rx_done <= 1'b0;
      else if (w_push_try && reg_word_last)
        reg_rx_done <= 1'b1;
    end
  end

  // Pads. The engine owns the shared pads from the accepted command to the end of the CS high time.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_pads
    if (!i_rst_n_serial) begin
      reg_pad_sel <= 1'b0;
      reg_sclk <= 1'b0;
      reg_cs_n <= '1;
    end else begin
      if (reg_fsm_ddr_current_state == ENUM_ST_LOAD)
        reg_pad_sel <= ~reg_cmd_bad;
      else if (reg_fsm_ddr_current_state == ENUM_ST_IDLE)
        reg_pad_sel <= 1'b0;
      if (!reg_run)
        reg_sclk <= 1'b0;
      else if (reg_mid)
        reg_sclk <= ~reg_half;
      if ((reg_fsm_ddr_current_state == ENUM_ST_LOAD) && !reg_cmd_bad)
        reg_cs_n <= reg_cs_onehot_n;
      else if ((reg_fsm_ddr_current_state == ENUM_ST_HOLD) && w_delay_done)
        reg_cs_n <= '1;
    end
  end

  // CS setup, hold and inactive delays, and the status pulses.
  always_ff @(posedge i_clk_serial, negedge i_rst_n_serial) begin : p_ff_sts
    if (!i_rst_n_serial) begin
      reg_delay_left <= 8'd0;
      reg_delay_done <= 1'b1;
      reg_abort <= 1'b0;
      reg_busy <= 1'b0;
      reg_done_pulse <= 1'b0;
      reg_fl_err_pulse <= 1'b0;
      reg_tx_err_pulse <= 1'b0;
      reg_rx_err_pulse <= 1'b0;
    end else begin
      // The hold time is loaded in advance whenever no delay runs, which is always so at the entry
      // into HOLD. The late entry event then only sets the flag below.
      casez ({reg_fsm_ddr_current_state == ENUM_ST_LOAD,
              reg_fsm_ddr_current_state == ENUM_ST_DONE, w_delay_done})
        3'b1??:  reg_delay_left <= reg_cs_setup;
        3'b01?:  reg_delay_left <= reg_cs_high;
        3'b001:  reg_delay_left <= reg_cs_hold;
        default: reg_delay_left <= reg_delay_left - 8'd1;
      endcase
      // Registered form of "delay count is zero", so that the state logic behind it stays shallow.
      casez ({reg_fsm_ddr_current_state == ENUM_ST_LOAD, w_to_hold,
              reg_fsm_ddr_current_state == ENUM_ST_DONE, ~reg_delay_done})
        4'b1???: reg_delay_done <= (reg_cs_setup == 8'd0);
        4'b01??: reg_delay_done <= (reg_cs_hold == 8'd0);
        4'b001?: reg_delay_done <= (reg_cs_high == 8'd0);
        4'b0001: reg_delay_done <= (reg_delay_left == 8'd1);
        default: reg_delay_done <= reg_delay_done;
      endcase
      if (w_cmd_accept)
        reg_abort <= 1'b0;
      else if (w_tx_underflow || w_rx_abort)
        reg_abort <= 1'b1;
      if (reg_fsm_ddr_current_state == ENUM_ST_LOAD)
        reg_busy <= ~reg_cmd_bad;
      else if ((reg_fsm_ddr_current_state == ENUM_ST_HIGH) && w_delay_done)
        reg_busy <= 1'b0;
      reg_done_pulse <= (reg_fsm_ddr_current_state == ENUM_ST_HOLD) & w_delay_done & ~reg_abort;
      reg_fl_err_pulse <= (reg_fsm_ddr_current_state == ENUM_ST_LOAD) & reg_cmd_bad;
      reg_tx_err_pulse <= w_tx_underflow;
      reg_rx_err_pulse <= w_rx_abort & ~reg_abort;
    end
  end

  // Handshake, pads and status are driven from registered state.
  always_comb begin : p_com_out
    o_cmd_ready = i_en & ~i_target_role & (reg_fsm_ddr_current_state == ENUM_ST_IDLE);
    o_tx_pop = reg_tx_pop;
    o_rx_data = reg_rx_data;
    o_rx_push = reg_rx_push;
    o_cap_en = reg_cap_en;
    o_pair_pop = w_pair_pop;
    o_pad_sel = reg_pad_sel;
    o_clk_spi_ctrl = reg_sclk;
    o_spi_cs_ctrl_n = reg_cs_n;
    o_spi_io_o = reg_io_o;
    o_spi_io_oe = {8{reg_io_oe}};
    o_busy = reg_busy;
    o_done = reg_done_pulse;
    o_fl_err = reg_fl_err_pulse;
    o_tx_err = reg_tx_err_pulse;
    o_rx_err = reg_rx_err_pulse;
  end

endmodule
