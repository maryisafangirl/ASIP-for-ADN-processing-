library verilog;
use verilog.vl_types.all;
entity popcount is
    port(
        v               : in     vl_logic_vector(15 downto 0);
        cnt             : out    vl_logic_vector(4 downto 0)
    );
end popcount;
