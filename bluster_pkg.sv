`ifndef BLUSTER_PKG_V
`define BLUSTER_PKG_V

`define INIT_MSG_SIZE  41
`define FLASH_MSG_SIZE 57
`define ACK_MSG_SIZE   4

module bluster_pkg;

task send_data;
  input [7:0] mem [0:1023];
  input [31:0] mem_size;
  input clk_i;
  output reg tx_valid;
  input tx_busy;
  output reg [7:0] tx_data;
  
  integer i;
  begin
    for (i = mem_size - 1; i >= 0; i = i - 1) begin
      tx_data = mem[i];
      tx_valid = 1'b1;
      @(posedge clk_i);
      tx_valid = 1'b0;
      @(posedge clk_i);
      while (tx_busy) @(posedge clk_i);
    end
  end
endtask

task rcv_data;
  input [31:0] size;
  input clk_i;
  input rx_valid;
  input tx_o;
  input [7:0] rx_data;
  
  reg [7:0] str [0:63];
  reg [7:0] size_val [0:3];
  integer i;
  begin
    for (i = 0; i < size; i = i + 1) begin
      @(posedge clk_i);
      while (!rx_valid) @(posedge clk_i);
      str[i] = rx_data;
      if (i < 4) begin
        size_val[3-i] = rx_data;
      end
    end
    
    if (size == `INIT_MSG_SIZE) begin
      $display("Received init message");
      if (str[0] != "r" || str[1] != "e" || str[2] != "a") begin
        $display("Error: Init message format is incorrect");
      end
    end else if (size == `FLASH_MSG_SIZE) begin
      $display("Received flash complete message");
      if (str[0] != "f" || str[1] != "i" || str[2] != "n") begin
        $display("Error: Finish message format is incorrect");
      end
    end else if (size == `ACK_MSG_SIZE) begin
      $display("ACK received: %h %h %h %h", 
               size_val[0], size_val[1], size_val[2], size_val[3]);
    end
    wait(tx_o);
  end
endtask

task program_region;
  input [1023:0] fname; // string as char array
  input clk_i;
  output reg tx_valid;
  input rx_valid;
  input tx_o;
  input tx_busy;
  input reset;
  input [7:0] rx_data;
  output reg [7:0] tx_data;
  
  integer fd;
  integer start_addr;
  integer data_val;
  integer mem_size;
  reg [7:0] mem [0:1023];
  reg [7:0] str [0:3];
  reg [7:0] size_bytes [0:3];
  integer i, j, k;
  reg [1023:0] line;
  reg [7:0] char;
  
  begin
    $display("\nStart programming file");
    fd = $fopen(fname, "r");
    if (fd == 0) begin
      $display("Fatal: Can't open file");
      $finish;
    end
    
    // Чтение первой строки с адресом
    k = 0;
    line = "";
    while (!$feof(fd)) begin
      char = $fgetc(fd);
      if (char == 8'h0A || char == 8'h0D || $feof(fd)) break; // newline or EOF
      line[k] = char;
      k = k + 1;
    end
    
    // Парсинг адреса
    if (line[0] == "@") begin
      start_addr = 0;
      for (i = 1; i < k; i = i + 1) begin
        if (line[i] >= "0" && line[i] <= "9") begin
          start_addr = start_addr * 16 + (line[i] - "0");
        end else if (line[i] >= "a" && line[i] <= "f") begin
          start_addr = start_addr * 16 + (line[i] - "a" + 10);
        end else if (line[i] >= "A" && line[i] <= "F") begin
          start_addr = start_addr * 16 + (line[i] - "A" + 10);
        end else begin
          break;
        end
      end
      start_addr = start_addr << 2;
    end else begin
      $display("Fatal: Invalid file format - no start address");
      $finish;
    end
    
    // Чтение данных
    mem_size = 0;
    while (!$feof(fd) && mem_size < 1024) begin
      k = 0;
      line = "";
      while (!$feof(fd)) begin
        char = $fgetc(fd);
        if (char == 8'h0A || char == 8'h0D || $feof(fd)) break;
        line[k] = char;
        k = k + 1;
      end
      
      if (k > 0) begin
        data_val = 0;
        for (i = 0; i < k; i = i + 1) begin
          if (line[i] >= "0" && line[i] <= "9") begin
            data_val = data_val * 16 + (line[i] - "0");
          end else if (line[i] >= "a" && line[i] <= "f") begin
            data_val = data_val * 16 + (line[i] - "a" + 10);
          end else if (line[i] >= "A" && line[i] <= "F") begin
            data_val = data_val * 16 + (line[i] - "A" + 10);
          end
        end
        
        if (data_val != 0) begin
          mem[mem_size] = data_val[7:0];
          mem[mem_size+1] = data_val[15:8];
          mem[mem_size+2] = data_val[23:16];
          mem[mem_size+3] = data_val[31:24];
          mem_size = mem_size + 4;
        end
      end
    end
    $fclose(fd);
    
    // Отправка адреса
    str[0] = start_addr[7:0];
    str[1] = start_addr[15:8];
    str[2] = start_addr[23:16];
    str[3] = start_addr[31:24];
    send_data(str, 32'd4, clk_i, tx_valid, tx_busy, tx_data);
    
    rcv_data(`INIT_MSG_SIZE, clk_i, rx_valid, tx_o, rx_data);
    
    // Отправка размера
    size_bytes[0] = mem_size[7:0];
    size_bytes[1] = mem_size[15:8];
    size_bytes[2] = mem_size[23:16];
    size_bytes[3] = mem_size[31:24];
    send_data(size_bytes, 32'd4, clk_i, tx_valid, tx_busy, tx_data);
    
    rcv_data(`ACK_MSG_SIZE, clk_i, rx_valid, tx_o, rx_data);
    
    // Отправка данных
    send_data(mem, mem_size, clk_i, tx_valid, tx_busy, tx_data);
    
    rcv_data(`FLASH_MSG_SIZE, clk_i, rx_valid, tx_o, rx_data);
    
    $display("Region has been programmed");
    if (!reset) begin
      $display("Error: Reset must be equal 1 while flashing is not done.");
    end
  end
endtask

task finish_programming;
  input clk_i;
  output reg tx_valid;
  input tx_busy;
  input reset;
  output reg [7:0] tx_data;
  
  reg [7:0] mem [0:3];
  integer i;
  begin
    for (i = 0; i < 4; i = i + 1) begin
      mem[i] = 8'hff;
    end
    send_data(mem, 32'd4, clk_i, tx_valid, tx_busy, tx_data);
    $display("Flashing is complete");
    if (reset) begin
      $display("Error: Reset must be equal 0 after flashing is complete.");
    end
  end
endtask

task dummy_programming;
  input clk_i;
  output reg tx_valid;
  input rx_valid;
  input tx_o;
  input tx_busy;
  input reset;
  input [7:0] rx_data;
  output reg [7:0] tx_data;
  
  reg [7:0] str [0:3];
  integer i;
  begin
    for (i = 0; i < 4; i = i + 1) begin
      str[i] = 8'd0;
    end
    rcv_data(`INIT_MSG_SIZE, clk_i, rx_valid, tx_o, rx_data);
    send_data(str, 32'd4, clk_i, tx_valid, tx_busy, tx_data);
    rcv_data(`ACK_MSG_SIZE, clk_i, rx_valid, tx_o, rx_data);
    rcv_data(`FLASH_MSG_SIZE, clk_i, rx_valid, tx_o, rx_data);
    finish_programming(clk_i, tx_valid, tx_busy, reset, tx_data);
  end
endtask

endmodule

`endif