// SPI controller on the external bus, the peer of the design in the target role. Part of tb_ospi. It makes
// SCLK, CS and MOSI from the SPI mode definition (section 7) and samples MISO; it uses no signal inside
// the design.
  // ------------------------------------------------------------ external SPI controller (target role)
  reg h_cpol = 0, h_cpha = 0, h_lsb = 0; integer h_wl = 8; real h_half = 20.0;
  reg [31:0] h_tx [0:255], h_rx [0:255]; reg h_pre, h_pre_oe; integer h_oe_bad = 0;
  task tgt_setup(input [1:0] mode, input lsb, input integer w);
    begin                                            // the mode is written with en = 0, then enabled
      wr(A_CTRL, {27'd0, lsb, mode[0], mode[1], 1'b1, 1'b0}); set_wl(w);
      h_cpol = mode[1]; h_cpha = mode[0]; h_lsb = lsb; h_wl = w; host_on = 1; h_sclk = mode[1]; #(6.0 * Tapb);
      wr(A_CTRL, {27'd0, lsb, mode[0], mode[1], 1'b1, 1'b1}); #(8.0 * Tapb);
    end
  endtask
  function hbit(input [31:0] w, input integer k); hbit = h_lsb ? w[k] : w[h_wl - 1 - k]; endfunction
  // The library synchroniser model takes the last clock period as 100 % of its window. SCLK stops between
  // frames, so that period is the idle gap: words written shortly before CS would look like late changes.
  // The host therefore waits 12 % of the gap (window: 10 %) before CS; the model stays on.
  realtime h_t_sh = 0, h_t_sa = 0;
  always @(posedge h_sclk) h_t_sh = $realtime;
  always @(negedge h_sclk) h_t_sa = $realtime;
  task host_cs(input low); begin
    if (low) begin #(0.12 * ($realtime - ((h_t_sh < h_t_sa) ? h_t_sh : h_t_sa))); h_cs_n = 0; if (!h_cpha) h_mosi = hbit(h_tx[0], 0); #(6.0 * Tapb + h_half); h_pre = io_o[1]; h_pre_oe = io_oe[1]; end
    else begin h_cs_n = 1; #(12.0 * Tapb + 12.0 * Tser); end end
  endtask
  task host_bits(input integer from, input integer n);   // bits [from, from+n) of the word array
    integer k; for (k = from; k < from + n; k = k + 1) begin
      if (h_cpha) begin h_sclk = ~h_sclk; h_mosi = hbit(h_tx[k / h_wl], k % h_wl); #(h_half); end
      if (h_lsb) h_rx[k / h_wl][k % h_wl] = io_o[1]; else h_rx[k / h_wl][h_wl - 1 - k % h_wl] = io_o[1];
      if (io_oe !== 8'h02) h_oe_bad = h_oe_bad + 1;
      h_sclk = ~h_sclk; if (h_cpha) begin if (k + 1 < from + n) #(h_half); else #1.0; end
      else begin #(h_half); h_sclk = ~h_sclk; h_mosi = hbit(h_tx[(k + 1) / h_wl], (k + 1) % h_wl); if (k + 1 < from + n) #(h_half); else #1.0; end
    end
  endtask
  task host_frame(input integer nbits); begin host_cs(1); host_bits(0, nbits); host_cs(0); end endtask
  function [31:0] wmask(input integer w); wmask = (w == 32) ? 32'hFFFF_FFFF : ((32'd1 << w) - 1); endfunction
  task to_ctrl; begin wr(A_CTRL, 32'h2); #(8.0 * Tapb); wr(A_CTRL, 32'h0); host_on = 0; #(8.0 * Tapb); set_wl(8); end endtask
