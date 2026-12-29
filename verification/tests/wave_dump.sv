`timescale 1ns/1ps
// Waveform window of one specification test. It is a second top module beside tb_ospi and only reads
// signals; the testbench and its result do not change. Used by run_waves.sh.
//   +WFIND       print the time of the event below and stop
//   +WS +WE      dump the signals of this module from time WS to time WE (ps) into +WF=<file>, then stop
module wave_dump;
  wire clk_apb = tb_ospi.clk_apb, clk_axi = tb_ospi.clk_axi, clk_serial = tb_ospi.clk_ser, rst_n = tb_ospi.rst_n;
  // APB
  wire apb_psel = tb_ospi.psel, apb_penable = tb_ospi.penable, apb_pwrite = tb_ospi.pwrite, apb_pready = tb_ospi.pready, apb_pslverr = tb_ospi.pslverr;
  wire [15:0] apb_paddr = tb_ospi.paddr; wire [31:0] apb_pwdata = tb_ospi.pwdata, apb_prdata = tb_ospi.prdata;
  // AXI read
  wire axi_arvalid = tb_ospi.arvalid, axi_arready = tb_ospi.arready, axi_rvalid = tb_ospi.rvalid, axi_rready = tb_ospi.rready, axi_rlast = tb_ospi.rlast;
  wire [31:0] axi_araddr = tb_ospi.araddr, axi_rdata = tb_ospi.rdata; wire [7:0] axi_arlen = tb_ospi.arlen; wire [1:0] axi_rresp = tb_ospi.rresp;
  // Pads, flash side and target side
  wire spi_sclk = tb_ospi.sclk, spi_cs_n = tb_ospi.cs_n[0], spi_dqs = tb_ospi.dqs, tgt_sclk = tb_ospi.h_sclk, tgt_cs_n = tb_ospi.h_cs_n, irq = tb_ospi.irq;
  wire [7:0] spi_io_o = tb_ospi.io_o, spi_io_oe = tb_ospi.io_oe, spi_io_i = tb_ospi.io_i;
  // Arbiter
  wire arb_xip_valid = tb_ospi.dut.u_arb.i_xip_valid, arb_xip_ready = tb_ospi.dut.u_arb.o_xip_ready;
  wire arb_cmd_valid = tb_ospi.dut.u_arb.i_indirect_valid, arb_cmd_ready = tb_ospi.dut.u_arb.o_indirect_ready;
  wire safety_alarm_p = tb_ospi.alarm_p, safety_alarm_n = tb_ospi.alarm_n;
`ifdef SAFE_D
  wire [17:0] alarm_status = tb_ospi.dut.w_alm_sts; wire fail_stop = tb_ospi.dut.w_fail_serial;
  wire [15:0] held_paddr = tb_ospi.dut.gen_safe.gen_asil_d.u_bus_code_apb.reg_apb_paddr;
  wire held_paddr_bad = tb_ospi.dut.gen_safe.gen_asil_d.u_bus_code_apb.w_apb_addr_bad;
`else
  wire held_paddr_bad = 1'b0;
`endif

  reg was_alarm = 1'b0; always @(posedge safety_alarm_p) if (rst_n) was_alarm = 1'b1;
  reg bad_seen = 1'b0; always @(negedge clk_apb) bad_seen = rst_n && held_paddr_bad;       // in the middle of a cycle, so a zero-time pulse does not count
  reg ev;                                            // the event each window is built around
  always @* case (tb_ospi.test_id)
    1:       ev = axi_rvalid && !axi_rready;                                             // first read beat that waits
    3:       ev = tb_ospi.flash.wip === 1'b1;                                            // first program accepted by the flash
    8:       ev = apb_psel && apb_penable && apb_pready && apb_pwrite && apb_paddr == 16'd0 && !spi_cs_n;   // CTRL write during a command
    11:      ev = arb_xip_valid && arb_cmd_valid;                                        // both requests wait
    18:      ev = spi_dqs === 1'b1;                                                      // first strobe
    19:      ev = spi_dqs === 1'b1 && axi_rvalid && !axi_rready;                         // stall inside an 8D burst
    20:      ev = tb_ospi.flash.dqs_off === 1'b1;                                        // the strobe is missing
    23:      ev = was_alarm;                                                             // first damaged FIFO word is reported
    25:      ev = was_alarm && !spi_cs_n;                                                // first read with a flipped state flop
    29:      ev = bad_seen;                                                              // upset of the held address
    default: ev = 1'b0;
  endcase

  real ws, we; reg [1023:0] wf;
  initial if ($test$plusargs("WFIND")) begin wait (ev === 1'b1); $display("EVENT %0.0f", $realtime * 1000.0); $finish; end
  initial if ($value$plusargs("WS=%f", ws) && $value$plusargs("WE=%f", we) && $value$plusargs("WF=%s", wf)) begin
    #(ws / 1000.0); $dumpfile(wf); $dumpvars(1, wave_dump); #((we - ws) / 1000.0); $dumpflush; $display("DUMPED"); $finish;
  end
endmodule
