cd [file dirname [file dirname [file normalize [info script]]]]
if {![file exists work]} { vlib work }
vlog rtl/common/*.v rtl/alu/*.v tb/alu/*.v
vsim -voptargs=+acc work.alu_tb
add wave -radix hex /alu_tb/*
run -all
wave zoom full
