module alu_tb;
    reg clk, rst;
    reg c_add, c_sub, c_mult, c_div;
    reg [15:0] x, y;
    wire [31:0] rez;
    wire ready;
    wire div_zero_err;
    
    alu uut (.clk(clk), .rst(rst), .c_add(c_add), .c_sub(c_sub), .c_mult(c_mult), .c_div(c_div), .x(x), .y(y), .rez(rez), .ready(ready), .div_zero_err(div_zero_err));
    
    always #5 clk = ~clk;

    //op: 0 = add, 1 = sub, 2 = mult, 3 = div
    task execute_alu(input [1:0] op, input [15:0] val_x, input [15:0] val_y);
        begin
            @(negedge clk);
            x = val_x;
            y = val_y;
            
            //activam doar semnalul corespunzator
            case(op)
                2'b00: c_add  = 1;
                2'b01: c_sub  = 1;
                2'b10: c_mult = 1;
                2'b11: c_div  = 1;
            endcase

            @(negedge clk); //asteptam un tact pentru ca alu sa detecteze frontul/load
            
            if (op >= 2'b10) begin//daca e inmultire sau impartire asteptam mai mult sa se termine 
                @(posedge clk);
                wait(ready == 1);
                @(negedge clk);
            end
            else begin
                @(negedge clk); //add si sub sunt instantanee
            end

            //afisare
            case(op)
                2'b00: $display("%d + %d = %d", val_x, val_y, rez);
                2'b01:  $display("%d - %d = %d", val_x, val_y, rez);
                2'b10: $display("%d * %d = %d", $signed(val_x), $signed(val_y), $signed(rez));
                2'b11:  begin
                        if (div_zero_err)
                          $display("ERROR: Division with 0 detected: %d / %d !", val_x, val_y);
                        else
                          $display("%d / %d = %d remainder %d", val_x, val_y, rez[15:0], rez[31:16]);
                        end
                default: $display("Operation not supported");
            endcase

            //resetare semnale de control
            {c_add, c_sub, c_mult, c_div} = 4'b0000;
            
            @(negedge clk); //buffer intre operatii
        end
    endtask

    initial begin
        //initializare
        clk = 0; 
        rst = 0;
        {c_add, c_sub, c_mult, c_div} = 4'b0000;
        x = 0; 
        y = 0;
        
        //reset hardware
        rst = 1;
        #20 
        rst = 0;
        #20 

        $display("--Testing--");

        execute_alu(2'b00, 10, 5);  // Add: 10 + 5
        execute_alu(2'b01, 20, 7);  // Sub: 20 - 7
        execute_alu(2'b10, 6, 4);   // Mult: 6 * 4
        execute_alu(2'b11, 40, 6);  // Div: 40 / 6
        execute_alu(2'b10, -16'd5, 16'd3); //Mult: -5 * 3
        execute_alu(2'b11, 25, 0); //Div cu 0
        
        $display("--Done--");
        $stop;
    end

endmodule