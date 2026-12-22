module counter_5bit(
    input clk,
    input rst,
    input start, //semnal care indica daca trebuie initializat contorul
    input under_16, //semnal care indica daca counter a atins sau nu valoare > 16
    output reg [4:0]count //contorul
    );
    
    always @(posedge clk or posedge rst) begin
        if (rst)
          count <= 5'd16; //pentru flag_cnt cande e intre operatii
        else if (start) //daca e la inceput initializam
          count <= 5'b0;
        else if (under_16) //daca e sub 16, adunam 1 pentru a mai face un pas de algoritm
          count <= count + 1'b1;
    end
    
endmodule