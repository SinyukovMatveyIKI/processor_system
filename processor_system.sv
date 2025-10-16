module processor_system(
    input  logic        clk_i,
    input  logic        resetn_i,
    
    input  logic [15:0] sw_i,
    input  logic        key_i,       // программатор enable - active HIGH
    output logic [3:0]  led_o,
    
    output logic [6:0]  hex_led_o, 
    output logic [7:0]  hex_sel_o,
    
    input  logic        rx_i,     // uart rx
    output logic        tx_o      // uart tx
);
    
logic sysclk, rst;
assign sysclk = clk_i;
assign rst = ~resetn_i;

// Программирование включено (ключ или sw)
logic program_enable;
assign program_enable = ~key_i;



// Сигналы для bluster
logic [31:0] instr_read_addr;
logic [31:0] instr_read_data;
logic [31:0] instr_write_addr;
logic [31:0] instr_write_data;
logic        instr_write_enable;
logic [31:0] data_addr;
logic [31:0] data_wdata;
logic        data_write_enable;
logic        core_reset;
logic        prog_done;

logic        lsu_core_stall;
logic        core_lsu_req;
logic        core_lsu_we;
logic [2:0]  core_lsu_size;
logic [31:0] core_lsu_wd;
logic [31:0] core_lsu_addr;
logic [31:0] lsu_core_rd;

logic        mem_lsu_ready;
logic        lsu_mem_req;
logic        lsu_mem_we;
logic [3:0]  lsu_mem_be;
logic [31:0] lsu_mem_wd;
logic [31:0] lsu_mem_addr;
logic [31:0] mem_lsu_rd;

logic irq_req;
logic irq_ret;

// Мультиплексированные сигналы для периферии
logic        perif_req;
logic        perif_we;
logic [3:0]  perif_be;
logic [31:0] perif_addr;
logic [31:0] perif_wd;

logic bluster_tx, uart_tx;

// === МУЛЬТИПЛЕКСОР UART TX ===
assign tx_o = (program_enable & ~prog_done) ? bluster_tx : uart_tx;

// === ЛОГИКА УПРАВЛЕНИЯ ПЕРИФЕРИЕЙ ===
always_comb begin
    if (program_enable & ~prog_done) begin
        // Режим программирования 
        perif_req  = data_write_enable;
        perif_we   = data_write_enable;
        perif_be   = 4'hf;
        perif_addr = data_addr;
        perif_wd   = data_wdata;
    end else begin
        // Нормальный режим - основной процессор
        perif_req  = lsu_mem_req;
        perif_we   = lsu_mem_we;
        perif_be   = lsu_mem_be;
        perif_addr = lsu_mem_addr;
        perif_wd   = lsu_mem_wd;
    end
end

// === АДРЕСАЦИЯ ПЕРИФЕРИИ ===
logic [255:0] out;
assign out = 255'd1 << perif_addr[31:24];

logic  ext_mem_req;
logic  hex_req;
logic  uart_rx_req;
logic  uart_tx_req;

assign ext_mem_req = perif_req & out[0];
assign hex_req     = perif_req & out[4];
assign uart_rx_req = perif_req & out[5];
assign uart_tx_req = perif_req & out[6];

logic [31:0] ext_mem_rd;
logic [31:0] hex_rd;
logic [31:0] uart_rx_rd;
logic [31:0] uart_tx_rd;

// === ext_addr для периферии ===
logic [31:0] ext_addr;
assign ext_addr = {8'd0, perif_addr[23:0]};

logic [7:0] periph_unit_addr;
assign periph_unit_addr = perif_addr[31:24];

// === МУЛЬТИПЛЕКСОР ДЛЯ ДАННЫХ ===
always_comb begin
    case (periph_unit_addr)
        0: mem_lsu_rd = ext_mem_rd;
        4: mem_lsu_rd = hex_rd;
        5: mem_lsu_rd = uart_rx_rd;
        6: mem_lsu_rd = uart_tx_rd;
        default: mem_lsu_rd = ext_mem_rd;
    endcase
end

// === ПАМЯТЬ ИНСТРУКЦИЙ С ПОДДЕРЖКОЙ ЗАПИСИ ===
instr_mem instmem (
    .clk_i              (sysclk),
    .read_addr_i        (instr_read_addr),
    .read_data_o        (instr_read_data),
    .write_addr_i       (instr_write_addr),
    .write_data_i       (instr_write_data),
    .write_enable_i     (instr_write_enable)
);

// === МОДУЛЬ BLASTER ===
bluster bluster_inst (
    .clk_i               (sysclk),
    .rst_i               (rst),
    .rx_i                (rx_i),
    .tx_o                (bluster_tx),
    .program_enable_i    (program_enable),
    .instr_addr_o        (instr_write_addr),
    .instr_wdata_o       (instr_write_data),
    .instr_write_enable_o(instr_write_enable),
    .data_addr_o         (data_addr),
    .data_wdata_o        (data_wdata),
    .data_write_enable_o (data_write_enable),
    
    .core_reset_o        (core_reset),
    .prog_done_o         (prog_done)
);

// === КОМБИНИРОВАННЫЙ СБРОС ===
logic core_reset_combined;
assign core_reset_combined = rst | (program_enable & ~prog_done);

// Сброс только для ядра и LSU
processor_core core (
    .clk_i              (sysclk),
    .rst_i              (core_reset_combined),
    .stall_i            (lsu_core_stall),
    .instr_i            (instr_read_data),
    .mem_rd_i           (lsu_core_rd),
    .instr_addr_o       (instr_read_addr),
    .mem_addr_o         (core_lsu_addr),
    .mem_size_o         (core_lsu_size),
    .mem_req_o          (core_lsu_req),
    .mem_we_o           (core_lsu_we),
    .mem_wd_o           (core_lsu_wd),
    
    .irq_req_i          (irq_req),
    .irq_ret_o          (irq_ret)
);

lsu lsu(
    .clk_i              (sysclk),
    .rst_i              (core_reset_combined),

    .core_req_i         (core_lsu_req),
    .core_we_i          (core_lsu_we),
    .core_size_i        (core_lsu_size),
    .core_addr_i        (core_lsu_addr),
    .core_wd_i          (core_lsu_wd),
    .core_rd_o          (lsu_core_rd),
    .core_stall_o       (lsu_core_stall),

    .mem_rd_i           (mem_lsu_rd),
    .mem_ready_i        (mem_lsu_ready),
    .mem_req_o          (lsu_mem_req),
    .mem_we_o           (lsu_mem_we),
    .mem_be_o           (lsu_mem_be),
    .mem_addr_o         (lsu_mem_addr),
    .mem_wd_o           (lsu_mem_wd)
);

// === DATA MEMORY ===
data_mem datamem (
    .clk_i              (sysclk),
    .mem_req_i          (ext_mem_req),
    .write_enable_i     (perif_we),
    .addr_i             (ext_addr),
    .write_data_i       (perif_wd),
    .read_data_o        (ext_mem_rd),
    .byte_enable_i      (perif_be),
    .ready_o            (mem_lsu_ready)
);

// === ПЕРИФЕРИЙНЫЕ КОНТРОЛЛЕРЫ ===
hex_sb_ctrl hex_controller (
    .clk_i              (sysclk),
    .rst_i              (rst),  //  основной сброс
    .addr_i             (ext_addr),
    .req_i              (hex_req),
    .write_data_i       (perif_wd),
    .write_enable_i     (perif_we),
    .read_data_o        (hex_rd),
    
    .hex_led            (hex_led_o),
    .hex_sel            (hex_sel_o)
);

uart_rx_sb_ctrl uart_rx_controller (
    .clk_i              (sysclk),
    .rst_i              (rst),  // основной сброс
    .addr_i             (ext_addr),
    .req_i              (uart_rx_req),
    .write_data_i       (perif_wd),
    .write_enable_i     (perif_we),
    .read_data_o        (uart_rx_rd),
    
    .interrupt_request_o(irq_req),
    .interrupt_return_i (irq_ret),
    
    .rx_i               (rx_i)
);

uart_tx_sb_ctrl uart_tx_controller (
    .clk_i              (sysclk),
    .rst_i              (rst),  // основной сброс
    .addr_i             (ext_addr),
    .req_i              (uart_tx_req),
    .write_data_i       (perif_wd),
    .write_enable_i     (perif_we),
    .read_data_o        (uart_tx_rd),
    
    .tx_o               (uart_tx)
);

// === ДИАГНОСТИЧЕСКИЕ СИГНАЛЫ ===
logic [7:0] debug_counter;
logic debug_program_running;

always_ff @(posedge sysclk) begin
    if (core_reset_combined) begin
        debug_counter <= 0;
        debug_program_running <= 0;
    end else begin
        debug_counter <= debug_counter + 1;
        debug_program_running <= 1;
    end
end

// Подключим диагностику к LED
assign led_o = {
    program_enable,      // LED3: режим программирования
    ~prog_done,          // LED2: активно программирование  
    core_reset,          // LED1: сброс ядра
    debug_program_running // LED0: программа выполняется
};
    
endmodule
