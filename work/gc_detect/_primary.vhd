library verilog;
use verilog.vl_types.all;
entity gc_detect is
    generic(
        NB              : integer := 8
    );
    port(
        v               : in     vl_logic_vector;
        gc              : out    vl_logic_vector
    );
end gc_detect;
