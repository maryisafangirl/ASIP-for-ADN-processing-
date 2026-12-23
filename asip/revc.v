// revc.v
module revc #(
    parameter NB = 8
)(
    input  [2*NB-1:0] v,
    output [2*NB-1:0] y
);
    wire [2*NB-1:0] nv;
    not_n #(.w(2*NB)) u_not (.a(v), .y(nv));

    genvar i;
    generate
        for (i = 0; i < NB; i = i + 1) begin : g_rev
            buf u_b0 (y[2*i],   nv[2*(NB-1-i)]);
            buf u_b1 (y[2*i+1], nv[2*(NB-1-i)+1]);
        end
    endgenerate
endmodule