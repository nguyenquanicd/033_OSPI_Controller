`timescale 1ns/1ps
// Requirement tests TEST-001..TEST-020 of the design specification, section 15.2.
//   +TEST=<1..20> +SEED=<n> +CLK=<0..3>; +PART=<0..3> runs one SPI mode of the long matrices of
//   TEST-001, 005 and 006 (four parallel runs make the whole test); +LIGHT=1 samples a quarter of them; elaboration parameters select the DUT configuration.
// ASIL sets PARA_ASIL_TARGET. MITER adds the RTL of version 1.0 beside the design and compares all outputs.
// Expected values come from the specification and the register workbook, never from the RTL.
module tb_ospi #(
  parameter integer AW = 32, DW = 32, IDW = 1, MAXB = 16, NCS = 1, DEPTH = 16, SPIM = 2, ASIL = 0,
  parameter [31:0] XBASE = 32'h6000_0000, XSIZE = 32'h0002_0000
);
`ifdef NO_ASIL
  localparam [31:0] ID_EXP = 32'h4F53_0100;
`else
  localparam [31:0] ID_EXP = 32'h4F53_0101;
`endif
`include "tb_ospi_env.svh"
  integer part = -1, light = 0, test_id = 1;
  function on(input integer mode); on = (part < 0) || (part == mode); endfunction
  integer pk_n = 0, pk_sel = 0;
  function pick_it(input integer dummy);             // LIGHT: one random case of every four; an SPI build has only two cases per part of TEST-001 and runs both
    begin
      if (pk_n % 4 == 0) pk_sel = rnd(0, 3);
      pick_it = (light == 0) || (SPIM == 0 && test_id == 1) || (pk_n % 4 == pk_sel); pk_n = pk_n + 1;
    end
  endfunction
  integer i, j, k, m, n, f, l, w, c0, busy_seen, v0; reg [31:0] v, a, e; reg [7:0] op;

  // Program n random bytes at a with opcode/format, poll, update the reference image, compare.
  task program_check(input [7:0] opc, input integer fmt, input integer ab, input [31:0] ad, input integer cnt);
    integer q; begin
      for (q = 0; q < cnt + 3; q = q + 1) pb[q] = rnd32(0);
      flash_wren; set_div(imax(cur_div, (cnt > 4 * DEPTH) ? stream_div(slanes(fmt)) : 0));
      write_cmd(opc, fmt, ab, ad, cnt); finish_op(R_DONE, "page program"); flash_wait(busy_seen);
      for (q = 0; q < cnt; q = q + 1) mdl.refm[ad + q] = mdl.refm[ad + q] & pb[q];
      for (q = -4; q < cnt + 4; q = q + 1) if (ad + q >= 0 && ad + q < FLASH_SZ) `CHK(flash.mem[ad + q], mdl.refm[ad + q], "flash byte after program");
    end
  endtask
  function integer imax(input integer x, input integer y); imax = (x > y) ? x : y; endfunction

  // ---------------------------------------------------------------- helpers of TEST-001
  task run_xip_profile(input [7:0] opc, input integer fmt, input integer ab, input integer dum, input integer mc, input integer cnt);
    reg [7:0] mv; begin
      mv = rnd32(0); set_xip(1, opc, fmt, ab, dum, mc, mv); c0 = n_cs;
      for (i = 0; i < cnt; i = i + 1) begin
        case (i % 4) 0: xip_flash_read(100, 0); 1: xip_flash_read(50, 0); 2: xip_flash_read(10, 0);
          default: xip_flash_read(100, (i == 3) ? 3000 : 60); endcase
        if (mc == 8) `CHK(flash.mode_bits, mv, "mode bits seen by the flash");
      end
      `CHK(n_cs - c0, cnt, "one flash command per burst");
    end
  endtask
  // ---------------------------------------------------------------- TEST-001 XIP reads in every SDR format
  // Priority   : high: main read path of the IP; wrong data here reaches the CPU
  // Purpose    : XIP bursts return the flash bytes in every format, SPI mode and bit order, also when the master
  //              stalls
  // Requirement: REQ-IF-002, REQ-FUNC-001; section 6.4, 6.5
  // Config     : def, wide, max, min; every SPI mode of the build; start: reset released, controller role, XIP window
  //              present
  // Flow       : write CTRL, CLKDIV and CS_CFG; write XIP_MODE, then XIP_CFG with en = 1; AXI read bursts; read
  //              IRQ_RAW
  // Stimulus   : profiles 03h 0Bh 13h 3Bh BBh 6Bh EBh ECh and QPI EBh; random address, length and size; RREADY 5 to
  //              100 %, long stalls of 60 and 3000 cycles; then random opcodes, dummy cycles and mode bits against the
  //              generic device
  // Checks     : C1 RRESP is OKAY on every beat
  //              C2 every byte equals the reference image or the word of the device
  //              C3 RLAST and the beat count equal ARLEN + 1, RID equals ARID
  //              C4 exactly one chip select per burst
  //              C5 opcode, address and mode bits on the pins are the programmed ones
  //              C6 R payload stays stable while RREADY is low (SVA-001)
  //              C7 no flash protocol violation and IRQ_RAW stays 0
  // Outcome    : all bursts end with the flash bytes; no event and no alarm
  // Defect     : byte order, beat packing, dummy count or format decode wrong; a word lost at a stall
  // Oracle     : independent flash model (MDL-01) and reference image (MDL-03), independent serial device (MDL-02),
  //              SVA-001, SVA-002, SVA-003
  // Replay     : run_req_tests.sh -m 2 -a 0 -c def -t 1; the log prints the seed
  // Waveform   : verification/waves/TEST-001.vcd.gz, window in verification/waves/README.md
  // Evidence   : verification/docs/regression_m*.txt, one line per configuration
  task test_001;
    begin
      for (m = 0; m < 4; m = m + 3) if (on(m)) begin
        set_mode(m, 0); set_div(rnd(1, 3)); set_cs(rnd(0, NCS - 1), rnd(0, 3), rnd(0, 3), rnd(0, 8));
        run_xip_profile(8'h03, 0, 0, 0, 0, 6);  run_xip_profile(8'h0B, 0, 0, 8, 0, 6);
        if (SPIM > 0) begin
        run_xip_profile(8'h3B, 1, 0, 8, 0, 6);  run_xip_profile(8'hBB, 2, 0, 0, 8, 6);
        run_xip_profile(8'h6B, 3, 0, 8, 0, 6);  run_xip_profile(8'hEB, 4, 0, 4, 8, 6);
        run_xip_profile(8'hEC, 4, 1, 4, 8, 3);
        set_qpi(1); run_xip_profile(8'hEB, 5, 0, 4, 8, 6); set_qpi(0);
        end
        run_xip_profile(8'h13, 0, 1, 0, 0, 3);
      end
      if (on(1) && SPIM > 0) begin set_mode(0, 0); set_div(0); run_xip_profile(8'h6B, 3, 0, 8, 0, 8); end
      `CHK(flash.n_viol, 0, "flash protocol violations");
      // Every format, SPI mode and bit order against the generic device, with random mode bits.
      peer = 1;
      for (f = 0; f < ((SPIM > 0) ? 6 : 1); f = f + 1) for (m = 0; m < 4; m = m + 1) for (l = 0; l < 2; l = l + 1) if (on(m) && pick_it(0)) begin
        set_mode(m, l); set_div(rnd(0, 3)); m_qpi = (f == 5);
        for (j = 0; j < 4096; j = j + 1) if (j < 80) dev.tx[j] = rnd32(0) & 255;
        n = alanes(f) * rnd(0, 8 / alanes(f)); v0 = rnd32(0) & 255; w = rnd(0, 1); k = rnd(0, 12);
        dev.cfg_cpol = m_cpol; dev.cfg_cpha = m_cpha; dev.cfg_lsb = l; dev.cfg_rd = 1; dev.cfg_wl = 8;
        dev.cfg_lop = m_qpi ? 4 : 1; dev.cfg_lad = alanes(f); dev.cfg_lda = dlanes(f);
        dev.cfg_abits = w ? 32 : 24; dev.cfg_mbits = n; dev.cfg_dummy = k;
        op = 8'h40 + f * 8 + m * 2 + l; set_xip(1, op, f, w, k, n, v0);
        pick(a, i, j); axi_rd(XBASE + a, i, j, 1, 0, rnd(20, 100), 0);
        for (v = 0; v < rn; v = v + 1) begin
          `CHK(rs[v], 0, "RRESP, generic device");
          for (e = 0; e < (1 << j); e = e + 1) `CHK(rq[v][8 * ((a + (v << j) + e) % BB) +: 8], dev.tx[(v << j) + e], "XIP byte, generic device");
        end
        `CHK(dev.got_op, op, "XIP opcode on the pins"); `CHK(dev.got_addr, a, "XIP address on the pins");
        if (n > 0) `CHK(dev.got_mode, v0 & ((1 << n) - 1), "XIP mode bits (low-order mode_count bits)");
        cv_xip[f * 8 + m * 2 + l] = cv_xip[f * 8 + m * 2 + l] + 1;
      end
      m_qpi = 0; peer = 0; rd_chk(A_RAW, 0, "IRQ_RAW after XIP reads");
    end
  endtask

  // ---------------------------------------------------------------- helpers of TEST-002
  task xip_ok; begin set_xip(1, 8'h0B, 0, 0, 8, 0, 0); xip_flash_read(80, 0); end endtask
  // ---------------------------------------------------------------- TEST-002 Rejected XIP reads
  // Priority   : high: an illegal access must never reach the flash
  // Purpose    : each illegal burst gets SLVERR on every beat and starts no flash command
  // Requirement: REQ-IF-002, REQ-FUNC-001; section 6.4, 11.4
  // Config     : def, wide, max, min; noxip checks the removed window; start: controller role, XIP profile 0Bh
  // Flow       : enable XIP; send illegal bursts one by one; between them a legal burst; disable the controller,
  //              change the role, activate the target CS
  // Stimulus   : FIXED, WRAP, reserved and exclusive bursts, wrong sizes, misaligned addresses, 4 KiB crossing, window
  //              edges, ARLEN over the limit, XIP off, illegal format, address and mode codes, wrong role, target CS
  //              active; 40 random legal and illegal bursts
  // Checks     : C1 RRESP is SLVERR on every beat of a rejected burst
  //              C2 the beat count is still ARLEN + 1
  //              C3 no chip select edge for a rejected burst
  //              C4 the last word of the window and a burst that ends at 4 KiB are accepted
  //              C5 the next legal burst returns the reference bytes
  //              C6 IRQ_RAW stays 0
  // Outcome    : every illegal burst ends with SLVERR and the pads stay idle
  // Defect     : a missing term in the address or burst check
  // Oracle     : independent flash model (MDL-01) and reference image (MDL-03), chip select counter, SVA-001
  // Replay     : run_req_tests.sh -m 2 -a 0 -c def -t 2; the log prints the seed
  // Waveform   : N/A, not one of the ten highest risks
  // Evidence   : verification/docs/regression_m*.txt, one line per configuration
  task test_002;
    begin
      set_mode(0, 0); set_div(1);
      if (XSIZE == 0) begin                          // window removed at elaboration
        set_xip(1, 8'h0B, 0, 0, 8, 0, 0);
        for (i = 0; i < 6; i = i + 1) axi_err(XBASE + 4 * i, i, 2, 1, 0, E_XDIS);
        axi_err(0, 0, 2, 1, 0, E_XDIS);
      end else begin
        xip_ok;
        axi_err(XBASE, 3, 2, 0, 0, E_FIXED); axi_err(XBASE, 0, 2, 0, 0, E_FIXED); axi_err(XBASE + 32, 3, 2, 2, 0, E_WRAP);
        axi_err(XBASE, 3, 2, 3, 0, E_WRAP);  axi_err(XBASE, 1, 2, 1, 1, E_LOCK); xip_ok;
        for (i = 3; i < 8; i = i + 1) axi_err(XBASE, 1, i, 1, 0, E_SIZE);
        axi_err(XBASE + 1, 2, 1, 1, 0, E_MISH); for (i = 1; i < 4; i = i + 1) axi_err(XBASE + i, 0, 2, 1, 0, E_MISW); xip_ok;
        if (MAXB > 1) begin axi_err(XBASE + 4092, 1, 2, 1, 0, E_4K); axi_err(XBASE + 4095, 1, 0, 1, 0, E_4K);
          axi_err(XBASE + XSIZE - 4, 1, 2, 1, 0, E_STRAD); end
        axi_err(XBASE - 4, 0, 2, 1, 0, E_BELOW); axi_err(XBASE + XSIZE, 0, 2, 1, 0, E_ABOVE); axi_err(32'hFFFF_FFFC, 0, 2, 1, 0, E_ABOVE);
        axi_err(0, 0, 2, 1, 0, E_BELOW); if (AW > 32) axi_err({32'd1, XBASE}, 0, 2, 1, 0, E_ABOVE);
        axi_err(XBASE, MAXB, 0, 1, 0, E_LEN); axi_err(XBASE, 255, 0, 1, 0, E_LEN); xip_ok;
        axi_rd(XBASE + XSIZE - 4, 0, 2, 1, 0, 100, 0); `CHK(rs[0], 0, "last word of the window");
        for (i = 0; i < 4; i = i + 1) `CHK(rq[0][8 * (((XSIZE - 4) % BB) + i) +: 8], mdl.refm[XSIZE - 4 + i], "last word data");
        if (MAXB > 1) begin axi_rd(XBASE + 4088, 1, 2, 1, 0, 100, 0); `CHK(rs[1], 0, "burst ending at a 4 KiB boundary"); end
        set_xip(0, 8'h0B, 0, 0, 8, 0, 0); axi_err(XBASE, 2, 2, 1, 0, E_XDIS); xip_ok;
        set_xip(1, 8'h0B, 6, 0, 8, 0, 0); axi_err(XBASE, 2, 2, 1, 0, E_XFMT); set_xip(1, 8'h0B, 7, 0, 8, 0, 0); axi_err(XBASE, 0, 0, 1, 0, E_XFMT); xip_ok;
        set_xip(1, 8'h0B, 0, 2, 8, 0, 0); axi_err(XBASE, 2, 2, 1, 0, E_XAB);  set_xip(1, 8'h0B, 0, 3, 8, 0, 0); axi_err(XBASE, 0, 2, 1, 0, E_XAB); xip_ok;
        set_xip(1, 8'h0B, 0, 0, 8, 9, 0); axi_err(XBASE, 2, 2, 1, 0, E_XMODE); set_xip(1, 8'hBB, 2, 0, 0, 3, 0); axi_err(XBASE, 1, 2, 1, 0, E_XMODE);
        set_xip(1, 8'hEB, 4, 0, 4, 6, 0); axi_err(XBASE, 1, 2, 1, 0, E_XMODE); xip_ok;
        wr(A_CTRL, 0); #(12.0 * (Tapb + Taxi)); axi_err(XBASE, 2, 2, 1, 0, E_CDIS);
        wr(A_CTRL, 3); #(12.0 * (Tapb + Taxi)); axi_err(XBASE, 2, 2, 1, 0, E_XROLE);
        set_mode(0, 0); #(12.0 * (Tapb + Taxi)); xip_ok;
        h_cs_n = 0; #(12.0 * (Tapb + Taxi)); axi_err(XBASE, 2, 2, 1, 0, E_XTCS); h_cs_n = 1; #(12.0 * (Tapb + Taxi)); xip_ok;
        for (i = 0; i < 40; i = i + 1) begin         // random mix of legal and illegal bursts
          if (rnd(0, 1)) xip_flash_read(rnd(20, 100), 0);
          else case (rnd(0, 3)) 0: axi_err(XBASE + 4 * rnd(0, 99), rnd(0, 15), 2, 0, 0, E_FIXED); 1: axi_err(XBASE + 4 * rnd(0, 99) + rnd(1, 3), 0, 2, 1, 0, E_MISW);
            2: axi_err(XBASE + XSIZE + 4 * rnd(0, 99), rnd(0, MAXB - 1), 2, 1, 0, E_ABOVE); default: axi_err(XBASE + 4 * rnd(0, 99), rnd(0, 15), rnd(3, 7), 1, 0, E_SIZE); endcase
        end
        `CHK(flash.n_viol, 0, "flash protocol violations"); rd_chk(A_RAW, 0, "IRQ_RAW after rejected XIP reads");
      end
    end
  endtask

  // ---------------------------------------------------------------- TEST-003 Flash program through APB
  // Priority   : high: the only path that changes the flash; a wrong byte destroys stored data
  // Purpose    : program commands store exactly the pushed bytes at the programmed address
  // Requirement: REQ-IF-003, REQ-FUNC-002; section 6.6
  // Config     : all; multi-lane programs only with PARA_SPI_MODE 1 and 2; start: flash erased or with known content
  // Flow       : enable interrupts; WREN; push payload to the TX FIFO; write ADDR, LEN and CMD; wait for done; poll
  //              the flash status; read back through APB and XIP
  // Stimulus   : 1 to 256 bytes with 02h 12h A2h D2h 32h 38h and QPI 02h; modes 0 and 3; random addresses; one program
  //              without WREN
  // Checks     : C1 IRQ_RAW shows done only, IRQ_STS and the interrupt pin follow the enable
  //              C2 every programmed byte equals old AND new
  //              C3 4 bytes before and after the range are unchanged
  //              C4 without WREN the flash is unchanged and the command still ends
  //              C5 indirect read back equals the image
  //              C6 XIP read back equals the image
  //              C7 no flash protocol violation
  // Outcome    : the flash holds the image predicted by MDL-03
  // Defect     : payload byte order, length or address error; FIFO word lost during a long program
  // Oracle     : independent flash model (MDL-01) and reference image (MDL-03)
  // Replay     : run_req_tests.sh -m 2 -a 0 -c def -t 3; the log prints the seed
  // Waveform   : verification/waves/TEST-003.vcd.gz, window in verification/waves/README.md
  // Evidence   : verification/docs/regression_m*.txt, one line per configuration
  task test_003;
    begin
      wr(A_IEN, 32'hF); set_mode(0, 0); set_div(2); set_cs(rnd(0, NCS - 1), 2, 2, 4);
      // Without WREN the flash ignores the program; the IP still reports the serial command as done.
      pb[0] = 0; pb[1] = 0; pb[2] = 0; pb[3] = 0; write_cmd(8'h02, 0, 3, 32'h100, 4); finish_op(R_DONE, "program without WREN");
      `CHK(flash.n_noaccept, 1, "program ignored by the flash"); `CHK(flash.mem[32'h100], mdl.refm[32'h100], "byte after ignored program");
      program_check(8'h02, 0, 3, 32'h0000_1000, 256); program_check(8'h12, 0, 4, 32'h0001_2203, 5);
      if (SPIM > 0) begin program_check(8'hA2, 1, 3, 32'h0000_3010, 64);  program_check(8'hD2, 2, 3, 32'h0000_4001, 7); end
      program_check((SPIM > 0) ? 8'h32 : 8'h02, (SPIM > 0) ? 3 : 0, 3, 32'h0000_5000, 256); if (SPIM > 0) program_check(8'h38, 4, 3, 32'h0000_6004, 33);
      set_mode(3, 0); for (i = 0; i < 6; i = i + 1) begin a = rnd(0, FLASH_SZ / 256 - 1) * 256 + rnd(0, 200); program_check((i % 2 && SPIM > 0) ? 8'h32 : 8'h02, (i % 2 && SPIM > 0) ? 3 : 0, 3, a, rnd(1, 40)); end
      if (SPIM > 0) begin set_qpi(1); program_check(8'h02, 5, 3, 32'h0000_7000, 19); set_qpi(0); end
      // Read back through both paths.
      set_div(stream_div(1)); read_cmd(8'h03, 0, 3, 32'h1000, 0, 256); finish_op(R_DONE, "read back");
      for (i = 0; i < 256; i = i + 1) `CHK(qb[i], mdl.refm[32'h1000 + i], "indirect read back");
      set_xip(1, 8'h0B, 0, 0, 8, 0, 0); axi_rd(XBASE + 32'h5000, MAXB - 1, 2, 1, 0, 100, 0);
      for (i = 0; i < 4 * MAXB; i = i + 1) `CHK(rq[i / 4][8 * ((32'h5000 + i) % BB) +: 8], mdl.refm[32'h5000 + i], "XIP read back");
      `CHK(flash.n_viol, 0, "flash protocol violations");
    end
  endtask

  // ---------------------------------------------------------------- helpers of TEST-004
  task erase_check(input [7:0] opc, input integer fmt, input integer ab, input [31:0] ad, input integer sz);
    reg [31:0] b; begin
      flash_wren; cmd(opc, fmt, 0, ab, ad, 0, 0); finish_op(R_DONE, "erase command");
      `CHK(flash.wip, 1, "flash busy when the command is done"); flash_wait(busy_seen); `CHK(busy_seen > 0, 1, "status polling saw WIP");
      b = ad & ~(sz - 1); for (j = 0; j < sz; j = j + 1) mdl.refm[b + j] = 8'hFF;
      for (j = -8; j < sz + 8; j = j + 1) if (b + j < FLASH_SZ && $signed(b + j) >= 0) `CHK(flash.mem[b + j], mdl.refm[b + j], "flash byte after erase");
    end
  endtask
  // ---------------------------------------------------------------- TEST-004 Flash erase
  // Priority   : medium: destructive command, few data phases
  // Purpose    : erase commands clear exactly the addressed block and busy polling works
  // Requirement: REQ-IF-003, REQ-FUNC-002; section 6.6
  // Config     : all; start: known flash content
  // Flow       : WREN; write ADDR, LEN = 0 and CMD; wait for done; poll status 05h until WIP is 0; program and compare
  // Stimulus   : 20h, 21h, D8h and QPI 20h with addresses inside the block; one erase without WREN
  // Checks     : C1 done with LEN = 0
  //              C2 the flash is busy when the IP reports done
  //              C3 the poll sees WIP = 1 at least once
  //              C4 every byte of the block is FFh
  //              C5 8 bytes before and after the block are unchanged
  //              C6 the number of erases is the number of accepted commands
  // Outcome    : only the addressed blocks are erased
  // Defect     : zero-length command never ends; address bytes in a wrong order
  // Oracle     : independent flash model (MDL-01) and reference image (MDL-03)
  // Replay     : run_req_tests.sh -m 2 -a 0 -c def -t 4; the log prints the seed
  // Waveform   : N/A, not one of the ten highest risks
  // Evidence   : verification/docs/regression_m*.txt, one line per configuration
  task test_004;
    begin
      wr(A_IEN, R_DONE); set_mode(0, 0); set_div(1); set_cs(rnd(0, NCS - 1), 0, 0, 0);
      cmd(8'h20, 0, 0, 3, 32'h2000, 0, 0); finish_op(R_DONE, "erase without WREN"); `CHK(flash.n_noaccept, 1, "erase ignored by the flash");
      erase_check(8'h20, 0, 3, 32'h2abc, 4096); program_check(8'h02, 0, 3, 32'h2100, 32);
      for (i = 0; i < 32; i = i + 1) `CHK(flash.mem[32'h2100 + i], pb[i], "erased then programmed byte");
      erase_check(8'h21, 0, 4, 32'h0_8000, 4096); erase_check(8'hD8, 0, 3, 32'h1_2345, 65536);
      set_mode(3, 0); erase_check(8'h20, 0, 3, 32'h0, 4096); if (SPIM > 0) begin set_qpi(1); erase_check(8'h20, 5, 3, 32'h5000, 4096); set_qpi(0); end
      `CHK(flash.n_erase, (SPIM > 0) ? 5 : 4, "erases executed"); `CHK(flash.n_viol, 0, "flash protocol violations");
    end
  endtask

  // ---------------------------------------------------------------- shared by TEST-005, TEST-007 and TEST-017
  // One indirect command: random payload, all pins checked by the device, the pad checker and timing.
  task dev_op(input integer mode, input integer lsb, input integer fmt, input integer wl, input rdn, input integer cnt, input integer ab, input integer dum);
    integer q, nw, bits; reg [31:0] ex; begin
      peer = 1; set_mode(mode, lsb); if (cur_wl != wl) set_wl(wl); m_qpi = (fmt == 5); m_oct = (fmt == 13);
      dev.cfg_cpol = m_cpol; dev.cfg_cpha = m_cpha; dev.cfg_lsb = lsb; dev.cfg_rd = rdn; dev.cfg_wl = wl;
      dev.cfg_lop = oplanes(fmt); dev.cfg_lad = alanes(fmt); dev.cfg_lda = dlanes(fmt); dev.cfg_ext = (fmt == 13) && ext_on;
      dev.cfg_abits = ab * 8; dev.cfg_mbits = 0; dev.cfg_dummy = dum;
      op = rnd32(0); a = rnd32(0); if (ab == 3) a = a & 32'hFF_FFFF;
      for (q = 0; q < cnt; q = q + 1) dev.tx[q] = rnd32(0) & wmask(wl);
      nw = (wl == 8) ? (cnt + 3) / 4 : cnt;
      if (!rdn) for (q = 0; q < nw; q = q + 1) begin h_tx[q] = rnd32(0); push(h_tx[q]); end
      cmd(op, fmt, rdn, ab, a, dum, cnt); finish_op(R_DONE, "serial command");
      if (dev.cfg_ext != 0) `CHK(dev.got_ext, ~op, "opcode extension on the pins");
      `CHK(dev.got_op, op, "opcode on the pins"); if (ab != 0) `CHK(dev.got_addr, a, "address on the pins");
      bits = (dev.cfg_ext ? 16 : 8) / dev.cfg_lop + (ab * 8) / alanes(fmt) + dum + (cnt * wl) / dlanes(fmt);
      `CHK(dev.n_edges, bits, "SCLK cycles of the command");
      if (!rdn) begin
        `CHK(dev.n_units, cnt, "words received by the device");
        for (q = 0; q < cnt; q = q + 1) `CHK(dev.rx[q], (wl == 8) ? h_tx[q / 4][8 * (q % 4) +: 8] : h_tx[q] & wmask(wl), "transmitted word");
        rd(A_STS, v); `CHK(v[2], 1, "TX FIFO empty after the command");
      end else begin
        for (q = 0; q < nw; q = q + 1) begin
          if (wl == 8) begin ex = 0; for (bits = 0; bits < 4; bits = bits + 1) if (4 * q + bits < cnt) ex[8 * bits +: 8] = dev.tx[4 * q + bits]; end else ex = dev.tx[q];
          pop_chk(ex, "received word");
        end
        rd(A_STS, v); `CHK(v[4], 1, "RX FIFO empty after the reads");
      end
      if (errors > 0 && errors < 25) $display("    in: mode %0d lsb %0d fmt %0d wl %0d rd %0d cnt %0d ab %0d dummy %0d div %0d", mode, lsb, fmt, wl, rdn, cnt, ab, dum, cur_div);
    end
  endtask
  task rand_pins; begin set_div(rnd(0, 4)); set_cs(rnd(0, NCS - 1), rnd(0, 6), rnd(0, 6), rnd(0, 12)); end endtask
  // ---------------------------------------------------------------- TEST-005 Standard SPI controller
  // Priority   : high: base format of every device; largest configuration cross
  // Purpose    : word lengths 4 to 32, four SPI modes and both bit orders give the specified pins and data
  // Requirement: REQ-MODE-001, REQ-MODE-006, REQ-MODE-007; section 7.4
  // Config     : all; start: controller role, generic device on the pads
  // Flow       : write CTRL, FRAME, CLKDIV and CS_CFG; push words; write CMD; wait for done; pop words
  // Stimulus   : each legal cross of mode, bit order, word length and direction (a random quarter with LIGHT), then
  //              random counts, dividers, CS delays, address and dummy cycles
  // Checks     : C1 opcode and address on the pins
  //              C2 number of SCLK cycles of the command
  //              C3 every transmitted word
  //              C4 every received word
  //              C5 FIFO empty flags after the command
  //              C6 no setup, hold or CS timing violation
  //              C7 illegal word length or chip select sets fl_err without a chip select
  // Outcome    : device and register view agree for each cross
  // Defect     : word framing or edge selection wrong for one mode or length
  // Oracle     : independent serial device (MDL-02), pin timing checker
  // Replay     : run_req_tests.sh -m 2 -a 0 -c def -t 5; the log prints the seed
  // Waveform   : N/A, not one of the ten highest risks
  // Evidence   : verification/docs/regression_m*.txt, one line per configuration
  task test_005;
    begin
      tm_on = 1; rand_pins;
      for (m = 0; m < 4; m = m + 1) for (l = 0; l < 2; l = l + 1) for (w = 4; w <= 32; w = w + 1) for (f = 0; f < 2; f = f + 1) if (on(m) && pick_it(0)) begin
        if (rnd(0, 3) == 0) rand_pins;
        dev_op(m, l, 0, w, f, rnd(1, imin((rnd(0, 3) == 0) ? 4 : 2, DEPTH)), 0, 0); k = m * 116 + l * 58 + (w - 4) * 2 + f; cv_ctrl[k] = cv_ctrl[k] + 1;
      end
      for (i = 0; i < ((part < 0) ? 60 : 15); i = i + 1) begin           // constrained random, addresses included
        rand_pins; f = rnd(0, 1); w = (i % 3 == 0) ? 8 : rnd(4, 32); j = 3 * rnd(0, 1);
        dev_op(rnd(0, 3), rnd(0, 1), 0, w, f, rnd(1, (w == 8) ? imin(16, 4 * DEPTH) : imin(8, DEPTH)), j, f ? rnd(0, 9) : 0);
      end
      dev_op(0, 0, 0, 8, 1, 0, 0, 0); `CHK(n_te, 0, "pin timing violations");
      // Illegal word lengths and an illegal chip select: fl_err, no pin activity.
      peer = 1; set_mode(0, 0); c0 = n_cs;
      for (i = 0; i < 4; i = i + 1) begin set_wl((i == 0) ? 1 : (i == 1) ? 3 : (i == 2) ? 33 : 64); cmd(8'h11, 0, 1, 0, 0, 0, 1); finish_op(R_FL, "illegal word length"); end
      set_wl(8); if (NCS < 16) begin wr(A_CS, NCS); cmd(8'h11, 0, 1, 0, 0, 0, 1); finish_op(R_FL, "illegal chip select"); wr(A_CS, 0); cs_idx = 0; end
      `CHK(n_cs - c0, 0, "chip selects of rejected commands");
    end
  endtask
  // ---------------------------------------------------------------- TEST-007 Dual, quad and QPI commands
  // Priority   : high: lane turn-around errors damage data and can cause contention
  // Purpose    : formats 1-1-2, 1-2-2, 1-1-4, 1-4-4 and 4-4-4 use the right lanes in each phase
  // Requirement: REQ-MODE-003, REQ-MODE-004, REQ-MODE-005; section 6.6, 7.5
  // Config     : all; not built with PARA_SPI_MODE 0; start: controller role
  // Flow       : as TEST-005 for each format; flash reads; enter and leave QPI
  // Stimulus   : each cross of format, mode, bit order and direction with random counts, address bytes and dummy
  //              cycles; flash reads 03h 3Bh BBh 6Bh EBh
  // Checks     : C1 opcode and address on the lanes of their phase
  //              C2 SCLK cycle count
  //              C3 data in both directions
  //              C4 output enables of each phase (SVA-003)
  //              C5 no pin timing violation
  //              C6 flash bytes of each read
  //              C7 reserved formats and word mode on many lanes are refused without a chip select
  // Outcome    : device and flash see the specified lanes
  // Defect     : lane count or turn-around wrong in one phase
  // Oracle     : independent serial device (MDL-02), independent flash model (MDL-01) and reference image (MDL-03),
  //              SVA-003
  // Replay     : run_req_tests.sh -m 2 -a 0 -c def -t 7; the log prints the seed
  // Waveform   : N/A, not one of the ten highest risks
  // Evidence   : verification/docs/regression_m*.txt, one line per configuration
  task test_007;
    begin
      tm_on = 1; rand_pins;
      for (f = 1; f < 6; f = f + 1) for (m = 0; m < 4; m = m + 1) for (l = 0; l < 2; l = l + 1) for (j = 0; j < 2; j = j + 1) begin
        rand_pins; k = rnd(0, 2);
        dev_op(m, l, f, 8, j, rnd(1, imin(16, 4 * DEPTH)), (k == 0) ? 0 : k + 2, j ? rnd(0, 10) : 0); k = (f - 1) * 16 + m * 4 + l * 2 + j; cv_fmt[k] = cv_fmt[k] + 1;
      end
      `CHK(n_te, 0, "pin timing violations"); tm_on = 0; m_qpi = 0; peer = 0; set_mode(0, 0); set_div(1); set_cs(0, 1, 1, 4);
      // The same formats against the flash, QPI entry and exit included (WF-009, WF-010).
      for (i = 0; i < 6; i = i + 1) begin
        a = rnd(0, FLASH_SZ - 64); n = rnd(1, imin(32, 4 * DEPTH)); if (i == 5) set_qpi(1);
        case (i) 0: read_cmd(8'h03, 0, 3, a, 0, n); 1: read_cmd(8'h3B, 1, 3, a, 8, n); 2: read_cmd(8'hBB, 2, 3, a, 4, n);
          3: read_cmd(8'h6B, 3, 3, a, 8, n); 4: read_cmd(8'hEB, 4, 3, a, 6, n); default: read_cmd(8'hEB, 5, 3, a, 6, n); endcase
        finish_op(R_DONE, "flash read"); for (j = 0; j < n; j = j + 1) `CHK(qb[j], mdl.refm[a + j], "flash byte, indirect read");
      end
      set_qpi(0); `CHK(flash.n_viol, 0, "flash protocol violations");
      // Multi-lane formats are byte-counted, and formats 6 and 7 are reserved.
      c0 = n_cs; set_wl(16); cmd(8'h6B, 3, 1, 3, 0, 8, 4); finish_op(R_FL, "word mode with four lanes"); set_wl(8);
      cmd(8'h6B, 6, 1, 3, 0, 8, 4); finish_op(R_FL, "format 6"); cmd(8'h6B, 7, 1, 3, 0, 8, 4); finish_op(R_FL, "format 7");
      wr(A_CMD, 32'h8000_0000 | (3 << 11) | 8'h6B); finish_op(R_FL, "address-byte code 3"); `CHK(n_cs - c0, 0, "chip selects of rejected commands");
    end
  endtask

  // ---------------------------------------------------------------- helpers of TEST-006
  task tgt_op(input integer mode, input integer lsb, input integer wl, input integer cnt);
    integer q; reg [31:0] t [0:15]; begin
      tgt_setup(mode, lsb, wl); h_oe_bad = 0; h_half = 2.0 + rnd(0, 20) * 0.5;
      for (q = 0; q < cnt; q = q + 1) begin t[q] = rnd32(0); h_tx[q] = rnd32(0) & wmask(wl); end h_tx[cnt] = 0;
      wr(A_HEAD, t[0]); for (q = 1; q < cnt; q = q + 1) push(t[q]);
      rd_chk(A_HEAD, 1, "TX head full"); host_frame(cnt * wl);
      for (q = 0; q < cnt; q = q + 1) begin `CHK(h_rx[q] & wmask(wl), t[q] & wmask(wl), "word from the target"); pop_chk(h_tx[q], "word into the target"); end
      rd_chk(A_HEAD, 0, "TX head after the frame"); rd(A_STS, v); `CHK(v[4:1], 4'b1010, "target FIFOs empty after the frame"); `CHK(h_oe_bad, 0, "target lane enables");
      finish_op(R_DONE, "target frame");
      if (errors > 0 && errors < 25) $display("    in: target mode %0d lsb %0d wl %0d words %0d half %.1f", mode, lsb, wl, cnt, h_half);
    end
  endtask
  // ---------------------------------------------------------------- TEST-006 Standard SPI target
  // Priority   : high: second role with its own clock from the pins
  // Purpose    : the target receives and sends every word length in all modes and bit orders
  // Requirement: REQ-MODE-002, REQ-MODE-006, REQ-MODE-007; section 7.6
  // Config     : all; start: target role
  // Flow       : write CTRL and FRAME; write TX_HEAD and the TX FIFO; external frame; pop the RX FIFO; read STS and
  //              IRQ_RAW
  // Stimulus   : each cross of mode, bit order and length, 1 to 8 words, random half periods; a frame with a partial
  //              last word and an empty TX queue
  // Checks     : C1 every word on MISO
  //              C2 every word in the RX FIFO
  //              C3 TX head flag before and after the frame
  //              C4 only the MISO lane is driven, only while CS is low
  //              C5 done after CS rises
  //              C6 a partial word is not stored and sets rx_err
  //              C7 an empty queue sends ones and sets tx_err
  // Outcome    : both directions match for each frame
  // Defect     : wrong edge, lost first or last bit, partial word stored
  // Oracle     : external controller model (MDL-04)
  // Replay     : run_req_tests.sh -m 2 -a 0 -c def -t 6; the log prints the seed
  // Waveform   : N/A, not one of the ten highest risks
  // Evidence   : verification/docs/regression_m*.txt, one line per configuration
  task test_006;
    begin
      for (m = 0; m < 4; m = m + 1) for (l = 0; l < 2; l = l + 1) for (w = 4; w <= 32; w = w + 1) if (on(m) && pick_it(0)) begin
        tgt_op(m, l, w, rnd(1, imin(4, DEPTH))); k = m * 58 + l * 29 + w - 4; cv_tgt[k] = cv_tgt[k] + 1; end
      for (i = 0; i < ((part < 0) ? 40 : 10); i = i + 1) tgt_op(rnd(0, 3), rnd(0, 1), rnd(4, 32), rnd(1, imin(8, DEPTH)));
      // Partial last word and TX underflow (WF-007).
      tgt_setup(0, 0, 8); wr(A_HEAD, 32'h3C); h_tx[0] = 32'hA5; h_tx[1] = 32'hF0; h_rx[1] = 0; host_frame(12); hit(E_TPART); hit(E_TUND);
      `CHK(h_rx[0] & 255, 32'h3C, "head word"); `CHK((h_rx[1] >> 4) & 15, 15, "underflow sends ones"); pop_chk(32'hA5, "complete word"); finish_op(R_DONE | R_TX | R_RX, "partial frame");
      apb(0, A_RXF, 0, 0); `CHK(last_err, 1, "partial word not stored"); to_ctrl;
    end
  endtask

  // ---------------------------------------------------------------- TEST-008 Role change and shared pads
  // Priority   : high: two drivers on one pad damage the board
  // Purpose    : the role changes only while idle and the two engines never drive together
  // Requirement: REQ-ARCH-001, REQ-ARCH-002, REQ-MODE-005; section 5.5
  // Config     : all; start: controller role with a slow divider
  // Flow       : start a command and write CTRL.role; the same during XIP and during a target frame; change role while
  //              idle; run traffic after each change
  // Stimulus   : role writes while busy; start in the wrong role; external frame in controller role; 12 role changes
  //              with traffic
  // Checks     : C1 CTRL.role keeps its value while busy and fl_err is set
  //              C2 other CTRL fields of the same write apply
  //              C3 the running command or burst returns right data
  //              C4 no chip select in target role and a refused start
  //              C5 pads released in controller role when only the target CS is low
  //              C6 TX_HEAD write is refused in a frame and in controller role
  //              C7 data are right after each role change
  //              C8 no contention (SVA-002)
  // Outcome    : only the owner of the pads drives them
  // Defect     : role lock missing for one busy source; pin multiplexer ignores the role
  // Oracle     : independent flash model (MDL-01) and reference image (MDL-03), external controller model (MDL-04),
  //              role prediction of MDL-03, SVA-002
  // Replay     : run_req_tests.sh -m 2 -a 0 -c def -t 8; the log prints the seed
  // Waveform   : verification/waves/TEST-008.vcd.gz, window in verification/waves/README.md
  // Evidence   : verification/docs/regression_m*.txt, one line per configuration
  task test_008;
    begin
      set_div(20); set_mode(0, 0); set_xip(XSIZE != 0, 8'h0B, 0, 0, 8, 0, 0);
      // Controller busy: the role write is refused, other fields apply, fl_err is set.
      cmd(8'h03, 0, 1, 3, 32'h40, 0, 8); wr(A_CTRL, 32'h13); hit(E_VETO); rd_chk(A_CTRL, 32'h11, "CTRL after a role write while busy");
      finish_op(R_DONE | R_FL, "role write while busy"); for (i = 0; i < 2; i = i + 1) pop_chk({mdl.refm[32'h43 + 4 * i], mdl.refm[32'h42 + 4 * i], mdl.refm[32'h41 + 4 * i], mdl.refm[32'h40 + 4 * i]}, "read data of the running command");
      // An XIP burst also locks the role.
      if (XSIZE != 0) begin set_mode(0, 0); #(20.0 * (Tapb + Taxi)); fork axi_rd(XBASE + 32'h80, (MAXB >= 4) ? 3 : 0, 2, 1, 0, 100, 0); begin #(20.0 * (Tapb + Taxi) + 60.0 * Tser); wr(A_CTRL, 3); rd_chk(A_CTRL, 1, "CTRL after a role write during XIP"); end join
        `CHK(rs[rn - 1], 0, "XIP burst during the role write"); finish_op(R_FL, "role write during XIP"); end
      // Idle: the role changes; target mode answers only its own chip select.
      wait_idle; c0 = n_cs; tgt_op(0, 0, 8, 2);
      h_cs_n = 0; #(10.0 * Tapb); wr(A_CTRL, 1); rd_chk(A_CTRL, 3, "CTRL after a role write with target CS active"); hit(E_VETO);
      apb(1, A_HEAD, 5, 4'hF); `CHK(last_err, 1, "head write with CS active"); hit(E_HCS); h_cs_n = 1; #(12.0 * Tapb); finish_op(R_DONE | R_FL, "role write in a frame");
      // Controller requests in target role: refused, no controller traffic.
      cmd(8'h03, 0, 1, 3, 0, 0, 4); rd(A_CMD, v); `CHK(v[31], 0, "CMD.start cleared"); finish_op(R_FL, "start in target role");
      if (XSIZE != 0) axi_err(XBASE, 1, 2, 1, 0, E_XROLE); `CHK(n_cs - c0, 0, "controller chip selects in target role"); to_ctrl;
      // Controller role: an external frame has no effect and drives nothing.
      set_mode(0, 0); set_div(1); host_on = 1; h_wl = 8; h_cpol = 0; h_cpha = 0; h_tx[0] = 8'h77; h_cs_n = 0; #(10.0 * Tapb); `CHK(io_oe, 0, "pads in controller role with target CS low");
      for (i = 0; i < 8; i = i + 1) begin h_sclk = 1; #10; h_sclk = 0; #10; end
      cmd(8'h03, 0, 1, 3, 0, 0, 4); finish_op(R_FL, "start while target CS is active"); h_cs_n = 1; #(12.0 * Tapb); host_on = 0;
      rd(A_STS, v); `CHK(v[4], 1, "RX FIFO after an external frame in controller role"); rd_chk(A_RAW, 0, "events of an external frame in controller role");
      apb(1, A_HEAD, 5, 4'hF); `CHK(last_err, 1, "head write in controller role"); hit(E_HROLE);
      for (i = 0; i < 12; i = i + 1) begin           // alternate roles with traffic in each
        tgt_op(rnd(0, 3), rnd(0, 1), rnd(4, 32), 1); to_ctrl; set_mode(0, 0); set_div(1); a = rnd(0, FLASH_SZ - 9); read_cmd(8'h03, 0, 3, a, 0, 5); finish_op(R_DONE, "read after a role change");
        for (j = 0; j < 5; j = j + 1) `CHK(qb[j], mdl.refm[a + j], "flash byte after a role change"); end
    end
  endtask

  // ---------------------------------------------------------------- helpers of TEST-009
  reg [31:0] rm [0:16], mk [0:16];
  // ---------------------------------------------------------------- TEST-009 APB registers
  // Priority   : medium: simple logic, broad effect
  // Purpose    : every register resets, reads and writes as the workbook says and bad accesses change nothing
  // Requirement: REQ-IF-001; section 8, 11.1
  // Config     : all; start: after reset
  // Flow       : read all registers; 600 random accesses; inject and clear each interrupt; access the FIFO windows
  // Stimulus   : legal, partial-strobe, misaligned, unmapped and out-of-window accesses; wrong direction and empty
  //              FIFO
  // Checks     : C1 reset value of each register
  //              C2 read back of each writable field, reserved bits read 0
  //              C3 PSLVERR for partial and misaligned accesses, and the register is unchanged
  //              C4 unmapped registers read 0
  //              C5 PSLVERR outside the windows and for a refused FIFO access
  //              C6 interrupt raw, status, enable and W1C
  //              C7 a partial CTRL write while busy changes nothing
  //              C8 APB protocol rules
  // Outcome    : register view equals the model after each access
  // Defect     : strobe or decode error; W1C clears another cause
  // Oracle     : register map of MDL-03, APB checker of MDL-06
  // Replay     : run_req_tests.sh -m 2 -a 0 -c def -t 9; the log prints the seed
  // Waveform   : N/A, not one of the ten highest risks
  // Evidence   : verification/docs/regression_m*.txt, one line per configuration
  task test_009;
    begin
      for (i = 0; i < 17; i = i + 1) begin rm[i] = mdl.reg_reset(i); mk[i] = mdl.reg_mask(i); end
      for (i = 0; i < 17; i = i + 1) rd_chk(4 * i, rm[i], "register reset value");
      for (n = 0; n < 600; n = n + 1) begin
        i = rnd(0, 16); v = rnd32(0); if (i == 5) v[31] = 0; if (i == 11) i = 13;
        case (rnd(0, 7))
          0, 1, 2: begin wr(4 * i, v); rm[i] = (rm[i] & ~mk[i]) | (v & mk[i]); rd_chk(4 * i, rm[i], "register after a write"); end
          3: rd_chk(4 * i, rm[i], "register");
          4: begin apb(1, 4 * i, v, rnd(0, 14)); `CHK(last_err, 1, "PSLVERR of a partial write"); hit(E_PSTRB); rd_chk(4 * i, rm[i], "register after a partial write"); end
          5: begin apb(rnd(0, 1), 4 * i + rnd(1, 3), v, 4'hF); `CHK(last_err, 1, "PSLVERR of a misaligned access"); hit(E_PMIS); rd_chk(4 * i, rm[i], "register after a misaligned access"); end
          6: begin a = 4 * rnd((ASIL == 0) ? 17 : 24, 1023); wr(a, v); rd_chk(a, 0, "unmapped register"); hit(E_PUNM); end
          default: begin a = (rnd(0, 1) ? 32'h100C : 32'h2000) + 4 * rnd(0, 60); apb(rnd(0, 1), a, v, 4'hF); `CHK(last_err, 1, "PSLVERR outside the windows"); hit(E_POUT); end
        endcase
      end
      for (i = 0; i < 17; i = i + 1) rd_chk(4 * i, rm[i], "register at the end"); rd_chk(A_RAW, 0, "no event from CSR traffic");
      // Injection sets a cause once; W1C clears only the written bits; the pin follows enable.
      wr(A_CTRL, 0); wr(A_IEN, 0); wr(A_INJ, 32'hF); rd_chk(A_RAW, 32'hF, "raw after injection"); `CHK(irq, 0, "interrupt while disabled");
      for (i = 0; i < 4; i = i + 1) begin wr(A_IEN, 1 << i); rd_chk(A_ISTS, 1 << i, "status of one cause"); `CHK(irq, 1, "interrupt"); wr(A_RAW, 1 << i);
        rd_chk(A_RAW, 32'hF & ~((2 << i) - 1), "raw after W1C"); `CHK(irq, 0, "interrupt after W1C"); end
      // FIFO windows: wrong direction, partial strobe, misaligned.
      apb(0, A_TXF, 0, 0); `CHK(last_err, 1, "TX window read"); hit(E_TXRD); apb(1, A_RXF, 0, 4'hF); `CHK(last_err, 1, "RX window write"); hit(E_RXWR);
      apb(1, A_TXF, 1, 4'h7); `CHK(last_err, 1, "TX push with a partial strobe"); hit(E_TXSTRB); apb(1, A_TXF + 1, 1, 4'hF); `CHK(last_err, 1, "misaligned TX push");
      apb(0, A_RXF, 0, 0); `CHK(last_err, 1, "RX pop when empty"); hit(E_RXEMPTYERR); rd_chk(A_STS, 32'h14, "status after refused FIFO accesses");
      // A malformed CTRL write must change nothing, also while the role is locked.
      set_wl(8); wr(A_CS, 0); wr(A_OPEXT, 0); set_mode(0, 0); set_div(30); cmd(8'h03, 0, 1, 3, 0, 0, 4); apb(1, A_CTRL, 32'h3, 4'h1); `CHK(last_err, 1, "PSLVERR of a partial CTRL write");
      finish_op(R_DONE, "partial CTRL write with a role change while busy"); rd_chk(A_CTRL, 1, "CTRL after a partial write"); rd(A_RXF, v);
    end
  endtask

  // ---------------------------------------------------------------- TEST-010 FIFO limits and reset in a command
  // Priority   : high: FIFO limits and reset are the classic places of lost words
  // Purpose    : no word is lost, repeated or accepted beyond the depth; reset leaves the pins safe
  // Requirement: REQ-IF-003; section 7.7, 11.4
  // Config     : all depths; start: generic device
  // Flow       : fill the TX FIFO; push once more; send; fill the RX FIFO; overflow; pop; long streams; reset inside a
  //              command
  // Stimulus   : exactly full, full plus one, empty pop, underflow, streams longer than the FIFO, target tail and head
  //              full, reset at six random points
  // Checks     : C1 tx_full and tx_empty at the exact counts
  //              C2 PSLVERR for a push when full and a pop when empty
  //              C3 every byte of full and long transfers
  //              C4 overflow sets rx_err and keeps the stored words
  //              C5 underflow sets tx_err after the words present and no extra bit
  //              C6 CS high, enables 0 and SCLK low in reset
  //              C7 status and registers after reset, next command clean
  // Outcome    : counts and data exact at each limit
  // Defect     : off-by-one in a flag; word lost at simultaneous push and pop; state kept over reset
  // Oracle     : independent serial device (MDL-02), external controller model (MDL-04)
  // Replay     : run_req_tests.sh -m 2 -a 0 -c def -t 10; the log prints the seed
  // Waveform   : N/A, not one of the ten highest risks
  // Evidence   : verification/docs/regression_m*.txt, one line per configuration
  task test_010;
    begin
      peer = 1; set_mode(0, 0); set_div(1); dev.cfg_cpol = 0; dev.cfg_cpha = 0; dev.cfg_lsb = 0; dev.cfg_wl = 8; dev.cfg_lop = 1; dev.cfg_lda = 1; dev.cfg_abits = 0; dev.cfg_mbits = 0; dev.cfg_dummy = 0;
      for (n = 0; n < 3; n = n + 1) begin            // fill to full, refuse one more, send all
        dev.cfg_rd = 0; for (i = 0; i < 4 * DEPTH; i = i + 1) pb[i] = rnd32(0);
        for (i = 0; i < DEPTH; i = i + 1) begin rd(A_STS, v); `CHK(v[1], 0, "tx_full before the last word"); push({pb[4 * i + 3], pb[4 * i + 2], pb[4 * i + 1], pb[4 * i]}); end
        rd(A_STS, v); `CHK(v[2:1], 1, "tx_full after FIFO_DEPTH words"); hit(E_TXFULL); apb(1, A_TXF, 32'hDEAD_BEEF, 4'hF); `CHK(last_err, 1, "push when full"); hit(E_TXFULLERR);
        cmd(8'h02, 0, 0, 0, 0, 0, 4 * DEPTH); finish_op(R_DONE, "full FIFO write"); `CHK(dev.n_units, 4 * DEPTH, "bytes sent");
        for (i = 0; i < 4 * DEPTH; i = i + 1) `CHK(dev.rx[i], pb[i], "byte sent"); rd(A_STS, v); `CHK(v[2:1], 2, "tx_empty after the command");
        // RX: exactly full, then one word more overflows and the stored words survive.
        dev.cfg_rd = 1; for (i = 0; i < 4 * DEPTH + 8; i = i + 1) dev.tx[i] = rnd32(0) & 255;
        cmd(8'h03, 0, 1, 0, 0, 0, 4 * DEPTH + ((n == 2) ? 8 : 0)); finish_op((n == 2) ? R_RX : R_DONE, "RX FIFO filled"); rd(A_STS, v); `CHK(v[4:3], 1, "rx_full"); hit(E_RXFULL); if (n == 2) hit(E_RXOVF);
        for (i = 0; i < DEPTH; i = i + 1) pop_chk({dev.tx[4 * i + 3][7:0], dev.tx[4 * i + 2][7:0], dev.tx[4 * i + 1][7:0], dev.tx[4 * i][7:0]}, "word from a full RX FIFO");
        apb(0, A_RXF, 0, 0); `CHK(last_err, 1, "pop when empty"); hit(E_RXEMPTYERR);
      end
      // TX underflow: the word present is sent, then the command aborts without done.
      dev.cfg_rd = 0; push(32'h4433_2211); cmd(8'h02, 0, 0, 0, 0, 0, 12); finish_op(R_TX, "TX underflow"); `CHK(dev.n_units, 4, "bytes sent before the underflow"); `CHK(dev.left_bits, 0, "no extra bit"); hit(E_TXUND);
      push(32'h0000_00AA); cmd(8'h02, 0, 0, 0, 0, 0, 1); finish_op(R_DONE, "command after an underflow"); `CHK(dev.rx[0], 8'hAA, "byte after an underflow");
      // Streams longer than the FIFO, fed and drained while the engine runs.
      set_div(stream_div(1));
      for (n = 0; n < 4; n = n + 1) begin
        k = 4 * DEPTH + rnd(1, 120); for (i = 0; i < k + 4; i = i + 1) begin pb[i] = rnd32(0); dev.tx[i] = rnd32(0) & 255; end
        dev.cfg_rd = 0; write_cmd(8'h02, 0, 0, 0, k); finish_op(R_DONE, "long write"); `CHK(dev.n_units, k, "bytes of a long write"); for (i = 0; i < k; i = i + 1) `CHK(dev.rx[i], pb[i], "byte of a long write");
        dev.cfg_rd = 1; read_cmd(8'h03, 0, 0, 0, 0, k); finish_op(R_DONE, "long read"); for (i = 0; i < k; i = i + 1) `CHK(qb[i], dev.tx[i][7:0], "byte of a long read");
      end
      // Target FIFOs: tail full, head full.
      tgt_setup(0, 0, 8); for (i = 0; i < DEPTH; i = i + 1) push(i); apb(1, A_TXF, 0, 4'hF); `CHK(last_err, 1, "target push when full"); wr(A_HEAD, 32'h99); apb(1, A_HEAD, 1, 4'hF); `CHK(last_err, 1, "head push when full"); hit(E_HFULL);
      n = imin(DEPTH, 16); h_wl = 8; for (i = 0; i <= n; i = i + 1) h_tx[i] = i ^ 8'h5C; host_frame(8 * n); for (i = 0; i < n; i = i + 1) begin `CHK(h_rx[i] & 255, (i == 0) ? 32'h99 : i - 1, "target stream"); pop_chk(i ^ 8'h5C, "target RX stream"); end
      finish_op(R_DONE, "target stream"); to_ctrl;
      // Reset in the middle of a write and of a read: pins safe at once, state cleared, next command clean.
      for (n = 0; n < 6; n = n + 1) begin
        peer = 1; set_mode(0, 0); set_div(3); dev.cfg_rd = n % 2; if (!(n % 2)) for (i = 0; i < 2; i = i + 1) push(rnd32(0));
        cmd(n % 2 ? 8'h03 : 8'h02, 0, n % 2, 0, 0, 0, 8); #(Tser * rnd(30, 400)); hit(E_RSTMID);
        rst_n = 0; #0.5; `CHK(&cs_n, 1, "CS in reset"); `CHK(io_oe, 0, "lane enables in reset"); `CHK(sclk, 0, "SCLK in reset"); `CHK({rvalid, bvalid, irq}, 0, "AXI valid and interrupt in reset");
        do_reset; rd_chk(A_STS, 32'h14, "STS after reset"); rd_chk(A_CLKDIV, 32'hFFFF, "CLKDIV after reset"); rd_chk(A_RAW, 0, "raw after reset"); apb(0, A_RXF, 0, 0); `CHK(last_err, 1, "RX FIFO empty after reset");
        cur_wl = 8; set_mode(0, 0); set_div(1); dev.cfg_rd = 0; push(32'h0403_0201 + n); cmd(8'h02, 0, 0, 0, 0, 0, 4); finish_op(R_DONE, "command after reset"); `CHK({dev.rx[3][7:0], dev.rx[2][7:0], dev.rx[1][7:0], dev.rx[0][7:0]}, 32'h0403_0201 + n, "data after reset");
      end
    end
  endtask

  // ---------------------------------------------------------------- helpers of TEST-011
  reg ov_run = 0; integer g_x = 0, g_i = 0, g_streak = 0, g_max = 0; reg go;
  wire a_x = dut.u_arb.i_xip_valid & dut.u_arb.o_xip_ready, a_i = dut.u_arb.i_indirect_valid & dut.u_arb.o_indirect_ready;
  // Both requests in the same cycle: the source that was not served last wins (reset: XIP first).
  reg g_last = 0; real g_tx = 0, g_ti = 0, g_d = 0;
  always @(posedge dut.u_arb.i_xip_valid) g_tx = $realtime;
  always @(posedge dut.u_arb.i_indirect_valid) g_ti = $realtime;
  always @(posedge clk_ser) if (!rst_n) g_last = 0; else begin
    if (a_x && dut.u_arb.i_indirect_valid) `CHK(g_last, 0, "round robin: XIP wins only after an indirect command");
    if (a_i && dut.u_arb.i_xip_valid) `CHK(g_last, 1, "round robin: an indirect command wins only after XIP");
    if (a_x) g_last = 1; if (a_i) g_last = 0;
  end
  always @(posedge clk_ser) if (rst_n) begin
    if (a_x) begin g_x = g_x + 1; if (dut.u_arb.i_indirect_valid) begin g_streak = g_streak + 1; hit(E_OVXIP); end if (g_streak > g_max) g_max = g_streak; end
    if (a_i) begin g_i = g_i + 1; g_streak = 0; if (dut.u_arb.i_xip_valid) hit(E_OVIND); end
  end
  // The same rule from the pins alone: after the write that starts an indirect read (opcode 03h), at most
  // one XIP read (0Bh) begins before it. A frame that begins shortly after the write was granted earlier.
  reg p_on = 0, p_wait = 0; integer p_n = 0, p_cnt = 0; realtime p_t = 0, p_fall = 0;
  always @(posedge clk_apb) if (p_on && psel && penable && pready && !pslverr && pwrite && paddr == A_CMD && pwdata[31]) begin p_wait = 1; p_n = 0; p_t = $realtime; end
  always @(negedge cs_n[0]) p_fall = $realtime;
  always @(posedge cs_n[0]) if (p_wait) begin
    if (sva23.op == 8'h0B && p_fall > p_t + 4.0 * Tapb + 12.0 * Tser) p_n = p_n + 1;
    if (sva23.op == 8'h03) begin p_wait = 0; p_cnt = p_cnt + 1; `CHK(p_n <= 1, 1, "pins: at most one XIP read before a waiting command"); end
  end
  // ---------------------------------------------------------------- TEST-011 Arbitration of XIP and commands
  // Priority   : high: starvation or mixed requests appear only with parallel traffic
  // Purpose    : XIP bursts and commands are served in turn and stay separate
  // Requirement: REQ-ARCH-003; section 5.5
  // Config     : all with XIP; start: controller role, XIP on
  // Flow       : run XIP bursts and indirect reads in parallel; start pairs at the same time; clear CTRL.en while a
  //              request waits; change to target role
  // Stimulus   : 60 commands during random bursts, 12 commands inside a continuous load, 48 pairs aimed at the same
  //              clock edge, 4 flushes
  // Checks     : C1 data of each burst and each command
  //              C2 one chip select per request
  //              C3 at most one XIP grant while a command waits
  //              C4 with both waiting, the source not served last wins
  //              C5 from the pins alone: at most one XIP read before a waiting command
  //              C6 clearing en ends the running request normally and flushes the waiting one with SLVERR or fl_err
  //              C7 no controller traffic in target role
  // Outcome    : both sources progress with right data
  // Defect     : fixed priority; request of one source with the address of the other
  // Oracle     : independent flash model (MDL-01) and reference image (MDL-03), grant rule from the specification,
  //              pin-only grant count
  // Replay     : run_req_tests.sh -m 2 -a 0 -c def -t 11; the log prints the seed
  // Waveform   : verification/waves/TEST-011.vcd.gz, window in verification/waves/README.md
  // Evidence   : verification/docs/regression_m*.txt, one line per configuration
  task test_011;
    integer x_n; begin
      set_mode(0, 0); set_div(0); set_cs(0, 0, 0, 0); set_xip(1, 8'h0B, 0, 0, 8, 0, 0); c0 = n_cs; x_n = 0; go = 1; p_on = 1;
      fork
        while (go) begin xip_flash_read(rnd(30, 100), 0); x_n = x_n + 1; if (rnd(0, 3) == 0) #(Taxi * rnd(1, 300)); end
        begin
          for (n = 0; n < 60; n = n + 1) begin
            a = rnd(0, FLASH_SZ - 20); k = rnd(1, imin(12, 4 * DEPTH)); cmd(8'h03, 0, 1, 3, a, 0, k); finish_op(R_DONE, "indirect read during XIP");
            for (j = 0; j < (k + 3) / 4; j = j + 1) begin rd(A_RXF, v); for (i = 0; i < 4; i = i + 1) if (4 * j + i < k) `CHK(v[8 * i +: 8], mdl.refm[a + 4 * j + i], "indirect byte during XIP"); end
            if (rnd(0, 2) == 0) #(Tapb * rnd(1, 100));
          end
          go = 0;
        end
      join
      `CHK(n_cs - c0, x_n + 60, "one flash command per request"); `CHK(g_max <= 1, 1, "round robin: at most one XIP grant while a command waits"); `CHK(flash.n_viol, 0, "flash protocol violations");
      // A continuous XIP load: a waiting command is served next.
      for (n = 0; n < 12; n = n + 1) begin
        fork begin axi_rd(XBASE, 3, 2, 1, 0, 100, 0); axi_rd(XBASE + 64, 0, 2, 1, 0, 100, 0); end begin #(Taxi * 4 + Tser * rnd(1, 200)); cmd(8'h03, 0, 1, 3, 32'h20, 0, 4); end join
        finish_op(R_DONE, "command between bursts"); pop_chk({mdl.refm[32'h23], mdl.refm[32'h22], mdl.refm[32'h21], mdl.refm[32'h20]}, "data between bursts");
      end
      // Both requests reach the idle arbiter together; the start offset follows the measured difference.
      g_d = 0;
      for (n = 0; n < 48; n = n + 1) begin
        if (n % 2) axi_rd(XBASE, 0, 2, 1, 0, 100, 0); else begin cmd(8'h03, 0, 1, 3, 32'h20, 0, 4); finish_op(R_DONE, "command before the pair"); pop_chk({mdl.refm[32'h23], mdl.refm[32'h22], mdl.refm[32'h21], mdl.refm[32'h20]}, "data before the pair"); end
        wait_idle; #(20.0 * (Tapb + Taxi + Tser));
        fork begin if (g_d > 0) #(g_d); axi_rd(XBASE + 64, 0, 2, 1, 0, 100, 0); end begin if (g_d < 0) #(-g_d); cmd(8'h03, 0, 1, 3, 32'h20, 0, 4); end join
        `CHK(rs[0], 0, "XIP read of the pair"); finish_op(R_DONE, "command of the pair"); pop_chk({mdl.refm[32'h23], mdl.refm[32'h22], mdl.refm[32'h21], mdl.refm[32'h20]}, "data of the pair");
        g_d = g_d - (g_tx - g_ti) + rnd(0, 4) - 2.0;
      end
      p_on = 0; `CHK(p_cnt, 60 + 12 + 24 + 48, "commands judged from the pins");
      // en = 0 while a request waits behind a running one: the running one ends normally, the waiting one is flushed (section 5.5).
      for (n = 0; n < 4; n = n + 1) begin
        set_mode(0, 0); set_div(20 + n); #(20.0 * (Tapb + Taxi)); wait_idle; c0 = n_cs; a = rnd(0, 64) * 4;
        if (n % 2 == 0) begin
          cmd(8'h03, 0, 1, 3, a, 0, 4); wait (!cs_n[0]);
          fork axi_rd(XBASE, imin(MAXB, 4) - 1, 2, 1, 0, 100, 0); begin #(40.0 * (Tapb + Taxi + Tser)); wr(A_CTRL, 0); end join
          for (i = 0; i < rn; i = i + 1) `CHK(rs[i], 2, "RRESP of a flushed XIP burst"); `CHK(rn, imin(MAXB, 4), "beats of a flushed XIP burst"); hit(E_FLXIP);
          finish_op(R_DONE, "running command with en = 0"); pop_chk({mdl.refm[a + 3], mdl.refm[a + 2], mdl.refm[a + 1], mdl.refm[a]}, "data of the running command with en = 0");
        end else begin
          fork axi_rd(XBASE + a, imin(MAXB, 4) - 1, 2, 1, 0, 100, 0); begin wait (!cs_n[0]); cmd(8'h03, 0, 1, 3, 0, 0, 4); #(40.0 * (Tapb + Taxi + Tser)); wr(A_CTRL, 0); end join
          for (i = 0; i < rn; i = i + 1) `CHK(rs[i], 0, "RRESP of the running burst with en = 0"); finish_op(R_FL, "flushed indirect command"); hit(E_FLIND);
        end
        `CHK(n_cs - c0, 1, "a flushed request has no chip select");
      end
      set_mode(0, 0); wait_idle;
      // Target role: neither path may start controller traffic.
      wait_idle; wr(A_CTRL, 3); #(12.0 * (Tapb + Taxi)); c0 = n_cs;
      fork axi_err(XBASE, 3, 2, 1, 0, E_XROLE); begin cmd(8'h03, 0, 1, 3, 0, 0, 4); finish_op(R_FL, "start in target role"); end join
      #(100.0 * Tser); `CHK(n_cs - c0, 0, "controller traffic in target role"); to_ctrl;
    end
  endtask

  // ---------------------------------------------------------------- TEST-012 AXI writes to the XIP window
  // Priority   : medium: must be refused without side effect
  // Purpose    : each AXI write ends with SLVERR and never reaches the flash
  // Requirement: REQ-IF-004; section 6.4
  // Config     : all, noxip included; start: XIP on when present
  // Flow       : AXI writes; reads; writes and reads in parallel
  // Stimulus   : 40 random writes with address first, data first and stalled BREADY; 20 writes during 10 reads
  // Checks     : C1 BRESP is SLVERR
  //              C2 BID equals AWID
  //              C3 no flash command, program or erase
  //              C4 reads after the writes return the image with one chip select
  //              C5 reads in parallel with writes are complete
  //              C6 IRQ_RAW stays 0
  //              C7 AXI write channel rules (SVA-001)
  // Outcome    : writes are answered and ignored
  // Defect     : write accepted before its last beat; write blocks a read
  // Oracle     : independent flash model (MDL-01) and reference image (MDL-03), SVA-001
  // Replay     : run_req_tests.sh -m 2 -a 0 -c def -t 12; the log prints the seed
  // Waveform   : N/A, not one of the ten highest risks
  // Evidence   : verification/docs/regression_m*.txt, one line per configuration
  task test_012;
    begin
      set_mode(0, 0); set_div(1); if (XSIZE != 0) set_xip(1, 8'h0B, 0, 0, 8, 0, 0); v0 = flash.n_cmd;
      for (n = 0; n < 40; n = n + 1) axi_wr(XBASE + 4 * rnd(0, 1000), rnd(0, 15), rnd(0, 2), rnd(0, 2), rnd(0, 6) * rnd(0, 1));
      #(200.0 * Tser); `CHK(flash.n_cmd - v0, 0, "flash commands after AXI writes"); `CHK(flash.n_prog + flash.n_erase, 0, "flash programs and erases");
      if (XSIZE != 0) for (n = 0; n < 15; n = n + 1) begin c0 = n_cs; xip_flash_read(60, 0); `CHK(n_cs - c0, 1, "read after writes"); end
      if (XSIZE != 0) begin                          // writes and reads at the same time
        v0 = flash.n_cmd; fork for (n = 0; n < 10; n = n + 1) xip_flash_read(60, 0);
          for (k = 0; k < 20; k = k + 1) begin @(posedge clk_axi); #0.1; awaddr = XBASE; awlen = 0; awid = 1; awvalid = 1; wvalid = 1; wlast = 1; bready = 1;
            @(posedge clk_axi); while (!awready) @(posedge clk_axi); #0.1; awvalid = 0; while (!wready) begin @(posedge clk_axi); #0.1; end @(posedge clk_axi); #0.1; wvalid = 0; wlast = 0;
            while (!bvalid) begin @(posedge clk_axi); #0.1; end `CHK(bresp, 2, "BRESP during a read"); @(posedge clk_axi); #0.1; bready = 0; #(Taxi * rnd(1, 60)); end join
        `CHK(flash.n_cmd - v0, 10, "flash commands with writes in parallel");
      end
      rd_chk(A_RAW, 0, "IRQ_RAW after AXI writes");
    end
  endtask

  // ---------------------------------------------------------------- TEST-013 Command settings are held
  // Priority   : high: software may prepare the next command early
  // Purpose    : settings written during a command apply to the next one only
  // Requirement: REQ-MODE-008; WF-015
  // Config     : all; start: controller role, mode 0, 8-bit words
  // Flow       : start a command; rewrite CTRL, FRAME, CLKDIV, CS_CFG, ADDR, LEN and CMD while it runs; start again
  //              after done; the same in a target frame
  // Stimulus   : four dividers, rewrite at a random time
  // Checks     : C1 opcode, address, length and payload of the first command
  //              C2 SCLK count and pin timing of the first command
  //              C3 the second start is cleared and sets fl_err at once
  //              C4 the refused command does not run later
  //              C5 the next command uses mode 3 and 16-bit words
  //              C6 target words are unchanged by a write in the frame
  // Outcome    : the running command is not disturbed
  // Defect     : a setting used directly from the register
  // Oracle     : independent serial device (MDL-02), external controller model (MDL-04), pin timing checker
  // Replay     : run_req_tests.sh -m 2 -a 0 -c def -t 13; the log prints the seed
  // Waveform   : N/A, not one of the ten highest risks
  // Evidence   : verification/docs/regression_m*.txt, one line per configuration
  task test_013;
    begin
      peer = 1; tm_on = 1; set_cs(NCS - 1, 1, 1, 2); set_div(12);
      for (n = 0; n < 4; n = n + 1) begin
        set_mode(0, 0); set_wl(8); set_div(12 + n); tm_h = 13 + n;
        dev.cfg_cpol = 0; dev.cfg_cpha = 0; dev.cfg_lsb = 0; dev.cfg_rd = 0; dev.cfg_wl = 8; dev.cfg_lop = 1; dev.cfg_lda = 1; dev.cfg_abits = 24; dev.cfg_mbits = 0; dev.cfg_dummy = 0;
        push(32'hA1B2_C3D4 + n); cmd(8'h02, 0, 0, 3, 32'h12_3456, 0, 4); #(Tser * 13 * rnd(4, 60)); rd(A_STS, v); `CHK(v[0], 1, "busy"); v0 = n_cs;
        // Every command field is rewritten while the first command runs; the new start is refused.
        wr(A_CTRL, 32'h0D); wr(A_FRAME, 15); wr(A_CLKDIV, 3); wr(A_CS, (2 << 20) | (NCS - 1)); wr(A_ADDR, 32'h65_4321); wr(A_LEN, 1);
        wr(A_CMD, 32'h8000_0000 | 8'h77); hit(E_BUSYST); rd_chk(A_CMD, 32'h77, "CMD after a refused start"); rd(A_RAW, v); `CHK(v, R_FL, "fl_err while the first command runs");
        finish_op(R_DONE | R_FL, "first command"); `CHK(dev.got_op, 8'h02, "first opcode"); `CHK(dev.got_addr, 32'h12_3456, "first address"); `CHK(dev.n_units, 4, "first length"); `CHK(dev.n_edges, 64, "first SCLK count");
        `CHK({dev.rx[3][7:0], dev.rx[2][7:0], dev.rx[1][7:0], dev.rx[0][7:0]}, 32'hA1B2_C3D4 + n, "first payload"); #(Tser * 200); `CHK(n_cs - v0 <= 1, 1, "the refused start does not run later"); rd_chk(A_STS, 32'h14, "idle after the first command");
        // The next command uses mode 3 with 16-bit words.
        m_cpol = 1; m_cpha = 1; tm_cpha = 1; tm_h = 4; tm_su = 0; tm_ho = 0; tm_hi = 2; dev.cfg_cpol = 1; dev.cfg_cpha = 1; dev.cfg_wl = 16; dev.cfg_abits = 0;
        `CHK(sclk, 1, "SCLK idles at the new CPOL"); push(32'h0000_BEEF); describe(8'h77, 0, 0, 0, 0, 0); wr(A_CMD, 32'h8000_0077); finish_op(R_DONE, "second command");
        `CHK(dev.got_op, 8'h77, "second opcode"); `CHK(dev.n_units, 1, "second length"); `CHK(dev.rx[0], 32'hBEEF, "second payload"); tm_su = 1; tm_ho = 1;
        wr(A_CS, (2 << 20) | (1 << 12) | (1 << 4) | (NCS - 1));
      end
      `CHK(n_te, 0, "pin timing violations");
      // Target: mode and word length are held while the target is enabled and in a frame.
      tgt_setup(0, 0, 8); wr(A_HEAD, 32'h5A); push(32'hC3); h_tx[0] = 32'h81; h_tx[1] = 32'h42; h_tx[2] = 0; host_cs(1); host_bits(0, 4); wr(A_CTRL, 32'h1F); wr(A_FRAME, 15); #(10.0 * Tapb); host_bits(4, 12); host_cs(0);
      `CHK(h_rx[0] & 255, 32'h5A, "target word 1 with a CTRL write in the frame"); `CHK(h_rx[1] & 255, 32'hC3, "target word 2 with a CTRL write in the frame"); pop_chk(32'h81, "target RX 1"); pop_chk(32'h42, "target RX 2"); finish_op(R_DONE, "target frame with CSR writes"); to_ctrl;
    end
  endtask

  // ---------------------------------------------------------------- TEST-014 Target receive overflow
  // Priority   : medium: defined loss, must be visible
  // Purpose    : a word that finds the RX FIFO full is dropped, reported, and sampling goes on
  // Requirement: REQ-MODE-009; WF-016
  // Config     : all; start: target role
  // Flow       : fill the RX FIFO from the pins; send one more word; pop one; send more; end the frame
  // Stimulus   : all four SPI modes; DEPTH + 3 words
  // Checks     : C1 rx_full after DEPTH words and no rx_err yet
  //              C2 rx_err after the dropped word
  //              C3 the stored words are unchanged and in order
  //              C4 a word sent after a pop is stored
  //              C5 no further word in the FIFO
  //              C6 the next frame is clean
  // Outcome    : only the words that found no room are missing
  // Defect     : overwrite of a stored word; sampling stops until CS rises
  // Oracle     : external controller model (MDL-04)
  // Replay     : run_req_tests.sh -m 2 -a 0 -c def -t 14; the log prints the seed
  // Waveform   : N/A, not one of the ten highest risks
  // Evidence   : verification/docs/regression_m*.txt, one line per configuration
  task test_014;
    begin
      for (n = 0; n < 4; n = n + 1) begin
        tgt_setup(n, 0, 8); h_half = 4.0 * Tapb; for (i = 0; i < DEPTH; i = i + 1) h_tx[i] = 8'h10 + i; h_tx[DEPTH] = 32'hA5; h_tx[DEPTH + 1] = 32'h3C; h_tx[DEPTH + 2] = 32'hC7; h_tx[DEPTH + 3] = 0;
        host_cs(1); host_bits(0, 8 * DEPTH); #(12.0 * Tapb); rd(A_STS, v); `CHK(v[3], 1, "rx_full"); rd(A_RAW, v); `CHK(v & R_RX, 0, "rx_err before the drop");
        host_bits(8 * DEPTH, 8); #(12.0 * Tapb); hit(E_TRXFULL); rd(A_RAW, v); `CHK(v & R_RX, R_RX, "rx_err after the dropped word");
        pop_chk(32'h10, "oldest word"); #(12.0 * Tapb); host_bits(8 * DEPTH + 8, 8);     // room again: sampling went on and 0x3C is stored
        host_bits(8 * DEPTH + 16, 8); host_cs(0);                                       // full again: 0xC7 is dropped
        for (i = 1; i < DEPTH; i = i + 1) pop_chk(8'h10 + i, "stored word"); pop_chk(32'h3C, "word after the drop"); apb(0, A_RXF, 0, 0); `CHK(last_err, 1, "no further word");
        finish_op(R_DONE | R_RX | R_TX, "overflow frame"); tgt_op(n, 0, 8, 1);
      end
      to_ctrl;
    end
  endtask

  // ---------------------------------------------------------------- TEST-015 Misaligned XIP reads
  // Priority   : medium: special case of TEST-002 from the specification
  // Purpose    : a misaligned halfword or word read gives SLVERR without a flash command
  // Requirement: REQ-IF-002, REQ-IF-005; WF-017
  // Config     : all with XIP; start: XIP on
  // Flow       : read 2 bytes at 6000_0101h; random misaligned reads; the same address with an aligned size
  // Stimulus   : one directed and 30 random misaligned bursts
  // Checks     : C1 SLVERR on each beat
  //              C2 RLAST at the last beat
  //              C3 CS stays high and SCLK low
  //              C4 a byte read at the same address returns the image
  //              C5 an aligned halfword returns the image
  //              C6 IRQ_RAW stays 0
  // Outcome    : refused without a pin edge
  // Defect     : alignment check misses one size
  // Oracle     : independent flash model (MDL-01) and reference image (MDL-03), SVA-001
  // Replay     : run_req_tests.sh -m 2 -a 0 -c def -t 15; the log prints the seed
  // Waveform   : N/A, not one of the ten highest risks
  // Evidence   : verification/docs/regression_m*.txt, one line per configuration
  task test_015;
    begin
      set_mode(0, 0); set_div(1); set_xip(1, 8'h0B, 0, 0, 8, 0, 0); c0 = n_cs;
      axi_err(32'h6000_0101, 0, 1, 1, 0, E_MISH); `CHK(&cs_n, 1, "controller CS"); `CHK(sclk, 0, "SCLK");
      for (n = 0; n < 30; n = n + 1) begin a = XBASE + 4 * rnd(0, 900); if (rnd(0, 1)) axi_err(a + 1 + 2 * rnd(0, 1), rnd(0, MAXB - 1), 1, 1, 0, E_MISH); else axi_err(a + rnd(1, 3), rnd(0, MAXB - 1), 2, 1, 0, E_MISW); end
      `CHK(n_cs - c0, 0, "flash commands"); axi_rd(32'h6000_0101, 0, 0, 1, 0, 100, 0); `CHK(rs[0], 0, "byte read at the same address"); `CHK(rq[0][8 * (32'h101 % BB) +: 8], mdl.refm[32'h101], "byte at the same address");
      axi_rd(32'h6000_0102, 0, 1, 1, 0, 100, 0); `CHK(rs[0], 0, "aligned halfword read"); `CHK(rq[0][8 * (32'h102 % BB) +: 16], {mdl.refm[32'h103], mdl.refm[32'h102]}, "aligned halfword"); rd_chk(A_RAW, 0, "IRQ_RAW");
    end
  endtask

  // ---------------------------------------------------------------- helpers of TEST-016
  integer e_s = 0, e_h = 0; reg e_on = 0;
  always @(posedge dut.u_tgt_fifo_clk.o_clk_tgt_sample) if (e_on) begin e_s = e_s + 1; #0.001; `CHK(h_sclk, (h_cpol == h_cpha), "SCLK level at the sample clock edge"); end
  always @(posedge dut.u_tgt_fifo_clk.o_clk_tgt_shift)  if (e_on) begin e_h = e_h + 1; #0.001; `CHK(h_sclk, (h_cpol != h_cpha), "SCLK level at the shift clock edge"); end
  // ---------------------------------------------------------------- TEST-016 Target clock edges
  // Priority   : high: no spare clock edge exists in target role
  // Purpose    : the target needs exactly the edges of the frame, also when CS rises at once
  // Requirement: REQ-MODE-011, REQ-MODE-010; WF-018
  // Config     : all; start: target role
  // Flow       : write TX_HEAD; frame of 7 bits; frame of 8 bits; refill the head; frame of 8 bits
  // Stimulus   : four modes, both bit orders, half periods 2 ns to 30 ns, CS rises 1 ns after the last edge
  // Checks     : C1 first MISO bit is valid and driven before the first edge
  //              C2 7 bits store no word and keep the head
  //              C3 8 sample and 8 shift edges with the polarity of the mode
  //              C4 the received word holds the last bit
  //              C5 the head is acknowledged once, after the full word
  //              C6 a repeated head value is sent again
  // Outcome    : each complete word is stored without a further clock
  // Defect     : ninth edge needed; head acknowledged too early
  // Oracle     : external controller model (MDL-04), edge counters on the two target clocks
  // Replay     : run_req_tests.sh -m 2 -a 0 -c def -t 16; the log prints the seed
  // Waveform   : N/A, not one of the ten highest risks
  // Evidence   : verification/docs/regression_m*.txt, one line per configuration
  task test_016;
    begin
      for (n = 0; n < 6; n = n + 1) for (m = 0; m < 4; m = m + 1) begin
        l = n % 2; tgt_setup(m, l, 8); h_half = (n < 2) ? 2.0 : rnd(3, 30); v0 = rnd32(0) & 255; h_tx[0] = rnd32(0) & 255; h_tx[1] = 0; wr(A_HEAD, v0);
        // Seven bits only: the word is not complete, so the head stays and no word is stored.
        host_cs(1); `CHK(h_pre, l ? v0[0] : v0[7], "first MISO bit before the first SCLK edge"); `CHK(h_pre_oe, 1, "IO1 driven before the first SCLK edge"); host_bits(0, 7); host_cs(0);
        rd_chk(A_HEAD, 1, "head after an incomplete word"); apb(0, A_RXF, 0, 0); `CHK(last_err, 1, "no word from seven bits"); finish_op(R_DONE | R_RX, "seven-bit frame");
        // Eight bits, CS rises 1 ns after the last edge: no ninth edge exists.
        e_s = 0; e_h = 0; e_on = 1; host_frame(8); e_on = 0; `CHK(e_s, 8, "sample edges"); `CHK(e_h, 8, "shift edges");
        `CHK(h_rx[0] & 255, v0, "MISO word"); pop_chk(h_tx[0], "MOSI word with its last bit"); rd_chk(A_HEAD, 0, "head acknowledged by the complete word"); finish_op(R_DONE, "eight-bit frame");
        // A new head word is accepted and acknowledged once, also when its value repeats.
        wr(A_HEAD, v0); rd_chk(A_HEAD, 1, "head refilled"); h_tx[0] = ~h_tx[0] & 255; host_frame(8); `CHK(h_rx[0] & 255, v0, "second MISO word"); pop_chk(h_tx[0], "second MOSI word"); rd_chk(A_HEAD, 0, "head acknowledged again"); finish_op(R_DONE, "third frame");
      end
      to_ctrl;
    end
  endtask

  // ---------------------------------------------------------------- helpers of TEST-017
  task ohit(input integer e); cv_oev[e] = cv_oev[e] + 1; endtask
  // ---------------------------------------------------------------- TEST-017 Octal single rate
  // Priority   : high: largest number of lanes, highest word rate
  // Purpose    : 1-1-8, 1-8-8 and 8-8-8 work for commands, programs, erase and XIP
  // Requirement: REQ-MODE-012, REQ-MODE-013; section 6.6
  // Config     : all; PARA_SPI_MODE 2 only; start: controller role
  // Flow       : as TEST-007 for octal formats; write OPEXT; flash octal mode; XIP profiles 8Bh CCh ECh
  // Stimulus   : each cross of format, mode, bit order and direction; full FIFO at divisor 0; flash reads, programs,
  //              erase
  // Checks     : C1 opcode, extension and address on the pins
  //              C2 SCLK count
  //              C3 data in both directions
  //              C4 output enables of each phase (SVA-003)
  //              C5 no pin timing violation
  //              C6 flash content after program and erase
  //              C7 XIP bytes and one chip select per burst
  // Outcome    : device and flash agree with the reference
  // Defect     : a word lost at one word per four SCLK cycles; extension on wrong lanes
  // Oracle     : independent serial device (MDL-02), independent flash model (MDL-01) and reference image (MDL-03),
  //              SVA-003
  // Replay     : run_req_tests.sh -m 2 -a 0 -c def -t 17; the log prints the seed
  // Waveform   : N/A, not one of the ten highest risks
  // Evidence   : verification/docs/regression_m*.txt, one line per configuration
  task test_017;
    begin
      tm_on = 1; rand_pins;
      for (f = 11; f < 14; f = f + 1) for (m = 0; m < 4; m = m + 1) for (l = 0; l < 2; l = l + 1) for (j = 0; j < 2; j = j + 1) begin
        rand_pins; k = rnd(0, 2); ext_on = rnd(0, 1);
        dev_op(m, l, f, 8, j, rnd(1, imin(40, 4 * DEPTH)), (k == 0) ? 0 : k + 2, j ? rnd(0, 20) : 0); k = (f - 11) * 16 + m * 4 + l * 2 + j; cv_oct[k] = cv_oct[k] + 1;
      end
      // One word every four SCLK cycles at the highest SCLK rate, up to a full FIFO.
      for (i = 0; i < 12; i = i + 1) begin set_div(0); set_cs(0, rnd(0, 1), rnd(0, 1), rnd(0, 3)); ext_on = 1; dev_op(3 * (i % 2), 0, 11 + (i % 3), 8, (i / 2) % 2, 4 * DEPTH, 4, 8 * ((i / 2) % 2)); end
      `CHK(n_te, 0, "pin timing violations"); tm_on = 0; m_oct = 0; peer = 0; ext_on = 0; set_mode(0, 0); set_div(1); set_cs(0, 1, 1, 4);
      // Extended SPI against the flash, then 8-8-8 with the opcode extension.
      for (n = 0; n < 2; n = n + 1) begin
        set_mode(3 * n, 0);
        read_cmd(8'h8B, 11, 3, 32'h1235, 8, 4 * DEPTH); finish_op(R_DONE, "1-1-8 read"); for (i = 0; i < 4 * DEPTH; i = i + 1) `CHK(qb[i], mdl.refm[32'h1235 + i], "1-1-8 byte");
        read_cmd(8'hCC, 12, 4, 32'h1_0007, 16, 7); finish_op(R_DONE, "1-8-8 read"); for (i = 0; i < 7; i = i + 1) `CHK(qb[i], mdl.refm[32'h1_0007 + i], "1-8-8 byte");
        program_check(8'h82, 11, 3, 32'h9000 + 512 * n, 77); set_div(1); program_check(8'hC2, 12, 3, 32'hA001 + 512 * n, 5);
        if (XSIZE != 0) begin run_xip_profile(8'h8B, 11, 0, 8, 0, 6); run_xip_profile(8'hCC, 12, 1, 16, 0, 6); end
        set_opi(1); erase_check(8'h21, 13, 4, 32'h1_4000, 4096); program_check(8'h12, 13, 4, 32'h1_4013, 21); set_div(0);
        read_cmd(8'hEC, 13, 4, 32'h1_4010, 8, 4 * DEPTH); finish_op(R_DONE, "8-8-8 read"); for (i = 0; i < 4 * DEPTH; i = i + 1) `CHK(qb[i], mdl.refm[32'h1_4010 + i], "8-8-8 byte");
        if (XSIZE != 0) for (i = 0; i < 4; i = i + 1) begin set_div(i); run_xip_profile(8'hEC, 13, 1, 8, 0, 6); ohit(O_XSDR); end
        set_opi(0); set_div(1);
      end
      `CHK(flash.n_viol, 0, "flash protocol violations"); rd_chk(A_RAW, 0, "IRQ_RAW");
    end
  endtask

  // ---------------------------------------------------------------- helpers of TEST-018
  // Transmit eye: every output byte is stable for half a slot (rounded) on each side of the SCLK edge.
  reg eye_on = 0; realtime ey_d = 0, ey_c = 0; real ey_su = 0, ey_ho = 0; integer n_eye = 0, n_eyechk = 0;
  always @(io_o) begin if (eye_on && !cs_n[cs_idx] && ey_c > 0 && $realtime - ey_c < ey_ho - 0.05 && io_oe == 8'hFF) n_eye = n_eye + 1; ey_d = $realtime; end
  always @(sclk) if (eye_on && !cs_n[cs_idx]) begin if (io_oe == 8'hFF) begin n_eyechk = n_eyechk + 1; if ($realtime - ey_d < ey_su - 0.05) n_eye = n_eye + 1; end ey_c = $realtime; end
  // SCLK pauses only low and only while a read is held back.
  integer n_pause = 0;
  always @(posedge sclk) if (eye_on && !cs_n[cs_idx] && ey_c > 0 && $realtime - ey_c > (cur_div + 1) * Tser * 1.5 && io_oe == 8'h00) n_pause = n_pause + 1;
  task ddr_div(input integer d); begin set_div(d); ey_su = ((d + 2) / 2) * Tser; ey_ho = ((d + 1) / 2) * Tser; end endtask
  task ddr_read(input [31:0] ad, input integer cnt);
    begin
      read_cmd(8'hEC, 29, 4, ad, 8, cnt); finish_op(R_DONE, "8D read");
      for (i = 0; i < cnt; i = i + 1) `CHK(qb[i], mdl.refm[ad + i], "8D byte");
      k = 48 + (imin(cur_div, 3) - 1) * 4 + ad[0] * 2 + ((ad + cnt) & 1); cv_oct[k] = cv_oct[k] + 1;
    end
  endtask
  // ---------------------------------------------------------------- TEST-018 8D-8D-8D commands
  // Priority   : high: double rate with a strobe is the most timing critical path
  // Purpose    : 8D reads and programs are right for each divider, start and end parity
  // Requirement: REQ-MODE-013, REQ-MODE-014, REQ-MODE-015; section 6.7
  // Config     : all; PARA_SPI_MODE 2 only; start: flash in 8D mode
  // Flow       : write OPEXT, CLKDIV, ADDR, LEN and CMD with ddr and octal; pop or push data; alternate with SDR
  //              commands
  // Stimulus   : 60 random reads with dividers 1 to 8 and odd and even limits; programs, erase; streams longer than
  //              the FIFO
  // Checks     : C1 every byte read equals the image
  //              C2 flash content after programs
  //              C3 each output byte is stable half a slot around each SCLK edge
  //              C4 one chip select per command
  //              C5 SDR commands between 8D commands are right
  //              C6 the eye check saw more than 100 edges
  //              C7 no flash protocol violation and IRQ_RAW 0
  // Outcome    : no eye violation and no wrong byte
  // Defect     : byte swap for odd addresses; strobe edge lost at the end; engine hand-over drives both
  // Oracle     : independent flash model (MDL-01) and reference image (MDL-03), transmit eye checker
  // Replay     : run_req_tests.sh -m 2 -a 0 -c def -t 18; the log prints the seed
  // Waveform   : verification/waves/TEST-018.vcd.gz, window in verification/waves/README.md
  // Evidence   : verification/docs/regression_m*.txt, one line per configuration
  task test_018;
    begin
      set_mode(0, 0); ddr_div(2); set_cs(rnd(0, NCS - 1), 2, 2, 4); set_opi(2); eye_on = 1; c0 = n_cs;
      for (n = 0; n < 60; n = n + 1) begin           // random start, length, divisor and chip-select delays
        if (n % 4 == 0) set_cs(cs_idx, rnd(0, 5), rnd(0, 5), rnd(0, 8));
        ddr_div((n < 24) ? 1 + n % 3 : rnd(1, 8)); j = (n < 24) ? (n / 3) % 2 : rnd(0, 1); m = (n < 24) ? (n / 6) % 2 : rnd(0, 1);
        a = 2 * rnd(0, FLASH_SZ / 2 - 64) + j; ddr_read(a, imax(1, imin(4 * DEPTH, 2 * rnd(1, 24)) - ((m + j) & 1)));
      end
      `CHK(n_cs - c0, 60, "one chip select per command");
      for (n = 0; n < 9; n = n + 1) begin ddr_div(1 + n % 3); a = 512 * rnd(0, 200) + 2 * rnd(0, 60); v0 = cur_div; program_check(8'h12, 29, 4, a, 2 * rnd(1, 40)); if (cur_div == v0) cv_oct[59 + imin(v0, 3)] = cv_oct[59 + imin(v0, 3)] + 1; ddr_div(cur_div); end
      ddr_div(2); erase_check(8'h21, 29, 4, 32'h0_c123 & ~1, 4096); program_check(8'h12, 29, 4, 32'h0_c100, 32);
      // Longer than the FIFO: the words are fed and drained while the engine runs.
      for (n = 0; n < 4; n = n + 1) begin ddr_div(imax(1, stream_div(16))); k = 4 * DEPTH + rnd(4, 200); ddr_read(rnd(0, 32'h8000), k); ohit(O_LONGCMD); end
      for (n = 0; n < 3; n = n + 1) begin program_check(8'h12, 29, 4, 32'h1_0000 + 256 * n, 256); ddr_div(cur_div); end
      // SDR and 8D commands alternate, so the two engines hand the pads over.
      for (n = 0; n < 4; n = n + 1) begin
        eye_on = 0; set_opi(0); set_div(n); read_cmd(8'h03, 0, 3, 32'h77 + n, 0, 5); finish_op(R_DONE, "SDR read between 8D reads"); for (i = 0; i < 5; i = i + 1) `CHK(qb[i], mdl.refm[32'h77 + n + i], "SDR byte");
        set_opi(2); ddr_div(1 + n); eye_on = 1; ddr_read(32'h177 + n, 6);
      end
      eye_on = 0; set_opi(0); `CHK(n_eye, 0, "8D transmit eye violations"); `CHK(n_eyechk > 100, 1, "8D transmit edges checked");
      `CHK(flash.n_viol, 0, "flash protocol violations"); rd_chk(A_RAW, 0, "IRQ_RAW");
    end
  endtask

  // ---------------------------------------------------------------- helpers of TEST-019
  reg araddr_odd = 0; always @(posedge clk_axi) if (arvalid && arready) araddr_odd = araddr[0];
  // ---------------------------------------------------------------- TEST-019 8D-8D-8D XIP
  // Priority   : high: XIP with a strobe and back pressure combines the two hardest paths
  // Purpose    : 8D XIP bursts survive stalls and parallel commands
  // Requirement: REQ-MODE-015; section 6.7
  // Config     : all with XIP; PARA_SPI_MODE 2 only; start: flash in 8D mode, XIP profile ECh
  // Flow       : AXI bursts with stalls; indirect 8D reads in parallel
  // Stimulus   : 60 random bursts, RREADY 5 to 100 %, stalls of 400 and 1500 cycles, longest burst, 20 parallel
  //              commands
  // Checks     : C1 every byte equals the image
  //              C2 RRESP is OKAY
  //              C3 one flash command per burst
  //              C4 SCLK pauses only at the low level
  //              C5 words of the parallel commands
  //              C6 no eye or flash protocol violation
  //              C7 IRQ_RAW stays 0 after the bursts
  // Outcome    : no byte is lost by a pause
  // Defect     : strobe count lost at a pause; response FIFO overflow
  // Oracle     : independent flash model (MDL-01) and reference image (MDL-03), transmit eye checker, SVA-001
  // Replay     : run_req_tests.sh -m 2 -a 0 -c def -t 19; the log prints the seed
  // Waveform   : verification/waves/TEST-019.vcd.gz, window in verification/waves/README.md
  // Evidence   : verification/docs/regression_m*.txt, one line per configuration
  task test_019;
    begin
      set_mode(0, 0); ddr_div(1); set_cs(rnd(0, NCS - 1), 1, 1, 2); set_opi(2); eye_on = 1;
      for (n = 0; n < 60; n = n + 1) begin
        if (n % 5 == 0) begin ddr_div((n < 25) ? 1 : rnd(1, 6)); set_xip(1, 8'hEC, 29, 1, 8, 0, 0); c0 = n_cs; end
        v0 = n_pause; xip_flash_read((n % 3 == 0) ? 100 : (n % 3 == 1) ? 30 : 5, (n % 5 == 1) ? 400 : 0);
        ohit(O_XDDR); if (araddr_odd) ohit(O_XODD); if (n_pause > v0) ohit(O_PAUSE); if (n % 3 != 0) ohit(O_XSTALL);
        if (n % 5 == 4) `CHK(n_cs - c0, 5, "one flash command per burst");
      end
      // The longest burst with a master that stops: SCLK pauses and no byte is lost.
      for (n = 0; n < 6; n = n + 1) begin
        v0 = n_pause; axi_rd(XBASE + 32'h400 * n, MAXB - 1, 2, 1, 0, 40, 1500);
        for (i = 0; i < 4 * MAXB; i = i + 1) `CHK(rq[i / 4][8 * ((32'h400 * n + i) % BB) +: 8], mdl.refm[32'h400 * n + i], "byte of a stalled burst");
        if (n_pause > v0) ohit(O_PAUSE);
      end
      // XIP and indirect 8D reads at the same time.
      ddr_div(2); go = 1;
      fork
        while (go) begin axi_rd(XBASE + 32'h80, 0, 2, 1, 0, rnd(20, 100), 0); `CHK(rs[0], 0, "RRESP, XIP with indirect reads"); `CHK(rq[0][8 * (32'h80 % BB) +: 32], {mdl.refm[32'h83], mdl.refm[32'h82], mdl.refm[32'h81], mdl.refm[32'h80]}, "XIP word"); end
        begin for (n = 0; n < 20; n = n + 1) begin a = 4 * rnd(0, 5000) + n % 2; cmd(8'hEC, 29, 1, 4, a, 8, 4); finish_op(R_DONE, "indirect 8D read during XIP"); pop_chk({mdl.refm[a + 3], mdl.refm[a + 2], mdl.refm[a + 1], mdl.refm[a]}, "indirect word during XIP"); end go = 0; end
      join
      eye_on = 0; set_opi(0); `CHK(flash.n_viol, 0, "flash protocol violations"); rd_chk(A_RAW, 0, "IRQ_RAW");
    end
  endtask

  // ---------------------------------------------------------------- helpers of TEST-020
  task bad_cmd(input [31:0] w, input integer cnt, input string what);
    begin wr(A_LEN, cnt); wr(A_CMD, 32'h8000_0000 | w); finish_op(R_FL, what); end
  endtask
  // CMD word: opcode EC, 8 lanes, double rate, 4 address bytes, 8 dummy cycles, read.
  localparam [31:0] W8D = (1 << 23) | (1 << 22) | (1 << 21) | (8 << 13) | (2 << 11) | (5 << 8) | 8'hEC;
  // ---------------------------------------------------------------- TEST-020 Build limits, illegal octal commands and 8D errors
  // Priority   : high: covers all error paths of the new formats
  // Purpose    : a build refuses the formats it lacks, and 8D errors are reported and recovered
  // Requirement: REQ-CFG-001, REQ-MODE-013, REQ-MODE-015, REQ-MODE-016; section 6.7, 11.4
  // Config     : all; each PARA_SPI_MODE; start: controller role
  // Flow       : read CAP; send each illegal command; read STS; remove the strobe; underflow; overflow; reset inside
  //              8D commands
  // Stimulus   : every illegal combination of octal, ddr, format, address code, length, mode, bit order, word length
  //              and divider
  // Checks     : C1 CAP of the build
  //              C2 fl_err and no chip select for each refused command
  //              C3 SLVERR for each refused XIP profile
  //              C4 missing strobe: rx_err or SLVERR, CS rises
  //              C5 underflow: tx_err after the bytes present
  //              C6 overflow: rx_err, stored words kept
  //              C7 reset: CS high, enables 0, SCLK low
  //              C8 the next command after each error is right
  // Outcome    : each error is reported once and the IP goes on
  // Defect     : missing term in the legality check; hang without a strobe
  // Oracle     : independent flash model (MDL-01) and reference image (MDL-03), chip select counter
  // Replay     : run_req_tests.sh -m 2 -a 0 -c def -t 20; the log prints the seed
  // Waveform   : verification/waves/TEST-020.vcd.gz, window in verification/waves/README.md
  // Evidence   : verification/docs/regression_m*.txt, one line per configuration
  task test_020;
    begin
      rd_chk(A_CAP, (SPIM == 0) ? 32'h10 : (SPIM == 1) ? 32'h41 : 32'h86, "CAP of this build");
      set_mode(0, 0); ddr_div(2); wr(A_ADDR, 32'h40); set_ext(0, 1, 8'h13); c0 = n_cs;
      if (SPIM == 0) for (f = 1; f < 6; f = f + 1) bad_cmd((1 << 21) | (f << 8) | 8'h6B, 4, "multi-lane format in an SPI build");
      if (SPIM < 2) begin
        for (f = 0; f < 6; f = f + 1) begin bad_cmd((1 << 22) | (1 << 21) | (f << 8) | 8'h8B, 4, "octal in this build"); bad_cmd((1 << 23) | (1 << 21) | (f << 8) | 8'h8B, 4, "double rate in this build"); end
        bad_cmd(W8D, 4, "8D command in this build");
      end else begin
        for (f = 0; f < 8; f = f + 1) if (f < 3 || f > 5) bad_cmd((1 << 22) | (1 << 21) | (f << 8) | 8'h8B, 4, "octal with a format below 3 or above 5");
        set_ext(0, 1, 8'h74); bad_cmd((1 << 22) | (1 << 21) | (3 << 8) | 8'h8B, 4, "opcode extension on one lane"); set_ext(0, 1, 8'h13);
        for (f = 0; f < 5; f = f + 1) bad_cmd((W8D & ~32'h700) | (f << 8), 4, "double rate outside 8-8-8");
        bad_cmd(W8D & ~(1 << 22), 4, "double rate without octal");      bad_cmd(W8D & ~(32'hFF << 13), 4, "8D read without dummy cycles");
        bad_cmd((W8D & ~(3 << 11)) | (1 << 11), 4, "8D with three address bytes"); bad_cmd(W8D | (3 << 11), 4, "8D with address code 3");
        bad_cmd(W8D & ~(1 << 21), 3, "8D write of three bytes"); wr(A_ADDR, 32'h41); bad_cmd(W8D & ~(1 << 21), 4, "8D write at an odd address"); wr(A_ADDR, 32'h40);
        set_ext(0, 0, 8'h13); bad_cmd(W8D, 4, "8D without the opcode extension"); set_ext(0, 1, 8'h13);
        set_div(0); bad_cmd(W8D, 4, "8D with divisor 0"); ddr_div(2);
        for (i = 1; i < 4; i = i + 1) begin set_mode(i, 0); #(12.0 * (Tapb + Tser)); bad_cmd(W8D, 4, "8D outside SPI mode 0"); end
        set_mode(0, 1); bad_cmd(W8D, 4, "8D with LSB first"); set_mode(0, 0); set_wl(16); bad_cmd(W8D, 4, "8D with 16-bit words"); set_wl(8);
        if (NCS < 16) begin wr(A_CS, NCS); bad_cmd(W8D, 4, "8D with an illegal chip select"); wr(A_CS, 0); end
      end
      `CHK(n_cs - c0, 0, "chip selects of rejected commands"); rd(A_STS, v); `CHK(v[4:0], 5'h14, "status after rejected commands");
      if (XSIZE != 0) begin
        if (SPIM == 0) for (f = 1; f < 6; f = f + 1) begin set_xip(1, 8'h6B, f, 0, 8, 0, 0); axi_err(XBASE, 1 % MAXB, 2, 1, 0, E_XFMT); end
        if (SPIM < 2) begin set_xip(1, 8'h8B, 11, 0, 8, 0, 0); axi_err(XBASE, 1 % MAXB, 2, 1, 0, E_XFMT); set_xip(1, 8'hEC, 29, 1, 8, 0, 0); axi_err(XBASE, 3 % MAXB, 2, 1, 0, E_XFMT); end
        else begin
          set_xip(1, 8'h8B, 8, 0, 8, 0, 0); axi_err(XBASE, 1 % MAXB, 2, 1, 0, E_XFMT); set_xip(1, 8'hEC, 29, 0, 8, 0, 0); axi_err(XBASE, 1 % MAXB, 2, 1, 0, E_XAB);
          set_xip(1, 8'hEC, 29, 1, 0, 0, 0); axi_err(XBASE, 1 % MAXB, 2, 1, 0, E_XFMT); set_xip(1, 8'hEC, 13, 1, 8, 4, 0); axi_err(XBASE, 0, 2, 1, 0, E_XMODE); set_xip(1, 8'hEC, 29, 1, 8, 8, 0); axi_err(XBASE, 0, 2, 1, 0, E_XMODE);
        end
        set_xip(1, 8'h0B, 0, 0, 8, 0, 0); xip_flash_read(80, 0); rd_chk(A_RAW, 0, "IRQ_RAW after rejected XIP reads");
      end
      if (SPIM == 2) begin
        set_opi(2);
        for (n = 0; n < 4; n = n + 1) begin
          ddr_div(1 + n);
          // No strobe: the read ends with rx_err, CS rises and the next read is clean.
          flash.dqs_off = 1; cmd(8'hEC, 29, 1, 4, 32'h40, 8, (n % 2) ? 4 * DEPTH : 2); finish_op(R_RX, "8D read without a strobe"); `CHK(&cs_n, 1, "CS after a missing strobe"); ohit(O_NODQS);
          rd(A_STS, v); `CHK(v[4], 1, "RX FIFO after a missing strobe");
          if (XSIZE != 0) begin set_xip(1, 8'hEC, 29, 1, 8, 0, 0); axi_rd(XBASE + 64, 1 % MAXB, 2, 1, 0, 100, 0); for (i = 0; i < rn; i = i + 1) `CHK(rs[i], 2, "RRESP without a strobe"); ohit(O_NODQSX); end
          flash.dqs_off = 0; ddr_read(32'h40 + n, 4);
          if (XSIZE != 0) xip_flash_read(100, 0);
          // TX underflow: the words present are sent, then the command aborts.
          push(32'h4433_2211); cmd(8'h12, 29, 0, 4, 32'h40, 0, 12); finish_op(R_TX, "8D TX underflow"); `CHK(flash.nbyte, 4, "bytes sent before the underflow"); ohit(O_TXUND);
          cmd(8'h12, 29, 0, 4, 32'h40, 0, 4); finish_op(R_TX, "8D write with an empty FIFO"); `CHK(flash.nbyte, 0, "bytes sent from an empty FIFO");
          // RX overflow: the stored words survive.
          cmd(8'hEC, 29, 1, 4, 32'h200, 8, 4 * DEPTH + 8); finish_op(R_RX, "8D RX overflow"); for (i = 0; i < DEPTH; i = i + 1) pop_chk({mdl.refm[32'h203 + 4 * i], mdl.refm[32'h202 + 4 * i], mdl.refm[32'h201 + 4 * i], mdl.refm[32'h200 + 4 * i]}, "word before the overflow");
          apb(0, A_RXF, 0, 0); `CHK(last_err, 1, "no word after the overflow"); ohit(O_RXOVF);
          ddr_read(32'h300 + n, 3);
        end
        // Reset in the middle of an 8D read and write.
        for (n = 0; n < 4; n = n + 1) begin
          if (n % 2 == 0) push(rnd32(0)); cmd((n % 2) ? 8'hEC : 8'h12, 29, n % 2, 4, 32'h80, (n % 2) ? 8 : 0, 4); #(Tser * rnd(20, 60));
          rst_n = 0; #0.5; `CHK(&cs_n, 1, "CS in reset"); `CHK(io_oe, 0, "lane enables in reset"); `CHK(sclk, 0, "SCLK in reset"); opx = 0; #20; flash.opi = 2;
          flash.n_viol = 0; do_reset; cur_wl = 8; set_mode(0, 0); ddr_div(1 + n); set_cs(cs_idx, 1, 1, 2); ddr_read(32'h500 + n, imin(9, 4 * DEPTH));
        end
        set_opi(0); `CHK(flash.n_viol, 0, "flash protocol violations");
      end
    end
  endtask

`ifndef NO_ASIL
`include "tb_ospi_safety.svh"
`else
  task test_021; errors = errors + 1; endtask
`endif

  // ---------------------------------------------------------------- control
  initial begin
    if (!$value$plusargs("TEST=%d", test_id)) test_id = 1; if (!$value$plusargs("SEED=%d", seed0)) seed0 = 1; if (!$value$plusargs("PART=%d", part)) part = -1; if (!$value$plusargs("LIGHT=%d", light)) light = 0;
    seed = seed0 * 7919 + test_id * 16 + part;
    #1; $display("RUN TEST-%03d part %0d seed %0d clk %0d AW%0d DW%0d ID%0d MAXB%0d NCS%0d DEPTH%0d XSIZE%0h", test_id, part, seed0, clkset, AW, DW, IDW, MAXB, NCS, DEPTH, XSIZE);
    do_reset;
    case (test_id)
      1: test_001; 2: test_002; 3: test_003; 4: test_004; 5: test_005; 6: test_006; 7: test_007; 8: test_008; 9: test_009; 10: test_010;
      11: test_011; 12: test_012; 13: test_013; 14: test_014; 15: test_015; 16: test_016;
      17: test_017; 18: test_018; 19: test_019; 20: test_020; 21: test_021;
`ifdef SAFE
      23: test_023; 24: test_024; 25: test_025; 26: test_026; 27: test_027; 28: test_028; 29: test_029; 30: test_030; 31: test_031; 32: test_032;
`endif
      default: errors = errors + 1;
    endcase
    #(50.0 * (Tapb + Taxi + Tser)); report(0);
  end
  initial begin #30_000_000; $display("  TIMEOUT"); report(1); end
  // A hung design fails at once: 200 us without a pin edge, an AXI handshake or an APB access other than polling STS.
  realtime t_prog = 0;
  always @(cs_n or sclk or h_cs_n or h_sclk or rst_n) t_prog = $realtime;
  always @(posedge clk_axi) if ((arvalid && arready) || (rvalid && rready) || (awvalid && awready) || (wvalid && wready) || (bvalid && bready)) t_prog = $realtime;
  always @(posedge clk_apb) if (psel && penable && pready && (pwrite || paddr != A_STS)) t_prog = $realtime;
  always #1000 if ($realtime - t_prog > 200_000) begin $display("  CHECK FAIL %0d: no progress for 200 us, the design hangs", $time); report(1); end
  integer n_mit = 0;
  task report(input to);
    begin
`ifdef MITER
      n_mit = n_miter; if (n_cmp < 500) n_mit = n_mit + 1; $display("MITER compared %0d cycles, %0d differences", n_cmp, n_miter);
`endif
      cov_print;
      $display("ROLE model: %0d role writes predicted, %0d not decided from the pins", mdl.n_known, mdl.n_open);
      $display("SVA sva001 %0d sva_apb %0d sva002_003 %0d r_beats %0d b %0d apb %0d commands %0d edges %0d", sva1.n_err, sva_apb.n_err, sva23.n_err, sva1.n_r, sva1.n_b, sva_apb.n_xfer, sva23.n_cmd, sva23.n_edge);
      if (to || errors + sva1.n_err + sva_apb.n_err + sva23.n_err + n_alarm + n_code + n_mit != 0 || checks < 10)
        $display("RESULT TEST-%03d FAIL errors %0d checks %0d%s", test_id, errors + sva1.n_err + sva_apb.n_err + sva23.n_err + n_alarm + n_code + n_mit, checks, to ? " timeout" : "");
      else $display("RESULT TEST-%03d PASS checks %0d", test_id, checks);
      $finish;
    end
  endtask
endmodule
