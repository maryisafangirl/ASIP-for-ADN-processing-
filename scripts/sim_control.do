# testeaza unitatea de control singura
cd [file dirname [file dirname [file normalize [info script]]]]
if {![file exists work]} { vlib work }
vlog rtl/common/*.v rtl/memory/ram.v rtl/control/*.v tb/control/*.v
vsim -voptargs=+acc work.tb_control_unit
add wave -radix unsigned /tb_control_unit/car
add wave -radix hex /tb_control_unit/opcode /tb_control_unit/dut/mi
add wave /tb_control_unit/*
run -all
wave zoom full
