// asip_non_sw_unit.v
// pop_sel: 2'b00 = POPCNT, 2'b01 = GCCNT, 2'b10 = HAMD/BMATCH
// res_sel: 2'b00 = REVC,   2'b01 = WIN,   2'b10 = popcount (zero-extended)
module asip_non_sw_unit (
    input         clk,
    input         rst,
    input         flag_en,
    input  [15:0] ac,
    input  [15:0] x,
    input  [15:0] y,
    input  [15:0] r_val,
    input  [3:0]  k,
    input         win_ord,
    input         bmatch_sel,
    input  [1:0]  pop_sel,
    input  [1:0]  res_sel,
    output [15:0] asip_res,
    output        flag_z_asip
);
    wire [15:0] revc_out, win_out;
    wire [7:0]  gc_bits, diff_bits, eq_bits, cmp_sel_bits, mask8, masked_cmp;
    wire [15:0] mask16, pop_masked_in, pop_mux_out;
    wire [4:0]  pop_cnt;
    wire        z_comb;

    // 1. REVC
    revc #(.NB(8)) u_revc (.v(r_val), .y(revc_out));

    // 2. WIN
    funnel_shifter u_win (
        .x   (x),
        .y   (y),
        .ord (win_ord),
        .k   (k[2:0]),
        .out (win_out)
    );

    // 3. GCCNT
    gc_detect #(.NB(8)) u_gc (.v(r_val), .gc(gc_bits));

    // 4. HAMD / BMATCH
    base_cmp #(.NB(8)) u_cmp (.a(ac), .b(r_val), .diff(diff_bits));
    not_n    #(.w(8))  u_eq  (.a(diff_bits), .y(eq_bits));
    mux2_1   #(.w(8))  u_ham_bm (
        .i0  (diff_bits),
        .i1  (eq_bits),
        .sel (bmatch_sel),
        .out (cmp_sel_bits)
    );

    thermo_mask u_mask (.k(k), .m(mask8));
    logic_n #(.w(8), .OP(0)) u_and_cmp (
        .a (cmp_sel_bits),
        .b (mask8),
        .y (masked_cmp)
    );

    // Masc? pe 16 bi?i pentru POPCNT
    genvar i;
    generate
        for (i = 0; i < 8; i = i + 1) begin : g_m16
            buf u_mb0 (mask16[2*i],   mask8[i]);
            buf u_mb1 (mask16[2*i+1], mask8[i]);
        end
    endgenerate
    logic_n #(.w(16), .OP(0)) u_and_pop (
        .a (r_val),
        .b (mask16),
        .y (pop_masked_in)
    );

    // 5. MUX intrare Population Count
    mux4_1 #(.w(16)) u_pop_mux (
        .i0  (pop_masked_in),
        .i1  ({8'b0, gc_bits}),
        .i2  ({8'b0, masked_cmp}),
        .i3  (16'b0),
        .sel (pop_sel),
        .out (pop_mux_out)
    );

    // 6. Population Count
    popcount u_pop (.v(pop_mux_out), .cnt(pop_cnt));

    // 7. MUX final rezultat ASIP
    mux4_1 #(.w(16)) u_res_mux (
        .i0  (revc_out),
        .i1  (win_out),
        .i2  ({11'b0, pop_cnt}),
        .i3  (16'b0),
        .sel (res_sel),
        .out (asip_res)
    );

    // 8. Flag Z ASIP (folosind register din repo)
    zero_det u_zdet (.v(asip_res), .z(z_comb));
    register #(.w(1)) u_asip_flag_z (
        .clk  (clk),
        .load (flag_en),
        .rst  (rst),
        .d    (z_comb),
        .q    (flag_z_asip)
    );
endmodule