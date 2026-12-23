// popcount.v
module popcount (
    input  [15:0] v,
    output [4:0]  cnt
);
    // Nivel 1: 8 perechi -> 8 valori pe 2 bi?i (folosind fac cu cin = 0)
    wire [1:0] l1 [0:7];
    genvar i;
    generate
        for (i = 0; i < 8; i = i + 1) begin : g_l1
            fac u_fa1 (
                .a    (v[2*i]),
                .b    (v[2*i+1]),
                .cin  (1'b0),
                .sum  (l1[i][0]),
                .cout (l1[i][1])
            );
        end
    endgenerate

    // Nivel 2: 4 perechi -> 4 valori pe 3 bi?i (folosind rca)
    wire [2:0] l2 [0:3];
    generate
        for (i = 0; i < 4; i = i + 1) begin : g_l2
            wire c_d;
            rca #(.w(3)) u_rca2 (
                .a    ({1'b0, l1[2*i]}),
                .b    ({1'b0, l1[2*i+1]}),
                .cin  (1'b0),
                .sum  (l2[i]),
                .cout (c_d)
            );
        end
    endgenerate

    // Nivel 3: 2 perechi -> 2 valori pe 4 bi?i (folosind rca)
    wire [3:0] l3 [0:1];
    generate
        for (i = 0; i < 2; i = i + 1) begin : g_l3
            wire c_d;
            rca #(.w(4)) u_rca3 (
                .a    ({1'b0, l2[2*i]}),
                .b    ({1'b0, l2[2*i+1]}),
                .cin  (1'b0),
                .sum  (l3[i]),
                .cout (c_d)
            );
        end
    endgenerate

    // Nivel 4: suma final? pe 5 bi?i (0..16)
    wire c_df;
    rca #(.w(5)) u_rca4 (
        .a    ({1'b0, l3[0]}),
        .b    ({1'b0, l3[1]}),
        .cin  (1'b0),
        .sum  (cnt),
        .cout (c_df)
    );
endmodule