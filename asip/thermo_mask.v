// thermo_mask.v
// m[7] = (k >= 1), m[6] = (k >= 2), ..., m[0] = (k >= 8)
module thermo_mask (
    input  [3:0] k,
    output [7:0] m
);
    wire k3, k2, k1, k0;
    wire k2_or_k1, k2_or_k1_or_k0;
    wire k1_and_k0, k1_or_k0, k2_and_10, k2_and_k1, k210;

    buf u_k3 (k3, k[3]);
    buf u_k2 (k2, k[2]);
    buf u_k1 (k1, k[1]);
    buf u_k0 (k0, k[0]);

    or  u_o1 (k2_or_k1, k2, k1);
    or  u_o2 (k2_or_k1_or_k0, k2_or_k1, k0);

    or  u_m7 (m[7], k3, k2_or_k1_or_k0);
    or  u_m6 (m[6], k3, k2_or_k1);

    and u_a1 (k1_and_k0, k1, k0);
    or  u_m5 (m[5], k3, k2, k1_and_k0);

    or  u_m4 (m[4], k3, k2);

    or  u_o3 (k1_or_k0, k1, k0);
    and u_a2 (k2_and_10, k2, k1_or_k0);
    or  u_m3 (m[3], k3, k2_and_10);

    and u_a3 (k2_and_k1, k2, k1);
    or  u_m2 (m[2], k3, k2_and_k1);

    and u_a4 (k210, k2_and_k1, k0);
    or  u_m1 (m[1], k3, k210);

    buf u_m0 (m[0], k3);
endmodule