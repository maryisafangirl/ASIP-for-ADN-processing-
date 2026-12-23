// base_cmp.v
module base_cmp #(
    parameter NB = 8
)(
    input  [2*NB-1:0] a,
    input  [2*NB-1:0] b,
    output [NB-1:0]   diff
);
    wire [2*NB-1:0] x;
    logic_n     #(.w(2*NB), .OP(2)) u_xor (.a(a), .b(b), .y(x));
    pair_reduce #(.NB(NB),  .OP(0)) u_or  (.v(x), .y(diff));
endmodule