//ALU pe 16 biti, comandat printr-un cod de operatie
//operanzi: a = AC, b = X sau Y (ales de bitul de registru din instructiune)
//
//  op  operatie  rezultat              C                     O
//   0  NOP       0                     0                     0
//   1  ADD       a + b                 transport             depasire cu semn
//   2  SUB       a - b                 imprumut (a < b)      depasire cu semn
//   3  LSR       a >> 1 (logic)        bitul iesit (a[0])    0
//   4  LSL       a << 1                bitul iesit (a[15])   0
//   5  RSR       a rotit dreapta cu 1  bitul rotit (a[0])    0
//   6  RSL       a rotit stanga cu 1   bitul rotit (a[15])   0
//   7  MOV       b                     0                     0
//   8  MUL       (a * b)[15:0], cu semn   1 daca produsul nu incape pe 16 biti (C = O)
//   9  DIV       a / b (fara semn)     0                     0
//  10  MOD       a % b (fara semn)     0                     0
//  11  AND       a & b                 0                     0
//  12  OR        a | b                 0                     0
//  13  XOR       a ^ b                 0                     0
//  14  NOT       ~a                    0                     0
//  15  CMP       a - b (ca SUB; unitatea de control nu scrie rezultatul in AC)
//  16  TST       a & b (ca AND; unitatea de control nu scrie rezultatul in AC)
//  17  INC       a + 1                 transport             depasire cu semn
//  18  DEC       a - 1                 imprumut              depasire cu semn
//
//Z = rezultatul e 0, N = bitul de semn al rezultatului
//MUL, DIV, MOD dureaza mai multe cicluri: codul trebuie tinut constant pana cand ready = 1
module alu(
    input clk, rst,
    input [4:0] op, //codul operatiei
    input [15:0] a, b, //operanzii
    output reg [15:0] rez, //rezultatul
    output z, n, //zero, negativ
    output reg c, o, //carry, overflow
    output ready, //0 cat timp MUL/DIV/MOD e in calcul
    output div_zero_err //DIV/MOD cu b = 0
);

    localparam OP_NOP = 5'd0, OP_ADD = 5'd1, OP_SUB = 5'd2, OP_LSR = 5'd3, OP_LSL = 5'd4,
               OP_RSR = 5'd5, OP_RSL = 5'd6, OP_MOV = 5'd7, OP_MUL = 5'd8, OP_DIV = 5'd9,
               OP_MOD = 5'd10, OP_AND = 5'd11, OP_OR = 5'd12, OP_XOR = 5'd13, OP_NOT = 5'd14,
               OP_CMP = 5'd15, OP_TST = 5'd16, OP_INC = 5'd17, OP_DEC = 5'd18;

    //sumator comun pentru ADD, SUB, CMP, INC, DEC
    //scaderea se face ca a + (~b) + 1, decrementarea ca a + (-1)
    wire is_sub = (op == OP_SUB) | (op == OP_CMP);
    wire is_inc = (op == OP_INC);
    wire is_dec = (op == OP_DEC);

    wire [15:0] b_add = is_sub ? ~b : is_inc ? 16'd0 : is_dec ? 16'hFFFF : b;
    wire cin_add = is_sub | is_inc;

    wire [15:0] sum;
    wire cout;
    rca #(.w(16)) adder(.a(a), .b(b_add), .cin(cin_add), .sum(sum), .cout(cout));

    //la scadere, carry inseamna imprumut: este 1 cand nu a aparut transport
    wire c_add = (is_sub | is_dec) ? ~cout : cout;
    //depasire cu semn: operanzii au acelasi semn, iar rezultatul are alt semn
    wire o_add = (a[15] == b_add[15]) & (sum[15] != a[15]);

    //operatiile lungi pornesc pe frontul crescator al codului lor
    wire is_mul = (op == OP_MUL);
    wire is_div = (op == OP_DIV) | (op == OP_MOD);
    wire mul_prev, div_prev;
    dff_reset ff_mul(.clk(clk), .rst(rst), .d(is_mul), .q(mul_prev));
    dff_reset ff_div(.clk(clk), .rst(rst), .d(is_div), .q(div_prev));
    wire start_mult = is_mul & ~mul_prev;
    wire start_div = is_div & ~div_prev;

    //instantiere modul de inmultire (Booth, cu semn)
    wire [31:0] prod;
    wire busy_mult;
    multiplier mult_inst(.a(a), 
                         .b(b), 
                         .clk(clk), 
                         .start(start_mult), 
                         .prod(prod), 
                         .flag_cnt(busy_mult), 
                         .rst(rst));

    //produsul nu incape pe 16 biti daca partea de sus nu e doar extensia de semn
    wire mul_ovf = (prod[31:16] != {16{prod[15]}});

    //instantiere modul de impartire (fara semn)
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

    assign div_zero_err = is_div & div0;

    //ready e 0 inca din ciclul de start, deci poate fi testat imediat
    assign ready = ~((is_mul & (start_mult | busy_mult)) | 
                     (is_div & ~div0 & (start_div | busy_div)));

    //selectia rezultatului si a flag-urilor C, O
    always @(*) begin
        rez = 16'd0;
        c = 1'b0;
        o = 1'b0;
        case (op)
            OP_ADD, OP_SUB, OP_CMP, OP_INC, OP_DEC: begin
                rez = sum;
                c = c_add;
                o = o_add;
            end
            OP_LSR: begin rez = {1'b0, a[15:1]}; c = a[0];  end
            OP_LSL: begin rez = {a[14:0], 1'b0}; c = a[15]; end
            OP_RSR: begin rez = {a[0], a[15:1]}; c = a[0];  end
            OP_RSL: begin rez = {a[14:0], a[15]}; c = a[15]; end
            OP_MOV: rez = b;
            OP_MUL: begin
                rez = prod[15:0];
                c = mul_ovf;
                o = mul_ovf;
            end
            OP_DIV: rez = q;
            OP_MOD: rez = r;
            OP_AND, OP_TST: rez = a & b;
            OP_OR: rez = a | b;
            OP_XOR: rez = a ^ b;
            OP_NOT: rez = ~a;
            default: rez = 16'd0;
        endcase
    end

    assign z = (rez == 16'd0);
    assign n = rez[15];

endmodule
