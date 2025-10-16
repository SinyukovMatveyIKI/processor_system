module instr_mem(
    input  logic        clk_i,
    input  logic [31:0] read_addr_i,
    output logic [31:0] read_data_o,
    
    input  logic [31:0] write_addr_i,
    input  logic [31:0] write_data_i,
    input  logic        write_enable_i
);

import filenames_pkg::*;

// Атрибут для использования M9K блоков памяти
(* ramstyle = "M9K" *) 
logic [31:0] reg_instr [0:1023];

initial begin
    $readmemh("program.mem", reg_instr);
end

always_ff @(posedge clk_i) begin
    if (write_enable_i) begin
        reg_instr[write_addr_i[11:2]] <= write_data_i;
    end
end

assign read_data_o = reg_instr[read_addr_i[11:2]];
    
endmodule
