// logic_n.v
module logic_n #(
    parameter w  = 16,
    parameter OP = 0
)(
    input  [w-1:0] a,
    input  [w-1:0] b,
    output [w-1:0] y
);
    genvar i;
    generate
        for (i = 0; i < w; i = i + 1) begin : g_log
            if (OP == 0) begin : g_and
                and u_g (y[i], a[i], b[i]);
            end else if (OP == 1) begin : g_or
                or  u_g (y[i], a[i], b[i]);
            end else begin : g_xor
                xor u_g (y[i], a[i], b[i]);
            end
        end
    endgenerate
endmodule