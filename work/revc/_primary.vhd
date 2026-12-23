library verilog;
use verilog.vl_types.all;
entity revc is
    generic(
        NB              : integer := 8
    );
    port(
        v               : in     vl_logic_vector;
        y               : out    vl_logic_vector
    );
end revc;
