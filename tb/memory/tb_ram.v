module tb_ram;

  reg clk = 0;
  reg we = 0;
  reg [9:0] addr = 0;
  reg [15:0] din = 0;

  wire [15:0] dout;

  //memoria testata, incarcata din test.hex
  ram #(.INIT("tb/memory/test.hex")) dut(
    .clk(clk),
    .we(we),
    .addr(addr),
    .din(din),
    .dout(dout)
  );

  always #5 clk = ~clk; //ceasul se schimba la fiecare 5 unitati de timp

  integer erori = 0; //cate erori am gasit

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

    //test 1-3: citim valorile din test.hex
    addr = 10'h000; #1 verifica(1, dout, 16'h1234);
    addr = 10'h001; #1 verifica(2, dout, 16'hABCD);
    addr = 10'h100; #1 verifica(3, dout, 16'h5E28); //CCTGAGGA

    //test 4: scriem BEEF la 0x3FF, apoi citim
    @(negedge clk);
    addr = 10'h3FF;
    din = 16'hBEEF;
    we = 1;
    @(negedge clk); //a trecut un front pozitiv -> s-a scris
    we = 0;
    verifica(4, dout, 16'hBEEF);

    //test 5: fara we nu se scrie
    din = 16'h1111;
    @(negedge clk);
    @(negedge clk);
    verifica(5, dout, 16'hBEEF);

    //test 6: o adresa nescrisa a ramas la fel
    addr = 10'h200; #1 verifica(6, dout, 16'hCC00); //TATAAA

    $display("--Done: %0d erori--", erori);
    $stop;
  end

endmodule
