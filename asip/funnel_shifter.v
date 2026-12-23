// funnel_shifter.v
// ord = 0 => {x, y}, ord = 1 => {y, x}
module funnel_shifter (
    input  [15:0] x,
    input  [15:0] y,
    input         ord,
    input  [2:0]  k,
    output [15:0] out
);
    wire [15:0] hi, lo;
    mux2_1 #(.w(16)) u_ord_hi (.i0(x), .i1(y), .sel(ord), .out(hi));
    mux2_1 #(.w(16)) u_ord_lo (.i0(y), .i1(x), .sel(ord), .out(lo));

    wire [31:0] w0 = {hi, lo};

    // Etaj 1: shift 4 baze (8 bi?i)
    wire [23:0] w1;
    mux2_1 #(.w(24)) u_st1 (.i0(w0[31:8]), .i1(w0[23:0]), .sel(k[2]), .out(w1));

    // Etaj 2: shift 2 baze (4 bi?i)
    wire [19:0] w2;
    mux2_1 #(.w(20)) u_st2 (.i0(w1[23:4]), .i1(w1[19:0]), .sel(k[1]), .out(w2));

    // Etaj 3: shift 1 baz? (2 bi?i)
    mux2_1 #(.w(16)) u_st3 (.i0(w2[19:4]), .i1(w2[15:0]), .sel(k[0]), .out(out));
endmodule