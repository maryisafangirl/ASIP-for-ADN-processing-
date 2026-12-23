//testbench pentru tot procesorul: rulam un program pana la HLT si verificam memoria
//PROG, EXP si STOP se pot schimba cu vsim -gPROG=... (STOP: 14 = HLT, 13 = ERR)
//cu +trace afiseaza fiecare instructiune
module tb_cpu;

  parameter PROG = "tb/cpu/programs/p1_alu.hex";
  parameter EXP = "tb/cpu/programs/p1_alu.exp";
  parameter STOP = 14;
  parameter MAX_CICLURI = 50000;

  reg clk = 0;
  reg rst = 1;
  wire halted;
  wire [15:0] pc, ac;

  cpu #(.PROG(PROG)) dut(.clk(clk), .rst(rst), .halted(halted), .pc(pc), .ac(ac));

  always #5 clk = ~clk;

  reg [15:0] asteptat [0:1023];
  integer i, cicluri, instructiuni, erori, verificate;
  reg trace;

  //la CAR = 2 instructiunea e in DR si PC e deja incrementat
  always @(posedge clk)
    if (trace && !rst && dut.cu.car == 2)
      $display("  PC=%03h  instr=%04h  AC=%04h  X=%04h  Y=%04h  ZNCO=%b%b%b%b  SP=%03h",
               pc - 16'd1, dut.dp.dr, ac, dut.dp.x, dut.dp.y,
               dut.dp.z, dut.dp.n, dut.dp.c, dut.dp.o, dut.dp.sp);

  initial begin
    trace = $test$plusargs("trace");
    for (i = 0; i < 1024; i = i + 1) asteptat[i] = 16'bx;
    if (EXP != "") $readmemh(EXP, asteptat);
    erori = 0; verificate = 0; cicluri = 0; instructiuni = 0;
    $display("--Testing %0s--", PROG);

    #12 rst = 0;

    while (!halted && cicluri < MAX_CICLURI) begin
      @(posedge clk); #1;
      cicluri = cicluri + 1;
      if (dut.cu.car == 2) instructiuni = instructiuni + 1;
    end

    if (!halted) begin
      $display("FAIL: nu s-a oprit dupa %0d cicluri", MAX_CICLURI);
      erori = erori + 1;
    end else if (dut.cu.car !== STOP) begin
      $display("FAIL: oprit in microrutina %0d, asteptat %0d", dut.cu.car, STOP);
      erori = erori + 1;
    end

    //dupa toate JMP-urile si RET-urile stiva trebuie sa fie la loc
    if (dut.dp.sp !== 16'h03FF) begin
      $display("FAIL: SP = %h la final, asteptat 03FF", dut.dp.sp);
      erori = erori + 1;
    end

    //verificam doar adresele care sunt in .exp
    for (i = 0; i < 1024; i = i + 1)
      if ((^asteptat[i]) !== 1'bx) begin
        verificate = verificate + 1;
        if (dut.dp.mem_unit.mem_inst.mem[i] !== asteptat[i]) begin
          $display("FAIL: MEM[%03h] = %h, asteptat %h", i, dut.dp.mem_unit.mem_inst.mem[i], asteptat[i]);
          erori = erori + 1;
        end
      end

    $display("  final: PC=%03h AC=%04h X=%04h Y=%04h ZNCO=%b%b%b%b SP=%03h",
             pc, ac, dut.dp.x, dut.dp.y, dut.dp.z, dut.dp.n, dut.dp.c, dut.dp.o, dut.dp.sp);

    $display("--Done: %0d instructiuni, %0d cicluri, %0d locatii verificate, %0d erori--",
             instructiuni, cicluri, verificate, erori);
    $stop;
  end

endmodule
