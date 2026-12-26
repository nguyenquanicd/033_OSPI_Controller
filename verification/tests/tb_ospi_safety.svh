// Safety tests TEST-021 and TEST-023..TEST-031 (PARA_ASIL_TARGET); TEST-022 is TEST-001..TEST-020 with
// the values 1 and 2, where any alarm is a failure. SAFE is defined for the values 1 and 2, SAFE_D for 2.
  localparam [15:0] A_SCAP = 16'h44, A_ALM = 16'h48, A_KEY = 16'h4C, A_SEL = 16'h50, A_INJS = 16'h54, A_WAXI = 16'h58, A_WAPB = 16'h5C;
  localparam integer B_TX = 0, B_RX = 1, B_XIP = 2, B_CMD = 3, B_REQ = 4, B_CFG = 5, B_CTL = 6, B_RSP = 7, B_DSER = 8, B_DAXI = 9, B_DAPB = 10,
    B_WAXI = 11, B_WAPB = 12, B_CSR = 13, B_BAXI = 14, B_BAPB = 15, B_CAP = 16, B_PAD = 17;
  localparam [17:0] PRESENT = (ASIL == 2) ? 18'h3FFFF : 18'h139FF;   // ASIL B: no AXI or APB lockstep, bus codes and pad monitor

  // ---------------------------------------------------------------- TEST-021: parameter and registers
  task test_021;
    integer a; reg [31:0] v, w; begin
      rd_chk(A_ID, 32'h4F53_0101, "identification register");
      if (ASIL == 0) begin
        for (a = 16'h44; a <= 16'h7C; a = a + 4) begin
          apb(1, a, 32'hFFFF_FFFF, 4'hF); `CHK(last_err, 0, "write of a safety register without mechanisms");
          rd_chk(a, 0, "safety register without mechanisms");
        end
        `CHK({alarm_p, alarm_n}, 2'b01, "alarm rails"); `CHK({mon_apb, mon_axi, mon_ser}, 0, "reset monitor outputs");
        `CHK(r_code, 0, "APB read code"); `CHK(|axr_code, 0, "AXI read code");
      end else begin
        rd_chk(A_SCAP, (ASIL == 2) ? 32'h0FEF_0002 : 32'h061F_0001, "ospi_safe_cap"); wr(A_SCAP, 0); rd_chk(A_SCAP, (ASIL == 2) ? 32'h0FEF_0002 : 32'h061F_0001, "ospi_safe_cap is read-only");
        rd_chk(A_ALM, 0, "ospi_alm_sts reset"); rd_chk(A_KEY, 0, "ospi_err_inj_key reset"); rd_chk(A_SEL, 0, "ospi_err_inj reset"); rd_chk(A_INJS, 0, "ospi_err_inj_sts reset");
        rd_chk(A_WAXI, 32'h000F_4240, "ospi_wdt_axi reset"); rd_chk(A_WAPB, 32'h0007_A120, "ospi_wdt_apb reset");
        for (a = 0; a < 20; a = a + 1) begin
          v = rnd32(0) | 1; w = rnd32(0) | 1; wr(A_WAXI, v); wr(A_WAPB, w); rd_chk(A_WAXI, v & 32'hFF_FFFF, "ospi_wdt_axi"); rd_chk(A_WAPB, w & 32'hFF_FFFF, "ospi_wdt_apb");
          wr(A_KEY, v); rd_chk(A_KEY, v & 32'hFFFF, "ospi_err_inj_key"); wr(A_ALM, w); rd_chk(A_ALM, 0, "ospi_alm_sts cannot be set by software");
        end
        for (a = 16'h60; a <= 16'h7C; a = a + 4) begin wr(a, 32'hFFFF_FFFF); rd_chk(a, 0, "unmapped address"); end
        `CHK({mon_apb, mon_axi, mon_ser}, 7, "reset monitor outputs"); rst_n = 0; #1; `CHK({mon_apb, mon_axi, mon_ser}, 0, "reset monitor outputs in reset"); do_reset;
        `CHK({mon_apb, mon_axi, mon_ser}, 7, "reset monitor outputs after reset");
      end
    end
  endtask

`ifdef SAFE
  // ---------------------------------------------------------------- helpers
  // A bit flip in a flop: the new value stays until the design writes the flop again.
  reg [1023:0] seu_v;
  `define SEU(sig, msk) begin seu_v = sig; seu_v = seu_v ^ (msk); force sig = seu_v; #0.01; release sig; end
  function [1023:0] bitm(input integer b); bitm = 1024'd1 << b; endfunction
  integer n_pad = 0;                                 // pad rule violations before a fault
  task fresh; begin alarm_ok = 1; n_pad = sva23.n_err; flash.n_viol = 0; do_reset; alarm_ok = 1; cur_wl = 8; opx = 0; cur_div = 0; set_mode(0, 0); set_div(1); set_cs(0, 1, 1, 2); set_xip(1, 8'h0B, 0, 0, 8, 0, 0); end endtask
  // Expected alarms: every bit of must, and no bit outside may. Both rails follow.
  task alarm_is(input [17:0] must, input [17:0] may, input fail, input string what); reg [31:0] v; begin
    #(16.0 * (Tapb + Taxi + Tser)); rd(A_ALM, v);
    `CHK(v[17:0] & must, must, {what, ": alarm bits"}); `CHK(v[17:0] & ~(must | may), 0, {what, ": other alarm bits"}); `CHK(v[31], fail, {what, ": fail_stop"});
    `CHK({alarm_p, alarm_n}, 2'b10, {what, ": alarm rails"});
  end endtask
  // A bit of again may be 1 after the clear: its error is still present and the hardware set wins over the clear.
  task alarm_clear(input fail, input string what, input [17:0] again = 0); reg [31:0] v; begin
    wr(A_ALM, 32'h3FFFF); #(4.0 * Tapb); rd(A_ALM, v); `CHK(v & ~{14'd0, again}, {fail, 31'd0}, {what, ": status after clear"}); `CHK({alarm_p, alarm_n}, fail ? 2'b10 : 2'b01, {what, ": rails after clear"});
  end endtask
  task xip_all(input [1:0] resp, input string what); integer q; begin
    axi_rd(XBASE + 64, imin(4, MAXB) - 1, 2, 1, 0, 100, 0); for (q = 0; q < rn; q = q + 1) `CHK(rs[q], resp, what);
    if (resp == 0) for (q = 0; q < rn; q = q + 1) `CHK(rq[q][8 * ((4 * q) % BB) +: 32], {mdl.refm[67 + 4 * q], mdl.refm[66 + 4 * q], mdl.refm[65 + 4 * q], mdl.refm[64 + 4 * q]}, what);
  end endtask
  task ind_read(input [31:0] raw, input string what); reg [31:0] v; begin
    cmd(8'h0B, 0, 1, 3, 32'h100, 8, 4); finish_op(raw, what);
    if (raw == R_DONE) pop_chk({mdl.refm[259], mdl.refm[258], mdl.refm[257], mdl.refm[256]}, what);
  end endtask
  // The state after a fatal alarm: pads released, reads answered with SLVERR, commands refused, until reset.
  // Fail-stop ends a command at any point, so the pad rules do not hold for that command.
  task stopped(input string what, input [17:0] again = 0); integer c0; begin sva23.n_err = n_pad;
    `CHK(&cs_n, 1, {what, ": chip select in fail-stop"}); `CHK(pin_oe, 0, {what, ": drivers in fail-stop"});
    wait_idle; wr(A_RAW, 15); c0 = n_cs; xip_all(2, {what, ": XIP read in fail-stop"}); cmd(8'h0B, 0, 1, 3, 0, 8, 4); finish_op(R_FL, {what, ": command in fail-stop"});
    `CHK(n_cs - c0, 0, {what, ": chip selects in fail-stop"}); alarm_clear(1, what, again); fresh; xip_all(0, {what, ": XIP read after reset"}); ind_read(R_DONE, {what, ": command after reset"});
  end endtask

  // ---------------------------------------------------------------- TEST-023: FIFO contents
  `define TXM dut.u_ctrl_tx_fifo.u_mem
  `define RXM dut.u_ctrl_rx_fifo.u_mem
  `define XPM dut.u_cdc.u_xip_rsp_fifo.u_mem
  reg [63:0] m0, m1; integer fk; string fn;
  // Kinds: 0 one data bit, 1 two bits, 2 a code bit, 3 two words swapped, 4 a word repeated, 5 a word lost.
  task fkind(input integer kind); begin case (kind) 0: fn = "one bit"; 1: fn = "two bits"; 2: fn = "code bit"; 3: fn = "swapped words"; 4: fn = "repeated word"; default: fn = "lost word"; endcase end endtask
  task test_023;
    integer it, e, b, bad, q; reg [31:0] v; begin
      for (it = 0; it < 18; it = it + 1) begin
        // Transmit FIFO: the engine never sends the wrong word, the command ends with tx_err.
        fresh; fkind(it % 6); e = 0; b = rnd(0, 31); push(32'h1122_3300 | rnd(0, 255)); push(32'h5566_7788 ^ rnd32(0)); #(8.0 * (Tapb + Tser));
        m0 = `TXM.reg_mem[0]; m1 = `TXM.reg_mem[1];
        case (it % 6) 0: `TXM.reg_mem[0] = m0 ^ bitm(b); 1: `TXM.reg_mem[0] = m0 ^ bitm(b) ^ bitm((b + rnd(1, 31)) % 32); 2: `TXM.reg_mem[0] = m0 ^ bitm(rnd(32, 39));
          3: begin `TXM.reg_mem[0] = m1; `TXM.reg_mem[1] = m0; end 4: `TXM.reg_mem[1] = m0; default: `SEU(`TXM.reg_rd_sel, 3) endcase
        #(6.0 * Tser); cmd(8'h02, 0, 0, 3, 32'h40, 0, 8); finish_op(R_TX, {"TX FIFO, ", fn}); `CHK(flash.nbyte, (it % 6 == 4) ? 4 : 0, {"bytes sent, TX FIFO, ", fn}); alarm_is(1 << B_TX, 0, 0, {"TX FIFO, ", fn});
        // Receive FIFO: the wrong word gives PSLVERR.
        fresh; b = rnd(0, 31); cmd(8'h0B, 0, 1, 3, 32'h100, 8, (DEPTH < 4) ? 8 : 12); wait_idle; #(8.0 * (Tapb + Tser)); m0 = `RXM.reg_mem[0]; m1 = `RXM.reg_mem[1]; bad = 0;
        case (it % 6) 0: `RXM.reg_mem[0] = m0 ^ bitm(b); 1: `RXM.reg_mem[0] = m0 ^ bitm(b) ^ bitm((b + rnd(1, 31)) % 32); 2: `RXM.reg_mem[0] = m0 ^ bitm(rnd(32, 39));
          3: begin `RXM.reg_mem[0] = m1; `RXM.reg_mem[1] = m0; end 4: begin `RXM.reg_mem[1] = m0; bad = 1; end default: `SEU(`RXM.reg_rd_sel, 3) endcase
        #(6.0 * Tapb); for (q = 0; q < bad; q = q + 1) pop_chk({mdl.refm[259], mdl.refm[258], mdl.refm[257], mdl.refm[256]}, "good word before the fault");
        apb(0, A_RXF, 0, 0); `CHK(last_err, 1, {"PSLVERR, RX FIFO, ", fn}); alarm_is(1 << B_RX, 0, 0, {"RX FIFO, ", fn});
        // XIP FIFO: the beat of the wrong word and all later beats give SLVERR; the next burst is clean.
        if (MAXB >= 4) begin
          fresh; b = rnd(0, 35); q = (DEPTH < 4) ? 0 : 1;
          fork
            axi_rd(XBASE + 256, 5 % MAXB, 2, 1, 0, 100, 5000);
            begin wait (dut.w_xip_rsp_push_serial === 1); repeat (600) @(posedge clk_ser); #0.1; m0 = `XPM.reg_mem[2 % DEPTH]; m1 = `XPM.reg_mem[3 % DEPTH];
              case (it % 6) 0: `XPM.reg_mem[2 % DEPTH] = m0 ^ bitm(b); 1: `XPM.reg_mem[2 % DEPTH] = m0 ^ bitm(b) ^ bitm((b + rnd(1, 35)) % 36); 2: `XPM.reg_mem[2 % DEPTH] = m0 ^ bitm(rnd(36, 43));
                3: begin `XPM.reg_mem[2 % DEPTH] = m1; `XPM.reg_mem[3 % DEPTH] = m0; end 4: `XPM.reg_mem[3 % DEPTH] = m0; default: `SEU(`XPM.reg_rd_sel, {`XPM.reg_rd_sel, 1'b0} ^ `XPM.reg_rd_sel) endcase end
          join
          bad = 0; for (q = 0; q < rn; q = q + 1) begin
            if (rs[q] != 0) bad = 1;
            if (bad) begin `CHK(rs[q], 2, {"RRESP after the fault, XIP FIFO, ", fn}); end
            else `CHK(rq[q][8 * ((4 * q) % BB) +: 32], {mdl.refm[259 + 4 * q], mdl.refm[258 + 4 * q], mdl.refm[257 + 4 * q], mdl.refm[256 + 4 * q]}, {"beat before the fault, XIP FIFO, ", fn});
          end
          `CHK(bad, 1, {"SLVERR, XIP FIFO, ", fn}); alarm_is(1 << B_XIP, 0, 0, {"XIP FIFO, ", fn});
          if (it % 6 < 5) begin alarm_clear(0, {"XIP FIFO, ", fn}); for (q = 0; q < 3; q = q + 1) xip_all(0, {"burst after the fault, XIP FIFO, ", fn}); alarm_ok = 0; #(4.0 * Tapb); alarm_ok = 1; end
        end
      end
    end
  endtask

  // ---------------------------------------------------------------- TEST-024: clock-crossing bundles
  task test_024;
    integer it, b, c0, q; reg [31:0] v; begin
      for (it = 0; it < 24; it = it + 1) if (part < 0 || it % 4 == part) begin
        fresh; c0 = n_cs; b = (it < 4) ? 147 + it * 4 : rnd(0, 162);
        fork cmd(8'h0B, 0, 1, 3, 32'h100, 8, 4); begin @(dut.u_cdc.u_indirect_cmd_mailbox.reg_req_tgl_src); #0.05; `SEU(dut.u_cdc.u_indirect_cmd_mailbox.reg_src_data, bitm(b)) end join
        finish_op(R_FL, "damaged indirect command"); `CHK(n_cs - c0, 0, "chip selects of a damaged indirect command"); alarm_is(1 << B_CMD, 0, 0, "damaged indirect command"); alarm_clear(0, "damaged indirect command"); ind_read(R_DONE, "command after a damaged one");
        // XIP request: every bit of the bundle, its two codes included.
        c0 = n_cs; b = rnd(0, 158 + AW + IDW + 31);
        fork xip_all(2, "damaged XIP request"); begin @(dut.u_cdc.u_xip_req_mailbox.reg_req_tgl_src); #0.05; `SEU(dut.u_cdc.u_xip_req_mailbox.reg_src_data, bitm(b)) end join
        `CHK(n_cs - c0, 0, "chip selects of a damaged XIP request"); alarm_is(0, (1 << B_CMD) | (1 << B_REQ), 0, "damaged XIP request"); alarm_clear(0, "damaged XIP request"); xip_all(0, "XIP read after a damaged request");
        // Completion: an error and no done.
        cmd(8'h0B, 0, 1, 3, 32'h100, 8, 4); @(dut.u_cdc.u_indirect_rsp_mailbox.reg_req_tgl_src); #0.05; `SEU(dut.u_cdc.u_indirect_rsp_mailbox.reg_src_data, bitm(it % 10))
        wait_idle; rd(A_RAW, v); `CHK(v[0], 0, "done after a damaged completion"); `CHK(v != 0, 1, "error after a damaged completion"); wr(A_RAW, 15); alarm_is(1 << B_RSP, 0, 0, "damaged completion");
      end
      // Configuration copies: refused until the periodic refresh repairs them.
      for (it = 0; it < 4; it = it + 1) if (part < 0 || it == part) begin
        fresh; c0 = n_cs; b = rnd(0, 134); @(posedge clk_axi); #0.1; `SEU(dut.u_cfg_mailbox_axi.reg_dst_data, bitm(b)) #(8.0 * Taxi); xip_all(2, "XIP read with a damaged configuration"); `CHK(n_cs - c0, 0, "chip selects, damaged configuration"); alarm_is(1 << B_CFG, 0, 0, "damaged configuration");
        ind_read(R_DONE, "command with a damaged XIP configuration");
        fork : wrep begin repeat (34000) @(posedge clk_apb); disable wrep; end forever #(100000.0) rd(A_CTRL, v); join
        psel = 0; penable = 0; #(4.0 * Tapb); alarm_clear(0, "repaired configuration"); xip_all(0, "XIP read after the refresh"); alarm_ok = 0; #(4.0 * Tapb); alarm_ok = 1;
        fresh; c0 = n_cs; b = it * 3 + rnd(0, 1); if (b > 10) b = 10; @(posedge clk_ser); #0.1; `SEU(dut.u_ctrl_mailbox_serial.reg_dst_data, bitm(b)) #(8.0 * Tser); cmd(8'h0B, 0, 1, 3, 0, 8, 4); finish_op(R_FL, "command with a damaged control copy"); `CHK(n_cs - c0, 0, "chip selects, damaged control copy");
        alarm_is(1 << B_CTL, 0, 0, "damaged control copy");
        fork : wre2 begin repeat (34000) @(posedge clk_apb); disable wre2; end forever #(100000.0) rd(A_CTRL, v); join
        psel = 0; penable = 0; #(4.0 * Tapb); alarm_clear(0, "repaired control copy"); ind_read(R_DONE, "command after the refresh");
      end
    end
  endtask

  // ---------------------------------------------------------------- TEST-025: lockstep
  `define DSER dut.gen_safe.gen_dcls_serial
  `define DAL dut.gen_safe.gen_asil_d
  integer n_bit; reg seen;
  `define SWEEP(vec, w, clk, al, what) for (n_bit = 0; n_bit < (w); n_bit = n_bit + 1) begin @(posedge clk); #0.1; seu_v = vec; seu_v = seu_v ^ bitm(n_bit); force vec = seu_v; @(posedge clk); #0.1; release vec; \
    seen = 0; repeat (6) begin @(posedge clk); #0.1; if (al) seen = 1; end `CHK(seen, 1, {"compared output bit, ", what}); repeat (3) @(posedge clk); end
  // One flop fault while a read runs: alarm, fail-stop, and the pads released soon after the fault.
  `define FLOP(tag, sig, msk, bitn, what) begin fresh; fork : tag begin cmd(8'h0B, 0, 1, 3, 32'h100, 8, 64); #(200.0 * Tser); disable tag; end begin @(negedge cs_any); #(40.3 * Tser); `SEU(sig, msk) t_seu = $realtime; wait (dut.w_fail_serial === 1'b1); t_lat = $realtime - t_seu; #(50.0 * Tser); end join \
    `CHK(t_lat < 12.0 * Tser + 6.0 * (Tapb + Taxi), 1, {"reaction time, ", what}); psel = 0; penable = 0; #(4.0 * Tapb); alarm_is(1 << (bitn), 18'h20000, 1, what); stopped(what, 1 << (bitn)); end   // main logic and copy may stay different until the reset
  real t_seu, t_lat;
  task test_025; begin
    fresh; #(40.0 * Tser);
    `SWEEP(`DSER.u_dcls_serial.u_dcls_cmp.i_main_out, 92 + 2 * (NCS + 17), clk_ser, `DSER.u_dcls_serial.o_alarm, "serial region")
    `CHK(dut.w_fail_serial, 1, "fail-stop from the serial region"); alarm_is(1 << B_DSER, 0, 1, "serial region outputs"); stopped("serial region outputs");
    `FLOP(op1, dut.u_arb.reg_active, 1, B_DSER, "arbiter state")
    `FLOP(op2, dut.u_ctrl_core.u_controller_engine.reg_cs_n, 1, B_DSER, "chip-select flop")
    `FLOP(op3, `DSER.u_dcls_serial.u_ctrl_core.u_controller_engine.reg_cs_n, 1, B_DSER, "chip-select flop of the copy")
`ifdef SAFE_D
    fresh; #(40.0 * Taxi); `SWEEP(`DAL.u_dcls_axi.u_dcls_cmp.i_main_out, $bits(`DAL.u_dcls_axi.u_dcls_cmp.i_main_out), clk_axi, `DAL.u_dcls_axi.o_alarm, "AXI region")
    alarm_is(1 << B_DAXI, 0, 1, "AXI region outputs"); stopped("AXI region outputs");
    fresh; #(40.0 * Tapb); `SWEEP(`DAL.u_dcls_apb.u_dcls_cmp.i_main_out, $bits(`DAL.u_dcls_apb.u_dcls_cmp.i_main_out), clk_apb, `DAL.u_dcls_apb.o_alarm, "APB region")
    alarm_is(1 << B_DAPB, 0, 1, "APB region outputs"); stopped("APB region outputs");
    `FLOP(op4, dut.u_indirect.o_busy, 1, B_DAPB, "indirect state")
`endif
  end endtask

  // ---------------------------------------------------------------- TEST-026: read capture
  task test_026;
    integer it, q, bad; reg [31:0] v; begin
      for (it = 0; it < 12; it = it + 1) begin
        // Indirect SDR read: rx_err; the fault is in the first or in the second capture.
        fresh; set_xip(1, 8'h0B, 0, 0, 8, 0, 0); cmd(8'h0B, 0, 1, 3, 32'h100, 8, 16); @(negedge cs_any); #((90 + rnd(0, 100)) * 4.0 * Tser);
        @(posedge clk_ser); #0.1; if (it % 2 == 0) `SEU(dut.gen_safe.u_capture_dup.u_sdr_sampler_dup.reg_rx_acc, bitm(rnd(0, 7))) else `SEU(dut.u_ctrl_core.gen_sampler.u_sdr_sampler.reg_rx_acc, bitm(rnd(0, 7)))
        wait_idle; rd(A_RAW, v); `CHK(v[2], 1, "rx_err after a capture fault"); wr(A_RAW, 15); alarm_is(1 << B_CAP, 0, 0, "capture fault"); alarm_clear(0, "capture fault");
        // XIP SDR read.
        fresh; fork axi_rd(XBASE + 256, 7 % MAXB, 2, 1, 0, 100, 0); begin @(negedge cs_any); #((44 + rnd(0, 20)) * 4.0 * Tser); @(posedge clk_ser); #0.1; `SEU(dut.u_ctrl_core.gen_sampler.u_sdr_sampler.reg_rx_acc, bitm(rnd(0, 3))) end join
        bad = 0; for (q = 0; q < rn; q = q + 1) if (rs[q] != 0) bad = 1; else if (rq[q][8 * ((4 * q) % BB) +: 32] !== {mdl.refm[259 + 4 * q], mdl.refm[258 + 4 * q], mdl.refm[257 + 4 * q], mdl.refm[256 + 4 * q]}) `CHK(0, 1, "wrong XIP data with OKAY");
        if (MAXB > 1) `CHK(bad, 1, "SLVERR after a capture fault"); alarm_is(1 << B_CAP, 0, 0, "XIP capture fault"); alarm_clear(0, "XIP capture fault"); xip_all(0, "XIP read after a capture fault");
`ifdef MODE_OSPI
        // 8D reads: the strobe delay sweeps without a false alarm, then one stored pair is wrong.
        fresh; set_opi(2); ddr_div(1 + it % 4); alarm_ok = 0; #1; for (q = 0; q < 4; q = q + 1) begin flash.dqs_dly = (0.35 + 0.1 * q + 0.03 * rnd(0, 3)) * (cur_div + 1) * Tser; ddr_read(32'h200 + 2 * it, 16); end alarm_ok = 1; ddr_div(1 + it % 4);
        fork begin cmd(8'hEC, 29, 1, 4, 32'h200, 8, 32); end
          begin @(posedge dqs); repeat (3) @(negedge dqs); #0.05; if (it % 2) dut.u_ctrl_core.gen_ddr.gen_capture.u_dqs_capture.reg_mem[2] = ~dut.u_ctrl_core.gen_ddr.gen_capture.u_dqs_capture.reg_mem[2]; else dut.gen_safe.u_capture_dup.gen_ddr.u_dqs_capture_dup.reg_mem[2] = ~dut.gen_safe.u_capture_dup.gen_ddr.u_dqs_capture_dup.reg_mem[2]; end join
        wait_idle; rd(A_RAW, v); `CHK(v[2], 1, "rx_err after a pair fault"); wr(A_RAW, 15); alarm_is(1 << B_CAP, 0, 0, "pair fault"); set_opi(0);
`endif
      end
    end
  endtask

  // ---------------------------------------------------------------- TEST-027: watchdogs
  task test_027;
    integer it, lim, need; realtime t0; reg [31:0] v; begin
      // Longest legal read here: 40 SCLK cycles of command and 32 per word, 4 i_clk_serial cycles each; 25 % and 100 cycles more for the bus and the crossings.
      need = (40 + 32 * imin(4, MAXB)) * 4 * 1.25 * Tser / Taxi + 100; if (need < 700) need = 700;
      for (it = 0; it < 3; it = it + 1) begin
        fresh; lim = need * (it + 1); wr(A_WAXI, lim); #(12.0 * (Tapb + Taxi)); xip_all(0, "XIP read inside the limit");
        axi_rd(XBASE, 0, 2, 1, 0, 100, lim + 3000); `CHK(rs[0], 0, "a slow master is not a timeout"); rd_chk(A_ALM, 0, "status after a slow master");
        force dut.u_cdc.u_xip_req_mailbox.o_dst_valid = 0; t0 = $realtime; xip_all(2, "XIP read after the timeout"); `CHK(($realtime - t0) > lim * Taxi && ($realtime - t0) < (lim + 60) * Taxi + 20.0 * (Tapb + Tser), 1, "time of the XIP timeout"); release dut.u_cdc.u_xip_req_mailbox.o_dst_valid;
        alarm_is(1 << B_WAXI, 0, 1, "XIP timeout"); stopped("XIP timeout");
        wr(A_WAPB, lim); ind_read(R_DONE, "command inside the limit"); force dut.u_cdc.u_indirect_cmd_mailbox.o_dst_valid = 0; t0 = $realtime; cmd(8'h0B, 0, 1, 3, 0, 8, 4); wait_idle;
        `CHK(($realtime - t0) > lim * Tapb && ($realtime - t0) < (lim + 80) * Tapb, 1, "time of the command timeout"); rd(A_RAW, v); `CHK(v[0], 0, "done after the timeout"); `CHK(v != 0, 1, "error after the timeout"); release dut.u_cdc.u_indirect_cmd_mailbox.o_dst_valid;
        alarm_is(1 << B_WAPB, 0, 1, "command timeout"); stopped("command timeout");
      end
    end
  endtask

  // ---------------------------------------------------------------- TEST-028: register contents
  `define R(f) dut.u_csr_ospi.reg_ospi_``f
  integer n_rb;
  `define FLIP(f) for (n_rb = 0; n_rb < $bits(`R(f)); n_rb = n_rb + 1) begin @(posedge clk_apb); #0.1; `SEU(`R(f), bitm(n_rb)) seen = 0; repeat (3) begin @(posedge clk_apb); #0.1; if (dut.gen_safe.u_csr_guard.o_alarm) seen = 1; end \
    `CHK(seen, 1, "flip of a register bit"); `SEU(`R(f), bitm(n_rb)) repeat (3) @(posedge clk_apb); `CHK(dut.gen_safe.u_csr_guard.o_alarm, 0, "guard after the repair"); end
  task test_028;
    integer it; begin
      for (it = 0; it < 2; it = it + 1) begin
        fresh; alarm_ok = 0; #1; wr(A_CTRL, rnd32(0) & ~32'h1); wr(A_CLKDIV, rnd32(0)); wr(A_FRAME, rnd32(0)); wr(A_XIP_CFG, rnd32(0) & ~32'h1); wr(A_XIP_MODE, rnd32(0)); wr(A_CMD, rnd32(0) & 32'hFF_FFFF); wr(A_ADDR, rnd32(0)); wr(A_LEN, rnd32(0)); wr(A_IEN, rnd32(0));
        wr(A_CS, rnd32(0)); wr(A_OPEXT, rnd32(0)); wr(A_WAXI, rnd32(0)); wr(A_WAPB, rnd32(0)); wr(A_INJ, rnd32(0)); wr(A_RAW, 15); #(40.0 * Tapb); rd_chk(A_ALM, 0, "status after legal writes"); alarm_ok = 1;
        `FLIP(ctrl_lsb_first) `FLIP(ctrl_cpha) `FLIP(ctrl_cpol) `FLIP(ctrl_role) `FLIP(ctrl_en) `FLIP(clkdiv_divisor) `FLIP(frame_word_len_m1) `FLIP(xip_cfg_ddr) `FLIP(xip_cfg_octal) `FLIP(xip_cfg_dummy_cyc) `FLIP(xip_cfg_format) `FLIP(xip_cfg_addr_bytes)
        `FLIP(xip_cfg_opcode) `FLIP(xip_cfg_en) `FLIP(xip_mode_mode_count) `FLIP(xip_mode_mode_value) `FLIP(cmd_ddr) `FLIP(cmd_octal) `FLIP(cmd_rd) `FLIP(cmd_dummy_cyc) `FLIP(cmd_addr_bytes) `FLIP(cmd_format) `FLIP(cmd_opcode) `FLIP(addr_addr) `FLIP(len_byte_count)
        `FLIP(irq_en_fl_err) `FLIP(irq_en_rx_err) `FLIP(irq_en_tx_err) `FLIP(irq_en_done) `FLIP(irq_inj_fl_err) `FLIP(irq_inj_rx_err) `FLIP(irq_inj_tx_err) `FLIP(irq_inj_done) `FLIP(cs_cfg_cs_high) `FLIP(cs_cfg_cs_hold) `FLIP(cs_cfg_cs_setup) `FLIP(cs_cfg_cs_sel)
        `FLIP(opext_xip_ext_en) `FLIP(opext_xip_ext) `FLIP(opext_cmd_ext_en) `FLIP(opext_cmd_ext) `FLIP(wdt_axi_limit) `FLIP(wdt_apb_limit)
        alarm_is(1 << B_CSR, 0, 1, "register faults");
      end
      fresh; @(posedge clk_apb); #0.1; `SEU(`R(clkdiv_divisor), 4) alarm_is(1 << B_CSR, 0, 1, "register fault"); @(posedge clk_apb); #0.1; `SEU(`R(clkdiv_divisor), 4) stopped("register fault");
    end
  endtask

  // ---------------------------------------------------------------- TEST-029: bus codes
  task test_029;
    integer it, c0; reg [31:0] v, rd_rst; begin
      do_reset; rd(A_LEN, rd_rst);
      for (it = 0; it < 16; it = it + 1) begin
        fresh; c0 = n_cs; bad_ar = (it < 8) ? 1 << it : rnd(1, 255); xip_all((ASIL == 2) ? 2 : 0, "AXI read with a wrong address code"); bad_ar = 0;
        if (ASIL == 2) begin `CHK(n_cs - c0, 0, "chip selects of a wrong address code"); alarm_is(1 << B_BAXI, 0, 0, "AXI address code"); alarm_clear(0, "AXI address code"); end
        xip_all(0, "AXI read after a wrong code"); v = rnd32(0) & 32'hFFFF; wr(A_LEN, v);
        bad_a = (it < 8) ? 1 << it : rnd(1, 255); apb(1, A_LEN, ~v, 4'hF); `CHK(last_err, ASIL == 2, "APB write with a wrong address code"); apb(0, A_LEN, 0, 0); `CHK(last_err, ASIL == 2, "APB read with a wrong address code"); bad_a = 0;
        if (ASIL == 2) begin rd_chk(A_LEN, v, "register after a refused write"); alarm_is(1 << B_BAPB, 0, 0, "APB address code"); alarm_clear(0, "APB address code"); end
        bad_w = (it < 8) ? 1 << it : rnd(1, 255); if (ASIL == 2) rd_chk(A_LEN, v, "a read does not use the write code"); rd_chk(A_ALM, 0, "status after a read");
        apb(1, A_LEN, 32'h1234, 4'hF); `CHK(last_err, ASIL == 2, "APB write with a wrong data code"); apb(1, A_TXF, 32'h5A5A_5A5A, 4'hF); `CHK(last_err, ASIL == 2, "FIFO write with a wrong data code"); bad_w = 0;
        if (ASIL == 2) begin rd_chk(A_LEN, v, "register after a refused write"); rd(A_STS, v); `CHK(v[2], 1, "TX FIFO after a refused write"); alarm_is(1 << B_BAPB, 0, 0, "APB data code"); alarm_clear(0, "APB data code"); end
      end
      // A write whose first cycles lie in the internal reset is checked like any other one.
      for (it = 0; it < 16; it = it + 1) begin
        rst_n = 0; #(5.0 * (Tapb + Taxi + Tser)); @(posedge clk_apb); #0.1; rst_n = 1; repeat (it / 2) @(posedge clk_apb);
        if (it & 1) bad_a = rnd(1, 255); else bad_w = rnd(1, 255);
        apb(1, A_LEN, 32'h55AA, 4'hF); `CHK(last_err, ASIL == 2, "wrong code across the reset release"); bad_a = 0; bad_w = 0;
        #(8.0 * (Tapb + Taxi + Tser)); rd_chk(A_LEN, (ASIL == 2) ? rd_rst : 32'h55AA, "register after a wrong code across the reset release");
      end
    end
  endtask

  // ---------------------------------------------------------------- TEST-030: pads
`ifdef SAFE_D
  `define PADF(sig, val, what) begin fresh; cmd(8'h0B, 0, 1, 3, 32'h100, 8, 64); @(negedge cs_any); #(30.3 * Tser); force sig = val; #(24.0 * Tser); `CHK(dut.w_fail_serial, 1, {"fail-stop, ", what}); release sig; alarm_is(1 << B_PAD, 0, 1, what); stopped(what); end
  task test_030; integer k; begin
    `PADF(`DAL.u_pad_mon.i_clk_spi_ctrl, 1'b1, "SCLK stuck at 1") `PADF(`DAL.u_pad_mon.i_clk_spi_ctrl, 1'b0, "SCLK stuck at 0") `PADF(`DAL.u_pad_mon.i_spi_cs_ctrl_n, {NCS{1'b1}}, "CS stuck at 1") `PADF(`DAL.u_pad_mon.i_spi_io_o[0], ~dut.w_sdr_pads[8], "IO0 inverted")
    `PADF(`DAL.u_pad_mon.i_spi_io_oe[0], 1'b0, "OE0 stuck at 0") `PADF(`DAL.u_pad_mon.i_spi_io_oe[1], 1'b1, "OE1 stuck at 1")
    if (NCS > 1) `PADF(`DAL.u_pad_mon.i_spi_cs_ctrl_n, {NCS{1'b0}}, "second chip select low")
  end endtask
`else
  task test_030; errors = errors; endtask
`endif

  // ---------------------------------------------------------------- TEST-031: software injection
  task inject(input integer d); begin wr(A_KEY, 32'hA55C); wr(A_SEL, 1 << d); #(6.0 * (Tapb + Taxi + Tser)); end endtask   // the request takes some cycles of the clock of the checker to arrive
  task test_031;
    integer d, k; reg [31:0] v; begin
      for (d = 0; d < 18; d = d + 1) begin
        fresh; #(40.0 * (Tapb + Tser)); alarm_ok = 0; #1;
        // Refused: no key, wrong key, two checkers, and a checker that the build does not have.
        wr(A_SEL, 1 << d); rd_chk(A_INJS, 2, "injection without the key"); wr(A_KEY, 32'hA55D); wr(A_SEL, 1 << d); rd_chk(A_INJS, 2, "injection with a wrong key"); wr(A_KEY, 32'hA55C); wr(A_SEL, (1 << d) | (1 << ((d + 1) % 18))); rd_chk(A_INJS, 2, "injection into two checkers");
        rd_chk(A_KEY, 0, "key after a request"); rd_chk(A_SEL, 0, "select after a request");
        if (!PRESENT[d]) begin inject(d); rd_chk(A_INJS, 2, "injection into a missing checker"); xip_all(0, "XIP read"); ind_read(R_DONE, "command"); rd_chk(A_ALM, 0, "status"); end
        else begin
          // Refused while a command runs.
          cmd(8'h0B, 0, 1, 3, 32'h100, 8, 4 * imin(DEPTH, 8)); inject(d); rd_chk(A_INJS, 2, "injection while busy"); wait_idle; wr(A_RAW, 15); for (k = 0; k < imin(DEPTH, 8); k = k + 1) apb(0, A_RXF, 0, 0); rd_chk(A_ALM, 0, "status after refused requests");
          alarm_ok = 1; inject(d); if (d != B_BAPB && d != B_CFG && d != B_CTL && d != B_DSER && d != B_DAXI && d != B_DAPB && d != B_CSR) rd_chk(A_INJS, 1, "armed");
          case (d)
            B_TX:   begin push(32'h0403_0201); cmd(8'h02, 0, 0, 3, 32'h40, 0, 4); wait_idle; rd(A_RAW, v); `CHK(v == 1 || v == 2, 1, "write with an injected FIFO error"); wr(A_RAW, 15); end
            B_RX:   begin cmd(8'h0B, 0, 1, 3, 32'h100, 8, 4); finish_op(R_DONE, "read"); pop_chk({mdl.refm[259], mdl.refm[258], mdl.refm[257], mdl.refm[256]}, "the word is right after the alarm"); end
            B_XIP:  begin axi_rd(XBASE, 0, 2, 1, 0, 100, 0); `CHK(rs[0], 2, "injected XIP FIFO error"); end
            B_CMD:  ind_read(R_FL, "injected command error");
            B_REQ:  begin axi_rd(XBASE, 0, 2, 1, 0, 100, 0); `CHK(rs[0], 2, "injected request error"); end
            B_RSP:  begin cmd(8'h0B, 0, 1, 3, 32'h100, 8, 4); wait_idle; rd(A_RAW, v); `CHK(v[0], 0, "done with an injected completion error"); wr(A_RAW, 15); apb(0, A_RXF, 0, 0); end
            B_WAXI: xip_all(0, "data are right with an injected timeout");
            B_BAXI: begin axi_rd(XBASE, 0, 2, 1, 0, 100, 0); `CHK(rs[0], 2, "injected address code error"); end
            B_BAPB: begin apb(0, A_LEN, 0, 0); `CHK(last_err, 1, "injected APB code error"); end
            B_WAPB, B_CAP, B_PAD: ind_read(R_DONE, "data are right with an injected error");
            default: ;
          endcase
          alarm_is(1 << d, 0, 0, "injected error"); rd_chk(A_INJS, 0, "one shot"); alarm_clear(0, "injected error"); alarm_ok = 0; #1;
          // Everything works again and no second alarm comes.
          if (d == B_TX && v == 2) begin cmd(8'h02, 0, 0, 3, 32'h40, 0, 4); finish_op(R_DONE, "write after the injected error"); end
          for (k = 0; k < 2; k = k + 1) begin xip_all(0, "XIP read after the injected error"); ind_read(R_DONE, "command after the injected error"); end push(32'h1); cmd(8'h02, 0, 0, 3, 32'h40, 0, 4); finish_op(R_DONE, "write"); rd_chk(A_ALM, 0, "status at the end");
          // A second request cancels a pending one.
          if (d == B_RX || d == B_PAD || d == B_CMD) begin inject(d); rd_chk(A_INJS, 1, "armed again"); wr(A_SEL, 1); rd_chk(A_INJS, 2, "cancelled"); ind_read(R_DONE, "command after a cancelled request"); rd_chk(A_ALM, 0, "status after a cancelled request"); end
        end
      end
    end
  endtask
`endif
