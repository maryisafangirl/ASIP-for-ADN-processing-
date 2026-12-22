module tb_memory_unit;

  reg clk = 0;
  reg rst = 1;
  reg ar_ld = 0, dr_ld = 0, mem_wr = 0;
  reg [1:0] ar_sel = 0;
  reg [2:0] dr_sel = 0;
  reg [15:0] pc = 0, sp = 0, x = 0, y = 0, ac = 0;
  reg [9:0] imm = 0;

  wire [15:0] dr;
  wire [9:0] ar;

  //valorile selectiilor, ca in schema
  localparam AR_PC = 2'd0, AR_IMM = 2'd1, AR_SP = 2'd2;
  localparam DR_X = 3'd0, DR_Y = 3'd1, DR_AC = 3'd2, DR_PC = 3'd3, DR_MEM = 3'd4;

  memory_unit #(.INIT("tb/memory/test.hex")) dut(
    .clk(clk), .rst(rst),
    .ar_ld(ar_ld), .ar_sel(ar_sel), .dr_ld(dr_ld), .dr_sel(dr_sel), .mem_wr(mem_wr),
    .pc(pc), .sp(sp), .x(x), .y(y), .ac(ac), .imm(imm),
    .dr(dr), .ar(ar)
  );

  always #5 clk = ~clk; //ceasul se schimba la fiecare 5 unitati de timp

  integer erori = 0; //cate erori am gasit

  //AR.LD cu ARSel dat (un ciclu)
  task incarca_ar;
    input [1:0] sel;
    begin
      @(negedge clk); ar_sel = sel; ar_ld = 1;
      @(negedge clk); ar_ld = 0;
    end
  endtask

  //DR.LD cu DRSel dat (un ciclu)
  task incarca_dr;
    input [2:0] sel;
    begin
      @(negedge clk); dr_sel = sel; dr_ld = 1;
      @(negedge clk); dr_ld = 0;
    end
  endtask

  //AR.LD si DR.LD in acelasi ciclu
  task incarca_ar_dr;
    input [1:0] sa;
    input [2:0] sd;
    begin
      @(negedge clk); ar_sel = sa; dr_sel = sd; ar_ld = 1; dr_ld = 1;
      @(negedge clk); ar_ld = 0; dr_ld = 0;
    end
  endtask

  //MEM[AR] <- DR (un ciclu)
  task scrie;
    begin
      @(negedge clk); mem_wr = 1;
      @(negedge clk); mem_wr = 0;
    end
  endtask

  //compara ce am primit cu ce asteptam
  task verifica;
    input integer nr;
    input [15:0] primit, asteptat;
    begin
      if (primit == asteptat)
        $display("Test %0d: PASS (%h)", nr, primit);
      else begin
        $display("Test %0d: FAIL - primit %h, asteptat %h", nr, primit, asteptat);
        erori = erori + 1;
      end
    end
  endtask

  initial begin
    $display("--Testing--");

    //reset 2 cicluri, apoi pornim
    @(negedge clk);
    @(negedge clk);
    rst = 0;

    //test 1-2: dupa reset, AR si DR sunt 0
    verifica(1, {6'b0, ar}, 16'h0000);
    verifica(2, dr, 16'h0000);

    //test 3-4: FETCH - T0: AR <- PC, T1: DR <- MEM[AR]
    pc = 16'h0001;
    incarca_ar(AR_PC);
    verifica(3, {6'b0, ar}, 16'h0001);
    incarca_dr(DR_MEM);
    verifica(4, dr, 16'hABCD);

    //test 5-6: LOAD - citim de la adresa din instructiune
    imm = 10'h100;
    incarca_ar(AR_IMM);
    incarca_dr(DR_MEM);
    verifica(5, dr, 16'h5E28); //CCTGAGGA

    imm = 10'h101;
    incarca_ar(AR_IMM);
    incarca_dr(DR_MEM);
    verifica(6, dr, 16'h5EE8); //CCTGTGGA

    //test 7-8: STORE X in 2 cicluri: AR si DR in acelasi ciclu, apoi scrierea
    x = 16'hBEEF;
    imm = 10'h3FF;
    incarca_ar_dr(AR_IMM, DR_X);
    verifica(7, {6'b0, ar}, 16'h03FF);
    scrie;
    incarca_dr(DR_MEM);
    verifica(8, dr, 16'hBEEF);

    //test 9-10: STORE Y la alta adresa, restul memoriei ramane
    y = 16'h1111;
    imm = 10'h3FE;
    incarca_ar_dr(AR_IMM, DR_Y);
    scrie;
    imm = 10'h3FF;
    incarca_ar(AR_IMM);
    incarca_dr(DR_MEM);
    verifica(9, dr, 16'hBEEF);
    imm = 10'h3FE;
    incarca_ar(AR_IMM);
    incarca_dr(DR_MEM);
    verifica(10, dr, 16'h1111);

    //test 11-12: fara MEM.WR nu se scrie nimic
    ac = 16'h2222;
    incarca_dr(DR_AC);
    verifica(11, dr, 16'h2222);
    incarca_dr(DR_MEM);
    verifica(12, dr, 16'h1111); //la 0x3FE e tot 1111

    //test 13-14: PUSH AC pe stiva
    sp = 16'h03FD;
    ac = 16'hCAFE;
    incarca_ar_dr(AR_SP, DR_AC);
    verifica(13, {6'b0, ar}, 16'h03FD);
    scrie;
    incarca_dr(DR_MEM);
    verifica(14, dr, 16'hCAFE);

    //test 15-16: salvarea PC pe stiva (JMP / CALL)
    pc = 16'h0123;
    sp = 16'h03FC;
    incarca_ar_dr(AR_SP, DR_PC);
    scrie;
    incarca_dr(DR_MEM);
    verifica(15, dr, 16'h0123);
    verifica(16, {6'b0, ar}, 16'h03FC);

    //test 17-19: selectiile nefolosite dau 0
    incarca_dr(3'd5);
    verifica(17, dr, 16'h0000);
    incarca_dr(3'd7);
    verifica(18, dr, 16'h0000);
    incarca_ar(2'd3);
    verifica(19, {6'b0, ar}, 16'h0000);

    //test 20-21: adresele nescrise au ramas la fel
    imm = 10'h200;
    incarca_ar(AR_IMM);
    incarca_dr(DR_MEM);
    verifica(20, dr, 16'hCC00); //TATAAA
    imm = 10'h002;
    incarca_ar(AR_IMM);
    incarca_dr(DR_MEM);
    verifica(21, dr, 16'h0042);

    //test 22: fara AR.LD, AR nu se schimba
    pc = 16'h0077;
    @(negedge clk);
    @(negedge clk);
    verifica(22, {6'b0, ar}, 16'h0002);

    //test 23: AR.LD si DR <- MEM in acelasi ciclu citeste adresa VECHE
    imm = 10'h001;
    incarca_ar_dr(AR_IMM, DR_MEM);
    verifica(23, dr, 16'h0042); //mem[0x002], nu mem[0x001]

    $display("--Done: %0d erori--", erori);
    $stop;
  end

endmodule
