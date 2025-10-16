package riscv_pkg;

  import alu_opcodes_pkg::*;
  import csr_pkg::*;

  //=== ОПКОДЫ ИНСТРУКЦИЙ RISC-V ===
  
  // Основные опкоды инструкций
  localparam LOAD_OPCODE     = 5'b00_000;  // Загрузка из памяти
  localparam MISC_MEM_OPCODE = 5'b00_011;  // Операции с памятью (fence)
  localparam OP_IMM_OPCODE   = 5'b00_100;  // Операции с непосредственным операндом
  localparam AUIPC_OPCODE    = 5'b00_101;  // Add Upper Immediate to PC
  localparam STORE_OPCODE    = 5'b01_000;  // Запись в память
  localparam OP_OPCODE       = 5'b01_100;  // Регистровые операции
  localparam LUI_OPCODE      = 5'b01_101;  // Load Upper Immediate
  localparam BRANCH_OPCODE   = 5'b11_000;  // Условные переходы
  localparam JALR_OPCODE     = 5'b11_001;  // Jump and Link Register
  localparam JAL_OPCODE      = 5'b11_011;  // Jump and Link
  localparam SYSTEM_OPCODE   = 5'b11_100;  // Системные инструкции

  //=== ТИПЫ ОПЕРАЦИЙ С ПАМЯТЬЮ ===
  
  localparam LDST_B          = 3'b000;  // Загрузка/запись байта со знаком
  localparam LDST_H          = 3'b001;  // Загрузка/запись полуслова со знаком
  localparam LDST_W          = 3'b010;  // Загрузка/запись слова
  localparam LDST_BU         = 3'b100;  // Загрузка/запись байта без знака
  localparam LDST_HU         = 3'b101;  // Загрузка/запись полуслова без знака

  //=== ВЫБОР ОПЕРАНДА A ДЛЯ АЛУ ===
  
  localparam OP_A_RS1        = 2'b00;   // Операнд из регистра rs1
  localparam OP_A_CURR_PC    = 2'b01;   // Текущее значение PC
  localparam OP_A_ZERO       = 2'b10;   // Нулевое значение

  //=== ВЫБОР ОПЕРАНДА B ДЛЯ АЛУ ===
  
  localparam OP_B_RS2        = 3'b000;  // Операнд из регистра rs2
  localparam OP_B_IMM_I      = 3'b001;  // Непосредственный операнд I-type
  localparam OP_B_IMM_U      = 3'b010;  // Непосредственный операнд U-type
  localparam OP_B_IMM_S      = 3'b011;  // Непосредственный операнд S-type
  localparam OP_B_INCR       = 3'b100;  // Инкремент для вычисления следующего PC

  //=== ИСТОЧНИКИ ДАННЫХ ДЛЯ ЗАПИСИ В РЕГИСТРЫ ===
  
  localparam WB_EX_RESULT    = 2'd0;    // Результат выполнения АЛУ
  localparam WB_LSU_DATA     = 2'd1;    // Данные из блока загрузки/записи
  localparam WB_CSR_DATA     = 2'd2;    // Данные из регистров контроля и состояния

  //=== ОПЕРАЦИИ АЛУ ===
  
  localparam ALU_OP_WIDTH = 5;  // Ширина кода операции АЛУ

  // Арифметические операции
  localparam ALU_ADD  = 5'b00000;  // Сложение
  localparam ALU_SUB  = 5'b01000;  // Вычитание

  // Логические операции
  localparam ALU_XOR  = 5'b00100;  // Исключающее ИЛИ
  localparam ALU_OR   = 5'b00110;  // Логическое ИЛИ
  localparam ALU_AND  = 5'b00111;  // Логическое И

  // Операции сдвига
  localparam ALU_SRA  = 5'b01101;  // Арифметический сдвиг вправо
  localparam ALU_SRL  = 5'b00101;  // Логический сдвиг вправо
  localparam ALU_SLL  = 5'b00001;  // Логический сдвиг влево

  // Операции сравнения
  localparam ALU_LTS  = 5'b11100;  // Меньше (со знаком)
  localparam ALU_LTU  = 5'b11110;  // Меньше (без знака)
  localparam ALU_GES  = 5'b11101;  // Больше или равно (со знаком)
  localparam ALU_GEU  = 5'b11111;  // Больше или равно (без знака)
  localparam ALU_EQ   = 5'b11000;  // Равно
  localparam ALU_NE   = 5'b11001;  // Не равно

  // Операции установки при условии
  localparam ALU_SLTS = 5'b00010;  // Установить если меньше (со знаком)
  localparam ALU_SLTU = 5'b00011;  // Установить если меньше (без знака)

  //=== ОПЕРАЦИИ С РЕГИСТРАМИ КОНТРОЛЯ И СОСТОЯНИЯ (CSR) ===
  
  localparam CSR_RW          = 3'b001;  // Чтение-запись
  localparam CSR_RS          = 3'b010;  // Чтение-установка
  localparam CSR_RC          = 3'b011;  // Чтение-очистка
  localparam CSR_RWI         = 3'b101;  // Чтение-запись (непосредственное)
  localparam CSR_RSI         = 3'b110;  // Чтение-установка (непосредственное)
  localparam CSR_RCI         = 3'b111;  // Чтение-очистка (непосредственное)

  //=== АДРЕСА РЕГИСТРОВ CSR ===
  
  localparam MIE_ADDR        = 12'h304;  // Machine Interrupt Enable
  localparam MTVEC_ADDR      = 12'h305;  // Machine Trap Vector Base Address
  localparam MSCRATCH_ADDR   = 12'h340;  // Machine Scratch Register
  localparam MEPC_ADDR       = 12'h341;  // Machine Exception Program Counter
  localparam MCAUSE_ADDR     = 12'h342;  // Machine Cause Register

endpackage