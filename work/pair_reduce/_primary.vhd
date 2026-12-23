library verilog;
use verilog.vl_types.all;
entity pair_reduce is
    generic(
        NB              : integer := 8;
        OP              : integer := 0
    );
    port(
        v               : in     vl_logic_vector;
        y               : out    vl_logic_vector
    );
end pair_reduce;
