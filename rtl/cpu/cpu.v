//procesorul: unitatea de control + calea de date
module cpu #(
    parameter PROG = "prog.hex",
    parameter UCODE = "microcode/microprogram.hex",
    parameter MAP = "microcode/map.hex"
) (
    input clk, rst,
    output halted,
    output [15:0] pc, ac
);

    wire ar_ld, idx, dr_ld, mem_wr, alu_en;
    wire [1:0] ar_sel, b_sel;
    wire [2:0] dr_sel;
    wire ir_ld, x_ld, y_ld, input_sel, ac_ld, res_sel, flag_wr;
    wire pc_inr, pc_ld, pc_sel, sp_inc, sp_dec;
    wire [5:0] opcode;
    wire r, ready, div_zero, z, n, c, o;

    control_unit #(.UCODE(UCODE), .MAP(MAP)) cu(
        .clk(clk), .rst(rst),
        .opcode(opcode), .r(r), .ready(ready), .div_zero(div_zero),
        .z(z), .n(n), .c(c), .o(o),
        .ar_ld(ar_ld), .idx(idx), .ar_sel(ar_sel), .dr_ld(dr_ld), .dr_sel(dr_sel), .mem_wr(mem_wr),
        .alu_en(alu_en), .b_sel(b_sel),
        .ir_ld(ir_ld), .x_ld(x_ld), .y_ld(y_ld), .input_sel(input_sel),
        .ac_ld(ac_ld), .res_sel(res_sel), .flag_wr(flag_wr),
        .pc_inr(pc_inr), .pc_ld(pc_ld), .pc_sel(pc_sel),
        .sp_inc(sp_inc), .sp_dec(sp_dec),
        .halted(halted), .car()
    );

    datapath #(.PROG(PROG)) dp(
        .clk(clk), .rst(rst),
        .ar_ld(ar_ld), .idx(idx), .dr_ld(dr_ld), .mem_wr(mem_wr), .ar_sel(ar_sel), .dr_sel(dr_sel),
        .alu_en(alu_en), .b_sel(b_sel),
        .ir_ld(ir_ld), .x_ld(x_ld), .y_ld(y_ld), .input_sel(input_sel),
        .ac_ld(ac_ld), .res_sel(res_sel), .flag_wr(flag_wr),
        .pc_inr(pc_inr), .pc_ld(pc_ld), .pc_sel(pc_sel),
        .sp_inc(sp_inc), .sp_dec(sp_dec),
        .asip_rez(16'd0), .asip_z(1'b0), .asip_n(1'b0), //ASIP vine mai tarziu
        .opcode(opcode), .r(r), .ready(ready), .div_zero(div_zero),
        .z(z), .n(n), .c(c), .o(o),
        .pc(pc), .sp(), .ir(), .x(), .y(), .ac(ac), .dr(), .ar()
    );

endmodule
