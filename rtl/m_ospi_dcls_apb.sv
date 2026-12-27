/*
 * Project      : OSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-26
 * Description  : Lockstep copy of the APB domain (SM-10B): APB decode and the APB side of the
 *                indirect command, all in i_clk_apb. The registers have their own protection
 *                (SM-09).
 */
`timescale 1ns/1ps

module m_ospi_dcls_apb #(
  localparam logic [31:0] LPARA_DATA_W = 32'd32,
  localparam logic [31:0] LPARA_IN_W = 32'd272,
  localparam logic [31:0] LPARA_OUT_W = 32'd312,
  localparam logic [31:0] LPARA_PSLVERR_POS = 32'd152,
  localparam logic [31:0] LPARA_PRDATA_POS = 32'd153
) (
  // Clock and reset of the region; no other clock enters
  input  wire                    i_clk_apb,
  input  wire                    i_rst_n_apb,

  // Scan test controls
  input  wire                    i_scan_mode,
  input  wire                    i_rst_n_scan,

  // Inputs of the region and outputs of the main logic, packed as listed below
  input  wire  [LPARA_IN_W-1:0]  i_in,
  input  wire  [LPARA_OUT_W-1:0] i_main_out,

  // Self-test and result
  input  wire                    i_inject,
  output logic                   o_alarm,
  output logic                   o_fatal
);

  // Delayed inputs of the copy.
  logic w_i_psel;
  logic w_i_penable;
  logic w_i_pwrite;
  logic [15:0] w_i_paddr;
  logic [31:0] w_i_pwdata;
  logic [3:0] w_i_pstrb;
  logic [2:0] w_i_pprot;
  logic w_i_csr_pready;
  logic [31:0] w_i_csr_prdata;
  logic w_i_csr_pslverr;
  logic w_i_tx_full;
  logic w_i_rx_empty;
  logic [31:0] w_i_rx_data;
  logic w_i_rx_bad;
  logic w_i_role;
  logic w_i_tgt_cs;
  logic w_i_head_full;
  logic w_i_role_lock;
  logic w_i_start;
  logic w_i_ctrl_en;
  logic [133:0] w_i_cmd_cfg;
  logic w_i_src_ready;
  logic w_i_rsp_valid;
  logic [1:0] w_i_rsp_data;
  logic w_i_abort;

  // Outputs of the copy.
  logic w_o_csr_psel;
  logic w_o_csr_penable;
  logic w_o_csr_pwrite;
  logic [15:0] w_o_csr_paddr;
  logic [31:0] w_o_csr_pwdata;
  logic [3:0] w_o_csr_pstrb;
  logic [2:0] w_o_csr_pprot;
  logic w_o_tx_push;
  logic [31:0] w_o_tx_data;
  logic w_o_rx_pop;
  logic w_o_head_push;
  logic [31:0] w_o_head_data;
  logic w_o_role_veto;
  logic w_o_pready;
  logic [31:0] w_o_prdata_ok;
  logic w_o_pslverr;
  logic w_o_start_we;
  logic w_o_busy;
  logic w_o_done;
  logic w_o_err;
  logic w_o_src_valid;
  logic [146:0] w_o_src_data;

  logic [LPARA_IN_W-1:0] w_in_dly;
  logic [LPARA_OUT_W-1:0] w_main_out;
  logic [LPARA_OUT_W-1:0] w_copy_out;
  logic w_rst_n_copy;

  // Unpack the inputs and pack the outputs in the order used by the top module.
  assign {
    w_i_psel, w_i_penable, w_i_pwrite, w_i_paddr, w_i_pwdata, w_i_pstrb, w_i_pprot, w_i_csr_pready,
    w_i_csr_prdata, w_i_csr_pslverr, w_i_tx_full, w_i_rx_empty, w_i_rx_data, w_i_rx_bad, w_i_role,
    w_i_tgt_cs, w_i_head_full, w_i_role_lock, w_i_start, w_i_ctrl_en, w_i_cmd_cfg, w_i_src_ready,
    w_i_rsp_valid, w_i_rsp_data, w_i_abort
  } = w_in_dly;
  // Outputs of the copy, in the same order as the main outputs.
  assign w_copy_out = {
    w_o_csr_psel, w_o_csr_penable, w_o_csr_pwrite, w_o_csr_paddr, w_o_csr_pwdata, w_o_csr_pstrb,
    w_o_csr_pprot, w_o_tx_push, w_o_tx_data, w_o_rx_pop, w_o_head_push, w_o_head_data,
    w_o_role_veto, w_o_pready, w_o_prdata_ok, w_o_pslverr, w_o_start_we, w_o_busy, w_o_done,
    w_o_err, w_o_src_valid, w_o_src_data
  };

  m_ospi_dcls_cmp #(
    .PARA_IN_W  (LPARA_IN_W),
    .PARA_OUT_W (LPARA_OUT_W)
  ) u_dcls_cmp (
    .i_clk_dom    (i_clk_apb),
    .i_rst_n_dom  (i_rst_n_apb),
    .i_scan_mode  (i_scan_mode),
    .i_rst_n_scan (i_rst_n_scan),
    .i_inject     (i_inject),
    .i_in         (i_in),
    .o_in_dly     (w_in_dly),
    .o_rst_n_copy (w_rst_n_copy),
    .i_main_out   (w_main_out),
    .i_copy_out   (w_copy_out),
    .o_alarm      (o_alarm),
    .o_fatal      (o_fatal)
  );

  logic [31:0] w_prdata;

  // Read data of an access that ends with an error is not compared: the FIFO output of an empty
  // queue has no defined value.
  assign w_o_prdata_ok = w_prdata & {LPARA_DATA_W{~w_o_pslverr}};
  // The same for the main outputs.
  always_comb begin : p_com_main_out
    w_main_out = i_main_out;
    w_main_out[LPARA_PRDATA_POS +: LPARA_DATA_W] = i_main_out[LPARA_PRDATA_POS +: LPARA_DATA_W] &
                                                   {LPARA_DATA_W{~i_main_out[LPARA_PSLVERR_POS]}};
  end

  m_ospi_apb_decode u_apb_decode (
    .i_clk_apb          (i_clk_apb),
    .i_rst_n_apb        (w_rst_n_copy),
    .i_apb_psel         (w_i_psel),
    .i_apb_penable      (w_i_penable),
    .i_apb_pwrite       (w_i_pwrite),
    .i_apb_paddr        (w_i_paddr),
    .i_apb_pwdata       (w_i_pwdata),
    .i_apb_pstrb        (w_i_pstrb),
    .i_apb_pprot        (w_i_pprot),
    .o_csr_psel         (w_o_csr_psel),
    .o_csr_penable      (w_o_csr_penable),
    .o_csr_pwrite       (w_o_csr_pwrite),
    .o_csr_paddr        (w_o_csr_paddr),
    .o_csr_pwdata       (w_o_csr_pwdata),
    .o_csr_pstrb        (w_o_csr_pstrb),
    .o_csr_pprot        (w_o_csr_pprot),
    .i_csr_pready       (w_i_csr_pready),
    .i_csr_prdata       (w_i_csr_prdata),
    .i_csr_pslverr      (w_i_csr_pslverr),
    .i_tx_full          (w_i_tx_full),
    .i_rx_empty         (w_i_rx_empty),
    .i_rx_data          (w_i_rx_data),
    .i_rx_bad           (w_i_rx_bad),
    .i_role_target      (w_i_role),
    .i_tgt_cs_active    (w_i_tgt_cs),
    .i_tgt_tx_head_full (w_i_head_full),
    .i_role_lock        (w_i_role_lock),
    .o_tx_push          (w_o_tx_push),
    .o_tx_data          (w_o_tx_data),
    .o_rx_pop           (w_o_rx_pop),
    .o_tgt_tx_head_push (w_o_head_push),
    .o_tgt_tx_head_data (w_o_head_data),
    .o_role_veto        (w_o_role_veto),
    .o_apb_pready       (w_o_pready),
    .o_apb_prdata       (w_prdata),
    .o_apb_pslverr      (w_o_pslverr)
  );

  m_ospi_indirect u_indirect (
    .i_clk_apb           (i_clk_apb),
    .i_rst_n_apb         (w_rst_n_copy),
    .i_cmd_start         (w_i_start),
    .i_ctrl_en           (w_i_ctrl_en),
    .i_ctrl_role         (w_i_role),
    .i_tgt_cs_active     (w_i_tgt_cs),
    .i_ctrl_cpol         (w_i_cmd_cfg[133]),
    .i_ctrl_cpha         (w_i_cmd_cfg[132]),
    .i_ctrl_lsb_first    (w_i_cmd_cfg[131]),
    .i_ctrl_divisor      (w_i_cmd_cfg[130:115]),
    .i_cs_setup          (w_i_cmd_cfg[114:107]),
    .i_cs_hold           (w_i_cmd_cfg[106:99]),
    .i_cs_high           (w_i_cmd_cfg[98:91]),
    .i_cs_sel            (w_i_cmd_cfg[90:87]),
    .i_frame_word_len_m1 (w_i_cmd_cfg[86:81]),
    .i_cmd_ddr           (w_i_cmd_cfg[80]),
    .i_cmd_octal         (w_i_cmd_cfg[79]),
    .i_cmd_ext_en        (w_i_cmd_cfg[78]),
    .i_cmd_ext           (w_i_cmd_cfg[77:70]),
    .i_cmd_format        (w_i_cmd_cfg[69:67]),
    .i_cmd_opcode        (w_i_cmd_cfg[66:59]),
    .i_cmd_addr          (w_i_cmd_cfg[58:27]),
    .i_cmd_addr_bytes    (w_i_cmd_cfg[26:25]),
    .i_cmd_dummy_cycles  (w_i_cmd_cfg[24:17]),
    .i_cmd_rd            (w_i_cmd_cfg[16]),
    .i_cmd_byte_count    (w_i_cmd_cfg[15:0]),
    .o_cmd_start_hw_we   (w_o_start_we),
    .o_cmd_start_hw_data (),
    .o_busy              (w_o_busy),
    .o_done_event        (w_o_done),
    .o_err_event         (w_o_err),
    .o_cmd_src_valid     (w_o_src_valid),
    .i_cmd_src_ready     (w_i_src_ready),
    .o_cmd_src_data      (w_o_src_data),
    .i_rsp_dst_valid     (w_i_rsp_valid),
    .i_rsp_dst_data      (w_i_rsp_data),
    .o_rsp_dst_ready     (),
    .i_abort             (w_i_abort)
  );
endmodule
