//memory unit: registrele AR si DR + memoria (instructiuni, date si stiva)
//comandat prin doua coduri, cate unul pentru fiecare registru (codificare pe functii)
//
//  ar_op  efect            dr_op  efect
//    0    -                  0    -
//    1    AR <- PC           1    DR <- mem[AR]  (citire)
//    2    AR <- adr          2    DR <- X
//    3    AR <- SP           3    DR <- Y
//                            4    DR <- AC
//                            5    DR <- PC
//                            6    mem[AR] <- DR  (scriere)
//                            7    - (rezervat)
//
//ar_op si dr_op lucreaza independent, deci pot fi folosite in acelasi ciclu
//(de ex. AR <- adr si DR <- X, iar in ciclul urmator scrierea)
module memory_unit #(
    parameter w = 16, //cati biti are un cuvant
    parameter aw = 10, //cati biti are adresa (1024 de locatii)
    parameter INIT = "prog.hex" //fisierul cu programul
) (
    input clk, rst,

    //comenzi de la unitatea de control
    input [1:0] ar_op, //ce se incarca in AR
    input [2:0] dr_op, //ce se incarca in DR / scrierea in memorie

    //valori din restul procesorului
    input [w-1:0] pc, sp,
    input [w-1:0] x, y, ac,
    input [aw-1:0] adr, //adresa din instructiune (9 biti la load/store, 10 biti la salturi, extinsa inainte)

    //iesiri
    output [w-1:0] dr, //continutul lui DR (instructiunea sau data citita)
    output [w-1:0] ar //continutul lui AR (ca sa se vada in simulare)
);

    wire [w-1:0] adr_ext = {{(w-aw){1'b0}}, adr}; //adresa extinsa cu zerouri pana la w biti
    wire [w-1:0] din_memorie; //ce iese din memorie

    //decodarea codurilor
    wire ld_ar = (ar_op != 2'd0);
    wire ld_dr = (dr_op != 3'd0) & (dr_op <= 3'd5);
    wire we = (dr_op == 3'd6);

    //selectia adresei pentru AR
    //01 -> PC, 10 -> adr, 11 -> SP
    wire [w-1:0] ar_m0, adresa_noua;
    mux2_1 #(.w(w)) ar_mux0(.i0(adr_ext), .i1(sp), .sel(ar_op[0]), .out(ar_m0)); //10 -> adr, 11 -> SP
    mux2_1 #(.w(w)) ar_mux1(.i0(pc), .i1(ar_m0), .sel(ar_op[1]), .out(adresa_noua)); //01 -> PC

    //selectia datelor pentru DR
    //001 -> memorie, 010 -> X, 011 -> Y, 100 -> AC, 101 -> PC
    wire [w-1:0] dr_m0, dr_m1, dr_m2, data_noua;
    mux2_1 #(.w(w)) dr_mux0(.i0(x), .i1(y), .sel(dr_op[0]), .out(dr_m0)); //010 -> X, 011 -> Y
    mux2_1 #(.w(w)) dr_mux1(.i0(ac), .i1(pc), .sel(dr_op[0]), .out(dr_m1)); //100 -> AC, 101 -> PC
    mux2_1 #(.w(w)) dr_mux2(.i0(dr_m0), .i1(dr_m1), .sel(dr_op[2]), .out(dr_m2)); //alege perechea
    mux2_1 #(.w(w)) dr_mux3(.i0(dr_m2), .i1(din_memorie), .sel(dr_op == 3'd1), .out(data_noua)); //001 -> memorie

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
