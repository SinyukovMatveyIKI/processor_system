module uart_rx_working_wrapper (
    input  logic        clk_i,
    input  logic        rst_i,
    input  logic        rx_i,
    output logic        busy_o,
    input  logic [16:0] baudrate_i,
    input  logic        parity_en_i,
    input  logic        stopbit_i,
    output logic [7:0]  rx_data_o,
    output logic        rx_valid_o
);

    parameter CLK_FRE = 50;
    
    logic rst_n;
    assign rst_n = ~rst_i;
    
    logic [7:0] rx_data;
    logic rx_valid;
    
    uart_rx_working #(
        .CLK_FRE(CLK_FRE),
        .BAUD_RATE(115200)
    ) uart_rx_inst (
        .clk           (clk_i),
        .rst_n         (rst_n),
        .rx_data       (rx_data),
        .rx_data_valid (rx_valid),
        .rx_data_ready (1'b1),
        .rx_pin        (rx_i)
    );
    
    reg busy_reg;
    
    always @(posedge clk_i or posedge rst_i) begin
        if (rst_i) begin
            busy_reg <= 1'b0;
        end else begin
            busy_reg <= rx_valid | (busy_reg & ~rx_valid);
        end
    end
    
    assign busy_o = busy_reg;
    assign rx_data_o = rx_data;
    assign rx_valid_o = rx_valid;

endmodule