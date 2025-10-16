`timescale 1ns/1ps
module hex_digits #(
  parameter bit REVERSE_BITS = 1'b1,   // 1 = биты выходных сигналов реверсируются для соответствия разводке платы
  parameter bit COMMON_ANODE  = 1'b0    // 0 = активный низкий уровень сегментов, 1 = активный высокий (общий анод)
)(
  input  logic       clk_i,
  input  logic       rst_i,           // сброс активный высокий уровень
  input  logic [3:0] hex0_i,
  input  logic [3:0] hex1_i,
  input  logic [3:0] hex2_i,
  input  logic [3:0] hex3_i,
  input  logic [3:0] hex4_i,
  input  logic [3:0] hex5_i,
  input  logic [3:0] hex6_i,
  input  logic [3:0] hex7_i,
  input  logic [7:0] bitmask_i,

  output logic [6:0] hex_led_o,
  output logic [7:0] hex_sel_o
);

  // Параметры ШИМ и обновления индикаторов
  localparam integer PWM_MAX = 1000; 

  // Внутренние сигналы
  logic [9:0] pwm_cnt;
  logic [2:0] sel;        
  logic [6:0] segs_internal;
  logic [7:0] an;

  // Объединение битовой маски и полубайта в 5-битное значение
  logic [4:0] val [7:0];
  assign val[0] = {bitmask_i[0], hex0_i};
  assign val[1] = {bitmask_i[1], hex1_i};
  assign val[2] = {bitmask_i[2], hex2_i};
  assign val[3] = {bitmask_i[3], hex3_i};
  assign val[4] = {bitmask_i[4], hex4_i};
  assign val[5] = {bitmask_i[5], hex5_i};
  assign val[6] = {bitmask_i[6], hex6_i};
  assign val[7] = {bitmask_i[7], hex7_i};

  // Счетчик ШИМ и селектор активного индикатора
  always_ff @(posedge clk_i or posedge rst_i) begin
    if (rst_i) begin
      pwm_cnt <= 0;
      sel <= 3'd0;
    end else begin
      if (pwm_cnt < PWM_MAX - 1) begin
        pwm_cnt <= pwm_cnt + 1;
      end else begin
        pwm_cnt <= 0;
        sel <= sel + 1;  // циклическое переключение между индикаторами
      end
    end
  end

  // Формирование сигналов выбора индикатора (активный низкий уровень)
  always_comb begin
    an = 8'hFF;
    an[sel] = 1'b0;  
  end

  // Выбор текущего 5-битного значения для отображения
  logic [4:0] cur;
  always_comb begin
    cur = val[sel];
  end

  // Декодирование 5-битного значения в 7-сегментный код
  always_comb begin
    if (cur[4] == 1'b0) begin
      segs_internal = 7'b1111111; 
    end else begin
      unique case (cur[3:0])
        4'h0: segs_internal = 7'b0000001;  // 0
        4'h1: segs_internal = 7'b1001111;  // 1
        4'h2: segs_internal = 7'b0010010;  // 2
        4'h3: segs_internal = 7'b0000110;  // 3
        4'h4: segs_internal = 7'b1001100;  // 4
        4'h5: segs_internal = 7'b0100100;  // 5
        4'h6: segs_internal = 7'b0100000;  // 6
        4'h7: segs_internal = 7'b0001111;  // 7
        4'h8: segs_internal = 7'b0000000;  // 8
        4'h9: segs_internal = 7'b0000100;  // 9
        4'hA: segs_internal = 7'b0001000;  // A
        4'hB: segs_internal = 7'b1100000;  // B
        4'hC: segs_internal = 7'b0110001;  // C
        4'hD: segs_internal = 7'b1000010;  // D
        4'hE: segs_internal = 7'b0110000;  // E
        4'hF: segs_internal = 7'b0111000;  // F
        default: segs_internal = 7'b1111111; 
      endcase
    end
  end

  // Применение реверса битов для соответствия разводке платы
  logic [6:0] segs_out;
  generate
    if (REVERSE_BITS) begin
      always_comb begin
        segs_out = {segs_internal[0], segs_internal[1], segs_internal[2],
                    segs_internal[3], segs_internal[4], segs_internal[5],
                    segs_internal[6]};
      end
    end else begin
      always_comb begin
        segs_out = segs_internal;
      end
    end
  endgenerate

  assign hex_led_o = COMMON_ANODE ? ~segs_out : segs_out;
  assign hex_sel_o = an;      // AN активный низкий уровень как на плате

endmodule


