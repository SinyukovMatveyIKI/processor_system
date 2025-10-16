transcript on
if {[file exists rtl_work]} {
	vdel -lib rtl_work -all
}
vlib rtl_work
vmap work rtl_work

vlog -sv -work work +incdir+C:/RISC-V/RISC-V_processor_git1 {C:/RISC-V/RISC-V_processor_git1/bluster.sv}
vlog -sv -work work +incdir+C:/RISC-V/RISC-V_processor_git1 {C:/RISC-V/RISC-V_processor_git1/uart_tx_working_wrapper.sv}
vlog -sv -work work +incdir+C:/RISC-V/RISC-V_processor_git1 {C:/RISC-V/RISC-V_processor_git1/uart_tx_working.sv}
vlog -sv -work work +incdir+C:/RISC-V/RISC-V_processor_git1 {C:/RISC-V/RISC-V_processor_git1/uart_tx_sb_ctrl.sv}
vlog -sv -work work +incdir+C:/RISC-V/RISC-V_processor_git1 {C:/RISC-V/RISC-V_processor_git1/uart_rx_working_wrapper.sv}
vlog -sv -work work +incdir+C:/RISC-V/RISC-V_processor_git1 {C:/RISC-V/RISC-V_processor_git1/uart_rx_working.sv}
vlog -sv -work work +incdir+C:/RISC-V/RISC-V_processor_git1 {C:/RISC-V/RISC-V_processor_git1/memory_pkg.sv}
vlog -sv -work work +incdir+C:/RISC-V/RISC-V_processor_git1 {C:/RISC-V/RISC-V_processor_git1/rf_riscv.sv}
vlog -sv -work work +incdir+C:/RISC-V/RISC-V_processor_git1 {C:/RISC-V/RISC-V_processor_git1/uart_rx_sb_ctrl.sv}
vlog -sv -work work +incdir+C:/RISC-V/RISC-V_processor_git1 {C:/RISC-V/RISC-V_processor_git1/processor_system.sv}
vlog -sv -work work +incdir+C:/RISC-V/RISC-V_processor_git1 {C:/RISC-V/RISC-V_processor_git1/processor_core.sv}
vlog -sv -work work +incdir+C:/RISC-V/RISC-V_processor_git1 {C:/RISC-V/RISC-V_processor_git1/interrupt_controller.sv}
vlog -sv -work work +incdir+C:/RISC-V/RISC-V_processor_git1 {C:/RISC-V/RISC-V_processor_git1/hex_sb_ctrl.sv}
vlog -sv -work work +incdir+C:/RISC-V/RISC-V_processor_git1 {C:/RISC-V/RISC-V_processor_git1/hex_digits.sv}
vlog -sv -work work +incdir+C:/RISC-V/RISC-V_processor_git1 {C:/RISC-V/RISC-V_processor_git1/fulladder32.sv}
vlog -sv -work work +incdir+C:/RISC-V/RISC-V_processor_git1 {C:/RISC-V/RISC-V_processor_git1/fulladder.sv}
vlog -sv -work work +incdir+C:/RISC-V/RISC-V_processor_git1 {C:/RISC-V/RISC-V_processor_git1/filenames_pkg.sv}
vlog -sv -work work +incdir+C:/RISC-V/RISC-V_processor_git1 {C:/RISC-V/RISC-V_processor_git1/csr_pkg.sv}
vlog -sv -work work +incdir+C:/RISC-V/RISC-V_processor_git1 {C:/RISC-V/RISC-V_processor_git1/alu_opcodes_pkg.sv}
vlog -sv -work work +incdir+C:/RISC-V/RISC-V_processor_git1 {C:/RISC-V/RISC-V_processor_git1/riscv_pkg.sv}
vlog -sv -work work +incdir+C:/RISC-V/RISC-V_processor_git1 {C:/RISC-V/RISC-V_processor_git1/instr_mem.sv}
vlog -sv -work work +incdir+C:/RISC-V/RISC-V_processor_git1 {C:/RISC-V/RISC-V_processor_git1/data_mem.sv}
vlog -sv -work work +incdir+C:/RISC-V/RISC-V_processor_git1 {C:/RISC-V/RISC-V_processor_git1/csr_controller.sv}
vlog -sv -work work +incdir+C:/RISC-V/RISC-V_processor_git1 {C:/RISC-V/RISC-V_processor_git1/alu.sv}
vlog -sv -work work +incdir+C:/RISC-V/RISC-V_processor_git1 {C:/RISC-V/RISC-V_processor_git1/lsu.sv}
vlog -sv -work work +incdir+C:/RISC-V/RISC-V_processor_git1 {C:/RISC-V/RISC-V_processor_git1/decoder.sv}

vlog -sv -work work +incdir+C:/RISC-V/RISC-V_processor_git1 {C:/RISC-V/RISC-V_processor_git1/tb_processor_system_diagnostic.sv}

vsim -t 1ps -L altera_ver -L lpm_ver -L sgate_ver -L altera_mf_ver -L altera_lnsim_ver -L cycloneive_ver -L rtl_work -L work -voptargs="+acc"  tb_processor_system_diagnostic

add wave *
view structure
view signals
run -all
