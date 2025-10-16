module interrupt_controller(
    input  logic        clk_i,
    input  logic        rst_i,
    input  logic        exception_i,
    input  logic        irq_req_i,
    input  logic        mie_i,
    input  logic        mret_i,
    
    output logic        irq_ret_o,
    output logic [31:0] irq_cause_o,
    output logic        irq_o
);

logic irq_pending;

always_ff @(posedge clk_i) begin
    if (rst_i) begin
        irq_pending <= 1'b0;
    end else begin
        if (irq_req_i & mie_i & ~irq_pending) begin
            irq_pending <= 1'b1;
        end else if (mret_i) begin
            irq_pending <= 1'b0;
        end
    end
end

assign irq_o = irq_pending;
assign irq_ret_o = mret_i;
assign irq_cause_o = 32'h80000010; // External interrupt code
    
endmodule