//testam unitatea de control singura: noi dam opcode-ul si flag-urile
//si verificam la fiecare ciclu CAR si semnalele
module tb_control_unit;

  reg clk = 0;
  reg rst = 1;
  reg [5:0] opcode = 0;
  reg r = 0, ready = 1, div_zero = 0, z = 0, n = 0, c = 0, o = 0;

  wire ar_ld, idx, dr_ld, mem_wr, alu_en, ir_ld, x_ld, y_ld, input_sel;
  wire ac_ld, res_sel, flag_wr, pc_inr, pc_ld, pc_sel, sp_inc, sp_dec, halted;
  wire [1:0] ar_sel, b_sel;
  wire [2:0] dr_sel;
  wire [5:0] car;

  control_unit dut(
    .clk(clk), .rst(rst),
    .opcode(opcode), .r(r), .ready(ready), .div_zero(div_zero),
    .z(z), .n(n), .c(c), .o(o),
    .ar_ld(ar_ld), .idx(idx), .ar_sel(ar_sel), .dr_ld(dr_ld), .dr_sel(dr_sel), .mem_wr(mem_wr),
    .alu_en(alu_en), .b_sel(b_sel),
    .ir_ld(ir_ld), .x_ld(x_ld), .y_ld(y_ld), .input_sel(input_sel),
    .ac_ld(ac_ld), .res_sel(res_sel), .flag_wr(flag_wr),
    .pc_inr(pc_inr), .pc_ld(pc_ld), .pc_sel(pc_sel),
    .sp_inc(sp_inc), .sp_dec(sp_dec),
    .halted(halted), .car(car)
  );

  always #5 clk = ~clk;

  integer erori = 0;

  task verifica;
    input [8*28-1:0] nume;
    input [7:0] primit, asteptat;
    begin
      if (primit !== asteptat) begin
        $display("FAIL CAR=%0d %0s: primit %0d, asteptat %0d", car, nume, primit, asteptat);
        erori = erori + 1;
      end
    end
  endtask

  //un ciclu de ceas, apoi verificam CAR
  task pas;
    input [5:0] car_asteptat;
    begin
      @(posedge clk); #1;
      verifica("CAR", car, car_asteptat);
    end
  endtask

  //FETCH: adresele 0, 1, 2
  task fetch;
    input [5:0] op;
    input r_instr;
    input [5:0] adresa_rutina;
    begin
      verifica("FETCH0 CAR", car, 0);
      verifica("FETCH0 AR.LD", ar_ld, 1);
      verifica("FETCH0 ARSel = PC", ar_sel, 0);
      pas(1);
      verifica("FETCH1 DR.LD", dr_ld, 1);
      verifica("FETCH1 DRSel = MEM", dr_sel, 4);
      verifica("FETCH1 PC.INR", pc_inr, 1);
      opcode = op; //acum instructiunea e in DR
      pas(2);
      verifica("FETCH2 IR.LD", ir_ld, 1);
      r = r_instr; //IR se incarca la frontul urmator
      pas(adresa_rutina);
    end
  endtask

  task reset_cu;
    begin
      rst = 1; ready = 1; div_zero = 0; z = 0; n = 0; c = 0; o = 0; opcode = 0; r = 0;
      @(posedge clk); #1;
      rst = 0;
    end
  endtask

  integer i;

  initial begin
    $display("--Testing--");
    #2;
    reset_cu;

    //ADD Y: FETCH -> 8 -> FETCH
    $display("ADD Y");
    fetch(6'h01, 1, 8);
    verifica("ALU: alu_en", alu_en, 1);
    verifica("ALU: BSel = Y", b_sel, 1);
    verifica("ALU: AC.LD", ac_ld, 1);
    verifica("ALU: FlagWrite", flag_wr, 1);
    verifica("ALU: ResSel = ALU", res_sel, 0);
    pas(0);

    //CMP X: doar flag-uri
    $display("CMP X");
    fetch(6'h03, 0, 9);
    verifica("ALUF: BSel = X", b_sel, 0);
    verifica("ALUF: AC.LD = 0", ac_ld, 0);
    verifica("ALUF: FlagWrite", flag_wr, 1);
    pas(0);

    //ADDI: B = imediat
    $display("ADDI");
    fetch(6'h21, 0, 15);
    verifica("ALUI: BSel = IMM", b_sel, 2);
    verifica("ALUI: AC.LD", ac_ld, 1);
    pas(0);

    //LOAD Y, a: 3, 4, 5
    $display("LOAD Y");
    fetch(6'h20, 1, 3);
    verifica("LOAD: AR.LD", ar_ld, 1);
    verifica("LOAD: ARSel = IMM", ar_sel, 1);
    pas(4);
    verifica("LOAD: DRSel = MEM", dr_sel, 4);
    pas(5);
    verifica("LOAD: Y.LD", y_ld, 1);
    verifica("LOAD: X.LD = 0", x_ld, 0);
    verifica("LOAD: inputSel = DR", input_sel, 0);
    verifica("LOAD: FlagWrite = 0", flag_wr, 0);
    pas(0);

    //STORE X, a: 6, 7
    $display("STORE X");
    fetch(6'h24, 0, 6);
    verifica("STORE: ARSel = IMM", ar_sel, 1);
    verifica("STORE: DR.LD", dr_ld, 1);
    verifica("STORE: DRSel = X", dr_sel, 0);
    pas(7);
    verifica("STORE: MEM.WR", mem_wr, 1);
    verifica("STORE: DR.LD = 0", dr_ld, 0);
    pas(0);

    //LOAD foloseste adresa directa
    $display("LOAD fara index");
    fetch(6'h20, 0, 3);
    verifica("LOAD: IDX = 0", idx, 0);
    pas(4); pas(5); pas(0);

    //LOADX Y, a: 36, 37, 38
    $display("LOADX Y");
    fetch(6'h1E, 1, 36);
    verifica("LOADX: AR.LD", ar_ld, 1);
    verifica("LOADX: ARSel = IMM", ar_sel, 1);
    verifica("LOADX: IDX", idx, 1);
    pas(37);
    verifica("LOADX: DRSel = MEM", dr_sel, 4);
    verifica("LOADX: IDX = 0", idx, 0);
    pas(38);
    verifica("LOADX: Y.LD", y_ld, 1);
    pas(0);

    //STOREX X, a: 39, 40
    $display("STOREX X");
    fetch(6'h1F, 0, 39);
    verifica("STOREX: IDX", idx, 1);
    verifica("STOREX: ARSel = IMM", ar_sel, 1);
    verifica("STOREX: DRSel = X", dr_sel, 0);
    pas(40);
    verifica("STOREX: MEM.WR", mem_wr, 1);
    pas(0);

    //la salturi IDX trebuie sa fie 0
    $display("MUL X");
    fetch(6'h18, 0, 10);
    verifica("LUNG: IDX = 0", idx, 0);
    ready = 0; pas(11); ready = 1; pas(12); pas(0);

    //MUL X: 10, 11 cat timp ready = 0, apoi 12
    $display("MUL X");
    fetch(6'h18, 0, 10);
    verifica("LUNG: alu_en", alu_en, 1);
    ready = 0; //ALU ocupat din ciclul de start
    pas(11);
    for (i = 0; i < 5; i = i + 1) begin
      pas(11); //bucla de asteptare
      verifica("LUNG: alu_en in bucla", alu_en, 1);
    end
    ready = 1;
    pas(12);
    verifica("LUNG: AC.LD", ac_ld, 1);
    verifica("LUNG: alu_en", alu_en, 1);
    pas(0);

    //BRZ cu Z = 1: 21 -> 20 -> FETCH
    $display("BRZ (Z = 1)");
    z = 1;
    fetch(6'h26, 0, 21);
    pas(20);
    verifica("BRA: PC.LD", pc_ld, 1);
    verifica("BRA: PCSel = salt", pc_sel, 0);
    pas(0);

    //BRZ cu Z = 0: 21 -> 22 -> FETCH, fara PC.LD
    $display("BRZ (Z = 0)");
    z = 0;
    fetch(6'h26, 0, 21);
    pas(22);
    verifica("BRZ nu sare: PC.LD = 0", pc_ld, 0);
    pas(0);

    //BRN, BRC, BRO luate
    $display("BRN, BRC, BRO");
    n = 1; fetch(6'h27, 0, 23); pas(20); pas(0); n = 0;
    c = 1; fetch(6'h2B, 0, 25); pas(20); pas(0); c = 0;
    o = 1; fetch(6'h2E, 0, 27); pas(20); pas(0); o = 0;

    //JMP: 29, 30
    $display("JMP");
    fetch(6'h2F, 0, 29);
    verifica("JMP: ARSel = SP", ar_sel, 2);
    verifica("JMP: DRSel = PC", dr_sel, 3);
    pas(30);
    verifica("JMP: MEM.WR", mem_wr, 1);
    verifica("JMP: SP - 1", sp_dec, 1);
    verifica("JMP: PC.LD", pc_ld, 1);
    verifica("JMP: PCSel = salt", pc_sel, 0);
    pas(0);

    //RET: 31 .. 34
    $display("RET");
    fetch(6'h30, 0, 31);
    verifica("RET: SP + 1", sp_inc, 1);
    pas(32);
    verifica("RET: ARSel = SP", ar_sel, 2);
    pas(33);
    verifica("RET: DRSel = MEM", dr_sel, 4);
    pas(34);
    verifica("RET: PC.LD", pc_ld, 1);
    verifica("RET: PCSel = stiva", pc_sel, 1);
    pas(0);

    //MOVR Y: Y <- AC
    $display("MOVR Y");
    fetch(6'h3D, 1, 35);
    verifica("MOVR: Y.LD", y_ld, 1);
    verifica("MOVR: inputSel = AC", input_sel, 1);
    pas(0);

    //DIV cu impartitor 0: 10 -> ERR (13), ramane acolo
    $display("DIV cu 0");
    div_zero = 1;
    fetch(6'h19, 0, 10);
    pas(13);
    verifica("ERR: halted", halted, 1);
    pas(13);
    pas(13);

    //opcode nefolosit -> ERR
    $display("opcode nefolosit");
    reset_cu;
    fetch(6'h06, 0, 13);
    verifica("ERR: halted", halted, 1);

    //HLT -> 14, ramane acolo
    $display("HLT");
    reset_cu;
    fetch(6'h3F, 0, 14);
    pas(14);
    verifica("HLT: halted", halted, 1);

    $display("--Done: %0d erori--", erori);
    $stop;
  end

endmodule
