`timescale 1ns/1ps
// CRC-8 of the bus ports (PARA_ASIL_TARGET 2), written as a polynomial division so that it does not
// share code with the design: remainder of {data, 8'h00} divided by x^8 + x^2 + x + 1, inverted.
module ospi_bus_code #(parameter integer W = 32) (input [W-1:0] d, output [7:0] c);
  reg [W+7:0] r; integer i;
  always_comb begin  // also evaluated at time 0
    r = {d, 8'h00};
    for (i = W + 7; i > 7; i = i - 1) if (r[i]) r[i -: 9] = r[i -: 9] ^ 9'h107;
  end
  assign c = ~r[7:0];
endmodule
