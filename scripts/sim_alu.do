cd [file dirname [file dirname [file normalize [info script]]]]
if {![file exists work]} { vlib work }
vlog rtl/common/*.v rtl/control/control_unit_alu.v rtl/alu/*.v tb/alu/*.v
vsim -voptargs=+acc work.top_alu_fsm_tb
add wave -radix unsigned /top_alu_fsm_tb/*
add wave -radix unsigned /top_alu_fsm_tb/dut/*
run -all
wave zoom full
