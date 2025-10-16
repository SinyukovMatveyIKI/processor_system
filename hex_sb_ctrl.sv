`timescale 1ns/1ps
module hex_sb_ctrl #(
  parameter bit REVERSE_BITS = 1'b1,
  parameter bit COMMON_ANODE = 1'b0
)(
    input  logic        clk_i,
    input  logic        rst_i,
    input  logic [31:0] addr_i,
    input  logic        req_i,
    input  logic [31:0] write_data_i,
    input  logic        write_enable_i,
    output logic [31:0] read_data_o,

    output logic [6:0]  hex_led,
    output logic [7:0]  hex_sel
);

  // Регистры для цифр и битовой маски
  logic [3:0] hex0, hex1, hex2, hex3, hex4, hex5, hex6, hex7;
  logic [7:0] bitmask;

  // Сигналы чтения и записи
  logic read_req;
  logic write_req;

  assign read_req  = req_i & ~write_enable_i;
  assign write_req = req_i &  write_enable_i;

  // Комбинированный сброс: внешний сброс ИЛИ запись 1 в управляющую ячейку 0x24
  logic local_rst;
  assign local_rst = rst_i | (write_req & ((addr_i[7:0] == 8'h24) && write_data_i[0]));

  // ФУНКЦИЯ ПРЕОБРАЗОВАНИЯ: поддерживает ASCII и числовые значения
  function automatic logic [3:0] ascii_to_hex(input logic [7:0] data);
    // Преобразование ASCII символов в hex значения
    case(data)
      // Цифры 0-9 в ASCII
      8'h30: ascii_to_hex = 4'h0;  // '0'
      8'h31: ascii_to_hex = 4'h1;  // '1'
      8'h32: ascii_to_hex = 4'h2;  // '2'
      8'h33: ascii_to_hex = 4'h3;  // '3'
      8'h34: ascii_to_hex = 4'h4;  // '4'
      8'h35: ascii_to_hex = 4'h5;  // '5'
      8'h36: ascii_to_hex = 4'h6;  // '6'
      8'h37: ascii_to_hex = 4'h7;  // '7'
      8'h38: ascii_to_hex = 4'h8;  // '8'
      8'h39: ascii_to_hex = 4'h9;  // '9'
      
      // Прописные буквы A-F
      8'h41: ascii_to_hex = 4'hA;  // 'A'
      8'h42: ascii_to_hex = 4'hB;  // 'B'
      8'h43: ascii_to_hex = 4'hC;  // 'C'
      8'h44: ascii_to_hex = 4'hD;  // 'D'
      8'h45: ascii_to_hex = 4'hE;  // 'E'
      8'h46: ascii_to_hex = 4'hF;  // 'F'
      
      // Строчные буквы a-f
      8'h61: ascii_to_hex = 4'hA;  // 'a'
      8'h62: ascii_to_hex = 4'hB;  // 'b'
      8'h63: ascii_to_hex = 4'hC;  // 'c'
      8'h64: ascii_to_hex = 4'hD;  // 'd'
      8'h65: ascii_to_hex = 4'hE;  // 'e'
      8'h66: ascii_to_hex = 4'hF;  // 'f'
      
      // Для числовых значений берем младшие 4 бита
      default: ascii_to_hex = data[3:0];
    endcase
  endfunction

  hex_digits #(
    .REVERSE_BITS(REVERSE_BITS),
    .COMMON_ANODE(COMMON_ANODE)
  ) hex_inst (
    .clk_i    (clk_i),
    .rst_i    (local_rst),
    .hex0_i   (hex0),
    .hex1_i   (hex1),
    .hex2_i   (hex2),
    .hex3_i   (hex3),
    .hex4_i   (hex4),
    .hex5_i   (hex5),
    .hex6_i   (hex6),
    .hex7_i   (hex7),
    .bitmask_i(bitmask),
    .hex_led_o(hex_led),
    .hex_sel_o(hex_sel)
  );

  always_ff @(posedge clk_i) begin
    if (local_rst) begin
      hex0 <= 4'd0; hex1 <= 4'd0; hex2 <= 4'd0; hex3 <= 4'd0;
      hex4 <= 4'd0; hex5 <= 4'd0; hex6 <= 4'd0; hex7 <= 4'd0;
      bitmask <= 8'hFF;  
    end
    else if (write_req) begin
      unique case (addr_i[7:0])
        8'h00: hex0    <= ascii_to_hex(write_data_i[7:0]);  
        8'h04: hex1    <= ascii_to_hex(write_data_i[7:0]);  
        8'h08: hex2    <= ascii_to_hex(write_data_i[7:0]);  
        8'h0C: hex3    <= ascii_to_hex(write_data_i[7:0]);  
        8'h10: hex4    <= ascii_to_hex(write_data_i[7:0]);  
        8'h14: hex5    <= ascii_to_hex(write_data_i[7:0]);  
        8'h18: hex6    <= ascii_to_hex(write_data_i[7:0]);  
        8'h1C: hex7    <= ascii_to_hex(write_data_i[7:0]);  
        8'h20: bitmask <= write_data_i[7:0];               // Битовя маска
        default: ;  
      endcase
      // Отладочный вывод для симуляции
      $display("%0t HEX write: addr=0x%0h data=0x%0h (raw='%c' -> hex=%0h)", 
               $time, addr_i[7:0], write_data_i[7:0], 
               write_data_i[7:0], ascii_to_hex(write_data_i[7:0]));
    end
  end

  // Операции чтения: синхронное чтение данных
  always_ff @(posedge clk_i) begin
    if (read_req) begin
      unique case (addr_i[7:0])
        8'h00: read_data_o <= {28'd0, hex0};     
        8'h04: read_data_o <= {28'd0, hex1};     
        8'h08: read_data_o <= {28'd0, hex2};     
        8'h0C: read_data_o <= {28'd0, hex3};     
        8'h10: read_data_o <= {28'd0, hex4};     
        8'h14: read_data_o <= {28'd0, hex5};     
        8'h18: read_data_o <= {28'd0, hex6};     
        8'h1C: read_data_o <= {28'd0, hex7};     
        8'h20: read_data_o <= {24'd0, bitmask};  
        default: read_data_o <= 32'd0;           
      endcase
    end else begin
      read_data_o <= 32'd0;
    end
  end

endmodule

