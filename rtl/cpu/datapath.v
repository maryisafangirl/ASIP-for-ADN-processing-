//calea de date a procesorului, dupa schema noastra
//instructiunea: opcode[15:10] | r[9] | imm[8:0]   sau   opcode | adresa[9:0] la salturi
module datapath #(
    parameter PROG = "prog.hex"
) (
    input clk, rst,

    //semnalele de la unitatea de control
    input ar_ld, dr_ld, mem_wr,
    input idx,
    input [1:0] ar_sel,
    input [2:0] dr_sel,
    input alu_en,
    input [1:0] b_sel,
    input ir_ld, x_ld, y_ld, input_sel,
    input ac_ld, res_sel, flag_wr,
    input pc_inr, pc_ld, pc_sel,
    input sp_inc, sp_dec,

    //de la unitatea ASIP (deocamdata legate la 0)
    input [15:0] asip_rez,
    input asip_z, asip_n,

    //spre unitatea de control
    output [5:0] opcode,
    output r,
    output ready, div_zero,
    output z, n, c, o,

    //le scoatem afara ca sa le vedem in simulare
    output [15:0] pc, sp, ir, x, y, ac, dr,
    output [9:0] ar
);

    assign opcode = dr[15:10];
    assign r = ir[9];

    //IR
    register #(.w(16)) reg_ir(.clk(clk), .load(ir_ld), .rst(rst), .d(dr), .q(ir));

    //imediatul pentru ALU, extins cu semn
    wire [15:0] imm_ext;
    sign_extend #(.win(9), .wout(16)) ext_imm(.in(ir[8:0]), .out(imm_ext));

    //adresa pentru memorie: imm, sau imm + X la LOADX / STOREX
    wire [9:0] adr_mem;
    rca #(.w(10)) add_idx(.a({1'b0, ir[8:0]}), .b(x[9:0] & {10{idx}}), .cin(1'b0), .sum(adr_mem), .cout());

    wire [15:0] adr_salt = {6'b0, ir[9:0]}; //adresa la salturi

    //X si Y iau valoarea din DR sau din AC (inputSel)
    wire [15:0] xy_in;
    mux2_1 #(.w(16)) mux_input(.i0(dr), .i1(ac), .sel(input_sel), .out(xy_in));
    register #(.w(16)) reg_x(.clk(clk), .load(x_ld), .rst(rst), .d(xy_in), .q(x));
    register #(.w(16)) reg_y(.clk(clk), .load(y_ld), .rst(rst), .d(xy_in), .q(y));

    //BSel: 0 X, 1 Y, 2 imm
    wire [15:0] b_m0, b_alu;
    mux2_1 #(.w(16)) mux_b0(.i0(x), .i1(y), .sel(b_sel[0]), .out(b_m0));
    mux2_1 #(.w(16)) mux_b1(.i0(b_m0), .i1(imm_ext), .sel(b_sel[1]), .out(b_alu));

    wire [4:0] alu_op = ir[14:10] & {5{alu_en}}; //daca alu_en = 0 e NOP

    wire [15:0] alu_rez;
    wire alu_z, alu_n, alu_c, alu_o;
    alu alu_inst(.clk(clk),
                 .rst(rst),
                 .op(alu_op),
                 .a(ac),
                 .b(b_alu),
                 .rez(alu_rez),
                 .z(alu_z),
                 .n(alu_n),
                 .c(alu_c),
                 .o(alu_o),
                 .ready(ready),
                 .div_zero_err(div_zero));

    //ResSel: rezultatul vine din ALU sau din ASIP
    wire [15:0] rez;
    mux2_1 #(.w(16)) mux_res(.i0(alu_rez), .i1(asip_rez), .sel(res_sel), .out(rez));
    register #(.w(16)) reg_ac(.clk(clk), .load(ac_ld), .rst(rst), .d(rez), .q(ac));

    //flag-urile ZNCO se scriu doar la flag_wr (ASIP da doar Z si N)
    wire [3:0] flag_in, flags;
    mux2_1 #(.w(4)) mux_flag(.i0({alu_z, alu_n, alu_c, alu_o}), .i1({asip_z, asip_n, 2'b00}), .sel(res_sel), .out(flag_in));
    register #(.w(4)) reg_flag(.clk(clk), .load(flag_wr), .rst(rst), .d(flag_in), .q(flags));
    assign z = flags[3];
    assign n = flags[2];
    assign c = flags[1];
    assign o = flags[0];

    //PC: PC + 1, sau salt (adresa din IR sau din DR la RET)
    wire [15:0] pc_inc, pc_salt, pc_in;
    rca #(.w(16)) inc_pc(.a(pc), .b(16'd0), .cin(1'b1), .sum(pc_inc), .cout());
    mux2_1 #(.w(16)) mux_pcsel(.i0(adr_salt), .i1(dr), .sel(pc_sel), .out(pc_salt));
    mux2_1 #(.w(16)) mux_pc(.i0(pc_inc), .i1(pc_salt), .sel(pc_ld), .out(pc_in));
    register #(.w(16)) reg_pc(.clk(clk), .load(pc_inr | pc_ld), .rst(rst), .d(pc_in), .q(pc));

    //SP: +1 sau -1, stiva incepe de la 0x3FF si creste in jos
    wire [15:0] sp_pas, sp_in;
    mux2_1 #(.w(16)) mux_sp(.i0(16'h0001), .i1(16'hFFFF), .sel(sp_dec), .out(sp_pas));
    rca #(.w(16)) add_sp(.a(sp), .b(sp_pas), .cin(1'b0), .sum(sp_in), .cout());
    register #(.w(16), .RST(16'h03FF)) reg_sp(.clk(clk), .load(sp_inc | sp_dec), .rst(rst), .d(sp_in), .q(sp));

    //memoria
    memory_unit #(.INIT(PROG)) mem_unit(.clk(clk),
                                        .rst(rst),
                                        .ar_ld(ar_ld),
                                        .ar_sel(ar_sel),
                                        .dr_ld(dr_ld),
                                        .dr_sel(dr_sel),
                                        .mem_wr(mem_wr),
                                        .pc(pc),
                                        .sp(sp),
                                        .x(x),
                                        .y(y),
                                        .ac(ac),
                                        .imm(adr_mem),
                                        .dr(dr),
                                        .ar(ar));

endmodule
