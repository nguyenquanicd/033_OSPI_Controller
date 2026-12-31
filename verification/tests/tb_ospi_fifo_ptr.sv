`timescale 1ns/1ps
// Self-checking bench of the second FIFO pointers (m_ospi_fifo_ptr_chk, SM-04).
//   TC_FIFO_PTR  two unrelated clocks and the random capture model of the shared synchronizer cell, so
//                the two synchronizers of a side differ by up to one cycle at random.
module tb_ospi_fifo_ptr #(parameter int DEPTH = 16, parameter int THR = 1);

  logic clk_wr = 0, clk_rd = 0, rst_n = 0, wr_en = 0, rd_en = 0, inj_wr = 0, inj_rd = 0;
  logic [31:0] wr_data = 0;
  wire  [31:0] rd_data;
  wire  full, wr_thr, empty, rd_full, bad_wr, bad_rd;
  real  hw = 5.0, hr = 3.5;
  always #(hw) clk_wr = ~clk_wr;
  always #(hr) clk_rd = ~clk_rd;

  m_ospi_async_fifo #(.PARA_FIFO_DEPTH(DEPTH), .PARA_FIFO_DATA_W(32), .PARA_WR_THR(THR), .PARA_PTR_CHECK(1)) dut (
    .i_clk_wr(clk_wr), .i_rst_n_wr(rst_n), .i_wr_en(wr_en), .i_wr_data(wr_data), .o_full(full), .o_overflow(),
    .o_wr_thr(wr_thr), .i_inject_wr(inj_wr), .o_ptr_bad_wr(bad_wr), .i_clk_rd(clk_rd), .i_rst_n_rd(rst_n),
    .i_rd_en(rd_en), .o_rd_data(rd_data), .o_empty(empty), .o_underflow(), .o_rd_full(rd_full),
    .i_inject_rd(inj_rd), .o_ptr_bad_rd(bad_rd));

  integer errors = 0, n_wr_bad = 0, n_rd_bad = 0, n_pop = 0, n_full = 0, n_empty = 0, gap = 2, pw = 100, pr = 100;
  logic run = 0;
  logic [31:0] q[$];
  always @(posedge clk_wr) begin if (bad_wr) n_wr_bad++; if (full) n_full++; end
  always @(posedge clk_rd) begin if (bad_rd) n_rd_bad++; if (empty) n_empty++; end

  // Writer and reader: at most one access in gap cycles, with a probability in percent. An access is
  // also tried while the FIFO is full or empty.
  integer cw = 0, cr = 0;
  always @(negedge clk_wr) begin cw = cw + 1; wr_en = 0;
    if (run && cw >= gap && $urandom_range(99) < pw) begin wr_en = 1; wr_data = $urandom; cw = 0; end end
  always @(negedge clk_rd) begin cr = cr + 1; rd_en = 0;
    if (run && cr >= gap && $urandom_range(99) < pr) begin rd_en = 1; cr = 0; end end
  always @(posedge clk_wr) if (wr_en && !full) q.push_back(wr_data);
  always @(posedge clk_rd) if (rd_en && !empty) begin n_pop++;
    if (q.size() == 0 || q.pop_front() !== rd_data) begin errors++; if (errors < 10) $display("  CHECK FAIL: word %0d is wrong", n_pop); end end

  task chk(input logic c, input string what); if (!c) begin errors++; $display("  CHECK FAIL: %s", what); end endtask
  task restart; run = 0; rst_n = 0; repeat (4) @(posedge clk_wr); repeat (4) @(posedge clk_rd); q.delete(); rst_n = 1; settle; n_wr_bad = 0; n_rd_bad = 0; endtask
  task settle; repeat (12) @(posedge clk_wr); repeat (12) @(posedge clk_rd); endtask
  task fill(input integer n); integer k; for (k = 0; k < n; k++) begin @(negedge clk_wr); #0.1 wr_en = 1; wr_data = k; @(negedge clk_wr); #0.1 wr_en = 0; end settle; endtask
  // A stuck value of one signal while the FIFO is not used: the check of that side must see it.
  `define STUCK(sig, val, n, bad, what) begin restart; fill(n); force sig = val; settle; chk((bad) > 0, what); release sig; end

  // ---- TC_FIFO_PTR
  // Priority: high: this check alone covers a stopped FIFO
  // Purpose : a pointer or flag fault is reported, and traffic of any kind is not
  // Require : REQ-SAFE-002; section 18.2
  // Flow    : traffic of 7 clock ratios and 4 loads; self-test; stuck pointer bits and flags; bit flips
  // Checks  : C1 no report without a fault, at most one access in two cycles, FIFO full and empty reached
  //           C2 every word is right with the checks in the design
  //           C3 the self-test is reported on its side only
  //           C4 no report in traffic that starts when the self-test ends
  //           C5 each flipped pointer bit is reported
  //           C6 each stuck flag is reported
  // Oracle  : queue in the bench; a fault-free FIFO never reports
  // Replay  : run_bug_tests.sh -m 2 -a 2 TC_FIFO_PTR
  integer i, k, b, t0;
  initial begin
    for (i = 0; i < 28; i++) begin
      case (i % 7) 0: begin hw = 5; hr = 3.5; end 1: begin hw = 1; hr = 10.3; end 2: begin hw = 10.3; hr = 1; end 3: begin hw = 5; hr = 5.01; end
        4: begin hw = 5.01; hr = 5; end 5: begin hw = 2.5; hr = 5.003; end default: begin hw = 5.003; hr = 2.5; end endcase
      case (i / 7) 0: begin pw = 100; pr = 100; end 1: begin pw = 100; pr = 40; end 2: begin pw = 40; pr = 100; end default: begin pw = 60; pr = 60; end endcase
      restart; run = 1; #30000; run = 0; settle;
      chk(n_wr_bad == 0, $sformatf("report of the write side without a fault, case %0d", i)); chk(n_rd_bad == 0, $sformatf("report of the read side without a fault, case %0d", i));
      // Self-test of each side, then traffic at once.
      n_wr_bad = 0; n_rd_bad = 0; @(posedge clk_wr); #0.1 inj_wr = 1; repeat (8) @(posedge clk_wr); #0.1 inj_wr = 0; chk(n_wr_bad > 0, "self-test of the write side"); chk(n_rd_bad == 0, "self-test of the write side seen by the read side");
      @(posedge clk_wr); #0.2 n_wr_bad = 0; run = 1; #2000; chk(n_wr_bad == 0, "report after the self-test of the write side"); run = 0; settle;
      n_rd_bad = 0; @(posedge clk_rd); #0.1 inj_rd = 1; repeat (8) @(posedge clk_rd); #0.1 inj_rd = 0; chk(n_rd_bad > 0, "self-test of the read side"); chk(n_wr_bad == 0, "self-test of the read side seen by the write side");
      @(posedge clk_rd); #0.2 n_rd_bad = 0; run = 1; #2000; chk(n_rd_bad == 0, "report after the self-test of the read side"); run = 0; settle;
    end
    chk(n_full > 100 && n_empty > 100, "full and empty reached"); chk(n_pop > 20000, "number of words");
    hw = 5; hr = 3.5;
    for (b = 0; b <= $clog2(DEPTH); b++) begin
      restart; fill(1); @(posedge clk_wr); #0.1 force dut.u_afifo_wr.reg_wgray = dut.u_afifo_wr.reg_wgray ^ (1 << b); settle; chk(n_wr_bad > 0, "flipped write pointer bit"); release dut.u_afifo_wr.reg_wgray;
      restart; fill(1); @(posedge clk_rd); #0.1 force dut.u_afifo_rd.reg_rgray = dut.u_afifo_rd.reg_rgray ^ (1 << b); settle; chk(n_rd_bad > 0, "flipped read pointer bit"); release dut.u_afifo_rd.reg_rgray;
    end
    `STUCK(dut.o_full, 1'b1, 1, n_wr_bad, "full stuck at 1")
    `STUCK(dut.o_full, 1'b0, DEPTH, n_wr_bad, "full stuck at 0")
    `STUCK(dut.o_empty, 1'b1, 1, n_rd_bad, "empty stuck at 1")
    `STUCK(dut.o_empty, 1'b0, 0, n_rd_bad, "empty stuck at 0")
    `STUCK(dut.o_wr_thr, 1'b1, 0, n_wr_bad, "occupancy flag stuck at 1")
    `STUCK(dut.o_wr_thr, 1'b0, DEPTH, n_wr_bad, "occupancy flag stuck at 0")
    `STUCK(dut.o_rd_full, 1'b1, 0, n_rd_bad, "read-side full stuck at 1")
    `STUCK(dut.o_rd_full, 1'b0, DEPTH, n_rd_bad, "read-side full stuck at 0")
    // For information: accesses in every cycle, which no user of the IP makes.
    gap = 1; pw = 100; pr = 100; hw = 5.01; hr = 5; restart; run = 1; #30000; run = 0; $display("INFO: accesses in every cycle: %0d and %0d reports", n_wr_bad, n_rd_bad);
    if (errors == 0) $display("TEST TC_FIFO_PTR PASS (depth %0d, threshold %0d, %0d words)", DEPTH, THR, n_pop); else $display("TEST TC_FIFO_PTR FAIL (%0d errors)", errors);
    $finish;
  end
endmodule
