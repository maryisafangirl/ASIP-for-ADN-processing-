//memory unit: AR (10 biti), DR (16 biti) si memoria 1K x 16 (instructiuni, date, stiva)
//
//  ARSel  AR primeste        DRSel  DR primeste
//    0    PC                   0    X
//    1    imm (extins)         1    Y
//    2    SP                   2    AC
//    3    0 (nefolosit)        3    PC
//                              4    MEM[AR] (citire)
//                              5-7  0 (nefolosite)
//
//AR.LD / DR.LD incarca registrul pe frontul crescator
//MEM.WR scrie DR la adresa din AR pe frontul crescator
module memory_unit #(
    parameter w = 16, //cati biti are un cuvant
    parameter aw = 10, //cati biti are adresa (1024 de locatii)
    parameter INIT = "prog.hex" //fisierul cu programul
) (
    input clk, rst,

    //comenzi de la unitatea de control
    input ar_ld, //AR.LD
    input [1:0] ar_sel, //ARSel
    input dr_ld, //DR.LD
    input [2:0] dr_sel, //DRSel
    input mem_wr, //MEM[AR] <- DR

    //valori din restul procesorului
    input [w-1:0] pc, sp,
    input [w-1:0] x, y, ac,
    input [aw-1:0] imm, //imediatul extins din IR (adresa)

    //iesiri
    output [w-1:0] dr, //continutul lui DR
    output [aw-1:0] ar //continutul lui AR
);

    wire [w-1:0] din_memorie; //ce iese din memorie

    //MUX ARSel
    //ar_sel[0] alege in fiecare pereche, ar_sel[1] alege perechea
    wire [aw-1:0] ar_m0, ar_m1, adresa_noua;
    mux2_1 #(.w(aw)) ar_mux0(.i0(pc[aw-1:0]), .i1(imm), .sel(ar_sel[0]), .out(ar_m0)); //0 -> PC, 1 -> imm
    mux2_1 #(.w(aw)) ar_mux1(.i0(sp[aw-1:0]), .i1({aw{1'b0}}), .sel(ar_sel[0]), .out(ar_m1)); //2 -> SP, 3 -> 0
    mux2_1 #(.w(aw)) ar_mux2(.i0(ar_m0), .i1(ar_m1), .sel(ar_sel[1]), .out(adresa_noua));

    //MUX DRSel
    wire [w-1:0] dr_m0, dr_m1, dr_m2, dr_m3, data_noua;
    mux2_1 #(.w(w)) dr_mux0(.i0(x), .i1(y), .sel(dr_sel[0]), .out(dr_m0)); //0 -> X, 1 -> Y
    mux2_1 #(.w(w)) dr_mux1(.i0(ac), .i1(pc), .sel(dr_sel[0]), .out(dr_m1)); //2 -> AC, 3 -> PC
    mux2_1 #(.w(w)) dr_mux2(.i0(dr_m0), .i1(dr_m1), .sel(dr_sel[1]), .out(dr_m2)); //alege perechea cand dr_sel[2] = 0
    //cand dr_sel[2] = 1: doar 4 da memoria, restul (5, 6, 7) dau 0
    mux2_1 #(.w(w)) dr_mux3(.i0(din_memorie), .i1({w{1'b0}}), .sel(dr_sel[1] | dr_sel[0]), .out(dr_m3));
    mux2_1 #(.w(w)) dr_mux4(.i0(dr_m2), .i1(dr_m3), .sel(dr_sel[2]), .out(data_noua));

    //registrul de adresa (10 biti)
    register #(.w(aw)) reg_ar(.clk(clk), .load(ar_ld), .rst(rst), .d(adresa_noua), .q(ar));

    //registrul de date
    register #(.w(w)) reg_dr(.clk(clk), .load(dr_ld), .rst(rst), .d(data_noua), .q(dr));

    //memoria: citire asincrona de la adresa din AR, scriere sincrona a lui DR
    ram #(.w(w), .aw(aw), .INIT(INIT)) mem_inst(.clk(clk),
                                                .we(mem_wr),
                                                .addr(ar),
                                                .din(dr),
                                                .dout(din_memorie));

endmodule
