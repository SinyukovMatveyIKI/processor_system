`timescale 1ns/1ps

module tb_processor_system();

  // Сигналы тестбенча
  reg clk_i;
  reg resetn;
  reg [15:0] sw_i;
  wire [3:0]  led_o;
  wire [6:0]  hex_led_o;
  wire [7:0]  hex_sel_o;
  reg        rx_i;
  wire        tx_o;

  // Переменные для мониторинга
  integer test_step;
  integer received_count;
  reg [3:0] last_led;
  reg last_tx;
  integer bit_counter;
  reg [7:0] shift_reg;
  integer tx_byte_count;
  
  // Мониторинг внутренних сигналов UART
  wire uart_tx_busy;
  wire [7:0] uart_tx_data;
  wire uart_tx_valid;
  
  // Для хранения предыдущего состояния busy
  reg last_busy;

  // Доступ к внутренним сигналам UART TX контроллера - УБИРАЕМ если недоступны
  // assign uart_tx_busy = tb_riscv_unit.DUT.uart_tx_controller.busy;
  // assign uart_tx_data = tb_riscv_unit.DUT.uart_tx_controller.data;
  // assign uart_tx_valid = tb_riscv_unit.DUT.uart_tx_controller.tx_valid;

  // Генератор такта (50 MHz)
  initial begin
    clk_i = 0;
    test_step = 0;
    received_count = 0;
    last_led = 4'b0;
    last_tx = 1'b1;
    bit_counter = 0;
    shift_reg = 8'b0;
    tx_byte_count = 0;
    last_busy = 0;
    forever #10 clk_i = ~clk_i;
  end

  // Сброс
  initial begin
    resetn = 0;
    rx_i = 1'b1;
    sw_i = 16'h0000;
    #1000;
    resetn = 1;
    $display("[%0t] RESET: released", $time);
  end

  // DUT
  processor_system DUT(
    .clk_i(clk_i),
    .resetn_i(resetn),
    .sw_i(sw_i),
    .led_o(led_o),
    .hex_led_o(hex_led_o),
    .hex_sel_o(hex_sel_o),
    .rx_i(rx_i),
    .tx_o(tx_o)
  );

  // Основной тест
  initial begin
    // Ждем после сброса
    #5000;
    
    $display("=== UART TX TEST START ===");
    $display("Monitoring processor UART TX output...");
    
    // Даем время на выполнение программы
    #1000000; // 1ms
    
    $display("=== UART TX TEST COMPLETE ===");
    
    // Диагностика
    $display("=== FINAL DIAGNOSIS ===");
    $display("Total TX bytes received from processor: %0d", received_count);
    $display("Final LED state: %4b", led_o);
    
    if (received_count == 0) begin
      $display("PROBLEM: Processor did not send any data via UART TX");
    end else if (received_count == 1) begin
      $display("PROBLEM: Only first character was sent - missing busy waiting!");
    end else if (received_count == 5) begin
      $display("SUCCESS: All 5 characters (HELLO) were sent!");
    end else begin
      $display("PARTIAL: Only %0d characters were sent", received_count);
    end
    
    #1000000;
    $finish;
  end

  // Монитор состояния процессора
  always @(posedge clk_i) begin
    if (resetn) begin
      if (led_o !== last_led) begin
        $display("[%0t] CORE_STATE: LED changed from %4b to %4b", $time, last_led, led_o);
        last_led <= led_o;
      end
    end
  end

  // мониторинг внутренних сигналов UART если они недоступны
  /*
  // Мониторинг внутреннего состояния UART TX
  always @(posedge clk_i) begin
    if (resetn) begin
      // Логируем изменения в UART TX контроллере
      if (uart_tx_valid) begin
        $display("[%0t] UART_TX_CTRL: Writing 0x%02h ('%c') to TX, busy=%b", 
                 $time, uart_tx_data, uart_tx_data, uart_tx_busy);
      end
      
      // Логируем изменения busy состояния
      if (uart_tx_busy !== last_busy) begin
        $display("[%0t] UART_TX_CTRL: Busy changed from %b to %b", 
                 $time, last_busy, uart_tx_busy);
        last_busy <= uart_tx_busy;
      end
    end
  end
  */

  // Монитор UART TX линии - ДЕТЕКТИРУЕМ ПЕРЕДАВАЕМЫЕ СИМВОЛЫ
  reg [7:0] temp_byte;
  integer temp_bit_counter;
  integer bit_time; // Объявляем как глобальную переменную
  
  initial begin
    bit_time = 8680; // 115200 baud ~8680ns per bit
  end
  
  always @(negedge tx_o) begin
    if (resetn && tx_o === 1'b0 && last_tx === 1'b1) begin
      // Обнаружен старт-бит - начинаем прием символа
      temp_bit_counter = 0;
      temp_byte = 0;
      $display("[%0t] UART_TX_DETECT: Start bit detected, receiving byte...", $time);
      
      // Запускаем процесс приема байта
      begin
        integer i;
        
        // Ждем до середины первого бита данных
        #(bit_time * 1.5);
        
        // Принимаем 8 бит данных
        for (i = 0; i < 8; i = i + 1) begin
          temp_byte[i] = tx_o;
          #(bit_time);
        end
        
        // Проверяем стоп-бит
        #(bit_time / 2);
        if (tx_o === 1'b1) begin
          received_count = received_count + 1;
          $display("[%0t] UART_TX_RECEIVED: 0x%02h ('%c') - Total: %0d", 
                   $time, temp_byte, temp_byte, received_count);
        end else begin
          $display("[%0t] UART_TX_ERROR: Missing stop bit!", $time);
        end
      end
    end
    last_tx <= tx_o;
  end

  // Мониторинг записей в память (для отладки) 
  always @(posedge clk_i) begin
    if (resetn && DUT.lsu_mem_req && DUT.lsu_mem_we) begin
      // Логируем ВСЕ записи в память для отладки
      $display("[%0t] MEM_WRITE: addr=0x%08h, data=0x%08h", 
               $time, DUT.lsu_mem_addr, DUT.lsu_mem_wd);
      
      // Отмечаем записи в UART TX
      if (DUT.lsu_mem_addr[31:24] == 8'h06) begin
        $display("[%0t] >>> UART_TX_WRITE: data=0x%02h ('%c')", 
                 $time, DUT.lsu_mem_wd[7:0], DUT.lsu_mem_wd[7:0]);
      end
    end
  end

  // Мониторинг чтений из памяти (для отладки busy checking)
  always @(posedge clk_i) begin
    if (resetn && DUT.lsu_mem_req && !DUT.lsu_mem_we) begin
      // Отмечаем чтения из UART TX статуса
      if (DUT.lsu_mem_addr[31:24] == 8'h06 && DUT.lsu_mem_addr[7:0] == 8'h08) begin
        $display("[%0t] >>> UART_TX_STATUS_READ: checking busy", $time);
      end
    end
  end

  // Аварийный таймаут
  initial begin
    #50000000; // 50ms
    $display("[%0t] SIMULATION TIMEOUT", $time);
    $display("FINAL STATE: LED=%4b, HEX=%7b, TX=%b", led_o, hex_led_o, tx_o);
    $display("Bytes sent by processor: %0d", received_count);
    $finish;
  end

  // УПРОЩАЕМ дамп VCD - только основные сигналы
  initial begin
    $dumpfile("riscv_unit.vcd");
    $dumpvars(0, tb_riscv_unit);
    // Добавляем только доступные сигналы
    $dumpvars(1, DUT.lsu_mem_addr);
    $dumpvars(1, DUT.lsu_mem_wd);
    $dumpvars(1, DUT.lsu_mem_req);
    $dumpvars(1, DUT.lsu_mem_we);
    $dumpvars(1, DUT.IM_A);  // Адрес инструкции
    $dumpvars(1, DUT.IM_RD); // Инструкция
  end

endmodule