module uart_rx_sb_ctrl(
    input  logic        clk_i,
    input  logic        rst_i,
    input  logic [31:0] addr_i,
    input  logic        req_i,
    input  logic [31:0] write_data_i,
    input  logic        write_enable_i,
    output logic [31:0] read_data_o,
    output logic        interrupt_request_o,
    input  logic        interrupt_return_i,
    input  logic        rx_i
);

    // Внутренние сигналы
    logic [7:0]  rx_data;       // Принятые данные
    logic        rx_valid;      // Флаг валидности принятых данных
    logic        busy;          // Флаг занятости приемника
    logic [16:0] baudrate;      // Регистр скорости передачи
    logic        data_ready;    // Флаг готовности данных

    // Сигналы чтения/записи
    logic read_req;
    logic write_req;
    assign read_req  = req_i & ~write_enable_i;
    assign write_req = req_i &  write_enable_i;

    uart_rx_working_wrapper rx (
        .clk_i       (clk_i),
        .rst_i       (rst_i),      
        .rx_i        (rx_i),       
        .busy_o      (busy),       
        .baudrate_i  (baudrate),   
        .parity_en_i (1'b0),       
        .stopbit_i   (1'b1),       
        .rx_data_o   (rx_data),    
        .rx_valid_o  (rx_valid)    
    );

    always_ff @(posedge clk_i) begin
        if (rst_i) begin
            data_ready <= 1'b0;
            baudrate  <= 17'd115200;  // Скорость по умолчанию 115200 бод
            read_data_o <= 32'b0;
        end else begin
            if (rx_valid) begin
                data_ready <= 1'b1;  // Установка флага готовности данных
                $display("%0t UART_RX: Received 0x%02h ('%c')", $time, rx_data, rx_data);
            end

            if ((read_req && addr_i[7:0] == 8'h00) || interrupt_return_i) begin
                data_ready <= 1'b0;
            end

            // ОПЕРАЦИИ ЗАПИСИ
            if (write_req) begin
                case (addr_i[7:0])
                    8'h0C: begin  // Регистр скорости передачи
                        baudrate <= write_data_i[16:0];
                        $display("%0t UART_RX: Baudrate set to %0d", $time, write_data_i[16:0]);
                    end
                endcase
            end

            // ОПЕРАЦИИ ЧТЕНИЯ
            if (read_req) begin
                case (addr_i[7:0])
                    8'h00: read_data_o <= {24'b0, rx_data};        // Чтение принятых данных
                    8'h04: read_data_o <= {31'b0, data_ready};     // Чтение флага готовности
                    8'h08: read_data_o <= {31'b0, busy};           // Чтение флага занятости
                    8'h0C: read_data_o <= {15'b0, baudrate};       // Чтение скорости передачи
                    default: read_data_o <= 32'b0;                 // По умолчанию
                endcase
            end
        end
    end

    assign interrupt_request_o = data_ready;

endmodule