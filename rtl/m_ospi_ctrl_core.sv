/*
 * Project      : OSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-23
 * Description  : Controller-role serial core. It decodes the command bundle, sends single data
 *                rate commands to the SDR engine and double data rate commands to the DDR engine,
 *                and merges their FIFO, status and pad signals. A command starts only when both
 *                engines are idle. The DDR engine and the data-strobe capture exist only for
 *                PARA_SPI_MODE 2; in the other builds the SDR engine refuses double data rate
 *                commands.
 */
`timescale 1ns/1ps

module m_ospi_ctrl_core #(
  // Parameter Description: number of active-low controller chip-select outputs.
  // Parameter values: 1 through 16; default is 1.
  // Parameter unit: count
  parameter logic [31:0] PARA_NUM_CS = 32'd1,
  // Parameter Description: largest serial format set; a higher mode includes the lower ones.
  // Parameter values: 0 SPI, 1 QSPI, 2 OSPI with octal DDR; default is 2.
  // Parameter unit: none
  parameter logic [31:0] PARA_SPI_MODE = 32'd2,
  // Parameter Description: use of the module.
  // Parameter values: 0 main core with the pad sampler and the strobe capture; 1 lockstep copy,
  //                   which has neither and takes their values from the main core; default is 0.
  // Parameter unit: none
  parameter logic [31:0] PARA_COPY = 32'd0,
  localparam logic [31:0] LPARA_CMD_DATA_W = 32'd147,
  localparam logic [31:0] LPARA_MODE_OSPI = 32'd2,
  localparam logic [31:0] LPARA_ENG_W = PARA_NUM_CS + 32'd17
) (
  // Controller clock and reset
  input  wire                         i_clk_serial,
  input  wire                         i_rst_n_serial,

  // Scan test controls
  input  wire                         i_scan_mode,
  input  wire                         i_clk_scan,
  input  wire                         i_rst_n_scan,

  // Controller availability
  input  wire                         i_en,
  input  wire                         i_target_role,
  input  wire                         i_idle_cpol,

  // Command bundle from the arbiter
  input  wire                         i_cmd_valid,
  output logic                        o_cmd_ready,
  input  wire  [LPARA_CMD_DATA_W-1:0] i_cmd_data,

  // Controller TX/RX FIFO interfaces
  input  wire  [31:0]                 i_tx_data,
  input  wire                         i_tx_empty,
  output logic                        o_tx_pop,
  input  wire                         i_rx_full,
  input  wire                         i_rx_stall,
  output logic [31:0]                 o_rx_data,
  output logic                        o_rx_push,

  // Controller serial pads
  input  wire  [7:0]                  i_spi_io_i,
  input  wire                         i_spi_dqs,
  output logic                        o_clk_spi_ctrl,
  output logic [PARA_NUM_CS-1:0]      o_spi_cs_ctrl_n,
  output logic [7:0]                  o_spi_io_o,
  output logic [7:0]                  o_spi_io_oe,

  // Status
  output logic                        o_busy,
  output logic                        o_done,
  output logic                        o_fl_err,
  output logic                        o_tx_err,
  output logic                        o_rx_err,

  // Captured values and capture controls. {clear, sample, lanes, LSB first}, {enable, pair pop}.
  // The main core drives the outputs; a copy takes the inputs instead of its own capture.
  output logic [6:0]                  o_smp_ctl,
  output logic [1:0]                  o_cap_ctl,
  output logic [31:0]                 o_rx_acc,
  output logic                        o_pair_avail,
  output logic [15:0]                 o_pair_data,
  input  wire  [31:0]                 i_rx_acc,
  input  wire                         i_pair_avail,
  input  wire  [15:0]                 i_pair_data,

  // Engine flops before the multiplexers as {SCLK, CS, IO, OE}, for the safety checkers
  output logic [LPARA_ENG_W-1:0]      o_sdr_pads,
  output logic [LPARA_ENG_W-1:0]      o_ddr_pads,
  output logic                        o_ddr_sel
);

  // Fields of the command bundle.
  logic        w_cmd_ddr;
  logic        w_cmd_octal;
  logic        w_cmd_ext_en;
  logic [7:0]  w_cmd_ext;
  logic [5:0]  w_cmd_word_len_m1;
  logic [2:0]  w_cmd_format;
  logic        w_cmd_cpol;
  logic        w_cmd_cpha;
  logic        w_cmd_lsb_first;
  logic [15:0] w_cmd_divisor;
  logic [7:0]  w_cmd_cs_setup;
  logic [7:0]  w_cmd_cs_hold;
  logic [7:0]  w_cmd_cs_high;
  logic [3:0]  w_cmd_cs_sel;
  logic [7:0]  w_cmd_opcode;
  logic [31:0] w_cmd_addr;
  logic [1:0]  w_cmd_addr_bytes;
  logic [7:0]  w_cmd_mode_value;
  logic [4:0]  w_cmd_mode_count;
  logic [7:0]  w_cmd_dummy_cycles;
  logic        w_cmd_rd;
  logic [15:0] w_cmd_byte_count;

  // SDR engine side.
  logic        w_sdr_valid;
  logic        w_sdr_ready;
  logic        w_sdr_tx_pop;
  logic [31:0] w_sdr_rx_data;
  logic        w_sdr_rx_push;
  logic        w_sdr_sclk;
  logic [PARA_NUM_CS-1:0] w_sdr_cs_n;
  logic [7:0]  w_sdr_io_o;
  logic [7:0]  w_sdr_io_oe;
  logic        w_sdr_busy;
  logic        w_sdr_done;
  logic        w_sdr_fl_err;
  logic        w_sdr_tx_err;
  logic        w_sdr_rx_err;
  logic [6:0]  w_smp_ctl;
  logic [31:0] w_rx_acc;

  // Fixed 147-bit command contract shared with the indirect and XIP request blocks.
  assign w_cmd_ddr          = i_cmd_data[146];
  assign w_cmd_octal        = i_cmd_data[145];
  assign w_cmd_ext_en       = i_cmd_data[144];
  assign w_cmd_ext          = i_cmd_data[143:136];
  assign w_cmd_word_len_m1  = i_cmd_data[135:130];
  assign w_cmd_format       = i_cmd_data[129:127];
  assign w_cmd_cpol         = i_cmd_data[126];
  assign w_cmd_cpha         = i_cmd_data[125];
  assign w_cmd_lsb_first    = i_cmd_data[124];
  assign w_cmd_divisor      = i_cmd_data[123:108];
  assign w_cmd_cs_setup     = i_cmd_data[107:100];
  assign w_cmd_cs_hold      = i_cmd_data[99:92];
  assign w_cmd_cs_high      = i_cmd_data[91:84];
  assign w_cmd_cs_sel       = i_cmd_data[83:80];
  assign w_cmd_opcode       = i_cmd_data[79:72];
  assign w_cmd_addr         = i_cmd_data[71:40];
  assign w_cmd_addr_bytes   = i_cmd_data[39:38];
  assign w_cmd_mode_value   = i_cmd_data[37:30];
  assign w_cmd_mode_count   = i_cmd_data[29:25];
  assign w_cmd_dummy_cycles = i_cmd_data[24:17];
  assign w_cmd_rd           = i_cmd_data[16];
  assign w_cmd_byte_count   = i_cmd_data[15:0];

  m_ospi_controller_engine #(
    .PARA_NUM_CS   (PARA_NUM_CS),
    .PARA_SPI_MODE (PARA_SPI_MODE)
  ) u_controller_engine (
    .i_clk_serial       (i_clk_serial),
    .i_rst_n_serial     (i_rst_n_serial),
    .i_en               (i_en),
    .i_target_role      (i_target_role),
    .i_idle_cpol        (i_idle_cpol),
    .i_cmd_valid        (w_sdr_valid),
    .o_cmd_ready        (w_sdr_ready),
    .i_cmd_format       (w_cmd_format),
    .i_cmd_octal        (w_cmd_octal),
    .i_cmd_ddr          (w_cmd_ddr),
    .i_cpol             (w_cmd_cpol),
    .i_cpha             (w_cmd_cpha),
    .i_lsb_first        (w_cmd_lsb_first),
    .i_clk_divisor      (w_cmd_divisor),
    .i_cs_setup         (w_cmd_cs_setup),
    .i_cs_hold          (w_cmd_cs_hold),
    .i_cs_high          (w_cmd_cs_high),
    .i_cs_sel           (w_cmd_cs_sel),
    .i_cmd_opcode       (w_cmd_opcode),
    .i_cmd_ext_en       (w_cmd_ext_en),
    .i_cmd_ext          (w_cmd_ext),
    .i_cmd_addr         (w_cmd_addr),
    .i_cmd_addr_bytes   (w_cmd_addr_bytes),
    .i_cmd_mode_value   (w_cmd_mode_value),
    .i_cmd_mode_count   (w_cmd_mode_count),
    .i_cmd_dummy_cycles (w_cmd_dummy_cycles),
    .i_cmd_rd           (w_cmd_rd),
    .i_cmd_word_len_m1  (w_cmd_word_len_m1),
    .i_cmd_byte_count   (w_cmd_byte_count),
    .i_tx_data          (i_tx_data),
    .i_tx_empty         (i_tx_empty),
    .o_tx_pop           (w_sdr_tx_pop),
    .i_rx_full          (i_rx_full),
    .i_rx_stall         (i_rx_stall),
    .o_rx_data          (w_sdr_rx_data),
    .o_rx_push          (w_sdr_rx_push),
    .o_smp_clr          (w_smp_ctl[6]),
    .o_smp_en           (w_smp_ctl[5]),
    .o_smp_lanes        (w_smp_ctl[4:1]),
    .o_smp_lsb_first    (w_smp_ctl[0]),
    .i_rx_acc           (w_rx_acc),
    .o_clk_spi_ctrl     (w_sdr_sclk),
    .o_spi_cs_ctrl_n    (w_sdr_cs_n),
    .o_spi_io_o         (w_sdr_io_o),
    .o_spi_io_oe        (w_sdr_io_oe),
    .o_busy             (w_sdr_busy),
    .o_done             (w_sdr_done),
    .o_fl_err           (w_sdr_fl_err),
    .o_tx_err           (w_sdr_tx_err),
    .o_rx_err           (w_sdr_rx_err)
  );

  // Signals for the checkers.
  assign o_smp_ctl = w_smp_ctl;
  assign o_rx_acc = w_rx_acc;
  assign o_sdr_pads = {w_sdr_sclk, w_sdr_cs_n, w_sdr_io_o, w_sdr_io_oe};

  // The pads are sampled once, in the main core.
  generate
    if (PARA_COPY == 32'd0) begin : gen_sampler
      m_ospi_sdr_sampler u_sdr_sampler (
        .i_clk_serial   (i_clk_serial),
        .i_rst_n_serial (i_rst_n_serial),
        .i_clr          (w_smp_ctl[6]),
        .i_sample       (w_smp_ctl[5]),
        .i_lanes        (w_smp_ctl[4:1]),
        .i_lsb_first    (w_smp_ctl[0]),
        .i_spi_io_i     (i_spi_io_i),
        .o_rx_acc       (w_rx_acc)
      );
    end else begin : gen_sampler_ref
      // The copy takes the value of the main sampler.
      assign w_rx_acc = i_rx_acc;
    end
  endgenerate

  generate
    if (PARA_SPI_MODE == LPARA_MODE_OSPI) begin : gen_ddr
      logic        w_ddr_valid;
      logic        w_ddr_ready;
      logic        w_ddr_tx_pop;
      logic [31:0] w_ddr_rx_data;
      logic        w_ddr_rx_push;
      logic        w_ddr_pad_sel;
      logic        w_ddr_sclk;
      logic [PARA_NUM_CS-1:0] w_ddr_cs_n;
      logic [7:0]  w_ddr_io_o;
      logic [7:0]  w_ddr_io_oe;
      logic        w_ddr_busy;
      logic        w_ddr_done;
      logic        w_ddr_fl_err;
      logic        w_ddr_tx_err;
      logic        w_ddr_rx_err;
      logic        w_cap_en;
      logic        w_pair_pop;
      logic        w_pair_avail;
      logic [15:0] w_pair_data;

      // The data rate selects the engine; an idle engine leaves its strobes low, CS high and
      // output enables off, so those signals are merged without a select.
      assign w_sdr_valid     = i_cmd_valid & ~w_cmd_ddr & w_ddr_ready;
      assign w_ddr_valid     = i_cmd_valid & w_cmd_ddr & w_sdr_ready;
      assign o_cmd_ready     = w_sdr_ready & w_ddr_ready;
      assign o_tx_pop        = w_sdr_tx_pop | w_ddr_tx_pop;
      assign o_rx_push       = w_sdr_rx_push | w_ddr_rx_push;
      assign o_rx_data       = w_ddr_pad_sel ? w_ddr_rx_data : w_sdr_rx_data;
      assign o_spi_cs_ctrl_n = w_sdr_cs_n & w_ddr_cs_n;
      assign o_spi_io_o      = w_ddr_pad_sel ? w_ddr_io_o : w_sdr_io_o;
      assign o_spi_io_oe     = w_sdr_io_oe | w_ddr_io_oe;
      assign o_busy          = w_sdr_busy | w_ddr_busy;
      assign o_done          = w_sdr_done | w_ddr_done;
      assign o_fl_err        = w_sdr_fl_err | w_ddr_fl_err;
      assign o_tx_err        = w_sdr_tx_err | w_ddr_tx_err;
      assign o_rx_err        = w_sdr_rx_err | w_ddr_rx_err;

      // Signals for the checkers.
      assign o_cap_ctl    = {w_cap_en, w_pair_pop};
      assign o_pair_avail = w_pair_avail;
      assign o_pair_data  = w_pair_data;
      assign o_ddr_pads   = {w_ddr_sclk, w_ddr_cs_n, w_ddr_io_o, w_ddr_io_oe};
      assign o_ddr_sel    = w_ddr_pad_sel;

      // The select changes only while CS is high and both clocks rest.
      VLSIT_CELL_CKMUX2 u_dont_touch_sclk_mux (
        .I0 (w_sdr_sclk),
        .I1 (w_ddr_sclk),
        .S  (w_ddr_pad_sel),
        .Z  (o_clk_spi_ctrl)
      );

      m_ospi_ddr_engine #(
        .PARA_NUM_CS (PARA_NUM_CS)
      ) u_ddr_engine (
        .i_clk_serial       (i_clk_serial),
        .i_rst_n_serial     (i_rst_n_serial),
        .i_en               (i_en),
        .i_target_role      (i_target_role),
        .i_cmd_valid        (w_ddr_valid),
        .o_cmd_ready        (w_ddr_ready),
        .i_cmd_format       (w_cmd_format),
        .i_cmd_octal        (w_cmd_octal),
        .i_cpol             (w_cmd_cpol),
        .i_cpha             (w_cmd_cpha),
        .i_lsb_first        (w_cmd_lsb_first),
        .i_clk_divisor      (w_cmd_divisor),
        .i_cs_setup         (w_cmd_cs_setup),
        .i_cs_hold          (w_cmd_cs_hold),
        .i_cs_high          (w_cmd_cs_high),
        .i_cs_sel           (w_cmd_cs_sel),
        .i_cmd_opcode       (w_cmd_opcode),
        .i_cmd_ext_en       (w_cmd_ext_en),
        .i_cmd_ext          (w_cmd_ext),
        .i_cmd_addr         (w_cmd_addr),
        .i_cmd_addr_bytes   (w_cmd_addr_bytes),
        .i_cmd_mode_count   (w_cmd_mode_count),
        .i_cmd_dummy_cycles (w_cmd_dummy_cycles),
        .i_cmd_rd           (w_cmd_rd),
        .i_cmd_word_len_m1  (w_cmd_word_len_m1),
        .i_cmd_byte_count   (w_cmd_byte_count),
        .i_tx_data          (i_tx_data),
        .i_tx_empty         (i_tx_empty),
        .o_tx_pop           (w_ddr_tx_pop),
        .i_rx_full          (i_rx_full),
        .i_rx_stall         (i_rx_stall),
        .o_rx_data          (w_ddr_rx_data),
        .o_rx_push          (w_ddr_rx_push),
        .o_cap_en           (w_cap_en),
        .o_pair_pop         (w_pair_pop),
        .i_pair_avail       (w_pair_avail),
        .i_pair_data        (w_pair_data),
        .o_pad_sel          (w_ddr_pad_sel),
        .o_clk_spi_ctrl     (w_ddr_sclk),
        .o_spi_cs_ctrl_n    (w_ddr_cs_n),
        .o_spi_io_o         (w_ddr_io_o),
        .o_spi_io_oe        (w_ddr_io_oe),
        .o_busy             (w_ddr_busy),
        .o_done             (w_ddr_done),
        .o_fl_err           (w_ddr_fl_err),
        .o_tx_err           (w_ddr_tx_err),
        .o_rx_err           (w_ddr_rx_err)
      );

      if (PARA_COPY == 32'd0) begin : gen_capture
        m_ospi_dqs_capture u_dqs_capture (
          .i_clk_serial   (i_clk_serial),
          .i_rst_n_serial (i_rst_n_serial),
          .i_scan_mode    (i_scan_mode),
          .i_clk_scan     (i_clk_scan),
          .i_rst_n_scan   (i_rst_n_scan),
          .i_spi_dqs      (i_spi_dqs),
          .i_spi_io_i     (i_spi_io_i),
          .i_cap_en       (w_cap_en),
          .i_pair_pop     (w_pair_pop),
          .o_pair_avail   (w_pair_avail),
          .o_pair_data    (w_pair_data)
        );
      end else begin : gen_capture_ref
        // The copy takes the pairs of the main capture.
        assign w_pair_avail = i_pair_avail;
        assign w_pair_data  = i_pair_data;
      end
    end else begin : gen_sdr
      // Without the DDR engine the SDR engine owns every signal; the strobe input is not used.
      assign w_sdr_valid     = i_cmd_valid;
      assign o_cmd_ready     = w_sdr_ready;
      assign o_tx_pop        = w_sdr_tx_pop;
      assign o_rx_push       = w_sdr_rx_push;
      assign o_rx_data       = w_sdr_rx_data;
      assign o_clk_spi_ctrl  = w_sdr_sclk;
      assign o_spi_cs_ctrl_n = w_sdr_cs_n;
      assign o_spi_io_o      = w_sdr_io_o;
      assign o_spi_io_oe     = w_sdr_io_oe;
      assign o_busy          = w_sdr_busy;
      assign o_done          = w_sdr_done;
      assign o_fl_err        = w_sdr_fl_err;
      assign o_tx_err        = w_sdr_tx_err;
      assign o_rx_err        = w_sdr_rx_err;
      assign o_cap_ctl       = 2'b00;
      assign o_pair_avail    = 1'b0;
      assign o_pair_data     = 16'd0;
      assign o_ddr_pads      = {1'b0, {PARA_NUM_CS{1'b1}}, 16'd0};
      assign o_ddr_sel       = 1'b0;
    end
  endgenerate

endmodule
