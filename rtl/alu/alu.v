//ALU pe 16 biti, structural: 4 blocuri de calcul + arbore de mux-uri 2:1
//operanzi: a = AC, b = iesirea lui BSel (X, Y sau imm extins)
//
//codul operatiei: op = {grup[1:0], sel[2:0]}
//  grupul alege blocul, sel alege operatia din bloc
//
//  grup 00 - aritmetic (sumatorul)   grup 01 - logic        grup 10 - deplasari   grup 11 - operatii lungi
//    00000  NOP                        01000  AND             10000  LSR            11000  MUL
//    00001  ADD  a + b                 01001  OR              10001  LSL            11001  DIV
//    00010  SUB  a - b                 01010  XOR             10010  RSR            11010  MOD
//    00011  CMP  a - b                 01011  NOT  ~a         10011  RSL
//    00100  INC  a + 1                 01100  TST  a & b
//    00101  DEC  a - 1                 01101  MOV  b
//
//flag-uri: Z = rez e 0, N = rez[15]
//  C: aritmetic = transport (la scadere = imprumut), deplasari = bitul iesit, MUL = produsul nu incape pe 16 biti
//  O: aritmetic = depasire cu semn, MUL = produsul nu incape pe 16 biti
//MUL, DIV, MOD dureaza mai multe cicluri: codul se tine constant pana cand ready = 1
module alu(
    input clk, rst,
    input [4:0] op, //codul operatiei
    input [15:0] a, b, //operanzii
    output [15:0] rez, //rezultatul
    output z, n, c, o, //zero, negativ, carry, overflow
    output ready, //0 cat timp MUL/DIV/MOD e in calcul
    output div_zero_err //DIV/MOD cu b = 0
);

    wire [2:0] sel = op[2:0];

    //decodarea grupului
    wire g_arit = ~op[4] & ~op[3]; //00
    wire g_lung =  op[4] &  op[3]; //11

    //================ grup 00: aritmetic ================
    //toate operatiile folosesc acelasi sumator, se schimba doar operandul b si carry-ul de intrare
    wire s_sub = g_arit & ~sel[2] & sel[1]; //SUB (010) si CMP (011)
    wire s_inc = g_arit & sel[2] & ~sel[1] & ~sel[0]; //INC (100)
    wire s_dec = g_arit & sel[2] & ~sel[1] & sel[0]; //DEC (101)

    //operandul b al sumatorului: b, ~b (scadere), 0 (INC), FFFF = -1 (DEC)
    wire [15:0] b_m0, b_m1, b_add;
    mux2_1 #(.w(16)) mux_bneg(.i0(b), .i1(~b), .sel(s_sub), .out(b_m0));
    mux2_1 #(.w(16)) mux_binc(.i0(b_m0), .i1(16'h0000), .sel(s_inc), .out(b_m1));
    mux2_1 #(.w(16)) mux_bdec(.i0(b_m1), .i1(16'hFFFF), .sel(s_dec), .out(b_add));

    wire cin_add = s_sub | s_inc; //a - b = a + ~b + 1, a + 1 = a + 0 + 1

    wire [15:0] sum;
    wire cout;
    rca #(.w(16)) adder(.a(a), .b(b_add), .cin(cin_add), .sum(sum), .cout(cout));

    //la scadere carry inseamna imprumut, adica transportul negat
    wire c_arit = cout ^ (s_sub | s_dec);
    //depasire cu semn: operanzii au acelasi semn, iar suma are alt semn
    wire o_arit = ~(a[15] ^ b_add[15]) & (sum[15] ^ a[15]);

    //================ grup 01: logic ================
    wire [15:0] r_and = a & b;
    wire [15:0] r_or  = a | b;
    wire [15:0] r_xor = a ^ b;
    wire [15:0] r_not = ~a;

    wire [15:0] l_m0, l_m1, l_m2, l_m3, r_log;
    mux2_1 #(.w(16)) mux_l0(.i0(r_and), .i1(r_or), .sel(sel[0]), .out(l_m0)); //000 AND, 001 OR
    mux2_1 #(.w(16)) mux_l1(.i0(r_xor), .i1(r_not), .sel(sel[0]), .out(l_m1)); //010 XOR, 011 NOT
    mux2_1 #(.w(16)) mux_l2(.i0(r_and), .i1(b), .sel(sel[0]), .out(l_m2)); //100 TST, 101 MOV
    mux2_1 #(.w(16)) mux_l3(.i0(l_m0), .i1(l_m1), .sel(sel[1]), .out(l_m3));
    mux2_1 #(.w(16)) mux_l4(.i0(l_m3), .i1(l_m2), .sel(sel[2]), .out(r_log));

    //================ grup 10: deplasari (doar fire) ================
    wire [15:0] r_lsr = {1'b0, a[15:1]}; //logic dreapta
    wire [15:0] r_lsl = {a[14:0], 1'b0}; //logic stanga
    wire [15:0] r_rsr = {a[0], a[15:1]}; //rotire dreapta
    wire [15:0] r_rsl = {a[14:0], a[15]}; //rotire stanga

    wire [15:0] s_m0, s_m1, r_shf;
    mux2_1 #(.w(16)) mux_s0(.i0(r_lsr), .i1(r_lsl), .sel(sel[0]), .out(s_m0)); //000 LSR, 001 LSL
    mux2_1 #(.w(16)) mux_s1(.i0(r_rsr), .i1(r_rsl), .sel(sel[0]), .out(s_m1)); //010 RSR, 011 RSL
    mux2_1 #(.w(16)) mux_s2(.i0(s_m0), .i1(s_m1), .sel(sel[1]), .out(r_shf));

    //bitul care iese: a[0] la deplasarea spre dreapta, a[15] spre stanga
    wire c_shf;
    mux2_1 #(.w(1)) mux_cshf(.i0(a[0]), .i1(a[15]), .sel(sel[0]), .out(c_shf));

    //================ grup 11: operatii lungi ================
    wire s_mul = g_lung & ~sel[2] & ~sel[1] & ~sel[0]; //MUL (000)
    wire s_div = g_lung & ~sel[2] & (sel[1] ^ sel[0]); //DIV (001), MOD (010)

    //operatiile lungi pornesc pe frontul crescator al semnalului lor
    wire mul_prev, div_prev;
    dff_reset ff_mul(.clk(clk), .rst(rst), .d(s_mul), .q(mul_prev));
    dff_reset ff_div(.clk(clk), .rst(rst), .d(s_div), .q(div_prev));
    wire start_mult = s_mul & ~mul_prev;
    wire start_div = s_div & ~div_prev;

    //inmultire (Booth, cu semn)
    wire [31:0] prod;
    wire busy_mult;
    multiplier mult_inst(.a(a),
                         .b(b),
                         .clk(clk),
                         .start(start_mult),
                         .prod(prod),
                         .flag_cnt(busy_mult),
                         .rst(rst));

    //produsul nu incape pe 16 biti daca partea de sus difera de extensia de semn
    wire mul_ovf = |(prod[31:16] ^ {16{prod[15]}});

    //impartire (fara semn)
    wire [15:0] q, r;
    wire busy_div, div0;
    divider div_inst(.clk(clk),
                     .start(start_div),
                     .dividend({16'b0, a}),
                     .divisor(b),
                     .quotient(q),
                     .remainder(r),
                     .flag_cnt(busy_div),
                     .div_zero_err(div0),
                     .rst(rst));

    assign div_zero_err = s_div & div0;

    //ready e 0 inca din ciclul de start, deci poate fi testat imediat
    assign ready = ~((s_mul & (start_mult | busy_mult)) | (s_div & ~div0 & (start_div | busy_div)));

    wire [15:0] g_m0, r_lung;
    mux2_1 #(.w(16)) mux_g0(.i0(prod[15:0]), .i1(q), .sel(sel[0]), .out(g_m0)); //000 MUL, 001 DIV
    mux2_1 #(.w(16)) mux_g1(.i0(g_m0), .i1(r), .sel(sel[1]), .out(r_lung)); //010 MOD

    wire c_lung = s_mul & mul_ovf;

    //================ selectia finala dupa grup: op[4:3] ================
    wire [15:0] r_m0, r_m1;
    mux2_1 #(.w(16)) mux_r0(.i0(sum), .i1(r_log), .sel(op[3]), .out(r_m0)); //00 aritmetic, 01 logic
    mux2_1 #(.w(16)) mux_r1(.i0(r_shf), .i1(r_lung), .sel(op[3]), .out(r_m1)); //10 deplasari, 11 lungi
    mux2_1 #(.w(16)) mux_r2(.i0(r_m0), .i1(r_m1), .sel(op[4]), .out(rez));

    //carry: aritmetic, 0 (logic), bitul iesit (deplasari), depasirea produsului (lungi)
    wire c_m0, c_m1;
    mux2_1 #(.w(1)) mux_c0(.i0(c_arit), .i1(1'b0), .sel(op[3]), .out(c_m0));
    mux2_1 #(.w(1)) mux_c1(.i0(c_shf), .i1(c_lung), .sel(op[3]), .out(c_m1));
    mux2_1 #(.w(1)) mux_c2(.i0(c_m0), .i1(c_m1), .sel(op[4]), .out(c));

    //overflow: doar aritmetic si MUL
    wire o_m0, o_m1;
    mux2_1 #(.w(1)) mux_o0(.i0(o_arit), .i1(1'b0), .sel(op[3]), .out(o_m0));
    mux2_1 #(.w(1)) mux_o1(.i0(1'b0), .i1(c_lung), .sel(op[3]), .out(o_m1));
    mux2_1 #(.w(1)) mux_o2(.i0(o_m0), .i1(o_m1), .sel(op[4]), .out(o));

    assign z = ~|rez; //NOR pe toti bitii
    assign n = rez[15];

endmodule
