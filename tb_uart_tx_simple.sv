`timescale 1ns/1ps

module tb_uart_tx_simple();

  reg clk;
  reg rst_n;
  reg [7:0] tx_data;
  reg tx_data_valid;
  wire tx_data_ready;
  wire tx_pin;

  // Генератор такта
  initial begin
    clk = 0;
    forever #10 clk = ~clk;
  end

  // Сброс
  initial begin
    rst_n = 0;
    tx_data = 8'h00;
    tx_data_valid = 0;
    #1000;
    rst_n = 1;
    #1000;
    
    // Тест: отправка символа 'A'
    $display("[%0t] TEST: Sending 'A' to UART TX", $time);
    tx_data = 8'h41;
    tx_data_valid = 1;
    wait(tx_data_ready == 0);
    tx_data_valid = 0;
    wait(tx_data_ready == 1);
    $display("[%0t] TEST: UART TX ready again", $time);
    #100000;
    $finish;
  end

  // DUT
  uart_tx_working #(
    .CLK_FRE(50),
    .BAUD_RATE(115200)
  ) dut (
    .clk(clk),
    .rst_n(rst_n),
    .tx_data(tx_data),
    .tx_data_valid(tx_data_valid),
    .tx_data_ready(tx_data_ready),
    .tx_pin(tx_pin)
  );

  // Монитор TX пина
  initial begin
    $display("=== UART TX MONITOR STARTED ===");
    forever begin
      @(posedge clk);
      if (tx_pin === 1'b0) begin
        $display("[%0t] UART_TX: START bit detected", $time);
        // Мониторим полную передачу
        #86806; // 1 бит при 115200 бод
        $display("[%0t] UART_TX: Transmission should be in progress", $time);
      end
    end
  end

  // Таймаут
  initial begin
    #50000000;
    $display("[%0t] TIMEOUT: UART TX test failed", $time);
    $finish;
  end

endmodule