// pair_reduce.v
module pair_reduce #(
    parameter NB = 8,
    parameter OP = 0
)(
    input  [2*NB-1:0] v,
    output [NB-1:0]   y
);
    genvar i;
    generate
        for (i = 0; i < NB; i = i + 1) begin : g_pair
            if (OP == 0) begin : g_or
                or  u_p (y[i], v[2*i+1], v[2*i]);
            end else begin : g_xor
                xor u_p (y[i], v[2*i+1], v[2*i]);
            end
        end
    endgenerate
endmodule