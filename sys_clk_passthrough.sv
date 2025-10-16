`timescale 1ns/1ps
module sys_clk_passthrough (
  input  logic ex_clk_i,
  input  logic ex_areset_n_i,
  output logic sys_clk_o,
  output logic sys_reset_o
);
  assign sys_clk_o = ex_clk_i;
  assign sys_reset_o = ~ex_areset_n_i;  // Прямая инверсия без задержек
endmodule