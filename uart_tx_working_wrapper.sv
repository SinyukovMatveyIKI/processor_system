module uart_tx_working_wrapper (
    input  logic        clk_i,
    input  logic        rst_i,
    output logic        tx_o,
    output logic        busy_o,
    input  logic [16:0] baudrate_i,  // игнорируется в рабочей версии, оставлено для совместимости
    input  logic        parity_en_i,
    input  logic        stopbit_i,
    input  logic [7:0]  tx_data_i,
    input  logic        tx_valid_i
);

    parameter integer CLK_HZ = 50_000_000;
    
    logic rst_n;
    assign rst_n = ~rst_i;
    
    logic tx_data_ready;
    
    uart_tx_working #(
        .CLK_HZ(CLK_HZ),
        .BAUD_RATE(115200)
    ) uart_tx_inst (
        .clk           (clk_i),
        .rst_n         (rst_n),
        .tx_data       (tx_data_i),
        .tx_data_valid (tx_valid_i),
        .tx_data_ready (tx_data_ready),
        .tx_pin        (tx_o)
    );
    
    // busy_o активен, когда передатчик занят (не готов принимать новые данные)
    assign busy_o = ~tx_data_ready;

endmodule
