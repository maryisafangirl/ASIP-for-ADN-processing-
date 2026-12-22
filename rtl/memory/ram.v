module ram #(
    parameter w = 16, //cati biti are o locatie
    parameter aw = 10, //cati biti are adresa
    parameter INIT = "prog.hex" //fisierul cu programul
) (
    input clk,
    input we, //1 = scrie in memorie
    input [aw-1:0] addr, //adresa locatiei
    input [w-1:0] din, //ce scriem
    output [w-1:0] dout //ce citim
);

    localparam NR_LOC = 2**aw; //numarul de locatii: 2^10 = 1024

    reg [w-1:0] mem [0:NR_LOC-1]; //NR_LOC locatii, fiecare pe w biti

    //la pornire incarcam programul din fisier
    initial begin
        $readmemh(INIT, mem);
    end

    //scrierea se face pe frontul pozitiv, doar daca we e activ
    always @(posedge clk) begin
        if (we)
            mem[addr] <= din;
    end

    //citirea e asincrona: iesirea arata mereu ce e la adresa addr
    assign dout = mem[addr];

endmodule
