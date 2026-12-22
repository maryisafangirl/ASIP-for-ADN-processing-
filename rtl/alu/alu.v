module alu(
    input clk, rst,
    input c_add, c_sub, c_mult, c_div, //selecteaza operatia
    input [15:0] x, y,
    output [31:0] rez,
    output ready, //pt a vedea cand s-a terminat procesul
    output div_zero_err //in cazul in care se imparte cu 0
);

    //detectie front
    wire c_mult_prev, c_div_prev;

    //memoram starea comenzilor din ciclul de tact anterior 
    dff_reset ff_mult(.clk(clk), .rst(rst), .d(c_mult), .q(c_mult_prev));
    dff_reset ff_div(.clk(clk), .rst(rst), .d(c_div),  .q(c_div_prev));

    //semnale pentru cand incepe inmultirea/impartirea; trebuie sa astepte sa se termine cea de dinainte
    wire start_mult = c_mult & ~c_mult_prev;
    wire start_div  = c_div  & ~c_div_prev;
    
    wire load_cmd = c_add | c_sub | c_mult | c_div; //decide daca trebuie sa transmita o comanda
    wire l_sub, l_mult, l_div;
    
    //instantiem DFF-urile cu mux integrat direct la portul 'd'
    //daca load_cmd e 1, 'd' primeste noua comanda; daca nu, primeste vechea comanda ('l_')
    dff_reset ff_lsub  (.clk(clk), .rst(rst), .d(load_cmd ? c_sub  : l_sub),  .q(l_sub));
    dff_reset ff_lmult (.clk(clk), .rst(rst), .d(load_cmd ? c_mult : l_mult), .q(l_mult));
    dff_reset ff_ldiv  (.clk(clk), .rst(rst), .d(load_cmd ? c_div  : l_div),  .q(l_div));
    
    //comanda activa acum, fara intarziere 
    wire act_sub  = load_cmd ? c_sub  : l_sub;
    wire act_mult = load_cmd ? c_mult : l_mult;
    wire act_div  = load_cmd ? c_div  : l_div;
    
    //alu e ready doar cand nu avem opeartii active
    wire busy_mult, busy_div;
    assign ready = ~((busy_mult & act_mult) | (busy_div & act_div)); //e gata daca niciunul nu e ocupat

    //instantiere unitati de calcul
    wire [15:0] add_sum;
    wire add_cout;

    //complementul de 2 pentru scadere (y xor c_sub)b
    //A - B = A + (~B) + 1
    wire [15:0] y_inv = y ^ {16{act_sub}};
    
    //instantiere modul de adunare/scadere
    rca #(.w(16)) add_inst(.a(x), 
                          .b(y_inv), 
                          .cin(c_sub), 
                          .sum(add_sum), 
                          .cout(add_cout));

    //instantiere modul de inmultire
    wire [31:0] mult_prod;
    multiplier mult_inst(.a(x), 
                         .b(y), 
                         .clk(clk), 
                         .start(start_mult), 
                         .prod(mult_prod), 
                         .flag_cnt(busy_mult), 
                         .rst(rst));

    //instantiere modul de impartire
    wire [15:0] q, r;
    divider div_inst(.clk(clk), 
                     .start(start_div), 
                     .dividend({16'b0, x}), 
                     .divisor(y), .quotient(q), 
                     .remainder(r), .flag_cnt(busy_div), 
                     .div_zero_err(div_zero_err), 
                     .rst(rst));

    //logica de selectie
    wire [31:0] mux_add_sub_val = {16'b0, add_sum};
    wire [31:0] mux_div_val = {r, q};
    
    wire [31:0] out_mux1;
    wire [31:0] out_mux2;

    //mux-ul 1 alege intre add/sub si multiplier
    //daca c_mult e 1, alege produsul, altfel alege suma
    mux2_1 #(.w(32)) m1(.i0(mux_add_sub_val), 
                        .i1(mult_prod), 
                        .sel(act_mult), 
                        .out(out_mux1));

    //mux-ul 2 alege intre rezultatul anterior si divider
    //daca c_div e 1, alege catul/restul, altfel ramane selectia anterioara
    mux2_1 #(.w(32)) m2(.i0(out_mux1), 
                        .i1(mux_div_val), 
                        .sel(act_div), 
                        .out(out_mux2));

    //folosim act_div si act_mult (semnalele mentinute) pentru a nu pierde rezultatul 
    assign rez = c_div ? mux_div_val : c_mult ? mult_prod : mux_add_sub_val;
    
endmodule
