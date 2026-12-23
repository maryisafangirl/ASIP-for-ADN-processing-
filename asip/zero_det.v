// zero_det.v
//Detector de zero pe 16 bi?i pentru flag-ul Z
module zero_det (
    input  [15:0] v,
    output        z
);
    wire [7:0] l1;
    wire [3:0] l2;
    wire [1:0] l3;
    wire       any_one;

    genvar i;
    generate
        for (i = 0; i < 8; i = i + 1) begin : g_l1
            or u_or1 (l1[i], v[2*i], v[2*i+1]);
        end
        for (i = 0; i < 4; i = i + 1) begin : g_l2
            or u_or2 (l2[i], l1[2*i], l1[2*i+1]);
        end
        for (i = 0; i < 2; i = i + 1) begin : g_l3
            or u_or3 (l3[i], l2[2*i], l2[2*i+1]);
        end
    endgenerate

    or  u_top (any_one, l3[0], l3[1]);
    not u_inv (z, any_one);
endmodule