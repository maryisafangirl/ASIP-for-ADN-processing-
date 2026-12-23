# ruleaza toate programele de test si afiseaza doar rezultatele
cd [file dirname [file dirname [file normalize [info script]]]]
if {![file exists work]} { vlib work }
vlog rtl/common/*.v rtl/alu/*.v rtl/memory/*.v rtl/control/*.v rtl/cpu/*.v tb/cpu/tb_cpu.v
set dir tb/cpu/programs
# programul si microrutina in care trebuie sa se opreasca (14 HLT, 13 ERR)
foreach {prog stop} {p1_alu 14 p2_bucle 14 p3_proceduri 14 p4_flaguri 14 p5_div0 13 p6_vectori 14} {
    exec python3 scripts/asm.py $dir/$prog.asm $dir/$prog.hex
    vsim -c work.tb_cpu -gPROG=$dir/$prog.hex -gEXP=$dir/$prog.exp -gSTOP=$stop
    run -all
    quit -sim
}
