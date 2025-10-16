`timescale 1ns/1ps 

module tb_processor_system_diagnostic();

  // Сигналы тестбенча
  reg clk_i;
  reg resetn;
  reg [15:0] sw_i;
  reg        key_i;      // подключаем к порту key_i (управляет program_enable)
  wire [3:0]  led_o;
  wire [6:0]  hex_led_o;
  wire [7:0]  hex_sel_o;
  reg        rx_i;
  wire        tx_o;

  // DUT
  processor_system DUT(
    .clk_i(clk_i),
    .resetn_i(resetn),
    .sw_i(sw_i),
    .key_i(key_i),        // подключили key
    .led_o(led_o),
    .hex_led_o(hex_led_o),
    .hex_sel_o(hex_sel_o),
    .rx_i(rx_i),
    .tx_o(tx_o)
  );

  // Генератор такта (50 MHz)
  initial begin
    clk_i = 0;
    forever #10 clk_i = ~clk_i;
  end

  // Сброс
  initial begin
    resetn = 0;
    rx_i = 1'b1;
    sw_i = 16'h0000;
    key_i = 1'b0; // default: program_enable inactive (if your button is active-low, set to 1 here)
    #1000;
    resetn = 1;
    $display("[%0t] RESET: released", $time);
  end

  // Основной тест - ДИАГНОСТИКА
  initial begin
    $display("=== STARTING DIAGNOSTICS ===");
    
    // Ждем после сброса
    #5000;
    
    // Тест 1: короткий монитор внешних сигналов
    $display("=== TEST 1: EXTERNAL SIGNALS MONITOR ===");
    monitor_external_signals(200);

    // Тест 2: Проверка UART TX (CPU mode) - даём время на автоматический вывод
    $display("=== TEST 2: UART TX BASIC TEST (CPU mode) ===");
    uart_tx_basic_test();

    // Теперь включим bluster (симулируем нажатие key)
    $display("=== TEST 3: ENABLE BLUSTER (press key) ===");
    #2000;
    key_i = 1'b1;
    $display("[%0t] TB: key_i asserted -> program_enable active", $time);

    // В реальном использовании: запускаем загрузчик с хоста и смотрим логи PERIF_WRITE в симе
    #50000;
    key_i = 1'b0;
    $display("[%0t] TB: key_i deasserted -> program_enable inactive", $time);

    $display("=== DIAGNOSTICS COMPLETE ===");
    #100000;
    $finish;
  end

  // Мониторинг внешних сигналов (не используем внутренние сигналы DUT)
  task monitor_external_signals;
    input integer cycles;
    integer i;
    begin
      $display("Monitoring %0d cycles for external signals (LED/HEX/TX)...", cycles);
      for (i = 0; i < cycles; i = i + 1) begin
        @(posedge clk_i);
        if (resetn) begin
          // Показываем LED/HEX/TX состояние раз в 8 циклов
          if ((i % 8) == 0) begin
            $display("[%0t] LED=%b HEX=%b TX=%b", $time, led_o, hex_led_o, tx_o);
          end
        end
      end
    end
  endtask

  // Базовый тест UART TX
  task uart_tx_basic_test;
    begin
      $display("Checking UART TX activity for 100000 time units...");
      #100000;
      $display("[%0t] Observed TX level = %b (idle should be 1)", $time, tx_o);
    end
  endtask

  // Отслеживаем переходы Tx (для удобства)
  reg tx_prev;
  always @(posedge clk_i) begin
    tx_prev <= tx_o;
    if (resetn) begin
      if (tx_prev !== tx_o) begin
        $display("[%0t] TX changed: %b -> %b", $time, tx_prev, tx_o);
      end
    end
  end

  // Дамп VCD
  initial begin
    #1;
    $dumpfile("processor_system_diagnostic.vcd");
    $dumpvars(0, tb_processor_system_diagnostic);
  end

endmodule


