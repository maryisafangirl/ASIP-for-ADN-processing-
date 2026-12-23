// gc_detect.v
module gc_detect #(
    parameter NB = 8
)(
    input  [2*NB-1:0] v,
    output [NB-1:0]   gc
);
    pair_reduce #(.NB(NB), .OP(1)) u_xor (.v(v), .y(gc));
endmodule