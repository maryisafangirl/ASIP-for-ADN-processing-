module tb_memory_unit;

  reg clk = 0;
  reg rst = 1;
  reg we = 0, ld_ar = 0, ld_dr = 0;
  reg [1:0] ar_sel = 0;
  reg [2:0] dr_sel = 0;
  reg [15:0] pc = 0, sp = 0, x = 0, y = 0, ac = 0;
  reg [9:0] imm = 0;

  wire [15:0] dr, ar;

  memory_unit #(.INIT("tb/memory/test.hex")) dut(
    .clk(clk), .rst(rst),
    .we(we), .ld_ar(ld_ar), .ld_dr(ld_dr),
    .ar_sel(ar_sel), .dr_sel(dr_sel),
    .pc(pc), .imm(imm), .sp(sp),
    .x(x), .y(y), .ac(ac),
    .dr(dr), .ar(ar)
  );

  always #5 clk = ~clk; //ceasul se schimba la fiecare 5 unitati de timp

  integer erori = 0; //cate erori am gasit

  //AR <- ce alege ARsel (un ciclu de ceas)
  task incarca_ar;
    input [1:0] sel;
    begin
      @(negedge clk);
      ar_sel = sel;
      ld_ar = 1;
      @(negedge clk);
      ld_ar = 0;
    end
  endtask

  //DR <- ce alege DRsel (un ciclu de ceas)
  task incarca_dr;
    input [2:0] sel;
    begin
      @(negedge clk);
      dr_sel = sel;
      ld_dr = 1;
      @(negedge clk);
      ld_dr = 0;
    end
  endtask

  //memoria[AR] <- DR (un ciclu de ceas)
  task scrie_memorie;
    begin
      @(negedge clk);
      we = 1;
      @(negedge clk);
      we = 0;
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

    //test 3-4: FETCH - citim instructiunea de la adresa din PC
    pc = 16'h0001;
    incarca_ar(0); //AR <- PC
    verifica(3, ar, 16'h0001);
    incarca_dr(0); //DR <- memoria[1]
    verifica(4, dr, 16'hABCD);

    //test 5-6: LOAD - citim de la adresa scrisa in instructiune
    imm = 10'h100;
    incarca_ar(1); //AR <- imm
    incarca_dr(0); //DR <- memoria[0x100]
    verifica(5, dr, 16'h5E28); //CCTGAGGA

    imm = 10'h101;
    incarca_ar(1);
    incarca_dr(0);
    verifica(6, dr, 16'h5EE8); //CCTGTGGA

    //test 7: STORE X la ultima adresa (0x3FF), apoi citim inapoi
    x = 16'hBEEF;
    imm = 10'h3FF;
    incarca_ar(1); //AR <- 0x3FF
    incarca_dr(1); //DR <- X
    scrie_memorie; //memoria[0x3FF] <- DR
    incarca_dr(0); //DR <- memoria[0x3FF]
    verifica(7, dr, 16'hBEEF);

    //test 8-9: fara we nu se scrie nimic
    y = 16'h1111;
    incarca_dr(2); //DR <- Y (dar nu scriem)
    verifica(8, dr, 16'h1111);
    incarca_dr(0); //citim iar 0x3FF
    verifica(9, dr, 16'hBEEF); //trebuie sa fie tot BEEF

    //test 10-11: PUSH AC pe stiva
    sp = 16'h03FE;
    ac = 16'hCAFE;
    incarca_ar(2); //AR <- SP
    verifica(10, ar, 16'h03FE);
    incarca_dr(3); //DR <- AC
    scrie_memorie; //memoria[SP] <- DR
    incarca_dr(0);
    verifica(11, dr, 16'hCAFE);

    //test 12: DR <- PC (salvarea adresei la JMP)
    pc = 16'h0123;
    incarca_dr(4);
    verifica(12, dr, 16'h0123);

    //test 13-15: codurile nefolosite dau 0
    incarca_dr(5);
    verifica(13, dr, 16'h0000);
    incarca_dr(7);
    verifica(14, dr, 16'h0000);
    incarca_ar(3);
    verifica(15, ar, 16'h0000);

    //test 16-17: adresele pe care nu le-am scris au ramas la fel
    imm = 10'h200;
    incarca_ar(1);
    incarca_dr(0);
    verifica(16, dr, 16'hCC00); //TATAAA

    imm = 10'h002;
    incarca_ar(1);
    incarca_dr(0);
    verifica(17, dr, 16'h0042);

    //test 18: fara ld_ar, AR nu se schimba
    pc = 16'h0077;
    @(negedge clk);
    @(negedge clk);
    verifica(18, ar, 16'h0002); //AR a ramas 0x002 de la testul 17

    $display("--Done: %0d erori--", erori);
    $stop;
  end

endmodule
