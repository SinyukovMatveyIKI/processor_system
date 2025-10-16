module bluster
(
  input  logic        clk_i,
  input  logic        rst_i,

  input  logic        rx_i,
  output logic        tx_o,

  // external enable for programming (button or switch)
  input  logic        program_enable_i,  

  output logic [31:0] instr_addr_o,
  output logic [31:0] instr_wdata_o,
  output logic        instr_write_enable_o,

  output logic [31:0] data_addr_o,
  output logic [31:0] data_wdata_o,
  output logic        data_write_enable_o,

  output logic        core_reset_o,   // drive core reset while programming
  output logic        prog_done_o     // goes high when programming finished and release delay elapsed
);

parameter integer RELEASE_DELAY = 100; // cycles to hold reset after finish (tune if needed)

enum logic [2:0] {
  RCV_NEXT_COMMAND,
  INIT_MSG,
  RCV_SIZE,
  SIZE_ACK,
  FLASH,
  FLASH_ACK,
  WAIT_TX_DONE,
  FINISH} state, next_state;

logic rx_busy, rx_valid, tx_busy, tx_valid;
logic [7:0] rx_data, tx_data;

logic [5:0] msg_counter;
logic [31:0] size_counter, flash_counter;
logic [3:0] [7:0] flash_size, flash_addr;
logic send_fin, size_fin, flash_fin, next_round;

assign send_fin   = (msg_counter    == 0) && !tx_busy;
assign size_fin   = (size_counter   == 0) && !rx_busy;
assign flash_fin  = (flash_counter  == 0) && !rx_busy;
assign next_round = (flash_addr     != 32'hFFFF_FFFF) && !rx_busy;

localparam INIT_MSG_SIZE  = 40;
localparam FLASH_MSG_SIZE = 57;
localparam ACK_MSG_SIZE   = 4;

logic [7:0] [7:0] flash_size_ascii, flash_addr_ascii;
genvar i;
generate
  for(i=0; i < 4; i=i+1) begin : gen_flash_ascii
    assign flash_size_ascii[i*2]    = flash_size[i][3:0] < 4'ha ? flash_size[i][3:0] + 8'h30 :
                                                                  flash_size[i][3:0] + 8'h57;
    assign flash_size_ascii[i*2+1]  = flash_size[i][7:4] < 4'ha ? flash_size[i][7:4] + 8'h30 :
                                                                  flash_size[i][7:4] + 8'h57;

    assign flash_addr_ascii[i*2]    = flash_addr[i][3:0] < 4'ha ? flash_addr[i][3:0] + 8'h30 :
                                                                  flash_addr[i][3:0] + 8'h57;
    assign flash_addr_ascii[i*2+1]  = flash_addr[i][7:4] < 4'ha ? flash_addr[i][7:4] + 8'h30 :
                                                                  flash_addr[i][7:4] + 8'h57;
  end
endgenerate

logic [INIT_MSG_SIZE-1:0][7:0] init_msg;
assign init_msg = { 8'h72,8'h65,8'h61,8'h64,8'h79,8'h20,8'h66,8'h6F,
                    8'h72,8'h20,8'h66,8'h6C,8'h61,8'h73,8'h68,8'h20,
                    8'h73,8'h74,8'h61,8'h72,8'h69,8'h6E,8'h67,8'h20,
                    8'h66,8'h72,8'h6F,8'h6D,8'h20,8'h30,8'h78,
                    flash_addr_ascii, 8'h0a};

logic [FLASH_MSG_SIZE-1:0][7:0] flash_msg;
assign flash_msg = {8'h66,8'h69,8'h6E,8'h69,8'h73,8'h68,8'h65,8'h64,
                    8'h20,8'h77,8'h72,8'h69,8'h74,8'h65,8'h20,8'h30,
                    8'h78,      flash_size_ascii,      8'h20,8'h62,8'h79,
                    8'h74,8'h65,8'h73,8'h20,8'h73,8'h74,8'h61,8'h72,
                    8'h74,8'h69,8'h6E,8'h67,8'h20,8'h66,8'h72,8'h6F,
                    8'h6D,8'h20,8'h30,8'h78,     flash_addr_ascii,
                    8'h0a};

uart_rx_working_wrapper rx(
  .clk_i      (clk_i      ),
  .rst_i      (rst_i      ),
  .rx_i       (rx_i       ),
  .busy_o     (rx_busy    ),
  .baudrate_i (17'd115200 ),
  .parity_en_i(1'b1       ),
  .stopbit_i  (1'b1       ),
  .rx_data_o  (rx_data    ),
  .rx_valid_o (rx_valid   )
);

uart_tx_working_wrapper tx(
  .clk_i      (clk_i      ),
  .rst_i      (rst_i      ),
  .tx_o       (tx_o       ),
  .busy_o     (tx_busy    ),
  .baudrate_i (17'd115200 ),
  .parity_en_i(1'b1       ),
  .stopbit_i  (1'b1       ),
  .tx_data_i  (tx_data    ),
  .tx_valid_i (tx_valid   )
);

/////////////////////////////////////////////////////////////////
// State machine
/////////////////////////////////////////////////////////////////
always_ff @(posedge clk_i) begin
  if (rst_i) begin
    state <= RCV_NEXT_COMMAND;
  end else begin
    state <= next_state;
  end
end


always_comb begin
  next_state = state;
  case (state)
    RCV_NEXT_COMMAND: begin
      if (size_fin & next_round) begin
        next_state = INIT_MSG;
      end else if (size_fin & !next_round) begin
        next_state = WAIT_TX_DONE;
      end
    end
    INIT_MSG: begin
      if (send_fin)  next_state = RCV_SIZE;
    end
    RCV_SIZE: begin
      if (size_fin)  next_state = SIZE_ACK;
    end
    SIZE_ACK: begin
      if (send_fin)  next_state = FLASH;
    end
    FLASH: begin
      if (flash_fin) next_state = FLASH_ACK;
    end
    FLASH_ACK: begin
      if (send_fin)  next_state = RCV_NEXT_COMMAND;
    end
    WAIT_TX_DONE: begin
      if (!tx_busy)  next_state = FINISH;
    end
  endcase
end

/////////////////////////////////////////////////////////////////
// Counters and registers
/////////////////////////////////////////////////////////////////
always_ff @(posedge clk_i) begin
  if (rst_i) begin
    size_counter  <= 32'd4;
    flash_counter <= flash_size;
    msg_counter   <= INIT_MSG_SIZE - 6'd1;
    flash_size    <= 0;
    flash_addr    <= 0;
  end else begin
    case (state)
      RCV_NEXT_COMMAND: begin
        size_counter  <= (rx_valid) ? size_counter - 32'd1 : size_counter;
        flash_counter <= flash_size;
        msg_counter   <= INIT_MSG_SIZE - 6'd1;
        flash_size    <= flash_size;
        flash_addr    <= (rx_valid) ? {flash_addr[2:0], rx_data} : flash_addr;
      end
      INIT_MSG: begin
        size_counter  <= 32'd4;
        flash_counter <= flash_size;
        msg_counter   <= (tx_valid) ? msg_counter - 6'd1 : msg_counter;
        flash_size    <= flash_size;
        flash_addr    <= flash_addr;
      end
      RCV_SIZE: begin
        size_counter  <= (rx_valid) ? size_counter - 32'd1 : size_counter;
        flash_counter <= flash_size;
        msg_counter   <= ACK_MSG_SIZE - 6'd1;
        flash_size    <= (rx_valid) ? {flash_size[2:0], rx_data} : flash_size;
        flash_addr    <= flash_addr;
      end
      SIZE_ACK: begin
        size_counter  <= 32'd4;
        flash_counter <= flash_size;
        msg_counter   <= (tx_valid) ? msg_counter - 6'd1 : msg_counter;
        flash_size    <= flash_size;
        flash_addr    <= flash_addr;
      end
      FLASH: begin
        size_counter  <= 32'd4;
        flash_counter <= (rx_valid) ? flash_counter - 32'd1 : flash_counter;
        msg_counter   <= FLASH_MSG_SIZE - 6'd1;
        flash_size    <= flash_size;
        flash_addr    <= flash_addr;
      end
      FLASH_ACK: begin
        size_counter  <= 32'd4;
        flash_counter <= flash_size;
        msg_counter   <= (tx_valid) ? msg_counter - 6'd1 : msg_counter;
        flash_size    <= flash_size;
        flash_addr    <= flash_addr;
      end
      WAIT_TX_DONE: begin
        size_counter  <= 32'd4;
        flash_counter <= flash_size;
        msg_counter   <= msg_counter;
        flash_size    <= flash_size;
        flash_addr    <= flash_addr;
      end
    endcase
  end
end

/////////////////////////////////////////////////////////////////
// PACKING BYTES into 32-bit words (explicit little-endian)
/////////////////////////////////////////////////////////////////
logic [1:0] pack_idx_instr;
logic [1:0] pack_idx_data;

always_ff @(posedge clk_i) begin
  if (rst_i) begin
    instr_addr_o         <= 0;
    instr_wdata_o        <= 32'd0;
    instr_write_enable_o <= 1'b0;
    data_addr_o          <= 0;
    data_wdata_o         <= 32'd0;
    data_write_enable_o  <= 1'b0;
    pack_idx_instr       <= 2'd0;
    pack_idx_data        <= 2'd0;
  end else begin
    // default
    instr_write_enable_o <= 1'b0;
    data_write_enable_o  <= 1'b0;

    if (state == FLASH && rx_valid) begin
      if (flash_addr < 1024) begin
        // pack little-endian into instr_wdata_o
        case (pack_idx_instr)
          2'd0: instr_wdata_o[7:0]   <= rx_data;
          2'd1: instr_wdata_o[15:8]  <= rx_data;
          2'd2: instr_wdata_o[23:16] <= rx_data;
          2'd3: instr_wdata_o[31:24] <= rx_data;
        endcase

        // set address similarly to previous design (preserve original scheme)
        instr_addr_o <= flash_addr + flash_counter - 1;

        $display("[%0t] BLUSTER: RX->INSTR PACK idx=%0d data=0x%02h addr=0x%08h",
                 $time, pack_idx_instr, rx_data, instr_addr_o);

        // when original design expected to assert write-enable, keep that behavior:
        // (the original code asserted when (flash_counter[1:0] == 2'b01))
        if (flash_counter[1:0] == 2'b01 && pack_idx_instr == 2'd3) begin
          instr_write_enable_o <= 1'b1;
          $display("[%0t] BLUSTER: INSTR WRITE addr=0x%08h data=0x%08h",
                   $time, instr_addr_o, instr_wdata_o);
        end

        // increment pack index
        pack_idx_instr <= pack_idx_instr + 2'd1;
        if (pack_idx_instr == 2'd3) pack_idx_instr <= 2'd0;
      end else begin
        // data memory packing
        case (pack_idx_data)
          2'd0: data_wdata_o[7:0]   <= rx_data;
          2'd1: data_wdata_o[15:8]  <= rx_data;
          2'd2: data_wdata_o[23:16] <= rx_data;
          2'd3: data_wdata_o[31:24] <= rx_data;
        endcase

        data_addr_o <= flash_addr + flash_counter - 1;

        $display("[%0t] BLUSTER: RX->DATA PACK idx=%0d data=0x%02h addr=0x%08h",
                 $time, pack_idx_data, rx_data, data_addr_o);

        if (flash_counter[1:0] == 2'b01 && pack_idx_data == 2'd3) begin
          data_write_enable_o <= 1'b1;
          $display("[%0t] BLUSTER: DATA WRITE addr=0x%08h data=0x%08h",
                   $time, data_addr_o, data_wdata_o);
        end

        pack_idx_data <= pack_idx_data + 2'd1;
        if (pack_idx_data == 2'd3) pack_idx_data <= 2'd0;
      end
    end else begin
      // when not receiving in FLASH, keep pack indices at 0 so next word starts fresh
      pack_idx_instr <= 2'd0;
      pack_idx_data  <= 2'd0;
    end
  end
end

assign tx_valid = !tx_busy && (state == INIT_MSG || state == SIZE_ACK || state == FLASH_ACK);

assign tx_data = (state == INIT_MSG)  ? init_msg  [msg_counter] :
                 (state == SIZE_ACK)  ? flash_size[msg_counter] :
                 (state == FLASH_ACK) ? flash_msg [msg_counter] : 8'b0;

/////////////////////////////////////////////////////////////////
// release delay counter and prog_done indicator
/////////////////////////////////////////////////////////////////
logic [31:0] release_cnt;
always_ff @(posedge clk_i) begin
  if (rst_i) begin
    release_cnt <= 0;
    prog_done_o <= 1'b0;
  end else begin
    // if programming is active and we've reached FINISH, start release delay (once)
    if (program_enable_i && state == FINISH && release_cnt == 0)
      release_cnt <= RELEASE_DELAY;
    else if (release_cnt != 0)
      release_cnt <= release_cnt - 1;

    // prog_done_o becomes active when programming is enabled, we're in FINISH state, 
    // and the release delay has counted down to zero
    prog_done_o <= (program_enable_i && state == FINISH && release_cnt == 0);
    
  end
end

// core_reset_o: bluster asserts reset only when program_enable_i==1 and
// either still in flash sequence (state != FINISH) or release_cnt > 0.
assign core_reset_o = program_enable_i ? ((state != FINISH) || (release_cnt != 0)) : 1'b0;

endmodule

