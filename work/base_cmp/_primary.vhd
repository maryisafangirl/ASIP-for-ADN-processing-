library verilog;
use verilog.vl_types.all;
entity base_cmp is
    generic(
        NB              : integer := 8
    );
    port(
        a               : in     vl_logic_vector;
        b               : in     vl_logic_vector;
        diff            : out    vl_logic_vector
    );
end base_cmp;
