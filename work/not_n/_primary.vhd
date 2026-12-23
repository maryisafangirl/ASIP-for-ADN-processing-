library verilog;
use verilog.vl_types.all;
entity not_n is
    generic(
        w               : integer := 16
    );
    port(
        a               : in     vl_logic_vector;
        y               : out    vl_logic_vector
    );
end not_n;
