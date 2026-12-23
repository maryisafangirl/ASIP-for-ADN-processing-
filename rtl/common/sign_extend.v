//extensia semnului: copiem bitul de semn in bitii de sus
module sign_extend #(
    parameter win = 9,
    parameter wout = 16
) (
    input [win-1:0] in,
    output [wout-1:0] out
);
    assign out = {{(wout-win){in[win-1]}}, in};
endmodule
