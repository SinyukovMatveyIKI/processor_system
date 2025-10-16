module data_mem (
    input  logic        clk_i,
    input  logic        mem_req_i,
    input  logic        write_enable_i,
    input  logic [3:0]  byte_enable_i,
    input  logic [31:0] addr_i,
    input  logic [31:0] write_data_i,
    output logic [31:0] read_data_o,
    output logic        ready_o
);
  import memory_pkg::*;

  localparam int ADDR_WIDTH = 10;
  
  // Преобразование байтового адреса в словоное адресное пространство
  logic [ADDR_WIDTH-1:0] word_addr;
  assign word_addr = addr_i[ADDR_WIDTH+1:2];

  // Объявление блочной памяти с атрибутом для ПЛИС
  (* ramstyle = "M9K" *) 
  logic [31:0] ram [0:1023];  // Память 1KB 

  // Память всегда готова (без ожиданий)
  assign ready_o = 1'b1;

  always @(posedge clk_i) begin
      if (mem_req_i && write_enable_i) begin
          ram[word_addr] <= write_data_i;
      end
      read_data_o <= ram[word_addr];
  end

endmodule