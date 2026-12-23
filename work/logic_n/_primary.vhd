library verilog;
use verilog.vl_types.all;
entity logic_n is
    generic(
        w               : integer := 16;
        OP              : integer := 0
    );
    port(
        a               : in     vl_logic_vector;
        b               : in     vl_logic_vector;
        y               : out    vl_logic_vector
    );
end logic_n;
