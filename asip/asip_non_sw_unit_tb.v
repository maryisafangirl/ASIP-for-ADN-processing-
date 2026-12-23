// asip_non_sw_unit_tb.v
//`timescale 1ns/1ps

module asip_non_sw_unit_tb;
    reg         clk, rst, flag_en;
    reg  [15:0] ac, x, y, r_val;
    reg  [3:0]  k;
    reg         win_ord, bmatch_sel;
    reg  [1:0]  pop_sel, res_sel;
    wire [15:0] asip_res;
    wire        flag_z_asip;

    asip_non_sw_unit dut (
        .clk         (clk),
        .rst         (rst),
        .flag_en     (flag_en),
        .ac          (ac),
        .x           (x),
        .y           (y),
        .r_val       (r_val),
        .k           (k),
        .win_ord     (win_ord),
        .bmatch_sel  (bmatch_sel),
        .pop_sel     (pop_sel),
        .res_sel     (res_sel),
        .asip_res    (asip_res),
        .flag_z_asip (flag_z_asip)
    );

    always #5 clk = ~clk;

    initial begin
        clk = 0; rst = 1; flag_en = 0;
        ac = 0; x = 0; y = 0; r_val = 0; k = 0;
        win_ord = 0; bmatch_sel = 0; pop_sel = 0; res_sel = 0;
        #12 rst = 0;

        // 1. HAMD: GATTACAC (0x8F11) vs GATCACAC (0x8D11), k = 8 -> diferenta = 1
        ac = 16'h8F11; r_val = 16'h8D11; k = 4'd8;
        bmatch_sel = 0; pop_sel = 2'b10; res_sel = 2'b10; flag_en = 1;
        #10;
        $display("[HAMD]   k=8 | AC=0x%h R=0x%h -> res=%0d (asteptat 1), Z=%b", ac, r_val, asip_res, flag_z_asip);

        // 2. BMATCH: aceleasi secvente, k = 6 -> 5 potriviri
        ac = 16'h8F11; r_val = 16'h8D11; k = 4'd6;
        bmatch_sel = 1; pop_sel = 2'b10; res_sel = 2'b10; flag_en = 1;
        #10;
        $display("[BMATCH] k=6 | AC=0x%h R=0x%h -> res=%0d (asteptat 5), Z=%b", ac, r_val, asip_res, flag_z_asip);

        // 3. WIN XY: X=GCTATAAA (0x9CC0), Y=CGTTTATA (0x6FCC), k = 2 -> TATAAACG (0x7306)
        x = 16'h9CC0; y = 16'h6FCC; k = 4'd2; win_ord = 0;
        res_sel = 2'b01; flag_en = 1;
        #10;
        $display("[WIN XY] k=2 | X=0x%h Y=0x%h -> res=0x%h (asteptat 0xCC06), Z=%b", x, y, asip_res, flag_z_asip);

        // 4. REVC: GATTACAC (0x8F11) -> GTGTAATC (0xBBD1)
        r_val = 16'h8F11;
        res_sel = 2'b00; flag_en = 1;
        #10;
        $display("[REVC]       | R=0x%h -> res=0x%h (asteptat 0xBB0D), Z=%b", r_val, asip_res, flag_z_asip);

        // 5. GCCNT: GATTACAC (0x8F11) -> 3 baze G/C
        r_val = 16'h8F11;
        pop_sel = 2'b01; res_sel = 2'b10; flag_en = 1;
        #10;
        $display("[GCCNT]      | R=0x%h -> res=%0d (asteptat 3), Z=%b", r_val, asip_res, flag_z_asip);

        // 6. POPCNT: 0x8F11 (1000_1111_0001_0001), k = 8 -> 7 biti de 1
        r_val = 16'h8F11; k = 4'd8;
        pop_sel = 2'b00; res_sel = 2'b10; flag_en = 1;
        #10;
        $display("[POPCNT] k=8 | R=0x%h -> res=%0d (asteptat 7), Z=%b", r_val, asip_res, flag_z_asip);

        // 7. Test flag Z = 1 (HAMD intre doua secvente identice)
        ac = 16'h5E28; r_val = 16'h5E28; k = 4'd8;
        bmatch_sel = 0; pop_sel = 2'b10; res_sel = 2'b10; flag_en = 1;
        #10;
        $display("[HAMD=0] k=8 | AC=0x%h R=0x%h -> res=%0d (asteptat 0), Z=%b (asteptat 1)", ac, r_val, asip_res, flag_z_asip);

        $display("-- Teste ASIP finalizate --");
        $finish;
    end
endmodule