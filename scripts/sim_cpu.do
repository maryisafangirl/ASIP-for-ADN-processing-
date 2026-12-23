# ruleaza un program pe procesor, cu urmarire si forme de unda
#   do scripts/sim_cpu.do                      -> tb/cpu/programs/p1_alu.asm
#   do scripts/sim_cpu.do programul_meu        -> tb/cpu/programs/programul_meu.asm
# daca exista si programul_meu.exp, memoria se verifica cu valorile din el
cd [file dirname [file dirname [file normalize [info script]]]]
if {$argc >= 1} { set prog $1 } else { set prog p1_alu }
set dir tb/cpu/programs

# asamblare: .asm -> .hex
if {[catch {exec python3 scripts/asm.py $dir/$prog.asm $dir/$prog.hex} msg]} {
    echo $msg
    return
}
if {[file exists $dir/$prog.exp]} { set exp $dir/$prog.exp } else { set exp {""} }

if {![file exists work]} { vlib work }
vlog rtl/common/*.v rtl/alu/*.v rtl/memory/*.v rtl/control/*.v rtl/cpu/*.v tb/cpu/tb_cpu.v
vsim -voptargs=+acc work.tb_cpu -gPROG=$dir/$prog.hex -gEXP=$exp +trace

add wave -divider control
add wave -radix unsigned /tb_cpu/dut/cu/car
add wave -radix hex /tb_cpu/dut/cu/mi
add wave /tb_cpu/dut/cu/halted
add wave -divider registre
add wave -radix hex /tb_cpu/dut/dp/pc /tb_cpu/dut/dp/ir /tb_cpu/dut/dp/ac /tb_cpu/dut/dp/x /tb_cpu/dut/dp/y /tb_cpu/dut/dp/sp
add wave /tb_cpu/dut/dp/z /tb_cpu/dut/dp/n /tb_cpu/dut/dp/c /tb_cpu/dut/dp/o
add wave -divider memorie
add wave -radix hex /tb_cpu/dut/dp/ar /tb_cpu/dut/dp/dr
add wave /tb_cpu/dut/cu/mem_wr
run -all
wave zoom full
