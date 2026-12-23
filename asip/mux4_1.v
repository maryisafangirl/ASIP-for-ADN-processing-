// mux4_1.v
module mux4_1 #(
    parameter w = 16
)(
    input  [w-1:0] i0, i1, i2, i3,
    input  [1:0]   sel,
    output [w-1:0] out
);
    wire [w-1:0] m0, m1;

    mux2_1 #(.w(w)) u_m0 (.i0(i0), .i1(i1), .sel(sel[0]), .out(m0));
    mux2_1 #(.w(w)) u_m1 (.i0(i2), .i1(i3), .sel(sel[0]), .out(m1));
    mux2_1 #(.w(w)) u_m2 (.i0(m0), .i1(m1), .sel(sel[1]), .out(out));
endmodule