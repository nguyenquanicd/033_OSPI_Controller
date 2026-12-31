// Safety tests TEST-021 and TEST-023..TEST-032 (PARA_ASIL_TARGET); TEST-022 is TEST-001..TEST-020 with
// the values 1 and 2, where any alarm is a failure. SAFE is defined for the values 1 and 2, SAFE_D for 2.
  localparam [15:0] A_SCAP = 16'h44, A_ALM = 16'h48, A_KEY = 16'h4C, A_SEL = 16'h50, A_INJS = 16'h54, A_WAXI = 16'h58, A_WAPB = 16'h5C;
  localparam integer B_TX = 0, B_RX = 1, B_XIP = 2, B_CMD = 3, B_REQ = 4, B_CFG = 5, B_CTL = 6, B_RSP = 7, B_DSER = 8, B_DAXI = 9, B_DAPB = 10,
    B_WAXI = 11, B_WAPB = 12, B_CSR = 13, B_BAXI = 14, B_BAPB = 15, B_CAP = 16, B_PAD = 17;
  localparam [17:0] PRESENT = (ASIL == 2) ? 18'h3FFFF : 18'h139FF;   // ASIL B: no AXI or APB lockstep, bus codes and pad monitor

  // ---------------------------------------------------------------- TEST-021 Safety parameter and registers
  // Priority   : medium: build configuration, simple logic
  // Purpose    : PARA_ASIL_TARGET builds the registers and pins of its set
  // Requirement: REQ-SAFE-001; section 11.3, 18
  // Config     : all; each target; start: after reset
  // Flow       : read SAFE_CAP and the registers 44h to 5Ch; write and read back; reset
  // Stimulus   : all addresses 44h to 7Ch; 20 random values
  // Checks     : C1 identification register
  //              C2 SAFE_CAP of the target and read-only
  //              C3 reset values
  //              C4 read back of the two limits and the key
  //              C5 ALM_STS cannot be set by software
  //              C6 target 0: addresses read 0, rails 01, codes 0
  //              C7 reset monitor outputs follow the reset
  // Outcome    : register view equals section 11.3 for the target
  // Defect     : wrong capability bit; mechanism missing in a build
  // Oracle     : constants from the specification
  // Replay     : run_req_tests.sh -m 2 -a 0 -c def -t 21; the log prints the seed
  // Waveform   : N/A, not one of the ten highest risks
  // Evidence   : verification/docs/regression_m*.txt, one line per configuration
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

  // ---------------------------------------------------------------- helpers of TEST-023
  `define TXM dut.u_ctrl_tx_fifo.u_mem
  `define RXM dut.u_ctrl_rx_fifo.u_mem
  `define XPM dut.u_cdc.u_xip_rsp_fifo.u_mem
  reg [63:0] m0, m1; integer fk; string fn;
  // Kinds: 0 one data bit, 1 two bits, 2 a code bit, 3 two words swapped, 4 a word repeated, 5 a word lost.
  task fkind(input integer kind); begin case (kind) 0: fn = "one bit"; 1: fn = "two bits"; 2: fn = "code bit"; 3: fn = "swapped words"; 4: fn = "repeated word"; default: fn = "lost word"; endcase end endtask
  // ---------------------------------------------------------------- TEST-023 FIFO word faults
  // Priority   : high: FIFO storage is the largest single block
  // Purpose    : a damaged, lost, repeated or swapped FIFO word is never used as good data
  // Requirement: REQ-SAFE-002; section 18
  // Config     : all; target 1 and 2; start: after reset for each case
  // Flow       : push or read data; damage a stored word or the read select; finish the command or burst; read
  //              ALM_STS; clear
  // Stimulus   : 6 kinds of fault, 3 rounds, random bits, in the TX, RX and XIP FIFO; fault injection with force on
  //              DUT flops, allowed for this test only
  // Checks     : C1 TX: tx_err and the wrong word is not sent
  //              C2 RX: PSLVERR for the wrong word, words before it are right
  //              C3 XIP: SLVERR from the wrong beat on, beats before it are right
  //              C4 only the alarm bit of the FIFO is set, no fail-stop
  //              C5 both alarm rails change
  //              C6 the alarm clears and the next bursts are right
  // Outcome    : each fault is reported by SM-04
  // Defect     : code or sequence check missing for one FIFO
  // Oracle     : code rule of section 18 and independent flash model (MDL-01) and reference image (MDL-03)
  // Replay     : run_req_tests.sh -m 2 -a 1 -c def -t 23; the log prints the seed
  // Waveform   : verification/waves/TEST-023.vcd.gz, window in verification/waves/README.md
  // Evidence   : verification/docs/regression_m*.txt, one line per configuration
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

  // ---------------------------------------------------------------- TEST-024 Damaged request bundles
  // Priority   : high: a legal but wrong command can destroy flash content
  // Purpose    : a changed bit in a crossing bundle or configuration copy stops the command before the pads
  // Requirement: REQ-SAFE-003; section 18
  // Config     : all; target 1 and 2; start: after reset for each case
  // Flow       : start a command or burst; flip a bundle bit in the crossing; read the error; read again; wait for the
  //              refresh
  // Stimulus   : random bits of the command, XIP request, completion, XIP configuration and control bundles; fault
  //              injection with force on DUT flops, allowed for this test only
  // Checks     : C1 no chip select for a damaged command
  //              C2 fl_err or SLVERR for the damaged request
  //              C3 only the alarm of the bundle
  //              C4 the next command is right
  //              C5 a damaged completion never shows done
  //              C6 the refresh repairs the copy within 34000 cycles and the alarm clears
  // Outcome    : each fault is reported by SM-05
  // Defect     : a field outside the CRC
  // Oracle     : chip select counter and independent flash model (MDL-01) and reference image (MDL-03)
  // Replay     : run_req_tests.sh -m 2 -a 1 -c def -t 24; the log prints the seed
  // Waveform   : N/A, not one of the ten highest risks
  // Evidence   : verification/docs/regression_m*.txt, one line per configuration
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

  // ---------------------------------------------------------------- helpers of TEST-025
  `define DSER dut.gen_safe.gen_dcls_serial
  `define DAL dut.gen_safe.gen_asil_d
  integer n_bit; reg seen;
  `define SWEEP(vec, w, clk, al, what) for (n_bit = 0; n_bit < (w); n_bit = n_bit + 1) begin @(posedge clk); #0.1; seu_v = vec; seu_v = seu_v ^ bitm(n_bit); force vec = seu_v; @(posedge clk); #0.1; release vec; \
    seen = 0; repeat (6) begin @(posedge clk); #0.1; if (al) seen = 1; end `CHK(seen, 1, {"compared output bit, ", what}); repeat (3) @(posedge clk); end
  // One flop fault while a read runs: alarm, fail-stop, and the pads released soon after the fault.
  `define FLOP(tag, sig, msk, bitn, what) begin fresh; fork : tag begin cmd(8'h0B, 0, 1, 3, 32'h100, 8, 64); #(200.0 * Tser); disable tag; end begin @(negedge cs_any); #(40.3 * Tser); `SEU(sig, msk) t_seu = $realtime; wait (dut.w_fail_serial === 1'b1); t_lat = $realtime - t_seu; #(50.0 * Tser); end join \
    `CHK(t_lat < 12.0 * Tser + 6.0 * (Tapb + Taxi), 1, {"reaction time, ", what}); psel = 0; penable = 0; #(4.0 * Tapb); alarm_is(1 << (bitn), 18'h20000, 1, what); stopped(what, 1 << (bitn)); end   // main logic and copy may stay different until the reset
  real t_seu, t_lat;
`ifdef SAFE_D
  // One flop fault in idle in a module of the APB region: alarm and fail-stop.
  `define LSP(sig, msk, what) begin fresh; #(40.0 * Tapb); @(posedge clk_apb); #0.1; `SEU(sig, msk) alarm_is(1 << B_DAPB, 0, 1, what); stopped(what); end
  // An event of only one crossing: alarm of the APB region within three slots of 256 cycles, no fail-stop, one report only.
  `define EVT1(sig, what) begin fresh; #(40.0 * Tapb); alarm_ok = 1; @(posedge clk_apb); #0.1; `SEU(sig, 1) #(780.0 * Tapb); alarm_is(1 << B_DAPB, 0, 0, what); wr(A_RAW, 15); alarm_clear(0, what); #(780.0 * Tapb); rd_chk(A_ALM, 0, {what, ": status later"}); ind_read(R_DONE, {what, ": command after the event"}); end
  integer n_ev;
  // An event that the main crossing loses.
  `define EVL(b) begin fresh; #(40.0 * Tapb); force `EVB(b).reg_event_pulse = 1'b0; ev_src(1 << b, 20); #(780.0 * Tapb); release `EVB(b).reg_event_pulse; ev_free; alarm_is(1 << B_DAPB, 0, 0, "lost event"); rd_chk(A_RAW, 0, "cause of a lost event"); alarm_clear(0, "lost event"); end
  `define EVB(b) dut.u_ctrl_event_sync.u_vlsit_event_sync.gen_event[b]
  task ev_free; begin release dut.u_ctrl_event_sync.i_event_src; release `DAL.u_ctrl_event_sync_dup.i_event_src; end endtask
  // Pulses of the engine side of both crossings.
  task ev_src(input [2:0] b, input integer gap); begin @(posedge clk_ser); #0.1; force dut.u_ctrl_event_sync.i_event_src = b; force `DAL.u_ctrl_event_sync_dup.i_event_src = b; @(posedge clk_ser); #0.1; force dut.u_ctrl_event_sync.i_event_src = 3'd0; force `DAL.u_ctrl_event_sync_dup.i_event_src = 3'd0; repeat (gap) @(posedge clk_ser); end endtask
`endif
  // ---------------------------------------------------------------- TEST-025 Lockstep regions
  // Priority   : high: main mechanism against faults of the engines
  // Purpose    : each compared output and state faults in both copies raise the alarm and stop the IP
  // Requirement: REQ-SAFE-004; section 18.2
  // Config     : all; target 1 (serial) and 2 (serial, AXI, APB); start: after reset for each case
  // Flow       : flip each compared bit; flip state flops during a read; check the stopped state; reset; run again
  // Stimulus   : every output bit of each region; arbiter, chip select and indirect state flops; fault injection with
  //              force on DUT flops, allowed for this test only
  // Checks     : C1 alarm within 6 cycles for each output bit
  //              C2 only the alarm bit of the region
  //              C3 fail-stop is set
  //              C4 CS high and all drivers off within the time of section 18.2
  //              C5 reads give SLVERR and commands fl_err until reset
  //              C6 after reset reads and commands are right
  //              C7 target 2: flops of the FIFO strobe, interrupt and send modules, as C2 to C6; C1 covers the status logic
  //              C8 target 2: an added or a lost controller event gives one alarm without fail-stop; any train of events
  //                 without a fault gives none
  // Outcome    : each fault is reported by SM-06, SM-10A or SM-10B
  // Defect     : an output outside the compare; copy shares a flop with the main logic
  // Oracle     : constants from section 18 and independent flash model (MDL-01) and reference image (MDL-03)
  // Replay     : run_req_tests.sh -m 2 -a 1 -c def -t 25; the log prints the seed
  // Waveform   : verification/waves/TEST-025.vcd.gz, window in verification/waves/README.md
  // Evidence   : verification/docs/regression_m*.txt, one line per configuration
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
    `LSP(dut.u_fifo_strobe.reg_tx_push_data, bitm(rnd(0, 31)), "TX push data") `LSP(dut.u_irq.reg_tgt_err_tgl_d, bitm(rnd(0, 1)), "interrupt edge flop")
    `LSP(dut.u_cfg_send.reg_cfg_sent, bitm(rnd(0, 118)), "sent configuration") `LSP(dut.u_cfg_send.reg_ctrl_sent, bitm(rnd(0, 2)), "sent control bundle")
    `EVT1(dut.u_ctrl_event_sync.u_vlsit_event_sync.gen_event[0].reg_req_seen, "added tx_err event") `EVT1(dut.u_ctrl_event_sync.u_vlsit_event_sync.gen_event[1].reg_req_seen, "added rx_err event")
    `EVT1(dut.u_ctrl_event_sync.u_vlsit_event_sync.gen_event[2].reg_req_seen, "added fl_err event") `EVT1(`DAL.u_ctrl_event_sync_dup.u_vlsit_event_sync.gen_event[1].reg_req_seen, "event of the second crossing")
    `EVL(0) `EVL(1) `EVL(2)
    // Trains with every distance, also pulses that the crossings merge.
    fresh; #(40.0 * Tapb); alarm_ok = 0; #1; for (n_ev = 0; n_ev < 600; n_ev = n_ev + 1) ev_src(rnd(1, 7), (n_ev < 300) ? rnd(0, 12) : rnd(0, 90)); ev_free; #(1100.0 * Tapb);
    rd_chk(A_ALM, 0, "status after event trains"); wr(A_RAW, 15); alarm_ok = 1; ind_read(R_DONE, "command after event trains");
`endif
  end endtask

  // ---------------------------------------------------------------- TEST-026 Read capture faults
  // Priority   : high: captured data have no other check before the FIFO
  // Purpose    : a fault in one of the two captures is reported and strobe delays give no false alarm
  // Requirement: REQ-SAFE-005; section 18
  // Config     : all; target 1 and 2; start: after reset for each case
  // Flow       : start a read; flip a capture flop; read the error; sweep the strobe delay
  // Stimulus   : 12 rounds in alternating copies, SDR and 8D, commands and XIP; fault injection with force on DUT
  //              flops, allowed for this test only
  // Checks     : C1 rx_err for a command
  //              C2 SLVERR for XIP, never wrong data with OKAY
  //              C3 only the capture alarm
  //              C4 the alarm clears and the next read is right
  //              C5 no alarm for each strobe delay
  //              C6 bytes are right for each strobe delay
  // Outcome    : each fault is reported by SM-13
  // Defect     : compare with the same capture; false alarm from the crossing
  // Oracle     : independent flash model (MDL-01) and reference image (MDL-03)
  // Replay     : run_req_tests.sh -m 2 -a 1 -c def -t 26; the log prints the seed
  // Waveform   : N/A, not one of the ten highest risks
  // Evidence   : verification/docs/regression_m*.txt, one line per configuration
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

  // ---------------------------------------------------------------- TEST-027 Watchdogs
  // Priority   : high: a lost handshake would block the bus for ever
  // Purpose    : a lost request ends with an error at the programmed limit and not before
  // Requirement: REQ-SAFE-006; section 18
  // Config     : all; target 1 and 2; start: limits programmed
  // Flow       : write WDT_AXI and WDT_APB; legal traffic; hold a request; measure the time; check the stopped state
  // Stimulus   : three limits; slow master beyond the limit; fault injection with force on DUT flops, allowed for this
  //              test only
  // Checks     : C1 traffic inside the limit is right and raises no alarm
  //              C2 a slow master is no timeout
  //              C3 SLVERR or an error event at the limit
  //              C4 the time is between the limit and the limit plus the allowance
  //              C5 only the alarm of the watchdog
  //              C6 fail-stop until reset
  // Outcome    : each lost request is reported by SM-07
  // Defect     : counter counts master stalls; limit off by a factor
  // Oracle     : time measured by the bench
  // Replay     : run_req_tests.sh -m 2 -a 1 -c def -t 27; the log prints the seed
  // Waveform   : N/A, not one of the ten highest risks
  // Evidence   : verification/docs/regression_m*.txt, one line per configuration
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

  // ---------------------------------------------------------------- helpers of TEST-028
  `define R(f) dut.u_csr_ospi.reg_ospi_``f
  integer n_rb;
  `define FLIP(f) for (n_rb = 0; n_rb < $bits(`R(f)); n_rb = n_rb + 1) begin @(posedge clk_apb); #0.1; `SEU(`R(f), bitm(n_rb)) seen = 0; repeat (3) begin @(posedge clk_apb); #0.1; if (dut.gen_safe.u_csr_guard.o_alarm) seen = 1; end \
    `CHK(seen, 1, "flip of a register bit"); `SEU(`R(f), bitm(n_rb)) repeat (3) @(posedge clk_apb); `CHK(dut.gen_safe.u_csr_guard.o_alarm, 0, "guard after the repair"); end
`ifdef SAFE_D
  // One wrong bit in the read data of the register block during a read of address a.
  task rd_flip(input [15:0] a, input integer b); reg [31:0] v; begin fork rd(a, v); begin @(posedge dut.w_csr_pready); #0.1; `SEU(dut.u_csr_ospi.reg_rdata, bitm(b)) end join end endtask
`endif
  // ---------------------------------------------------------------- TEST-028 Register faults
  // Priority   : medium: one mechanism, exhaustive sweep
  // Purpose    : a flip of any writable register bit is found
  // Requirement: REQ-SAFE-007; section 18
  // Config     : all; target 1 and 2; start: random legal register contents
  // Flow       : write all registers; flip each bit; repair it; check the alarm
  // Stimulus   : every bit of every writable field, two contents; fault injection with force on DUT flops, allowed for
  //              this test only
  // Checks     : C1 no alarm after legal writes
  //              C2 alarm within 3 cycles for each bit
  //              C3 no alarm after the repair
  //              C4 only the CSR alarm, with fail-stop
  //              C5 stopped state until reset
  //              C6 reads and commands are right after reset
  //              C7 target 2: a wrong bit in the read data of each register, a wrong read address, an answer at the
  //                 wrong time and with the wrong kind, a flip of an interrupt cause and of the start bit, as C4 and C5
  // Outcome    : each fault is reported by SM-08 or SM-09
  // Defect     : a field missing in the parity or the copy
  // Oracle     : constant expected alarm
  // Replay     : run_req_tests.sh -m 2 -a 1 -c def -t 28; the log prints the seed
  // Waveform   : N/A, not one of the ten highest risks
  // Evidence   : verification/docs/regression_m*.txt, one line per configuration
  task test_028;
    integer it; reg [31:0] v; begin
      for (it = 0; it < 2; it = it + 1) begin
        fresh; alarm_ok = 0; #1; wr(A_CTRL, rnd32(0) & ~32'h1); wr(A_CLKDIV, rnd32(0)); wr(A_FRAME, rnd32(0)); wr(A_XIP_CFG, rnd32(0) & ~32'h1); wr(A_XIP_MODE, rnd32(0)); wr(A_CMD, rnd32(0) & 32'hFF_FFFF); wr(A_ADDR, rnd32(0)); wr(A_LEN, rnd32(0)); wr(A_IEN, rnd32(0));
        wr(A_CS, rnd32(0)); wr(A_OPEXT, rnd32(0)); wr(A_WAXI, rnd32(0)); wr(A_WAPB, rnd32(0)); wr(A_INJ, rnd32(0)); wr(A_RAW, 15); #(40.0 * Tapb); rd_chk(A_ALM, 0, "status after legal writes"); alarm_ok = 1;
        `FLIP(ctrl_lsb_first) `FLIP(ctrl_cpha) `FLIP(ctrl_cpol) `FLIP(ctrl_role) `FLIP(ctrl_en) `FLIP(clkdiv_divisor) `FLIP(frame_word_len_m1) `FLIP(xip_cfg_ddr) `FLIP(xip_cfg_octal) `FLIP(xip_cfg_dummy_cyc) `FLIP(xip_cfg_format) `FLIP(xip_cfg_addr_bytes)
        `FLIP(xip_cfg_opcode) `FLIP(xip_cfg_en) `FLIP(xip_mode_mode_count) `FLIP(xip_mode_mode_value) `FLIP(cmd_ddr) `FLIP(cmd_octal) `FLIP(cmd_rd) `FLIP(cmd_dummy_cyc) `FLIP(cmd_addr_bytes) `FLIP(cmd_format) `FLIP(cmd_opcode) `FLIP(addr_addr) `FLIP(len_byte_count)
        `FLIP(irq_en_fl_err) `FLIP(irq_en_rx_err) `FLIP(irq_en_tx_err) `FLIP(irq_en_done) `FLIP(irq_inj_fl_err) `FLIP(irq_inj_rx_err) `FLIP(irq_inj_tx_err) `FLIP(irq_inj_done) `FLIP(cs_cfg_cs_high) `FLIP(cs_cfg_cs_hold) `FLIP(cs_cfg_cs_setup) `FLIP(cs_cfg_cs_sel)
        `FLIP(opext_xip_ext_en) `FLIP(opext_xip_ext) `FLIP(opext_cmd_ext_en) `FLIP(opext_cmd_ext) `FLIP(wdt_axi_limit) `FLIP(wdt_apb_limit)
        alarm_is(1 << B_CSR, 0, 1, "register faults");
      end
`ifdef SAFE_D
      for (it = 0; it < 26; it = it + 1) begin fresh; rd_flip(4 * it, rnd(0, 31)); alarm_is(1 << B_CSR, 0, 1, "read data of a register"); end
      stopped("read data of a register");
      // The register block reads another address than the bus asked for: 08h in place of 0Ch.
      fresh; fork rd(A_XIP_CFG, v); begin @(posedge dut.u_csr_ospi.w_rd_en); #0.1; `SEU(dut.u_csr_ospi.reg_addr, 4) end join `CHK(v, 7, "data of the wrong address"); alarm_is(1 << B_CSR, 0, 1, "read address"); stopped("read address");
      fresh; #(20.0 * Tapb); @(posedge clk_apb); #0.1; `SEU(dut.u_csr_ospi.g_sync_csr.reg_pready, 1) alarm_is(1 << B_CSR, 1 << B_DAPB, 1, "answer without an access"); stopped("answer without an access");
      fresh; fork apb(0, A_ADDR, 0, 0); begin @(posedge dut.w_csr_pready); #0.1; `SEU(dut.u_csr_ospi.reg_slverr, 1) end join `CHK(last_err, 1, "false error response"); alarm_is(1 << B_CSR, 0, 1, "false error response"); stopped("false error response");
      `define EVF(f) fresh; #(20.0 * Tapb); @(posedge clk_apb); #0.1; `SEU(`R(f), 1) alarm_is(1 << B_CSR, 0, 1, "event bit"); stopped("event bit");
      `EVF(irq_raw_done) `EVF(irq_raw_tx_err) `EVF(irq_raw_rx_err) `EVF(irq_raw_fl_err) `EVF(cmd_start)
`endif
      fresh; @(posedge clk_apb); #0.1; `SEU(`R(clkdiv_divisor), 4) alarm_is(1 << B_CSR, 0, 1, "register fault"); @(posedge clk_apb); #0.1; `SEU(`R(clkdiv_divisor), 4) stopped("register fault");
    end
  endtask

  // ---------------------------------------------------------------- TEST-029 Bus codes and held APB address
  // Priority   : high: last hop to the SoC; a fault here selects a wrong register
  // Purpose    : wrong codes and an upset of the held address are reported, and read codes are right
  // Requirement: REQ-SAFE-008; section 18, REC-16
  // Config     : all; target 2, target 1 shows that the codes are unused; start: after reset
  // Flow       : send AXI and APB accesses with wrong codes; the same across the reset release; upset the held address
  //              during accesses
  // Stimulus   : each single code bit and random codes; 16 releases; each address bit in two cycles for read and
  //              write, and held wrong for a whole access; fault injection with force on DUT flops, allowed for this
  //              test only
  // Checks     : C1 SLVERR and no chip select for a wrong AR code
  //              C2 PSLVERR for a wrong address or data code
  //              C3 the register and the FIFO are unchanged after a refused write
  //              C4 only the alarm of the bus code
  //              C5 read codes equal the independent CRC in each transfer
  //              C6 a wrong held address raises the alarm and the access ends
  //              C7 only a write may also raise the CSR alarm, with fail-stop
  // Outcome    : each fault is reported by SM-11
  // Defect     : code checked too late or not across reset; held address not compared
  // Oracle     : independent CRC (MDL-05)
  // Replay     : run_req_tests.sh -m 2 -a 1 -c def -t 29; the log prints the seed
  // Waveform   : verification/waves/TEST-029.vcd.gz, window in verification/waves/README.md
  // Evidence   : verification/docs/regression_m*.txt, one line per configuration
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
`ifdef SAFE_D
      // An upset of the held address: every bit, in the first and in the second cycle of the access, for a read and a write. The upset is
      // reported and the access ends; its data are not trusted (REC-16).
      for (it = 0; it < 64; it = it + 1) begin
        fresh; rd_chk(A_ALM, 0, "status before an upset of the held address");
        fork apb(it[4], A_ADDR, 32'h000F_FFFF, 4'hF);
          begin wait (penable); repeat (it / 32) @(posedge clk_apb); #0.05; `SEU(`DAL.u_bus_code_apb.reg_apb_paddr, bitm(it % 16)) end join
        // A write can have changed the register at the wrong address. The register copies then differ as well: SM-09, fail-stop until reset.
        #(16.0 * (Tapb + Taxi + Tser)); rd(A_ALM, v); `CHK(v[B_BAPB], 1, "upset of the held APB address: alarm"); `CHK({alarm_p, alarm_n}, 2'b10, "upset of the held APB address: rails");
        `CHK(v[17:0] & ~((1 << B_BAPB) | (it[4] ? 1 << B_CSR : 0)), 0, "upset of the held APB address: other alarm bits"); `CHK(v[31], v[B_CSR], "upset of the held APB address: fail_stop");
        if (!v[B_CSR]) alarm_clear(0, "upset of the held APB address");
      end
      // The held address stays wrong in one bit: alarm, and the access still ends.
      for (it = 0; it < 16; it = it + 1) begin
        fresh; force `DAL.u_bus_code_apb.reg_apb_paddr = A_ADDR ^ bitm(it); apb(0, A_ADDR, 0, 0); release `DAL.u_bus_code_apb.reg_apb_paddr;
        alarm_is(1 << B_BAPB, 0, 0, "stuck bit of the held APB address"); alarm_clear(0, "stuck bit of the held APB address");
      end
`endif
    end
  endtask

  // ---------------------------------------------------------------- helpers of TEST-030
`ifdef SAFE_D
  `define PADF(sig, val, what) begin fresh; cmd(8'h0B, 0, 1, 3, 32'h100, 8, 64); @(negedge cs_any); #(30.3 * Tser); force sig = val; #(24.0 * Tser); `CHK(dut.w_fail_serial, 1, {"fail-stop, ", what}); release sig; alarm_is(1 << B_PAD, 0, 1, what); stopped(what); end
  `define PADI(sig, val, what) begin fresh; #(40.0 * Tser); force sig = val; #(12.0 * Tser); `CHK(dut.w_fail_serial, 1, {"fail-stop, ", what}); release sig; alarm_is(1 << B_PAD, 0, 1, what); stopped(what); end
  // ---------------------------------------------------------------- TEST-030 Pad monitor
  // Priority   : high: logic behind the lockstep has no other check
  // Purpose    : stuck pads behind the pin multiplexer are found
  // Requirement: REQ-SAFE-009; section 18
  // Config     : all; target 2 only; start: read command running
  // Flow       : start a read; hold one pad signal; check alarm and stopped state
  // Stimulus   : SCLK 0 and 1, CS 1, second CS 0, data 0, output enables; fault injection with force on DUT flops,
  //              allowed for this test only
  // Checks     : C1 fail-stop within 24 serial cycles
  //              C2 only the pad alarm
  //              C3 both rails change
  //              C4 pads released
  //              C5 reads and commands refused until reset
  //              C6 traffic is right after reset
  //              C7 the same for SCLK, CS and the output enables while no command runs, within 12 serial cycles
  //              C8 no alarm when an external frame starts right after the change to the target role or ends right
  //                 before the change back
  // Outcome    : each fault is reported by SM-14
  // Defect     : a pad signal missing in the compare
  // Oracle     : constant expected alarm and independent flash model (MDL-01) and reference image (MDL-03)
  // Replay     : run_req_tests.sh -m 2 -a 2 -c def -t 30; the log prints the seed
  // Waveform   : N/A, not one of the ten highest risks
  // Evidence   : verification/docs/regression_m*.txt, one line per configuration
  task test_030; integer k; begin
    `PADF(`DAL.u_pad_mon.i_clk_spi_ctrl, 1'b1, "SCLK stuck at 1") `PADF(`DAL.u_pad_mon.i_clk_spi_ctrl, 1'b0, "SCLK stuck at 0") `PADF(`DAL.u_pad_mon.i_spi_cs_ctrl_n, {NCS{1'b1}}, "CS stuck at 1") `PADF(`DAL.u_pad_mon.i_spi_io_o[0], ~dut.w_sdr_pads[8], "IO0 inverted")
    `PADF(`DAL.u_pad_mon.i_spi_io_oe[0], 1'b0, "OE0 stuck at 0") `PADF(`DAL.u_pad_mon.i_spi_io_oe[1], 1'b1, "OE1 stuck at 1")
    if (NCS > 1) `PADF(`DAL.u_pad_mon.i_spi_cs_ctrl_n, {NCS{1'b0}}, "second chip select low")
    `PADI(`DAL.u_pad_mon.i_clk_spi_ctrl, 1'b1, "SCLK in idle") `PADI(`DAL.u_pad_mon.i_spi_io_oe[0], 1'b1, "OE0 in idle") `PADI(`DAL.u_pad_mon.i_spi_io_oe[1], 1'b1, "OE1 in idle") `PADI(`DAL.u_pad_mon.i_spi_cs_ctrl_n, {NCS{1'b0}}, "CS in idle")
    // Role changes with an external frame close to them; the serial clock domain sees the role later than the pads.
    fresh; alarm_ok = 0; #1;
    for (k = 0; k < 40; k = k + 1) begin
      h_wl = 8; h_cpol = 0; h_cpha = 0; h_sclk = 0; h_tx[0] = 8'h77; host_on = 1; wr(A_FRAME, 7);
      fork wr(A_CTRL, 3); begin wait (dut.w_tgt_en_cfg === 1'b1); #(0.05 * rnd(0, 80) * Tser); h_cs_n = 0; end join
      #(rnd(0, 6) * Tser); h_cs_n = 1; #(12.0 * Tapb); host_on = 0; wr(A_CTRL, 1); #(rnd(0, 20) * Tser);
    end
    #(20.0 * (Tapb + Tser)); rd_chk(A_ALM, 0, "status after fast role changes"); alarm_ok = 1; wr(A_RAW, 15); fresh; ind_read(R_DONE, "command after fast role changes");
  end endtask
`else
  task test_030; errors = errors; endtask
`endif

  // ---------------------------------------------------------------- helpers of TEST-031
  task inject(input integer d); begin wr(A_KEY, 32'hA55C); wr(A_SEL, 1 << d); #(6.0 * (Tapb + Taxi + Tser)); end endtask   // the request takes some cycles of the clock of the checker to arrive
  task inject2(input integer d); begin wr(A_KEY, 32'h5AA3); wr(A_SEL, 1 << d); #(6.0 * (Tapb + Taxi + Tser)); end endtask  // the second check behind the same alarm bit
  localparam [17:0] SECOND = (ASIL == 2) ? 18'h22407 : 18'h0;   // FIFO pointers (0, 1, 2), event crossing (10), register read (13), pads in idle (17)
`ifdef SAFE_D
  // Stuck values of combinational signals. Icarus Verilog accepts a force on them outside of a task only.
  reg [11:0] flt_on = 0;
  always @(flt_on[0]) if (flt_on[0]) force dut.u_ctrl_tx_fifo.o_full = 1'b1; else release dut.u_ctrl_tx_fifo.o_full;
  always @(flt_on[1]) if (flt_on[1]) force dut.u_ctrl_tx_fifo.o_wr_thr = 1'b1; else release dut.u_ctrl_tx_fifo.o_wr_thr;
  always @(flt_on[2]) if (flt_on[2]) force dut.u_ctrl_tx_fifo.o_empty = 1'b0; else release dut.u_ctrl_tx_fifo.o_empty;
  always @(flt_on[3]) if (flt_on[3]) force dut.u_ctrl_rx_fifo.o_full = 1'b1; else release dut.u_ctrl_rx_fifo.o_full;
  always @(flt_on[4]) if (flt_on[4]) force dut.u_ctrl_rx_fifo.o_empty = 1'b0; else release dut.u_ctrl_rx_fifo.o_empty;
  always @(flt_on[5]) if (flt_on[5]) force dut.u_ctrl_rx_fifo.o_rd_full = 1'b1; else release dut.u_ctrl_rx_fifo.o_rd_full;
  always @(flt_on[6]) if (flt_on[6]) force dut.u_cdc.u_xip_rsp_fifo.o_full = 1'b1; else release dut.u_cdc.u_xip_rsp_fifo.o_full;
  always @(flt_on[7]) if (flt_on[7]) force dut.u_cdc.u_xip_rsp_fifo.o_wr_thr = 1'b1; else release dut.u_cdc.u_xip_rsp_fifo.o_wr_thr;
  always @(flt_on[8]) if (flt_on[8]) force dut.u_ctrl_rx_fifo.o_empty = 1'b1; else release dut.u_ctrl_rx_fifo.o_empty;
  always @(flt_on[9]) if (flt_on[9]) force `DAL.u_dcls_apb.u_event_chk.w_main_any = 3'd1; else release `DAL.u_dcls_apb.u_event_chk.w_main_any;
  always @(flt_on[10]) if (flt_on[10]) force `DAL.u_dcls_apb.u_event_chk.w_main_any = 3'd2; else release `DAL.u_dcls_apb.u_event_chk.w_main_any;
  always @(flt_on[11]) if (flt_on[11]) force `DAL.u_dcls_apb.u_event_chk.w_main_any = 3'd4; else release `DAL.u_dcls_apb.u_event_chk.w_main_any;
  // One dead check must stop the report of the self-test; the request stays pending and reports when the check works again.
  `define DEAD(sig, val, d, what) begin fresh; #(40.0 * (Tapb + Tser)); alarm_ok = 0; #1; force sig = val; inject2(d); #(800.0 * Tapb); rd_chk(A_ALM, 0, {"self-test with a dead check, ", what}); rd_chk(A_INJS, 1, {"request with a dead check, ", what}); \
    alarm_ok = 1; release sig; #(800.0 * Tapb); alarm_is(1 << (d), 0, 0, {"self-test after the repair, ", what}); alarm_clear(0, what); end
  `define DEADN(n_flt, d, what) begin fresh; #(40.0 * (Tapb + Tser)); alarm_ok = 0; #1; flt_on[n_flt] = 1; inject2(d); #(800.0 * Tapb); rd_chk(A_ALM, 0, {"self-test with a dead check, ", what}); rd_chk(A_INJS, 1, {"request with a dead check, ", what}); \
    alarm_ok = 1; flt_on = 0; #(800.0 * Tapb); alarm_is(1 << (d), 0, 0, {"self-test after the repair, ", what}); alarm_clear(0, what); end
`endif
  // ---------------------------------------------------------------- TEST-031 Software injection
  // Priority   : medium: test of the checkers at run time
  // Purpose    : each checker can be tested once by software and nothing else changes
  // Requirement: REQ-SAFE-010, REQ-SAFE-011; section 18
  // Config     : all; target 1 and 2; start: idle
  // Flow       : write the key and the select; run the access that uses the checker; read ALM_STS; clear; run traffic
  // Stimulus   : all 18 selects with both keys; no key, wrong key, two selects, busy, missing checker, second request;
  //              dead pointer and event checks with force on DUT flops, allowed for this test only
  // Checks     : C1 each illegal request is refused and shows its status
  //              C2 key and select read 0 after a request
  //              C3 one alarm of the selected checker, no fail-stop
  //              C4 both rails change
  //              C5 one shot: no second alarm
  //              C6 data and later traffic are right
  //              C7 a second request cancels a pending one
  //              C8 target 2: the second key gives C3 to C6 for the second check of bits 0, 1, 2, 10, 13 and 17 and is
  //                 refused for the other bits; target 1 refuses it always
  //              C9 target 2: one dead pointer check or event bit stops the report
  // Outcome    : each checker of the build answers
  // Defect     : injection without the key; injected fault stays active
  // Oracle     : constants from the specification and independent flash model (MDL-01) and reference image (MDL-03)
  // Replay     : run_req_tests.sh -m 2 -a 1 -c def -t 31; the log prints the seed
  // Waveform   : N/A, not one of the ten highest risks
  // Evidence   : verification/docs/regression_m*.txt, one line per configuration
  // The event check compares at the end of a slot of 256 APB cycles only. The slot start makes the time
  // of its alarm known: a request made here is still pending some cycles later.
  task slot_start; begin
`ifdef SAFE_D
    @(posedge clk_apb); while (`DAL.u_dcls_apb.u_event_chk.reg_slot != 8'd4) @(posedge clk_apb);
`endif
  end endtask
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
        // The second key: refused where no second check exists, one alarm of the same bit where it does.
        fresh; #(40.0 * (Tapb + Tser)); alarm_ok = 0; #1; wr(A_KEY, 32'h5AA3); wr(A_SEL, (1 << d) | (1 << ((d + 1) % 18))); rd_chk(A_INJS, 2, "second key with two checkers");
        if (!SECOND[d]) begin inject2(d); rd_chk(A_INJS, 2, "second key for a missing check"); #(600.0 * Tapb); xip_all(0, "XIP read"); ind_read(R_DONE, "command"); rd_chk(A_ALM, 0, "status"); end
        else begin
          cmd(8'h0B, 0, 1, 3, 32'h100, 8, 4); inject2(d); rd_chk(A_INJS, 2, "second key while busy"); wait_idle; wr(A_RAW, 15); apb(0, A_RXF, 0, 0); rd_chk(A_ALM, 0, "status after a refused second key");
          alarm_ok = 1; if (d == B_DAPB) slot_start; inject2(d); if (d == B_DAPB) begin rd_chk(A_INJS, 1, "armed, second check"); rd_chk(A_ALM, 0, "no event alarm before the end of the slot"); #(270.0 * Tapb); end if (d == B_CSR) rd(A_LEN, v);
          alarm_is(1 << d, 0, 0, "injected error of the second check"); rd_chk(A_INJS, 0, "one shot, second check"); alarm_clear(0, "injected error of the second check"); alarm_ok = 0; #1;
          #(800.0 * Tapb); for (k = 0; k < 2; k = k + 1) begin xip_all(0, "XIP read after the second injected error"); ind_read(R_DONE, "command after the second injected error"); end push(32'h1); cmd(8'h02, 0, 0, 3, 32'h40, 0, 4); finish_op(R_DONE, "write"); rd_chk(A_ALM, 0, "status at the end, second check");
          if (d == B_DAPB) begin slot_start; inject2(d); wr(A_SEL, 1); rd_chk(A_INJS, 2, "cancelled, second check"); #(800.0 * Tapb); rd_chk(A_ALM, 0, "status after a cancelled second request"); end
        end
      end
`ifdef SAFE_D
      `DEAD(dut.u_ctrl_tx_fifo.gen_ptr_check.u_ptr_chk_wr.reg_bad, 1'b0, B_RX, "TX write pointer") `DEAD(dut.u_ctrl_rx_fifo.gen_ptr_check.u_ptr_chk_rd.reg_bad, 1'b0, B_RX, "RX read pointer")
      `DEAD(dut.u_ctrl_tx_fifo.gen_ptr_check.u_ptr_chk_rd.reg_bad, 1'b0, B_TX, "TX read pointer") `DEAD(dut.u_ctrl_rx_fifo.gen_ptr_check.u_ptr_chk_wr.reg_bad, 1'b0, B_TX, "RX write pointer")
      `DEAD(dut.u_cdc.u_xip_rsp_fifo.gen_ptr_check.u_ptr_chk_wr.reg_bad, 1'b0, B_TX, "XIP write pointer") `DEAD(dut.u_cdc.u_xip_rsp_fifo.gen_ptr_check.u_ptr_chk_rd.reg_bad, 1'b0, B_XIP, "XIP read pointer")
      `DEADN(9, B_DAPB, "event 0") `DEADN(10, B_DAPB, "event 1") `DEADN(11, B_DAPB, "event 2")
`endif
    end
  endtask

  // ---------------------------------------------------------------- TEST-032 FIFO pointer and flag faults
  // Priority   : high: a FIFO that stops gives no wrong word, so the word check cannot see it
  // Purpose    : a fault of a pointer or of a flag of a controller FIFO is reported, also when no word moves
  // Requirement: REQ-SAFE-002; section 18.2
  // Config     : all with XIP; target 2; start: after reset for each case
  // Flow       : change one pointer bit or hold one flag; read ALM_STS; the same during XIP bursts; reset; run again
  // Stimulus   : every pointer bit and every flag of the TX, RX and XIP FIFO on both sides; 24 bursts with a flip of a
  //              crossing pointer at a random time; fault injection with force on DUT flops, allowed for this test only
  // Checks     : C1 the alarm bit of the FIFO words of the clock domain
  //              C2 no alarm bit other than the three FIFO bits: the other side can read a word that was not written
  //              C3 no fail-stop, both rails change
  //              C4 a beat with OKAY has the right data
  //              C5 reads and commands are right after a reset
  // Outcome    : each fault is reported by the pointer checks of SM-04
  // Defect     : no check of a stopped FIFO: the software sees only the watchdog, or nothing
  // Oracle     : constants from section 18 and independent flash model (MDL-01) and reference image (MDL-03)
  // Replay     : run_req_tests.sh -m 2 -a 2 -c def -t 32; the log prints the seed
  // Waveform   : N/A, not one of the ten highest risks
  // Evidence   : verification/docs/regression_m*.txt, one line per configuration
`ifdef SAFE_D
  // A wrong pointer lets the other side read an entry that was never written. Silicon has a value there, not X.
  localparam [17:0] FIFOS = (1 << B_TX) | (1 << B_RX) | (1 << B_XIP); integer n_m;
  task mem_fill; begin for (n_m = 0; n_m < DEPTH; n_m = n_m + 1) begin `TXM.reg_mem[n_m] = {rnd32(0), rnd32(0)}; `RXM.reg_mem[n_m] = {rnd32(0), rnd32(0)}; `XPM.reg_mem[n_m] = {rnd32(0), rnd32(0)}; end end endtask
  `define PTF(sig, msk, d, what) begin fresh; mem_fill; #(20.0 * (Tapb + Taxi + Tser)); `SEU(sig, msk) alarm_is(1 << (d), FIFOS, 0, what); end
  `define FLG(n_flt, d, what) begin fresh; mem_fill; #(20.0 * (Tapb + Taxi + Tser)); flt_on[n_flt] = 1; #(10.0 * (Tapb + Taxi + Tser)); alarm_is(1 << (d), FIFOS, 0, what); flt_on = 0; end
  task test_032; integer n, q, bad; begin
    for (n = 0; n <= $clog2(DEPTH); n = n + 1) begin
      `PTF(dut.u_ctrl_tx_fifo.u_afifo_wr.reg_wgray, bitm(n), B_RX, "TX write pointer") `PTF(dut.u_ctrl_tx_fifo.u_afifo_rd.reg_rgray, bitm(n), B_TX, "TX read pointer")
      `PTF(dut.u_ctrl_rx_fifo.u_afifo_wr.reg_wgray, bitm(n), B_TX, "RX write pointer") `PTF(dut.u_ctrl_rx_fifo.u_afifo_rd.reg_rgray, bitm(n), B_RX, "RX read pointer")
      `PTF(dut.u_cdc.u_xip_rsp_fifo.u_afifo_wr.reg_wgray, bitm(n), B_TX, "XIP write pointer") `PTF(dut.u_cdc.u_xip_rsp_fifo.u_afifo_rd.reg_rgray, bitm(n), B_XIP, "XIP read pointer")
    end
    `FLG(0, B_RX, "TX full") `FLG(1, B_RX, "TX not empty") `FLG(2, B_TX, "TX empty")
    `FLG(3, B_TX, "RX full") `FLG(4, B_RX, "RX empty") `FLG(5, B_RX, "RX full on the read side")
    `FLG(6, B_TX, "XIP full") `FLG(7, B_TX, "XIP almost full")
    // A word that the reader never sees: the software finds the FIFO empty.
    fresh; flt_on[8] = 1; cmd(8'h0B, 0, 1, 3, 32'h100, 8, 4); wait_idle; alarm_is(1 << B_RX, 0, 0, "RX empty stays 1"); flt_on = 0;
    // Flips of a crossing pointer while a burst runs.
    if (MAXB >= 4) for (n = 0; n < 24; n = n + 1) begin
      fresh; mem_fill; bad = 0;
      fork
        axi_rd(XBASE + 256, 3, 2, 1, 0, 100, 0);
        begin wait (dut.w_xip_rsp_push_serial === 1); #(rnd(1, 60) * Tser); if (n % 2) begin @(posedge clk_ser); #0.1; `SEU(dut.u_cdc.u_xip_rsp_fifo.u_afifo_wr.reg_wgray, bitm(rnd(0, $clog2(DEPTH)))) end
          else begin @(posedge clk_axi); #0.1; `SEU(dut.u_cdc.u_xip_rsp_fifo.u_afifo_rd.reg_rgray, bitm(rnd(0, $clog2(DEPTH)))) end end
      join
      for (q = 0; q < rn; q = q + 1) if (rs[q] == 0) `CHK(rq[q][8 * ((4 * q) % BB) +: 32], {mdl.refm[259 + 4 * q], mdl.refm[258 + 4 * q], mdl.refm[257 + 4 * q], mdl.refm[256 + 4 * q]}, "beat with OKAY after a pointer flip");
      alarm_is((n % 2) ? (1 << B_TX) : (1 << B_XIP), FIFOS, 0, "pointer flip in a burst");
    end
    fresh; xip_all(0, "XIP read after reset"); ind_read(R_DONE, "command after reset");
  end endtask
`else
  task test_032; errors = errors; endtask
`endif
`endif
