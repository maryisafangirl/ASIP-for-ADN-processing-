module alu_tb;

  reg clk = 0;
  reg rst = 1;
  reg [4:0] op = 0;
  reg [15:0] a = 0, b = 0;

  wire [15:0] rez;
  wire z, n, c, o, ready, div_zero_err;

  alu dut(.clk(clk), .rst(rst), .op(op), .a(a), .b(b), .rez(rez),
          .z(z), .n(n), .c(c), .o(o), .ready(ready), .div_zero_err(div_zero_err));

  always #5 clk = ~clk;

  integer erori = 0, teste = 0;

  //model de referinta, scris independent (operatori Verilog, nu module din proiect)
  //intoarce {c, o, rez}
  function [17:0] model;
    input [4:0] f_op;
    input [15:0] x, y;
    integer sx, sy, s;
    reg [15:0] r;
    reg fc, fo;
    begin
      sx = $signed(x);
      sy = $signed(y);
      r = 0; fc = 0; fo = 0;
      case (f_op)
        1:      begin s = sx + sy; r = x + y; fc = ({1'b0, x} + {1'b0, y}) > 17'hFFFF; fo = (s > 32767) || (s < -32768); end
        2, 3:   begin s = sx - sy; r = x - y; fc = (x < y); fo = (s > 32767) || (s < -32768); end
        4:      begin r = x + 1; fc = (x == 16'hFFFF); fo = (x == 16'h7FFF); end
        5:      begin r = x - 1; fc = (x == 16'h0000); fo = (x == 16'h8000); end
        8, 12:  r = x & y;
        9:      r = x | y;
        10:     r = x ^ y;
        11:     r = ~x;
        13:     r = y;
        16:     begin r = x >> 1; fc = x[0]; end
        17:     begin r = x << 1; fc = x[15]; end
        18:     begin r = (x >> 1) | (x << 15); fc = x[0]; end
        19:     begin r = (x << 1) | (x >> 15); fc = x[15]; end
        24:     begin s = sx * sy; r = s; fc = (s > 32767) || (s < -32768); fo = fc; end
        25:     r = x / y;
        26:     r = x % y;
        default: r = x + y; //NOP: sumatorul calculeaza a + b, rezultatul nu e folosit
      endcase
      model = {fc, fo, r};
    end
  endfunction

  //nume pentru afisare
  function [8*3-1:0] nume;
    input [4:0] f_op;
    case (f_op)
      0: nume = "NOP"; 1: nume = "ADD"; 2: nume = "SUB"; 3: nume = "CMP"; 4: nume = "INC"; 5: nume = "DEC";
      8: nume = "AND"; 9: nume = "OR "; 10: nume = "XOR"; 11: nume = "NOT"; 12: nume = "TST"; 13: nume = "MOV";
      16: nume = "LSR"; 17: nume = "LSL"; 18: nume = "RSR"; 19: nume = "RSL";
      24: nume = "MUL"; 25: nume = "DIV"; 26: nume = "MOD"; default: nume = "???";
    endcase
  endfunction

  //compara iesirile ALU cu modelul
  task compara;
    input [4:0] f_op;
    input [15:0] x, y;
    input afiseaza;
    reg [17:0] m;
    begin
      m = model(f_op, x, y);
      teste = teste + 1;
      if (rez !== m[15:0] || c !== m[17] || o !== m[16] || z !== (m[15:0] == 0) || n !== m[15]) begin
        erori = erori + 1;
        $display("FAIL %s %h, %h: rez=%h ZNCO=%b%b%b%b | asteptat rez=%h ZNCO=%b%b%b%b",
                 nume(f_op), x, y, rez, z, n, c, o, m[15:0], m[15:0] == 0, m[15], m[17], m[16]);
      end
      else if (afiseaza)
        $display("PASS %s %h, %h = %h  ZNCO=%b%b%b%b", nume(f_op), x, y, rez, z, n, c, o);
    end
  endtask

  //o operatie: un ciclu NOP inainte (ca operatiile lungi sa aiba front), apoi operatia
  task executa;
    input [4:0] f_op;
    input [15:0] x, y;
    input afiseaza;
    integer cicluri;
    begin
      @(negedge clk);
      op = 0;
      @(negedge clk);
      op = f_op; a = x; b = y;
      #1;
      if (f_op == 24 || ((f_op == 25 || f_op == 26) && y != 0)) begin
        //operatie lunga: ready trebuie sa fie 0 deja in ciclul de start
        if (ready !== 1'b0) begin
          erori = erori + 1;
          $display("FAIL %s: ready nu e 0 in ciclul de start", nume(f_op));
        end
        cicluri = 0;
        while (ready !== 1'b1 && cicluri < 40) begin
          @(posedge clk); #1;
          cicluri = cicluri + 1;
        end
        if (afiseaza) $display("     %s gata dupa %0d cicluri", nume(f_op), cicluri);
        compara(f_op, x, y, afiseaza);
      end
      else if (f_op == 25 || f_op == 26) begin
        //impartire la 0: eroare si ready imediat
        teste = teste + 1;
        if (div_zero_err !== 1'b1 || ready !== 1'b1) begin
          erori = erori + 1;
          $display("FAIL %s cu 0: div_zero_err=%b ready=%b", nume(f_op), div_zero_err, ready);
        end
        else if (afiseaza)
          $display("PASS %s %h, 0 -> div_zero_err=1, ready=1", nume(f_op), x);
      end
      else
        compara(f_op, x, y, afiseaza);
    end
  endtask

  integer i, k, j;
  reg [4:0] coduri [0:18];
  initial begin
    coduri[0]=0;  coduri[1]=1;  coduri[2]=2;  coduri[3]=3;  coduri[4]=4;  coduri[5]=5;
    coduri[6]=8;  coduri[7]=9;  coduri[8]=10; coduri[9]=11; coduri[10]=12; coduri[11]=13;
    coduri[12]=16; coduri[13]=17; coduri[14]=18; coduri[15]=19;
    coduri[16]=24; coduri[17]=25; coduri[18]=26;
  end

  initial begin
    $display("--Testing--");
    #12 rst = 0;

    $display("-- cazuri limita --");
    executa(1, 16'h0005, 16'h0003, 1);   //ADD simplu
    executa(1, 16'h7FFF, 16'h0001, 1);   //ADD depasire cu semn
    executa(1, 16'hFFFF, 16'h0001, 1);   //ADD transport, rezultat 0
    executa(2, 16'h0005, 16'h000A, 1);   //SUB negativ, imprumut
    executa(2, 16'h8000, 16'h0001, 1);   //SUB depasire cu semn
    executa(3, 16'd42, 16'd42, 1);       //CMP egale -> Z
    executa(4, 16'h7FFF, 16'h0000, 1);   //INC depasire
    executa(4, 16'hFFFF, 16'h0000, 1);   //INC transport
    executa(5, 16'h0000, 16'h0000, 1);   //DEC imprumut
    executa(5, 16'h8000, 16'h0000, 1);   //DEC depasire
    executa(8, 16'hF0F0, 16'hFF00, 1);   //AND
    executa(9, 16'hF0F0, 16'h0F00, 1);   //OR
    executa(10, 16'hF0F0, 16'hFF00, 1);  //XOR
    executa(11, 16'hF0F0, 16'h0000, 1);  //NOT
    executa(12, 16'h00F0, 16'h0F00, 1);  //TST fara biti comuni -> Z
    executa(13, 16'h1234, 16'hBEEF, 1);  //MOV
    executa(16, 16'h8001, 16'h0000, 1);  //LSR
    executa(17, 16'h8001, 16'h0000, 1);  //LSL
    executa(18, 16'h8001, 16'h0000, 1);  //RSR
    executa(19, 16'h8001, 16'h0000, 1);  //RSL
    executa(24, 16'd300, 16'd7, 1);      //MUL
    executa(24, -16'd5, 16'd3, 1);       //MUL negativ
    executa(24, 16'd300, 16'd300, 1);    //MUL care nu incape pe 16 biti
    executa(25, 16'd40000, 16'd7, 1);    //DIV
    executa(26, 16'd40000, 16'd7, 1);    //MOD
    executa(25, 16'd5, 16'd0, 1);        //DIV cu 0
    executa(26, 16'd5, 16'd0, 1);        //MOD cu 0

    $display("-- valori aleatoare --");
    for (k = 1; k < 19; k = k + 1) begin  //fara NOP: iesirea lui nu e folosita (AC.LD = FlagWrite = 0)
      j = coduri[k];
      for (i = 0; i < ((j >= 24) ? 30 : 300); i = i + 1)
        executa(j, $random, (j >= 25) ? ($random | 1) : $random, 0);
    end

    $display("--Done: %0d teste, %0d erori--", teste, erori);
    $stop;
  end

endmodule
