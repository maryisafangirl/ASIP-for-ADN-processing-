module top_alu_fsm(
  input clk, rst, //semnale de tact si reset
  input b, e, load, //begin -> operatia poate incepe; end -> operatia s-a terminat cu succes; load -> se incarca urmatorul set de intrari
  input [1:0] op_code, //codul care va fi decodat pentru a indica operatia dorita
  input [15:0] x, y,  //operanzii
  output [31:0] rez, //rezultatul
  output div_zero_err //semnaleaza daca incearca sa se imparta la 0
);

  //fire interne (legatura FSM -> ALU)
  wire c_add, c_sub, c_mult, c_div;
  wire write_enable;
  
  wire [31:0] alu_rez_intern; //fir temporar pentru ce calculeaza ALU
  wire alu_ready;
  
  //registrii pentru x si y
  wire [15:0] x_reg, y_reg;
  register #(.w(16)) rx(.clk(clk), .load(load), .rst(rst), .d(x), .q(x_reg));
  register #(.w(16)) ry(.clk(clk), .load(load), .rst(rst), .d(y), .q(y_reg));

  //instanta FSM
  fsm control_unit(
    .clk(clk),
    .rst(rst),
    .b(b),
    .e(e),
    .load(load),
    .op_code(op_code),
    .c_add(c_add),
    .c_sub(c_sub),
    .c_mult(c_mult),
    .c_div(c_div),
    .write_enable(write_enable)
  );

  //instanta ALU
  alu datapath(
    .clk(clk),
    .rst(rst),
    .c_add(c_add),
    .c_sub(c_sub),
    .c_mult(c_mult),
    .c_div(c_div),
    .x(x_reg),
    .y(y_reg),
    .rez(alu_rez_intern),
    .ready(alu_ready),
    .div_zero_err(div_zero_err)
  );
  
  register #(.w(32)) reg_iesire(
    .clk(clk),
    .load(write_enable),
    .rst(rst),
    .d(alu_rez_intern),
    .q(rez)
  );

endmodule
