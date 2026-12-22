cd [file dirname [file dirname [file normalize [info script]]]]
if {![file exists work]} { vlib work }
vlog rtl/common/*.v rtl/memory/*.v tb/memory/*.v
vsim -voptargs=+acc work.tb_memory_unit
add wave -radix hex /tb_memory_unit/*
add wave -radix hex /tb_memory_unit/dut/*
run -all
wave zoom full
