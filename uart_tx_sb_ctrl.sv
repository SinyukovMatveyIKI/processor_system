module uart_tx_sb_ctrl(
    input  logic        clk_i,
    input  logic        rst_i,
    input  logic [31:0] addr_i,
    input  logic        req_i,
    input  logic [31:0] write_data_i,
    input  logic        write_enable_i,
    output logic [31:0] read_data_o,
    output logic        tx_o,
    output logic        ready_o
);

    logic [7:0]  tx_data;
    logic        tx_valid;
    logic        tx_busy;
    logic [16:0] baudrate;

    logic read_req, write_req;
    assign read_req  = req_i & ~write_enable_i;
    assign write_req = req_i &  write_enable_i;

    uart_tx_working_wrapper tx (
        .clk_i       (clk_i),
        .rst_i       (rst_i),
        .tx_o        (tx_o),
        .busy_o      (tx_busy),
        .baudrate_i  (baudrate),
        .parity_en_i (1'b0),
        .stopbit_i   (1'b1),
        .tx_data_i   (tx_data),
        .tx_valid_i  (tx_valid)
    );

    always_ff @(posedge clk_i) begin
        if (rst_i) begin
            tx_valid <= 1'b0;
            tx_data <= 8'b0;
            baudrate <= 17'd115200;
            read_data_o <= 32'b0;
        end else begin
            tx_valid <= 1'b0;

            // Обработка записи - только если UART свободен
            if (write_req && !tx_busy) begin
                case (addr_i[7:0])
                    8'h00: begin  // Data register
                        tx_data <= write_data_i[7:0];
                        tx_valid <= 1'b1;
                        $display("%0t UART_TX: Writing 0x%02h ('%c')", 
                                 $time, write_data_i[7:0], write_data_i[7:0]);
                    end
                    8'h0C: begin  // Baudrate
                        baudrate <= write_data_i[16:0];
                        $display("%0t UART_TX: Baudrate set to %0d", $time, write_data_i[16:0]);
                    end
                endcase
            end

            // Обработка чтения
            if (read_req) begin
                case (addr_i[7:0])
                    8'h00: read_data_o <= {24'b0, tx_data};
                    8'h08: read_data_o <= {31'b0, tx_busy};
                    8'h0C: read_data_o <= {15'b0, baudrate};
                    default: read_data_o <= 32'b0;
                endcase
            end
        end
    end

    // Готовность = UART не занят
    assign ready_o = ~tx_busy;

endmodule
