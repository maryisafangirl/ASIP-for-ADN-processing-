module tb_memory_unit;

  reg clk = 0;
  reg rst = 1;
  reg [1:0] ar_op = 0;
  reg [2:0] dr_op = 0;
  reg [15:0] pc = 0, sp = 0, x = 0, y = 0, ac = 0;
  reg [9:0] adr = 0;

  wire [15:0] dr, ar;

  //codurile, cu nume
  localparam AR_PC = 2'd1, AR_ADR = 2'd2, AR_SP = 2'd3;
  localparam DR_MEM = 3'd1, DR_X = 3'd2, DR_Y = 3'd3, DR_AC = 3'd4, DR_PC = 3'd5, MEM_DR = 3'd6;

  memory_unit #(.INIT("tb/memory/test.hex")) dut(
    .clk(clk), .rst(rst),
    .ar_op(ar_op), .dr_op(dr_op),
    .pc(pc), .sp(sp), .x(x), .y(y), .ac(ac), .adr(adr),
    .dr(dr), .ar(ar)
  );

  always #5 clk = ~clk; //ceasul se schimba la fiecare 5 unitati de timp

  integer erori = 0; //cate erori am gasit

  //un ciclu de ceas cu codurile date
  task ciclu;
    input [1:0] f_ar;
    input [2:0] f_dr;
    begin
      @(negedge clk);
      ar_op = f_ar;
      dr_op = f_dr;
      @(negedge clk);
      ar_op = 0;
      dr_op = 0;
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
    verifica(1, ar, 16'h0000);
    verifica(2, dr, 16'h0000);

    //test 3-4: FETCH - AR <- PC, apoi DR <- mem[AR]
    pc = 16'h0001;
    ciclu(AR_PC, 0);
    verifica(3, ar, 16'h0001);
    ciclu(0, DR_MEM);
    verifica(4, dr, 16'hABCD);

    //test 5-6: LOAD - citim de la adresa din instructiune
    adr = 10'h100;
    ciclu(AR_ADR, 0);
    ciclu(0, DR_MEM);
    verifica(5, dr, 16'h5E28); //CCTGAGGA

    adr = 10'h101;
    ciclu(AR_ADR, 0);
    ciclu(0, DR_MEM);
    verifica(6, dr, 16'h5EE8); //CCTGTGGA

    //test 7: STORE X in 2 cicluri: AR si DR in acelasi ciclu, apoi scrierea
    x = 16'hBEEF;
    adr = 10'h3FF;
    ciclu(AR_ADR, DR_X);
    verifica(7, ar, 16'h03FF);
    ciclu(0, MEM_DR);
    ciclu(0, DR_MEM);
    verifica(8, dr, 16'hBEEF);

    //test 9-10: STORE Y la alta adresa, restul memoriei ramane
    y = 16'h1111;
    adr = 10'h3FE;
    ciclu(AR_ADR, DR_Y);
    ciclu(0, MEM_DR);
    adr = 10'h3FF;
    ciclu(AR_ADR, 0);
    ciclu(0, DR_MEM);
    verifica(9, dr, 16'hBEEF);
    adr = 10'h3FE;
    ciclu(AR_ADR, 0);
    ciclu(0, DR_MEM);
    verifica(10, dr, 16'h1111);

    //test 11-12: fara MEM_DR nu se scrie nimic
    ac = 16'h2222;
    ciclu(0, DR_AC);
    verifica(11, dr, 16'h2222);
    ciclu(0, DR_MEM);
    verifica(12, dr, 16'h1111); //la 0x3FE e tot 1111

    //test 13-14: PUSH AC pe stiva
    sp = 16'h03FD;
    ac = 16'hCAFE;
    ciclu(AR_SP, DR_AC);
    verifica(13, ar, 16'h03FD);
    ciclu(0, MEM_DR);
    ciclu(0, DR_MEM);
    verifica(14, dr, 16'hCAFE);

    //test 15-16: salvarea PC pe stiva (JMP / CALL)
    pc = 16'h0123;
    sp = 16'h03FC;
    ciclu(AR_SP, DR_PC);
    ciclu(0, MEM_DR);
    ciclu(0, DR_MEM);
    verifica(15, dr, 16'h0123);
    verifica(16, ar, 16'h03FC);

    //test 17: codul rezervat 7 nu schimba DR si nu scrie
    ciclu(0, 3'd7);
    verifica(17, dr, 16'h0123);

    //test 18-19: adresele nescrise au ramas la fel
    adr = 10'h200;
    ciclu(AR_ADR, 0);
    ciclu(0, DR_MEM);
    verifica(18, dr, 16'hCC00); //TATAAA
    adr = 10'h002;
    ciclu(AR_ADR, 0);
    ciclu(0, DR_MEM);
    verifica(19, dr, 16'h0042);

    //test 20: fara ar_op, AR nu se schimba
    pc = 16'h0077;
    @(negedge clk);
    @(negedge clk);
    verifica(20, ar, 16'h0002);

    //test 21: AR <- adr si DR <- mem in acelasi ciclu citeste adresa VECHE
    adr = 10'h001;
    ciclu(AR_ADR, DR_MEM);
    verifica(21, dr, 16'h0042); //mem[0x002], nu mem[0x001]

    $display("--Done: %0d erori--", erori);
    $stop;
  end

endmodule
