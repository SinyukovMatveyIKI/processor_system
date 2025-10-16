module uart_tx_working #(
    parameter integer CLK_HZ = 50_000_000,    // тактовая частота в герцах 
    parameter integer BAUD_RATE = 115200
)(
    input                        clk,
    input                        rst_n,
    input  [7:0]                 tx_data,
    input                        tx_data_valid,
    output reg                   tx_data_ready,
    output                       tx_pin
);

localparam integer CYCLE = CLK_HZ / BAUD_RATE;

reg [31:0] cycle_cnt; 
reg [3:0]  bit_cnt;
reg [7:0]  tx_data_latch;
reg        tx_reg;

assign tx_pin = tx_reg;

localparam S_IDLE       = 0;
localparam S_START      = 1;
localparam S_SEND_BYTE  = 2;
localparam S_STOP       = 3;

reg [1:0] state;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        state <= S_IDLE;
        tx_data_ready <= 1'b1;
        tx_reg <= 1'b1;
        cycle_cnt <= 0;
        bit_cnt <= 0;
        tx_data_latch <= 0;
    end else begin
        case (state)
            S_IDLE: begin
                tx_reg <= 1'b1;
                if (tx_data_valid && tx_data_ready) begin
                    tx_data_ready <= 1'b0;
                    tx_data_latch <= tx_data;
                    state <= S_START;
                    cycle_cnt <= 0;
                    $display("%0t UART_TX: starting transmission, data=0x%02h", $time, tx_data);
                end else begin
                    tx_data_ready <= 1'b1;
                end
            end

            S_START: begin
                tx_reg <= 1'b0;
                if (cycle_cnt == CYCLE - 1) begin
                    cycle_cnt <= 0;
                    state <= S_SEND_BYTE;
                    bit_cnt <= 0;
                end else begin
                    cycle_cnt <= cycle_cnt + 1;
                end
            end

            S_SEND_BYTE: begin
                tx_reg <= tx_data_latch[bit_cnt];
                if (cycle_cnt == CYCLE - 1) begin
                    cycle_cnt <= 0;
                    if (bit_cnt == 7) begin
                        state <= S_STOP;
                    end else begin
                        bit_cnt <= bit_cnt + 1;
                    end
                end else begin
                    cycle_cnt <= cycle_cnt + 1;
                end
            end

            S_STOP: begin
                tx_reg <= 1'b1;
                if (cycle_cnt == CYCLE - 1) begin
                    cycle_cnt <= 0;
                    state <= S_IDLE;
                    tx_data_ready <= 1'b1;
                    $display("%0t UART_TX: transmission complete", $time);
                end else begin
                    cycle_cnt <= cycle_cnt + 1;
                end
            end

            default: state <= S_IDLE;
        endcase
    end
end

endmodule
