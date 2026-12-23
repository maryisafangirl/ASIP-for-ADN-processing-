// not_n.v
module not_n #(
    parameter w = 16
)(
    input  [w-1:0] a,
    output [w-1:0] y
);
    genvar i;
    generate
        for (i = 0; i < w; i = i + 1) begin : g_not
            not u_inv (y[i], a[i]);
        end
    endgenerate
endmodule