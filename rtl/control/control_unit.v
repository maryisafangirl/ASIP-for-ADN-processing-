//unitatea de control microprogramata
//microinstructiunea are 20 de biti: IDX | CS | ALU | B | BA/CF
//daca CS[3] = 0 campul de jos e CF (comenzi), daca CS[3] = 1 e BA (adresa de salt)
//tabelele cu toate codurile sunt in docs/unitate_control.md
module control_unit #(
    parameter UCODE = "microcode/microprogram.hex",
    parameter MAP = "microcode/map.hex"
) (
    input clk, rst,
    input [5:0] opcode, //din DR, instructiunea abia citita
    input r, //IR[9]: 0 = X, 1 = Y
    input ready, div_zero, //de la ALU
    input z, n, c, o, //flag-urile

    //memorie
    output ar_ld,
    output idx, //adresa = imm + X
    output [1:0] ar_sel,
    output dr_ld,
    output [2:0] dr_sel,
    output mem_wr,

    //alu
    output alu_en, //0 = NOP
    output [1:0] b_sel,

    //registre
    output ir_ld, x_ld, y_ld,
    output input_sel, //0 = DR, 1 = AC
    output ac_ld,
    output res_sel, //0 = ALU, 1 = ASIP
    output flag_wr,
    output pc_inr, pc_ld,
    output pc_sel, //0 = adresa din IR, 1 = DR (la RET)
    output sp_inc, sp_dec,

    output halted,
    output [5:0] car
);

    wire [19:0] mi; //microinstructiunea curenta
    wire [5:0] map_addr; //unde incepe rutina instructiunii

    //cele doua ROM-uri, facute din ram-ul nostru cu we = 0
    ram #(.w(20), .aw(6), .INIT(UCODE)) rom_ucode(.clk(clk),
                                                  .we(1'b0),
                                                  .addr(car),
                                                  .din(20'b0),
                                                  .dout(mi));

    ram #(.w(6), .aw(6), .INIT(MAP)) rom_map(.clk(clk),
                                             .we(1'b0),
                                             .addr(opcode),
                                             .din(6'b0),
                                             .dout(map_addr));

    //impartim microinstructiunea pe campuri
    wire [3:0] cs = mi[18:15];
    wire [1:0] f_b = mi[13:12];
    wire [5:0] ba = mi[5:0];

    //comenzile din CF conteaza doar cand nu e salt, altfel le punem pe 0
    wire cf = ~cs[3];
    wire [1:0] f_ar = mi[11:10] & {2{cf}};
    wire [2:0] f_dr = mi[9:7] & {3{cf}};
    wire [2:0] f_dest = mi[6:4] & {3{cf}};
    wire [1:0] f_pc = mi[3:2] & {2{cf}};
    wire [1:0] f_sp = mi[1:0] & {2{cf}};

    //AR: 01 PC, 10 IMM, 11 SP -> ARSel e codul minus 1
    assign ar_ld = f_ar[1] | f_ar[0];
    assign idx = mi[19] & cf;
    rca #(.w(2)) dec_ar(.a(f_ar), .b(2'b11), .cin(1'b0), .sum(ar_sel), .cout());

    //DR: 001 X, 010 Y, 011 AC, 100 PC, 101 MEM -> DRSel e codul minus 1
    //110 = scriere in memorie, 111 = R (X sau Y dupa r)
    wire dr_scrie = f_dr[2] & f_dr[1] & ~f_dr[0];
    wire dr_r = f_dr[2] & f_dr[1] & f_dr[0];
    assign mem_wr = dr_scrie;
    assign dr_ld = (f_dr[2] | f_dr[1] | f_dr[0]) & ~dr_scrie;

    wire [2:0] dr_cod_m1;
    rca #(.w(3)) dec_dr(.a(f_dr), .b(3'b111), .cin(1'b0), .sum(dr_cod_m1), .cout());
    mux2_1 #(.w(3)) mux_dr_r(.i0(dr_cod_m1), .i1({2'b00, r}), .sel(dr_r), .out(dr_sel));

    //ALU si B: 00 R, 01 IMM, 10 X, 11 Y
    assign alu_en = mi[14];
    assign b_sel[1] = ~f_b[1] & f_b[0];
    assign b_sel[0] = (~f_b[1] & ~f_b[0] & r) | (f_b[1] & f_b[0]);

    //DEST: 001 IR, 010 R<-DR, 011 R<-AC, 100 AC+flag, 101 doar flag, 110 AC<-ASIP
    wire d_ir   = ~f_dest[2] & ~f_dest[1] &  f_dest[0];
    wire d_r_dr = ~f_dest[2] &  f_dest[1] & ~f_dest[0];
    wire d_r_ac = ~f_dest[2] &  f_dest[1] &  f_dest[0];
    wire d_ac   =  f_dest[2] & ~f_dest[1] & ~f_dest[0];
    wire d_flag =  f_dest[2] & ~f_dest[1] &  f_dest[0];
    wire d_asip =  f_dest[2] &  f_dest[1] & ~f_dest[0];

    wire r_ld = d_r_dr | d_r_ac;
    assign ir_ld = d_ir;
    assign x_ld = r_ld & ~r; //r alege care registru se scrie
    assign y_ld = r_ld & r;
    assign input_sel = d_r_ac;
    assign ac_ld = d_ac | d_asip;
    assign res_sel = d_asip;
    assign flag_wr = d_ac | d_flag | d_asip;

    //PC: 01 +1, 10 salt, 11 din DR;  SP: 01 +1, 10 -1
    assign pc_inr = ~f_pc[1] & f_pc[0];
    assign pc_ld = f_pc[1];
    assign pc_sel = f_pc[0];
    assign sp_inc = ~f_sp[1] & f_sp[0];
    assign sp_dec = f_sp[1] & ~f_sp[0];

    //urmatoarea adresa
    wire [5:0] car_inc;
    rca #(.w(6)) inc_car(.a(car), .b(6'd0), .cin(1'b1), .sum(car_inc), .cout());

    //cand e CF: 00 CAR+1, 01 mapare, 10 FETCH (0), 11 HALT (ramane pe loc)
    wire [5:0] cf_m0, cf_m1, cf_next;
    mux2_1 #(.w(6)) mux_cf0(.i0(car_inc), .i1(map_addr), .sel(cs[0]), .out(cf_m0));
    mux2_1 #(.w(6)) mux_cf1(.i0(6'd0), .i1(car), .sel(cs[0]), .out(cf_m1));
    mux2_1 #(.w(6)) mux_cf2(.i0(cf_m0), .i1(cf_m1), .sel(cs[1]), .out(cf_next));

    //cand e BA alegem conditia: mereu, !ready, div0, Z, N, C, O
    wire c_m0, c_m1, c_m2, c_m3, c_m4, c_m5, cond_ok;
    mux2_1 #(.w(1)) mux_c0(.i0(1'b1), .i1(~ready), .sel(cs[0]), .out(c_m0));
    mux2_1 #(.w(1)) mux_c1(.i0(div_zero), .i1(z), .sel(cs[0]), .out(c_m1));
    mux2_1 #(.w(1)) mux_c2(.i0(n), .i1(c), .sel(cs[0]), .out(c_m2));
    mux2_1 #(.w(1)) mux_c3(.i0(o), .i1(1'b0), .sel(cs[0]), .out(c_m3));
    mux2_1 #(.w(1)) mux_c4(.i0(c_m0), .i1(c_m1), .sel(cs[1]), .out(c_m4));
    mux2_1 #(.w(1)) mux_c5(.i0(c_m2), .i1(c_m3), .sel(cs[1]), .out(c_m5));
    mux2_1 #(.w(1)) mux_c6(.i0(c_m4), .i1(c_m5), .sel(cs[2]), .out(cond_ok));

    //sarim la BA doar daca conditia e adevarata
    wire [5:0] ba_next;
    mux2_1 #(.w(6)) mux_ba(.i0(car_inc), .i1(ba), .sel(cond_ok), .out(ba_next));

    wire [5:0] car_next;
    mux2_1 #(.w(6)) mux_next(.i0(cf_next), .i1(ba_next), .sel(cs[3]), .out(car_next));

    //CAR se incarca in fiecare ciclu, la reset incepe de la FETCH
    register #(.w(6)) reg_car(.clk(clk), .load(1'b1), .rst(rst), .d(car_next), .q(car));

    assign halted = ~cs[3] & ~cs[2] & cs[1] & cs[0]; //CS = 0011

endmodule
