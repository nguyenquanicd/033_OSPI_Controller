/*
 * Project      : OSPI_Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-26
 * Description  : Lockstep copy of the APB domain (SM-10B): APB decode, the APB side of the indirect
 *                command, the FIFO strobes, the status and interrupt logic and the send logic of
 *                the configuration, all in i_clk_apb. The registers have their own check (SM-09).
 *                It also compares the controller events of two crossings; both synchronizers are
 *                outside of this module.
 */
`timescale 1ns/1ps

module m_ospi_dcls_apb #(
  localparam logic [31:0] LPARA_DATA_W = 32'd32,
  localparam logic [31:0] LPARA_CFG_W = 32'd119,
  localparam logic [31:0] LPARA_CTRL_W = 32'd3,
  localparam logic [31:0] LPARA_EVENT_W = 32'd3,
  localparam logic [31:0] LPARA_ASIL_D = 32'd2,
  localparam logic [31:0] LPARA_IN_W = 32'd495,
  localparam logic [31:0] LPARA_OUT_W = 32'd412,
  localparam logic [31:0] LPARA_PSLVERR_POS = 32'd152,
  localparam logic [31:0] LPARA_PRDATA_POS = 32'd153,
  localparam logic [31:0] LPARA_RX_DATA_POS = 32'd368,
  localparam logic [31:0] LPARA_RX_EMPTY_POS = 32'd400
) (
  // Clock and reset of the region; no other clock enters
  input  wire                      i_clk_apb,
  input  wire                      i_rst_n_apb,

  // Scan test controls
  input  wire                      i_scan_mode,
  input  wire                      i_rst_n_scan,

  // Inputs of the region and outputs of the main logic, packed as listed below
  input  wire  [LPARA_IN_W-1:0]    i_in,
  input  wire  [LPARA_OUT_W-1:0]   i_main_out,

  // Controller events of the functional crossing and of the second crossing
  input  wire  [LPARA_EVENT_W-1:0] i_event_main,
  input  wire  [LPARA_EVENT_W-1:0] i_event_dup,

  // Self-test and result
  input  wire                      i_inject,
  input  wire                      i_inject_event,
  output logic                     o_alarm,
  output logic                     o_fatal
);

  // Delayed inputs of the copy.
  logic w_i_raw_psel;
  logic w_i_en;
  logic w_i_ctrl_tx_full;
  logic w_i_ctrl_tx_nonempty;
  logic w_i_ctrl_rx_full;
  logic w_i_ctrl_rx_empty;
  logic [31:0] w_i_ctrl_rx_data;
  logic w_i_tgt_tx_full;
  logic w_i_tgt_tx_nonempty;
  logic w_i_tgt_rx_full;
  logic w_i_tgt_rx_empty;
  logic [31:0] w_i_tgt_rx_data;
  logic w_i_rx_chk_valid;
  logic w_i_rx_chk_bad;
  logic w_i_ctrl_busy;
  logic w_i_xip_active;
  logic [2:0] w_i_ctrl_event;
  logic [1:0] w_i_tgt_err_tgl;
  logic w_i_tgt_partial;
  logic w_i_tgt_cfg_err;
  logic w_i_tgt_done;
  logic w_i_safe_rx_err;
  logic [3:0] w_i_irq_inj;
  logic [3:0] w_i_irq_raw;
  logic [3:0] w_i_irq_en;
  logic [LPARA_CFG_W-1:0] w_i_cfg;
  logic w_i_cfg_refresh;
  logic w_i_cfg_ready;
  logic w_i_ctrl_refresh;
  logic w_i_ctrl_ready;
  logic w_i_mbx_ready;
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
  logic w_o_target;
  logic w_o_word_len_ok;
  logic [5:0] w_o_word_bits;
  logic w_o_sts_tx_full;
  logic w_o_sts_tx_empty;
  logic w_o_sts_rx_full;
  logic w_o_sts_rx_empty;
  logic [31:0] w_o_sts_rx_data_ok;
  logic w_o_sts_rx_bad;
  logic w_o_sts_busy;
  logic w_o_role_lock;
  logic [3:0] w_o_irq_set;
  logic [3:0] w_o_irq_sts;
  logic [2:0] w_o_err_code;
  logic w_o_int;
  logic w_o_ctrl_tx_push;
  logic w_o_ctrl_rx_pop;
  logic w_o_tgt_tx_push;
  logic w_o_tgt_rx_pop;
  logic w_o_veto_event;
  logic [31:0] w_o_push_data;
  logic w_o_cfg_valid;
  logic w_o_ctrl_valid;
  logic w_o_cmd_ready;
  logic w_o_mbx_valid;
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
  logic w_cmp_alarm;
  logic w_event_alarm;

  // Unpack the inputs and pack the outputs in the order used by the top module.
  assign {
    w_i_raw_psel, w_i_en, w_i_ctrl_tx_full, w_i_ctrl_tx_nonempty, w_i_ctrl_rx_full,
    w_i_ctrl_rx_empty, w_i_ctrl_rx_data, w_i_tgt_tx_full, w_i_tgt_tx_nonempty, w_i_tgt_rx_full,
    w_i_tgt_rx_empty, w_i_tgt_rx_data, w_i_rx_chk_valid, w_i_rx_chk_bad, w_i_ctrl_busy,
    w_i_xip_active, w_i_ctrl_event, w_i_tgt_err_tgl, w_i_tgt_partial, w_i_tgt_cfg_err, w_i_tgt_done,
    w_i_safe_rx_err, w_i_irq_inj, w_i_irq_raw, w_i_irq_en, w_i_cfg, w_i_cfg_refresh, w_i_cfg_ready,
    w_i_ctrl_refresh, w_i_ctrl_ready, w_i_mbx_ready,
    w_i_psel, w_i_penable, w_i_pwrite, w_i_paddr, w_i_pwdata, w_i_pstrb, w_i_pprot, w_i_csr_pready,
    w_i_csr_prdata, w_i_csr_pslverr, w_i_tx_full, w_i_rx_empty, w_i_rx_data, w_i_rx_bad, w_i_role,
    w_i_tgt_cs, w_i_head_full, w_i_role_lock, w_i_start, w_i_ctrl_en, w_i_cmd_cfg, w_i_src_ready,
    w_i_rsp_valid, w_i_rsp_data, w_i_abort
  } = w_in_dly;
  // Outputs of the copy, in the same order as the main outputs.
  assign w_copy_out = {
    w_o_target, w_o_word_len_ok, w_o_word_bits, w_o_sts_tx_full, w_o_sts_tx_empty, w_o_sts_rx_full,
    w_o_sts_rx_empty, w_o_sts_rx_data_ok, w_o_sts_rx_bad, w_o_sts_busy, w_o_role_lock, w_o_irq_set,
    w_o_irq_sts, w_o_err_code, w_o_int, w_o_ctrl_tx_push, w_o_ctrl_rx_pop, w_o_tgt_tx_push,
    w_o_tgt_rx_pop, w_o_veto_event, w_o_push_data, w_o_cfg_valid, w_o_ctrl_valid, w_o_cmd_ready,
    w_o_mbx_valid,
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
    .o_alarm      (w_cmp_alarm),
    .o_fatal      (o_fatal)
  );

  // Second crossing of the controller events. A lost or an added event is reported, but it does not
  // stop the IP: the interrupt causes are already visible to software.
  m_ospi_event_chk #(
    .PARA_EVENT_W (LPARA_EVENT_W)
  ) u_event_chk (
    .i_clk_dom    (i_clk_apb),
    .i_rst_n_dom  (i_rst_n_apb),
    .i_event_main (i_event_main),
    .i_event_dup  (i_event_dup),
    .i_inject     (i_inject_event),
    .o_alarm      (w_event_alarm)
  );

  // Both results use one status bit.
  assign o_alarm = w_cmp_alarm | w_event_alarm;

  logic [31:0] w_prdata;
  logic [31:0] w_sts_rx_data;

  // Read data of an access that ends with an error is not compared: the FIFO output of an empty
  // queue has no defined value.
  assign w_o_prdata_ok = w_prdata & {LPARA_DATA_W{~w_o_pslverr}};
  assign w_o_sts_rx_data_ok = w_sts_rx_data & {LPARA_DATA_W{~w_o_sts_rx_empty}};
  // The same for the main outputs.
  always_comb begin : p_com_main_out
    w_main_out = i_main_out;
    w_main_out[LPARA_PRDATA_POS +: LPARA_DATA_W] = i_main_out[LPARA_PRDATA_POS +: LPARA_DATA_W] &
                                                   {LPARA_DATA_W{~i_main_out[LPARA_PSLVERR_POS]}};
    w_main_out[LPARA_RX_DATA_POS +: LPARA_DATA_W] = i_main_out[LPARA_RX_DATA_POS +: LPARA_DATA_W] &
                                                    {LPARA_DATA_W{~i_main_out[LPARA_RX_EMPTY_POS]}};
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

  // The copies below take the strobes and events of the copies above, so a fault in one copy cannot
  // hide in the next one.
  m_ospi_fifo_strobe u_fifo_strobe (
    .i_clk_apb      (i_clk_apb),
    .i_rst_n_apb    (w_rst_n_copy),
    .i_apb_psel     (w_i_raw_psel),
    .i_role_target  (w_i_role),
    .i_tx_push      (w_o_tx_push),
    .i_tx_data      (w_o_tx_data),
    .i_rx_pop       (w_o_rx_pop),
    .i_role_veto    (w_o_role_veto),
    .o_ctrl_tx_push (w_o_ctrl_tx_push),
    .o_ctrl_rx_pop  (w_o_ctrl_rx_pop),
    .o_tgt_tx_push  (w_o_tgt_tx_push),
    .o_tgt_rx_pop   (w_o_tgt_rx_pop),
    .o_tx_data      (w_o_push_data),
    .o_role_veto    (w_o_veto_event)
  );

  m_ospi_apb_sts #(
    .PARA_ASIL_TARGET (LPARA_ASIL_D)
  ) u_apb_sts (
    .i_ctrl_en          (w_i_en),
    .i_ctrl_role        (w_i_role),
    .i_word_len_m1      (w_i_cmd_cfg[86:81]),
    .o_target           (w_o_target),
    .o_word_len_ok      (w_o_word_len_ok),
    .o_word_bits        (w_o_word_bits),
    .i_ctrl_tx_full     (w_i_ctrl_tx_full),
    .i_ctrl_tx_nonempty (w_i_ctrl_tx_nonempty),
    .i_ctrl_rx_full     (w_i_ctrl_rx_full),
    .i_ctrl_rx_empty    (w_i_ctrl_rx_empty),
    .i_ctrl_rx_data     (w_i_ctrl_rx_data),
    .i_tgt_tx_full      (w_i_tgt_tx_full),
    .i_tgt_tx_nonempty  (w_i_tgt_tx_nonempty),
    .i_tgt_rx_full      (w_i_tgt_rx_full),
    .i_tgt_rx_empty     (w_i_tgt_rx_empty),
    .i_tgt_rx_data      (w_i_tgt_rx_data),
    .i_rx_bad           (1'b0),
    .i_rx_chk_valid     (w_i_rx_chk_valid),
    .i_rx_chk_bad       (w_i_rx_chk_bad),
    .o_tx_full          (w_o_sts_tx_full),
    .o_tx_empty         (w_o_sts_tx_empty),
    .o_rx_full          (w_o_sts_rx_full),
    .o_rx_empty         (w_o_sts_rx_empty),
    .o_rx_data          (w_sts_rx_data),
    .o_rx_bad           (w_o_sts_rx_bad),
    .i_ctrl_busy        (w_i_ctrl_busy),
    .i_ind_busy         (w_o_busy),
    .i_xip_active       (w_i_xip_active),
    .i_tgt_cs_active    (w_i_tgt_cs),
    .o_busy             (w_o_sts_busy),
    .o_role_lock        (w_o_role_lock)
  );

  m_ospi_irq u_irq (
    .i_clk_apb            (i_clk_apb),
    .i_rst_n_apb          (w_rst_n_copy),
    .i_ctrl_event         (w_i_ctrl_event),
    .i_ind_done           (w_o_done),
    .i_ind_err            (w_o_err),
    .i_tgt_err_tgl        (w_i_tgt_err_tgl),
    .i_tgt_rx_partial_err (w_i_tgt_partial),
    .i_tgt_frame_cfg_err  (w_i_tgt_cfg_err),
    .i_tgt_frame_done     (w_i_tgt_done),
    .i_role_veto          (w_o_veto_event),
    .i_safe_rx_err        (w_i_safe_rx_err),
    .i_irq_inj            (w_i_irq_inj),
    .i_irq_raw            (w_i_irq_raw),
    .i_irq_en             (w_i_irq_en),
    .o_irq_set            (w_o_irq_set),
    .o_irq_sts            (w_o_irq_sts),
    .o_err_code           (w_o_err_code),
    .o_int                (w_o_int)
  );

  m_ospi_cfg_send #(
    .PARA_CFG_W  (LPARA_CFG_W),
    .PARA_CTRL_W (LPARA_CTRL_W)
  ) u_cfg_send (
    .i_clk_apb      (i_clk_apb),
    .i_rst_n_apb    (w_rst_n_copy),
    .i_cfg          (w_i_cfg),
    .i_cfg_refresh  (w_i_cfg_refresh),
    .i_cfg_ready    (w_i_cfg_ready),
    .o_cfg_valid    (w_o_cfg_valid),
    .i_ctrl         ({w_i_cmd_cfg[133], w_i_en, w_i_role}),
    .i_ctrl_refresh (w_i_ctrl_refresh),
    .i_ctrl_ready   (w_i_ctrl_ready),
    .o_ctrl_valid   (w_o_ctrl_valid),
    .i_cmd_valid    (w_o_src_valid),
    .o_cmd_ready    (w_o_cmd_ready),
    .o_mbx_valid    (w_o_mbx_valid),
    .i_mbx_ready    (w_i_mbx_ready)
  );
endmodule
