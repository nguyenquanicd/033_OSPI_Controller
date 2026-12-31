// Shared environment of tb_ospi: clocks, DUT, peripherals, checkers, bus drivers, coverage.
  localparam [15:0] A_CTRL = 16'h00, A_CLKDIV = 16'h04, A_FRAME = 16'h08, A_XIP_CFG = 16'h0C,
                    A_XIP_MODE = 16'h10, A_CMD = 16'h14, A_ADDR = 16'h18, A_LEN = 16'h1C,
                    A_STS = 16'h20, A_RAW = 16'h24, A_IEN = 16'h28, A_INJ = 16'h2C, A_ISTS = 16'h30,
                    A_CS = 16'h34, A_ID = 16'h38, A_TXF = 16'h1000, A_RXF = 16'h1004, A_HEAD = 16'h1008,
                    A_OPEXT = 16'h3C, A_CAP = 16'h40;
  localparam [31:0] R_DONE = 1, R_TX = 2, R_RX = 4, R_FL = 8;
  localparam integer FLASH_AW = 17, FLASH_SZ = 1 << FLASH_AW;
  localparam integer BB = DW / 8;
  localparam integer IOW = (SPIM == 0) ? 2 : (SPIM == 1) ? 4 : 8;   // data pads of the build

  // ------------------------------------------------------------ clocks and reset
  real Tapb = 10.0, Taxi = 8.0, Tser = 6.0;
  integer clkset = 0;
  reg clk_apb = 0, clk_axi = 0, clk_ser = 0, rst_n = 1;
  initial begin
    if (!$value$plusargs("CLK=%d", clkset)) clkset = 0;
    case (clkset)
      1: begin Tapb = 1.668; Taxi = 1.672; Tser = 1.664; end    // all near 600 MHz, drifting phases
      2: begin Tapb = 20.0;  Taxi = 1.668; Tser = 3.0;   end    // slow APB
      3: begin Tapb = 1.668; Taxi = 20.0;  Tser = 1.664; end    // slow AXI
      default: ;
    endcase
    fork
      forever #(Tapb / 2.0) clk_apb = ~clk_apb;
      begin #0.7; forever #(Taxi / 2.0) clk_axi = ~clk_axi; end
      begin #1.1; forever #(Tser / 2.0) clk_ser = ~clk_ser; end
    join
  end

  // ------------------------------------------------------------ random numbers from one seed
  integer seed = 1, seed0 = 1;
  function integer rnd(input integer lo, input integer hi);
    integer r; begin r = $random(seed) & 32'h7FFF_FFFF; rnd = lo + (r % (hi - lo + 1)); end
  endfunction
  function [31:0] rnd32(input integer dummy); rnd32 = $random(seed); endfunction
  function integer imin(input integer a, input integer b); imin = (a < b) ? a : b; endfunction

  // ------------------------------------------------------------ DUT
  reg psel = 0, penable = 0, pwrite = 0; reg [15:0] paddr = 0; reg [31:0] pwdata = 0;
  reg [3:0] pstrb = 0; reg [2:0] pprot = 0; wire pready, pslverr, irq; wire [31:0] prdata;
  reg [AW-1:0] awaddr = 0, araddr = 0; reg [IDW-1:0] awid = 0, arid = 0; reg [7:0] awlen = 0, arlen = 0;
  reg [2:0] awsize = 0, arsize = 0; reg [1:0] awburst = 0, arburst = 0; reg awvalid = 0, arvalid = 0, arlock = 0;
  reg [DW-1:0] wdata = 0; reg [BB-1:0] wstrb = 0; reg wlast = 0, wvalid = 0, bready = 0, rready = 0;
  wire awready, wready, bvalid, arready, rvalid, rlast; wire [IDW-1:0] bid, rid; wire [1:0] bresp, rresp;
  wire [DW-1:0] rdata; wire sclk; wire [7:0] io_i, io_o, io_oe; wire dqs; wire [NCS-1:0] cs_n;
  reg h_sclk = 0, h_cs_n = 0, h_mosi = 1, host_on = 0;

  wire [IOW-1:0] pin_o, pin_oe; assign io_o = {{8{1'b0}}, pin_o}; assign io_oe = {{8{1'b0}}, pin_oe};
  // Safety ports. NO_ASIL builds the bench for an RTL copy without PARA_ASIL_TARGET (version 1.0).
  wire alarm_p, alarm_n, mon_apb, mon_axi, mon_ser; reg [7:0] bad_ar = 0, bad_a = 0, bad_w = 0;  // bad_*: code errors on purpose
  wire [7:0] ar_code, a_code, w_code, r_code, r_exp; wire [DW/4-1:0] axr_code, axr_exp;
  ospi_bus_code #(AW + IDW + 14) bc_ar (.d({araddr, arid, arlen, arsize, arburst, arlock}), .c(ar_code));
  ospi_bus_code #(20) bc_a (.d({pprot, pwrite, paddr}), .c(a_code));
  ospi_bus_code #(36) bc_w (.d({pstrb, pwdata}), .c(w_code));
  ospi_bus_code #(33) bc_r (.d({pslverr, prdata}), .c(r_exp));
  genvar gc; generate for (gc = 0; gc < DW / 32; gc = gc + 1) begin : g_rc ospi_bus_code #(IDW + 35) bc_x (.d({rid, rlast, rresp, rdata[32*gc +: 32]}), .c(axr_exp[8*gc +: 8])); end endgenerate
  m_ospi #(.PARA_SPI_MODE(SPIM), .PARA_AXI_ADDR_W(AW), .PARA_AXI_DATA_W(DW), .PARA_AXI_ID_W(IDW), .PARA_AXI_MAX_BURST(MAXB),
    .PARA_XIP_BASE_ADDR(XBASE), .PARA_XIP_SIZE_BYTES(XSIZE), .PARA_NUM_CS(NCS), .PARA_FIFO_DEPTH(DEPTH)
`ifndef NO_ASIL
    , .PARA_ASIL_TARGET(ASIL)
`endif
    ) dut (
    .i_clk_apb(clk_apb), .i_rst_n_apb(rst_n), .i_clk_axi(clk_axi), .i_rst_n_axi(rst_n),
    .i_clk_serial(clk_ser), .i_rst_n_serial(rst_n), .i_scan_mode(1'b0), .i_clk_scan(1'b0), .i_rst_n_scan(1'b0),
    .i_apb_psel(psel), .i_apb_penable(penable), .i_apb_pwrite(pwrite), .i_apb_paddr(paddr), .i_apb_pwdata(pwdata),
    .i_apb_pstrb(pstrb), .i_apb_pprot(pprot), .o_apb_pready(pready), .o_apb_prdata(prdata), .o_apb_pslverr(pslverr),
    .i_axi_awaddr(awaddr), .i_axi_awid(awid), .i_axi_awlen(awlen), .i_axi_awsize(awsize), .i_axi_awburst(awburst),
    .i_axi_awlock(1'b0), .i_axi_awcache(4'h0), .i_axi_awprot(3'h0), .i_axi_awqos(4'h0), .i_axi_awregion(4'h0),
    .i_axi_awvalid(awvalid), .o_axi_awready(awready), .i_axi_wdata(wdata), .i_axi_wstrb(wstrb), .i_axi_wlast(wlast),
    .i_axi_wvalid(wvalid), .o_axi_wready(wready), .o_axi_bid(bid), .o_axi_bresp(bresp), .o_axi_bvalid(bvalid),
    .i_axi_bready(bready), .i_axi_araddr(araddr), .i_axi_arid(arid), .i_axi_arlen(arlen), .i_axi_arsize(arsize),
    .i_axi_arburst(arburst), .i_axi_arlock(arlock), .i_axi_arcache(4'h0), .i_axi_arprot(3'h0), .i_axi_arqos(4'h0),
    .i_axi_arregion(4'h0), .i_axi_arvalid(arvalid), .o_axi_arready(arready), .o_axi_rid(rid), .o_axi_rdata(rdata),
    .o_axi_rresp(rresp), .o_axi_rlast(rlast), .o_axi_rvalid(rvalid), .i_axi_rready(rready),
    .o_clk_spi_ctrl(sclk), .i_clk_spi_tgt(h_sclk), .i_spi_cs_tgt_n(h_cs_n), .i_spi_io_i(io_i[IOW-1:0]), .o_spi_io_o(pin_o),
    .o_spi_io_oe(pin_oe), .i_spi_dqs(dqs), .o_spi_cs_ctrl_n(cs_n), .o_int_ospi(irq)
`ifndef NO_ASIL
    , .o_safety_alarm_p(alarm_p), .o_safety_alarm_n(alarm_n), .o_rst_n_apb_mon(mon_apb), .o_rst_n_axi_mon(mon_axi), .o_rst_n_serial_mon(mon_ser),
    .i_axi_ar_code(ar_code ^ bad_ar), .o_axi_r_code(axr_code), .i_apb_a_code(a_code ^ bad_a), .i_apb_w_code(w_code ^ bad_w), .o_apb_r_code(r_code)
`endif
    );
  // No false alarm, and right codes on the outputs. A test that provokes an alarm sets alarm_ok.
  integer n_alarm = 0, n_code = 0; reg alarm_ok = 0, had_rst = 0;   // the first reset defines the flops
  always @(negedge rst_n) had_rst = 1;
`ifdef NO_ASIL
  assign alarm_p = 0, alarm_n = 1;
`else
  always @(posedge clk_apb) if (rst_n && had_rst) begin
    if (!alarm_ok && (alarm_p !== 1'b0 || alarm_n !== 1'b1)) begin n_alarm = n_alarm + 1; if (n_alarm < 4) $display("  CHECK FAIL %0t: false alarm, rails %b%b, status %h", $time, alarm_p, alarm_n, dut.w_alm_sts); end
    if (ASIL == 2 && psel && penable && pready && r_code !== r_exp && ^prdata !== 1'bx) begin n_code = n_code + 1; if (n_code < 4) $display("  CHECK FAIL %0t: APB read code", $time); end
  end
  always @(posedge clk_axi) if (rst_n && ASIL == 2 && rvalid && axr_code !== axr_exp) begin n_code = n_code + 1; if (n_code < 4) $display("  CHECK FAIL %0t: AXI read code", $time); end
`endif
`ifdef SAFE_D
  // The pointer checks of SM-04 rest on this rule: no user takes or gives FIFO words in two cycles in a row.
  `define GAP(clk, en, stop, nm) always @(posedge clk) begin : gap_``nm reg last; if (!rst_n) last = 0; else begin if (last && en === 1'b1 && stop === 1'b0) begin n_code = n_code + 1; if (n_code < 4) $display("  CHECK FAIL %0t: FIFO accesses in two cycles in a row, nm", $time); end last = (en === 1'b1) && (stop === 1'b0); end end
  `GAP(clk_apb, dut.u_ctrl_tx_fifo.i_wr_en, dut.u_ctrl_tx_fifo.o_full, tx_wr) `GAP(clk_ser, dut.u_ctrl_tx_fifo.i_rd_en, dut.u_ctrl_tx_fifo.o_empty, tx_rd)
  `GAP(clk_ser, dut.u_ctrl_rx_fifo.i_wr_en, dut.u_ctrl_rx_fifo.o_full, rx_wr) `GAP(clk_apb, dut.u_ctrl_rx_fifo.i_rd_en, dut.u_ctrl_rx_fifo.o_empty, rx_rd)
  `GAP(clk_ser, dut.u_cdc.u_xip_rsp_fifo.i_wr_en, dut.u_cdc.u_xip_rsp_fifo.o_full, xip_wr) `GAP(clk_axi, dut.u_cdc.u_xip_rsp_fifo.i_rd_en, dut.u_cdc.u_xip_rsp_fifo.o_empty, xip_rd)
`endif
`ifdef MITER
  // The RTL of version 1.0 with the same inputs: every output is equal in every cycle. The version
  // field of the identification register is the only difference. PRDATA keeps the last value read until
  // the next read is ready, so this value is also seen in the wait states after its read.
  integer n_miter = 0, n_cmp = 0;
  wire o_pready, o_pslverr, o_irq, o_awready, o_wready, o_bvalid, o_arready, o_rlast, o_rvalid, o_sclk; wire [31:0] o_prdata; wire [IDW-1:0] o_bid, o_rid;
  wire [1:0] o_bresp, o_rresp; wire [DW-1:0] o_rdata; wire [IOW-1:0] o_pin_o, o_pin_oe; wire [NCS-1:0] o_cs_n;
  o10_m_ospi #(.PARA_SPI_MODE(SPIM), .PARA_AXI_ADDR_W(AW), .PARA_AXI_DATA_W(DW), .PARA_AXI_ID_W(IDW), .PARA_AXI_MAX_BURST(MAXB),
    .PARA_XIP_BASE_ADDR(XBASE), .PARA_XIP_SIZE_BYTES(XSIZE), .PARA_NUM_CS(NCS), .PARA_FIFO_DEPTH(DEPTH)) old (
    .i_clk_apb(clk_apb), .i_rst_n_apb(rst_n), .i_clk_axi(clk_axi), .i_rst_n_axi(rst_n),
    .i_clk_serial(clk_ser), .i_rst_n_serial(rst_n), .i_scan_mode(1'b0), .i_clk_scan(1'b0), .i_rst_n_scan(1'b0),
    .i_apb_psel(psel), .i_apb_penable(penable), .i_apb_pwrite(pwrite), .i_apb_paddr(paddr), .i_apb_pwdata(pwdata),
    .i_apb_pstrb(pstrb), .i_apb_pprot(pprot), .o_apb_pready(o_pready), .o_apb_prdata(o_prdata), .o_apb_pslverr(o_pslverr),
    .i_axi_awaddr(awaddr), .i_axi_awid(awid), .i_axi_awlen(awlen), .i_axi_awsize(awsize), .i_axi_awburst(awburst),
    .i_axi_awlock(1'b0), .i_axi_awcache(4'h0), .i_axi_awprot(3'h0), .i_axi_awqos(4'h0), .i_axi_awregion(4'h0),
    .i_axi_awvalid(awvalid), .o_axi_awready(o_awready), .i_axi_wdata(wdata), .i_axi_wstrb(wstrb), .i_axi_wlast(wlast),
    .i_axi_wvalid(wvalid), .o_axi_wready(o_wready), .o_axi_bid(o_bid), .o_axi_bresp(o_bresp), .o_axi_bvalid(o_bvalid),
    .i_axi_bready(bready), .i_axi_araddr(araddr), .i_axi_arid(arid), .i_axi_arlen(arlen), .i_axi_arsize(arsize),
    .i_axi_arburst(arburst), .i_axi_arlock(arlock), .i_axi_arcache(4'h0), .i_axi_arprot(3'h0), .i_axi_arqos(4'h0),
    .i_axi_arregion(4'h0), .i_axi_arvalid(arvalid), .o_axi_arready(o_arready), .o_axi_rid(o_rid), .o_axi_rdata(o_rdata),
    .o_axi_rresp(o_rresp), .o_axi_rlast(o_rlast), .o_axi_rvalid(o_rvalid), .i_axi_rready(rready),
    .o_clk_spi_ctrl(o_sclk), .i_clk_spi_tgt(h_sclk), .i_spi_cs_tgt_n(h_cs_n), .i_spi_io_i(io_i[IOW-1:0]), .o_spi_io_o(o_pin_o),
    .o_spi_io_oe(o_pin_oe), .i_spi_dqs(dqs), .o_spi_cs_ctrl_n(o_cs_n), .o_int_ospi(o_irq));
  task miter(input ok, input [8*8-1:0] what); begin n_cmp = n_cmp + 1; if (!ok) begin n_miter = n_miter + 1; if (n_miter < 6) $display("  CHECK FAIL %0t: version 1.0 differs, %0s", $time, what); end end endtask
  always @(negedge clk_apb) begin #0.05; miter({pready, pslverr, irq} === {o_pready, o_pslverr, o_irq} && (prdata === o_prdata || {prdata, o_prdata} === {ID_EXP, 32'h4F53_0100}), "APB"); end
  always @(negedge clk_axi) begin #0.05; miter({awready, wready, bvalid, bid, bresp, arready, rvalid, rlast, rid, rresp, rdata} === {o_awready, o_wready, o_bvalid, o_bid, o_bresp, o_arready, o_rvalid, o_rlast, o_rid, o_rresp, o_rdata}, "AXI"); end
  always @(negedge clk_ser) begin #0.05; miter({sclk, cs_n, pin_o, pin_oe} === {o_sclk, o_cs_n, o_pin_o, o_pin_oe}, "pads"); end
`endif

  // ------------------------------------------------------------ peripherals on the shared pads
  integer peer = 0, cs_idx = 0;                      // peer 0: flash, 1: generic device
  wire [7:0] f_o, f_oe, d_o, d_oe;
  wire f_cs_n = (peer == 0) ? cs_n[cs_idx] : 1'b1;
  wire d_cs_n = (peer == 1) ? cs_n[cs_idx] : 1'b1;
  nor_flash_model #(.ADDR_W(FLASH_AW)) flash (.sck(sclk), .cs_n(f_cs_n), .io_i(io_o), .io_o(f_o), .io_oe(f_oe), .dqs(dqs));
  ospi_dev_bfm dev (.sck(sclk), .cs_n(d_cs_n), .io_i(io_o), .io_o(d_o), .io_oe(d_oe));
  wire [7:0] p_oe = f_oe | d_oe, p_o = (f_o & f_oe) | (d_o & d_oe);
  genvar gk;
  generate for (gk = 0; gk < 8; gk = gk + 1) begin : g_pad
    assign io_i[gk] = host_on ? ((gk == 0) ? h_mosi : 1'b1) : p_oe[gk] ? p_o[gk] : io_oe[gk] ? io_o[gk] : 1'b1;
  end endgenerate

  // ------------------------------------------------------------ checkers
  integer m_fmt = 0;                                 // format of flash register commands: 0, 5, 13 or 29
  reg m_cpol = 0, m_cpha = 0, m_lsb = 0, m_qpi = 0, m_oct = 0;  // mode of the commands under test
  ospi_ref_model #(.FLASH_SZ(FLASH_SZ), .SPIM(SPIM), .ID(ID_EXP)) mdl (.clk_apb(clk_apb), .clk_axi(clk_axi), .rst_n(rst_n), .psel(psel),
    .penable(penable), .pwrite(pwrite), .pready(pready), .pslverr(pslverr), .paddr(paddr), .pwdata(pwdata), .arvalid(arvalid), .arready(arready),
    .rvalid(rvalid), .rready(rready), .rlast(rlast), .cs_ctrl_n(&cs_n), .cs_tgt_n(h_cs_n), .t_apb(Tapb), .t_axi(Taxi), .t_ser(Tser));
  axi_checker #(.DW(DW), .IDW(IDW)) sva1 (.clk(clk_axi), .rst_n(rst_n), .arvalid(arvalid), .arready(arready),
    .arid(arid), .arlen(arlen), .rvalid(rvalid), .rready(rready), .rlast(rlast), .rid(rid), .rdata(rdata),
    .rresp(rresp), .awvalid(awvalid), .awready(awready), .awid(awid), .wvalid(wvalid), .wready(wready),
    .wlast(wlast), .bvalid(bvalid), .bready(bready), .bid(bid), .bresp(bresp));
  apb_checker sva_apb (.clk(clk_apb), .rst_n(rst_n), .psel(psel), .penable(penable), .pready(pready),
    .pslverr(pslverr), .prdata(prdata), .pwrite(pwrite));
  pad_checker #(.NCS(NCS)) sva23 (.rst_n(rst_n), .sclk(sclk), .cs_n(cs_n), .io_o(io_o), .io_oe(io_oe),
    .tgt_role_en(mdl.role), .role_sure(mdl.sure), .tgt_cs_n(h_cs_n), .cpol(m_cpol), .cpha(m_cpha), .lsb(m_lsb),
    .qpi(m_qpi), .oct(m_oct), .peer_oe(p_oe));

  // ------------------------------------------------------------ controller pin timing (section 6.6)
  integer n_cs = 0, n_te = 0; reg tm_on = 0; integer tm_h = 1, tm_su = 0, tm_ho = 0, tm_hi = 0; reg tm_cpha = 0;
  realtime t_f = 0, t_r = 0, t_e = 0; integer n_e = 0; wire cs_any = &cs_n;
  task tm_chk(input real got, input real cyc, input integer exact, input [30*8-1:0] what);
    if ((exact != 0) ? (got > cyc * Tser + 0.05 || got < cyc * Tser - 0.05) : (got < cyc * Tser - 0.05)) begin
      n_te = n_te + 1; if (n_te < 8) $display("  TIMING FAIL %0t: %0s %.3f ns, expected %.3f", $time, what, got, cyc * Tser);
    end
  endtask
  always @(negedge cs_any) begin
    n_cs = n_cs + 1; if (tm_on && n_cs > 1 && t_r > 0) tm_chk($realtime - t_r, tm_hi + 5, 0, "CS high");
    t_f = $realtime; n_e = 0;
  end
  always @(sclk) if (cs_any === 1'b0) begin
    if (tm_on) begin
      if (n_e == 0) tm_chk($realtime - t_f, tm_su + 1 + tm_h, 1, "CS setup"); else tm_chk($realtime - t_e, tm_h, 1, "SCLK half period");
    end
    n_e = n_e + 1; t_e = $realtime;
  end
  always @(posedge cs_any) begin
    if (tm_on && n_e > 0) tm_chk($realtime - t_e, tm_ho + 1 + (tm_cpha ? tm_h : 0), 1, "CS hold");
    t_r = $realtime;
  end

  // ------------------------------------------------------------ scoreboard helpers
  integer errors = 0, checks = 0;
  // The macro formats the message only on a mismatch; it keeps long comparisons fast.
  `define CHK(g, e, s) if ((g) !== (e)) chk(g, e, s); else checks = checks + 1
  task chk(input [31:0] got, input [31:0] exp_v, input string what);
    begin checks = checks + 1;
      if (got !== exp_v) begin errors = errors + 1;
        if (errors <= 25) $display("  CHECK FAIL %0t: %0s = 0x%0h, expected 0x%0h", $time, what, got, exp_v); end end
  endtask

  // ------------------------------------------------------------ coverage
  integer cv_ctrl [0:463], cv_tgt [0:231], cv_fmt [0:79], cv_xip [0:47], cv_evt [0:63], cv_oct [0:63], cv_oev [0:15];
  integer ci;
  initial begin for (ci = 0; ci < 464; ci = ci + 1) cv_ctrl[ci] = 0; for (ci = 0; ci < 232; ci = ci + 1) cv_tgt[ci] = 0;
    for (ci = 0; ci < 80; ci = ci + 1) cv_fmt[ci] = 0; for (ci = 0; ci < 48; ci = ci + 1) cv_xip[ci] = 0;
    for (ci = 0; ci < 64; ci = ci + 1) begin cv_evt[ci] = 0; cv_oct[ci] = 0; end for (ci = 0; ci < 16; ci = ci + 1) cv_oev[ci] = 0; end
  localparam integer E_RSTALL = 0, E_RLONG = 1, E_RFAST = 2, E_BSTALL = 3, E_WFIRST = 4, E_FIXED = 5, E_WRAP = 6, E_SIZE = 7,
    E_LOCK = 8, E_4K = 9, E_MISH = 10, E_MISW = 11, E_BELOW = 12, E_ABOVE = 13, E_STRAD = 14, E_XDIS = 15, E_CDIS = 16,
    E_XROLE = 17, E_XTCS = 18, E_LEN = 19, E_XFMT = 20, E_XAB = 21, E_XMODE = 22, E_PSTRB = 23, E_PMIS = 24, E_PUNM = 25,
    E_POUT = 26, E_TXSTRB = 27, E_TXFULLERR = 28, E_TXFULL = 29, E_RXEMPTYERR = 30, E_RXFULL = 31, E_TXUND = 32, E_RXOVF = 33,
    E_SIMUL = 34, E_OVXIP = 35, E_OVIND = 36, E_BUSYST = 37, E_VETO = 38, E_HFULL = 39, E_HCS = 40, E_HROLE = 41, E_RXWR = 42,
    E_TXRD = 43, E_TRXFULL = 44, E_TUND = 45, E_RSTMID = 46, E_WERR = 47, E_TPART = 48, E_FLXIP = 49, E_FLIND = 50, N_EVT = 51;
  // Octal bins: 0-47 SDR {format, mode, bit order, direction}, 48-62 8D by divisor class and pairing.
  localparam integer O_XSDR = 0, O_XDDR = 1, O_XODD = 2, O_PAUSE = 3, O_LONGCMD = 4, O_TXUND = 5, O_RXOVF = 6, O_NODQS = 7,
    O_NODQSX = 8, O_SWITCH = 9, O_XSTALL = 10, N_OEV = 11;
  string oen [0:N_OEV-1];
  initial begin oen[0]="xip_octal_sdr"; oen[1]="xip_8d"; oen[2]="xip_8d_odd_start"; oen[3]="8d_clock_pause"; oen[4]="8d_long_transfer";
    oen[5]="8d_tx_underflow"; oen[6]="8d_rx_overflow"; oen[7]="8d_missing_dqs"; oen[8]="xip_8d_missing_dqs"; oen[9]="sdr_8d_engine_switch"; oen[10]="xip_8d_r_stall"; end
  string en [0:N_EVT-1];
  initial begin
    en[0]="axi_r_stall"; en[1]="axi_r_long_stall"; en[2]="axi_r_no_stall"; en[3]="axi_b_stall"; en[4]="axi_w_before_aw";
    en[5]="axi_fixed"; en[6]="axi_wrap"; en[7]="axi_size"; en[8]="axi_lock"; en[9]="axi_4k"; en[10]="axi_misaligned_half";
    en[11]="axi_misaligned_word"; en[12]="axi_below_window"; en[13]="axi_above_window"; en[14]="axi_leaves_window";
    en[15]="xip_disabled"; en[16]="controller_disabled"; en[17]="xip_target_role"; en[18]="xip_target_cs"; en[19]="axi_len_over";
    en[20]="xip_bad_format"; en[21]="xip_bad_addr_bytes"; en[22]="xip_bad_mode_count"; en[23]="apb_partial_strobe";
    en[24]="apb_misaligned"; en[25]="apb_unmapped"; en[26]="apb_outside"; en[27]="txf_partial"; en[28]="txf_push_full";
    en[29]="txf_full"; en[30]="rxf_pop_empty"; en[31]="rxf_full"; en[32]="tx_underflow"; en[33]="rx_overflow";
    en[34]="fifo_both_sides"; en[35]="overlap_xip_first"; en[36]="overlap_indirect_first"; en[37]="busy_start";
    en[38]="role_veto"; en[39]="head_push_full"; en[40]="head_push_cs"; en[41]="head_push_role"; en[42]="rxf_write";
    en[43]="txf_read"; en[44]="tgt_rx_full"; en[45]="tgt_tx_underflow"; en[46]="reset_mid_command"; en[47]="axi_write";
    en[48]="tgt_partial_word"; en[49]="flush_queued_xip"; en[50]="flush_queued_indirect";
  end
  task hit(input integer e); cv_evt[e] = cv_evt[e] + 1; endtask
  task cov_print;
    begin
      for (ci = 0; ci < 464; ci = ci + 1) $display("COV ctrl_std:mode%0d_%s_wl%0d_%s %0d", ci / 116, ((ci / 58) % 2) ? "lsb" : "msb", ((ci / 2) % 29) + 4, (ci % 2) ? "rd" : "wr", cv_ctrl[ci]);
      for (ci = 0; ci < 232; ci = ci + 1) $display("COV tgt:mode%0d_%s_wl%0d %0d", ci / 58, ((ci / 29) % 2) ? "lsb" : "msb", (ci % 29) + 4, cv_tgt[ci]);
      if (SPIM > 0) for (ci = 0; ci < 80; ci = ci + 1) $display("COV ctrl_multi:fmt%0d_mode%0d_%s_%s %0d", ci / 16 + 1, (ci / 4) % 4, ((ci / 2) % 2) ? "lsb" : "msb", (ci % 2) ? "rd" : "wr", cv_fmt[ci]);
      for (ci = 0; ci < ((SPIM > 0) ? 48 : 8); ci = ci + 1) $display("COV xip:fmt%0d_mode%0d_%s %0d", ci / 8, (ci / 2) % 4, (ci % 2) ? "lsb" : "msb", cv_xip[ci]);
      for (ci = 0; ci < N_EVT; ci = ci + 1) $display("COV event:%s %0d", en[ci], cv_evt[ci]);
      if (SPIM == 2) begin
        for (ci = 0; ci < 48; ci = ci + 1) $display("COV octal_sdr:fmt%0d_mode%0d_%s_%s %0d", ci / 16 + 3, (ci / 4) % 4, ((ci / 2) % 2) ? "lsb" : "msb", (ci % 2) ? "rd" : "wr", cv_oct[ci]);
        for (ci = 48; ci < 60; ci = ci + 1) $display("COV octal_8d:rd_div%0d_%s_start_%s_end %0d", (ci - 48) / 4 + 1, ((ci / 2) % 2) ? "odd" : "even", (ci % 2) ? "odd" : "even", cv_oct[ci]);
        for (ci = 60; ci < 63; ci = ci + 1) $display("COV octal_8d:wr_div%0d %0d", ci - 59, cv_oct[ci]);
        for (ci = 0; ci < N_OEV; ci = ci + 1) $display("COV octal_event:%s %0d", oen[ci], cv_oev[ci]);
      end
    end
  endtask

  // ------------------------------------------------------------ APB4 driver
  reg last_err; reg [31:0] last_rd;
  task apb(input wr, input [15:0] a, input [31:0] d, input [3:0] s);
    begin
      @(posedge clk_apb); #0.1; psel = 1; penable = 0; pwrite = wr; paddr = a; pwdata = d; pstrb = wr ? s : 4'h0; pprot = rnd(0, 7);
      @(posedge clk_apb); #0.1; penable = 1;
      @(posedge clk_apb); while (pready !== 1'b1) @(posedge clk_apb);
      last_err = pslverr; last_rd = prdata;
      #0.1; psel = 0; penable = 0; pwrite = 0;
    end
  endtask
  task wr(input [15:0] a, input [31:0] d); begin apb(1, a, d, 4'hF); `CHK(last_err, 0, "PSLVERR of a legal write"); end endtask
  task rd(input [15:0] a, output [31:0] d); begin apb(0, a, 0, 0); d = last_rd; `CHK(last_err, 0, "PSLVERR of a legal read"); end endtask
  task rd_chk(input [15:0] a, input [31:0] e, input string what); reg [31:0] v; begin rd(a, v); `CHK(v, e, what); end endtask

  // ------------------------------------------------------------ controller operations
  integer cur_div = 0, cur_wl = 8;
  task set_mode(input [1:0] mode, input lsb);        // SPI mode number = {CPOL, CPHA}
    begin m_cpol = mode[1]; m_cpha = mode[0]; m_lsb = lsb; tm_cpha = mode[0];
      wr(A_CTRL, {27'd0, lsb, mode[0], mode[1], 1'b0, 1'b1}); end
  endtask
  // The data strobe is centred: it is delayed by half of a byte slot.
  task set_div(input integer d); begin cur_div = d; flash.dqs_dly = (d + 1) * Tser / 2.0; tm_h = d + 1; wr(A_CLKDIV, d); end endtask
  task set_cs(input integer idx, input integer su, input integer ho, input integer hi);
    begin cs_idx = idx; tm_su = su; tm_ho = ho; tm_hi = hi; wr(A_CS, (hi << 20) | (ho << 12) | (su << 4) | idx); end
  endtask
  task set_wl(input integer w); begin cur_wl = w; wr(A_FRAME, w - 1); end endtask
  // Smallest divisor at which APB keeps up with a stream on L lanes.
  function integer stream_div(input integer lanes);
    real need; begin need = 40.0 * Tapb / ((64.0 / lanes) * Tser); stream_div = (need < 1.0) ? 0 : $rtoi(need) + 1; end
  endfunction
  // Formats 0 to 5 are CMD.format. Bit 3 adds CMD.octal and bit 4 CMD.ddr: 11 = 1-1-8, 12 = 1-8-8,
  // 13 = 8-8-8, 29 = 8D-8D-8D.
  function integer dlanes(input integer f); dlanes = (f >= 8) ? 8 : (f == 0) ? 1 : (f < 3) ? 2 : 4; endfunction
  function integer alanes(input integer f); alanes = (f == 11) ? 1 : (f >= 8) ? 8 : (f == 2) ? 2 : (f >= 4) ? 4 : 1; endfunction
  function integer oplanes(input integer f); oplanes = (f == 13 || f == 29) ? 8 : (f == 5) ? 4 : 1; endfunction
  function integer slanes(input integer f); slanes = (f >= 16) ? 16 : dlanes(f); endfunction
  reg ext_on = 0; reg [31:0] opx = 0;                // OPEXT image; ext_on: 8-lane opcodes carry their complement
  task set_ext(input is_xip, input on, input [7:0] v);
    begin if (is_xip) opx[24:16] = {on, v}; else opx[8:0] = {on, v}; wr(A_OPEXT, {7'd0, opx[24:16], 7'd0, opx[8:0]}); end
  endtask
  task describe(input [7:0] op, input integer fmt, input rdn, input integer abits, input integer mbits, input integer dummy);
    begin sva23.desc[op] = {ext_on && (fmt == 13 || fmt == 29), fmt >= 16, fmt[3], rdn, dummy[7:0], mbits[3:0], abits[5:0], fmt[2:0]}; sva23.desc_v[op] = 1'b1; end
  endtask
  task cmd(input [7:0] op, input integer fmt, input rdn, input integer ab, input [31:0] a, input integer dummy, input integer cnt);
    begin                                            // ab: number of address bytes 0, 3 or 4
      describe(op, fmt, rdn, ab * 8, 0, dummy);
      // An extension enable left on would make the engine refuse an opcode on fewer lanes.
      if (oplanes(fmt) == 8) set_ext(0, ext_on, ~op); else if (opx[8]) set_ext(0, 0, 0);
      wr(A_ADDR, a); wr(A_LEN, cnt);
      wr(A_CMD, 32'h8000_0000 | (rdn << 21) | (fmt[4] << 23) | (fmt[3] << 22) | (dummy << 13) | (((ab == 0) ? 0 : ab - 2) << 11) | (fmt[2:0] << 8) | op);
    end
  endtask
  task wait_idle; reg [31:0] v; integer n;
    begin n = 0; v = 1; while (v[0] && n < 30000) begin rd(A_STS, v); n = n + 1; end `CHK(v[0], 0, "STS.busy after the command time"); end
  endtask
  task finish_op(input [31:0] exp_raw, input string what); reg [31:0] v, e;
    begin wait_idle; rd(A_RAW, v); `CHK(v, exp_raw, {what, ": IRQ_RAW"}); rd(A_IEN, e);
      rd_chk(A_ISTS, v & e, "IRQ_STS"); `CHK(irq, |(v & e), "o_int_ospi"); wr(A_RAW, 32'hF); end
  endtask
  task push(input [31:0] d); wr(A_TXF, d); endtask
  task pop_chk(input [31:0] e, input string what); reg [31:0] v; begin rd(A_RXF, v); `CHK(v, e, what); end endtask
  // Payload bytes go through these arrays; long transfers are fed and drained while they run.
  reg [7:0] pb [0:1023], qb [0:1023];
  task send_bytes(input integer n, input integer from);
    integer k; reg [31:0] s;
    for (k = from; k < n; k = k + 4) begin
      s = 2; while (s[1]) begin rd(A_STS, s); if (s[1]) hit(E_TXFULL); end
      push({pb[k + 3], pb[k + 2], pb[k + 1], pb[k]});
    end
  endtask
  task get_bytes(input integer n);
    integer k; reg [31:0] s, v;
    for (k = 0; k < n; k = k + 4) begin
      s = 16; while (s[4]) rd(A_STS, s);
      rd(A_RXF, v); {qb[k + 3], qb[k + 2], qb[k + 1], qb[k]} = v;
    end
  endtask
  task write_cmd(input [7:0] op, input integer fmt, input integer ab, input [31:0] a, input integer n);
    integer pre; begin
      pre = imin(n, 4 * DEPTH); send_bytes(pre, 0);
      cmd(op, fmt, 0, ab, a, 0, n); if (n > pre) begin hit(E_SIMUL); send_bytes(n, pre); end
    end
  endtask
  task read_cmd(input [7:0] op, input integer fmt, input integer ab, input [31:0] a, input integer dummy, input integer n);
    begin cmd(op, fmt, 1, ab, a, dummy, n); get_bytes(n); end
  endtask

  // ------------------------------------------------------------ flash operations and reference image
  task flash_wren; begin cmd(8'h06, m_fmt, 0, 0, 0, 0, 0); finish_op(R_DONE, "WREN"); end endtask
  task flash_wait(output integer busy_seen); reg [7:0] s;
    begin busy_seen = 0; s = 1;
      while (s[0]) begin read_cmd(8'h05, m_fmt, m_oct ? 4 : 0, 0, m_oct ? 4 : 0, 1); s = qb[0]; if (s[0]) busy_seen = busy_seen + 1; finish_op(R_DONE, "RDSR"); end end
  endtask
  task set_qpi(input on);
    begin if (on) cmd(8'h35, 0, 0, 0, 0, 0, 0); else cmd(8'hF5, 5, 0, 0, 0, 0, 0);
      finish_op(R_DONE, "QPI switch"); m_qpi = on; m_fmt = on ? 5 : 0; `CHK(flash.qpi, on, "flash QPI state"); end
  endtask
  // Flash octal mode: 0 extended SPI, 1 8-8-8 SDR, 2 8D-8D-8D.
  task set_opi(input integer om);
    begin
      if (m_oct) begin cmd(8'hEA, m_fmt, 0, 0, 0, 0, 0); finish_op(R_DONE, "octal mode exit"); m_oct = 0; m_fmt = 0; end
      if (om != 0) begin
        cmd((om == 1) ? 8'hE8 : 8'hE9, 0, 0, 0, 0, 0, 0); finish_op(R_DONE, "octal mode entry");
        m_oct = 1; m_fmt = (om == 1) ? 13 : 29; ext_on = 1; cv_oev[O_SWITCH] = cv_oev[O_SWITCH] + (om == 2);
      end
      `CHK(flash.opi, om, "flash octal state");
    end
  endtask

  // ------------------------------------------------------------ XIP profile and AXI4 drivers
  task set_xip(input en_x, input [7:0] op, input integer fmt, input integer ab_code, input integer dummy, input integer mc, input [7:0] mv);
    begin
      describe(op, fmt, 1, (ab_code == 1) ? 32 : 24, mc, dummy);
      wr(A_XIP_MODE, (mc << 8) | mv);
      if (oplanes(fmt) == 8) set_ext(1, ext_on, ~op); else if (opx[24]) set_ext(1, 0, 0);
      wr(A_XIP_CFG, (fmt[4] << 30) | (fmt[3] << 29) | (dummy << 21) | (fmt[2:0] << 18) | (ab_code << 16) | (op << 8) | en_x);
      #(12.0 * (Tapb + Taxi));
    end
  endtask
  reg [DW-1:0] rq [0:255]; reg [1:0] rs [0:255]; integer rn; reg r_idok;
  // pct: probability of RREADY per cycle; hold: cycles RREADY stays low first.
  task axi_rd(input [63:0] a, input integer len, input integer size, input [1:0] burst, input lock, input integer pct, input integer hold);
    integer t, st; reg fin; reg [IDW-1:0] id;
    begin
      id = rnd32(0); rn = 0; r_idok = 1; fin = 0; t = 0; st = 0;
      @(posedge clk_axi); #0.1; araddr = a[AW-1:0]; arlen = len; arsize = size; arburst = burst; arlock = lock; arid = id; arvalid = 1;
      @(posedge clk_axi); while (arready !== 1'b1) @(posedge clk_axi);
      #0.1; arvalid = 0; araddr = rnd32(0); arlen = rnd32(0); arid = ~id;
      while (!fin && t < 400000) begin
        rready = (t >= hold) && (rnd(1, 100) <= pct);
        @(posedge clk_axi); t = t + 1;
        if (rvalid && !rready) st = st + 1;
        if (rvalid && rready) begin
          rq[rn] = rdata; rs[rn] = rresp; if (rid !== id) r_idok = 0; rn = rn + 1; if (rlast || rn > 255) fin = 1;
        end
        #0.1;
      end
      rready = 0; `CHK(fin, 1, "AXI read finished"); `CHK(rn, len + 1, "R beats"); `CHK(r_idok, 1, "RID equals ARID");
      if (st > 0) hit(E_RSTALL); else hit(E_RFAST); if (st > 20) hit(E_RLONG);
    end
  endtask
  task axi_err(input [63:0] a, input integer len, input integer size, input [1:0] burst, input lock, input integer ev);
    integer k, c0; begin                             // expect SLVERR on every beat and no chip select
      c0 = n_cs; axi_rd(a, len, size, burst, lock, rnd(30, 100), 0);
      for (k = 0; k < rn; k = k + 1) `CHK(rs[k], 2, {"RRESP of a rejected burst, case ", en[ev]});
      #(40.0 * Tser + 10.0 * (Tapb + Taxi)); `CHK(n_cs - c0, 0, {"flash commands, case ", en[ev]}); hit(ev);
    end
  endtask
  // Random legal burst from the flash image.
  task pick(output [31:0] off, output integer len, output integer size);
    integer span; begin
      size = rnd(0, 2); len = rnd(0, MAXB - 1); if (rnd(0, 3) == 0) len = MAXB - 1;
      off = rnd(0, FLASH_SZ - 1) & ~((1 << size) - 1); span = (len + 1) << size;
      if ((off & 4095) + span > 4096) off = (off & ~4095) + 4096 - span;
    end
  endtask
  task xip_flash_read(input integer pct, input integer hold);
    reg [31:0] off; integer len, size, k, b; reg [31:0] ba; begin
      pick(off, len, size); axi_rd(XBASE + off, len, size, 2'b01, 0, pct, hold);
      for (k = 0; k < rn; k = k + 1) begin
        `CHK(rs[k], 0, "RRESP of a legal burst");
        for (b = 0; b < (1 << size); b = b + 1) begin
          ba = off + (k << size) + b; `CHK(rq[k][8 * (ba % BB) +: 8], mdl.refm[ba], "XIP byte");
        end
      end
    end
  endtask
  task axi_wr(input [63:0] a, input integer len, input integer size, input integer order, input integer bstall);
    reg [IDW-1:0] id; integer c0, kw, kb; begin
      id = rnd32(0); c0 = n_cs;
      fork
        begin : aw_p
          if (order == 1) begin #(Taxi * 4); hit(E_WFIRST); end
          @(posedge clk_axi); #0.1; awaddr = a[AW-1:0]; awlen = len; awsize = size; awburst = 1; awid = id; awvalid = 1;
          @(posedge clk_axi); while (awready !== 1'b1) @(posedge clk_axi); #0.1; awvalid = 0; awid = ~id;
        end
        begin : w_p
          if (order == 2) #(Taxi * 5);
          for (kw = 0; kw <= len; kw = kw + 1) begin
            @(posedge clk_axi); #0.1; wdata = {4{rnd32(0)}}; wstrb = rnd32(0); wlast = (kw == len); wvalid = 1;
            @(posedge clk_axi); while (wready !== 1'b1) @(posedge clk_axi); #0.1; wvalid = 0; wlast = 0;
            if (rnd(0, 2) == 0) #(Taxi);
          end
        end
        begin : b_p
          @(posedge clk_axi); while (bvalid !== 1'b1) @(posedge clk_axi);
          for (kb = 0; kb < bstall; kb = kb + 1) @(posedge clk_axi); if (bstall > 0) hit(E_BSTALL);
          `CHK(bresp, 2, "BRESP"); `CHK(bid === id, 1, "BID equals AWID"); #0.1; bready = 1; @(posedge clk_axi); #0.1; bready = 0;
        end
      join
      hit(E_WERR); `CHK(n_cs - c0, 0, "flash commands after an AXI write");
    end
  endtask

  `include "ospi_host_bfm.svh"

  // Target CS starts low and rises before reset: always_ff needs one edge of the CS-derived reset.
  initial #0.2 h_cs_n = 1;
  task do_reset; begin rst_n = 0; #(5.0 * (Tapb + Taxi + Tser)); rst_n = 1; #(8.0 * (Tapb + Taxi + Tser)); end endtask
