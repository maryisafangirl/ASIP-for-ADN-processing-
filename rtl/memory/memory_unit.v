module memory_unit #(
    parameter w = 16, //cati biti are un cuvant
    parameter aw = 10, //cati biti are adresa
    parameter INIT = "prog.hex" //fisierul cu programul
) (
    input clk, rst,

    //comenzi de la unitatea de control
    input we, //1 = scrie DR in memorie, la adresa din AR
    input ld_ar, //1 = incarca AR
    input ld_dr, //1 = incarca DR
    input [1:0] ar_sel, //de unde vine adresa: 0 = PC, 1 = imm, 2 = SP, 3 = 0
    input [2:0] dr_sel, //ce intra in DR: 0 = memorie, 1 = X, 2 = Y, 3 = AC, 4 = PC, 5..7 = 0

    //valori din restul procesorului
    input [w-1:0] pc,
    input [aw-1:0] imm, //adresa scrisa in instructiune
    input [w-1:0] sp,
    input [w-1:0] x, y,
    input [w-1:0] ac,

    //iesiri
    output [w-1:0] dr, //continutul lui DR
    output [w-1:0] ar //continutul lui AR (ca sa se vada in simulare)
);

    wire [w-1:0] imm_ext = {{(w-aw){1'b0}}, imm}; //imm extins cu zerouri pana la w biti
    wire [w-1:0] din_memorie; //ce iese din memorie

    //selectia adresei (ARsel) din mux-uri 2:1
    //ar_sel[0] alege in fiecare pereche, ar_sel[1] alege perechea
    wire [w-1:0] ar_m0, ar_m1, adresa_noua;

    mux2_1 #(.w(w)) ar_mux0(.i0(pc), .i1(imm_ext), .sel(ar_sel[0]), .out(ar_m0)); //00 -> PC, 01 -> imm
    mux2_1 #(.w(w)) ar_mux1(.i0(sp), .i1({w{1'b0}}), .sel(ar_sel[0]), .out(ar_m1)); //10 -> SP, 11 -> 0
    mux2_1 #(.w(w)) ar_mux2(.i0(ar_m0), .i1(ar_m1), .sel(ar_sel[1]), .out(adresa_noua));

    //selectia datelor pentru DR (DRsel) din mux-uri 2:1
    wire [w-1:0] dr_m0, dr_m1, dr_m2, dr_m3, data_noua;

    mux2_1 #(.w(w)) dr_mux0(.i0(din_memorie), .i1(x), .sel(dr_sel[0]), .out(dr_m0)); //000 -> memorie, 001 -> X
    mux2_1 #(.w(w)) dr_mux1(.i0(y), .i1(ac), .sel(dr_sel[0]), .out(dr_m1)); //010 -> Y, 011 -> AC
    mux2_1 #(.w(w)) dr_mux2(.i0(dr_m0), .i1(dr_m1), .sel(dr_sel[1]), .out(dr_m2)); //alege perechea cand dr_sel[2] = 0
    //cand dr_sel[2] = 1: doar 100 da PC, restul (101, 110, 111) dau 0
    mux2_1 #(.w(w)) dr_mux3(.i0(pc), .i1({w{1'b0}}), .sel(|dr_sel[1:0]), .out(dr_m3));
    mux2_1 #(.w(w)) dr_mux4(.i0(dr_m2), .i1(dr_m3), .sel(dr_sel[2]), .out(data_noua));

    //registrul de adresa
    register #(.w(w)) reg_ar(.clk(clk), .load(ld_ar), .rst(rst), .d(adresa_noua), .q(ar));

    //registrul de date
    register #(.w(w)) reg_dr(.clk(clk), .load(ld_dr), .rst(rst), .d(data_noua), .q(dr));

    //memoria: adresa = bitii de jos ai lui AR; se scrie mereu ce e in DR
    ram #(.w(w), .aw(aw), .INIT(INIT)) mem_inst(.clk(clk), 
                                                .we(we), 
                                                .addr(ar[aw-1:0]), 
                                                .din(dr), 
                                                .dout(din_memorie));

endmodule
