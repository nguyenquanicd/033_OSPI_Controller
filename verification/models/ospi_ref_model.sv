`timescale 1ns/1ps
// Reference model of tb_ospi, written from the specification. It contains no RTL and reads no signal
// inside the design: its inputs are the clocks and the pins of the design.
//   refm        expected flash content. The tests apply program and erase to it (sections 6.7 and 7).
//   reg_reset,  reset value and writable bits of the registers at 4*i, i = 0..16, from the
//   reg_mask    register map (section 8).
//   role, sure  expected owner of the pads after a write of ospi_ctrl.role (REQ-ARCH-002, section 5.5).
module ospi_ref_model #(parameter integer FLASH_SZ = 131072, SPIM = 2, parameter [31:0] ID = 0, parameter real QUIET = 12.0) (
  input wire clk_apb, clk_axi, rst_n, psel, penable, pwrite, pready, pslverr, input wire [15:0] paddr, input wire [31:0] pwdata,
  input wire arvalid, arready, rvalid, rready, rlast, cs_ctrl_n, cs_tgt_n, input real t_apb, t_axi, t_ser);

  // ---- flash content
  reg [7:0] refm [0:FLASH_SZ-1];
  integer ri;
  initial for (ri = 0; ri < FLASH_SZ; ri = ri + 1) refm[ri] = (ri * 8'h1D) ^ (ri >> 8) ^ (ri >> 13) ^ 8'h5A;

  // ---- register map
  function [31:0] reg_reset(input integer i);
    case (i)
      1: reg_reset = 32'hFFFF;  2: reg_reset = 7;  3: reg_reset = 32'h300;  8: reg_reset = 32'h14;  14: reg_reset = ID;
      16: reg_reset = (SPIM == 0) ? 32'h10 : (SPIM == 1) ? 32'h41 : 32'h86;
      default: reg_reset = 0;
    endcase
  endfunction
  function [31:0] reg_mask(input integer i);
    case (i)
      0: reg_mask = 32'h1F;         1: reg_mask = 32'hFFFF;       2: reg_mask = 32'h3F;  3: reg_mask = 32'h7FFF_FF01;
      4: reg_mask = 32'h1FFF;       5: reg_mask = 32'hFF_FFFF;    6: reg_mask = 32'hFFFF_FFFF;  7: reg_mask = 32'hFFFF;
      10: reg_mask = 32'hF;         13: reg_mask = 32'h0FFF_FFFF; 15: reg_mask = 32'h01FF_01FF;
      default: reg_mask = 0;
    endcase
  endfunction

  // ---- owner of the pads. A write that changes the role is refused while the IP is busy or the target
  // chip select is low. The pins show both for certain except shortly after an activity started or
  // ended; a change written in that time makes the owner unknown (sure = 0) until a write in a quiet time.
  reg role = 0, sure = 1; integer ar_open = 0, n_known = 0, n_open = 0;
  realtime t_act = -1.0e9, t_low = 0, t_tgt = 0, t_rel = -1.0e9;                   // last controller activity; target CS falls, rises
  wire act = (cs_ctrl_n === 1'b0) || (ar_open != 0);
  wire done = psel && penable && pready && !pslverr && pwrite;
  always @(act or cs_ctrl_n) if (rst_n) t_act = $realtime;
  always @(posedge cs_tgt_n) t_rel = $realtime;
  always @(negedge cs_ctrl_n) t_low = $realtime;
  always @(negedge cs_tgt_n) t_tgt = $realtime;
  always @(posedge clk_axi or negedge rst_n)
    if (!rst_n) ar_open = 0;
    else ar_open = ar_open + ((arvalid && arready) ? 1 : 0) - ((rvalid && rready && rlast) ? 1 : 0);
  always @(posedge clk_apb or negedge rst_n)
    if (!rst_n) begin role = 0; sure = 1; t_act = -1.0e9; end
    else if (done) begin
      if (paddr == 16'h14 && pwdata[31]) t_act = $realtime;                    // start of a command
      if (paddr == 16'h00) begin
        if (!act && cs_tgt_n === 1'b1 && $realtime - t_act > QUIET * (t_apb + t_axi + t_ser) && $realtime - t_rel > 8.0 * t_apb) begin role = pwdata[1]; sure = 1; n_known = n_known + 1; end
        else if (sure && pwdata[1] == role) n_known = n_known + 1;
        else if (sure && ((cs_ctrl_n === 1'b0 && $realtime - t_low > 8.0 * t_apb) || (cs_tgt_n === 1'b0 && $realtime - t_tgt > 8.0 * t_apb))) n_known = n_known + 1;
        else begin sure = 0; n_open = n_open + 1; end
      end
    end
endmodule
