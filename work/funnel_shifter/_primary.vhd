library verilog;
use verilog.vl_types.all;
entity funnel_shifter is
    port(
        x               : in     vl_logic_vector(15 downto 0);
        y               : in     vl_logic_vector(15 downto 0);
        ord             : in     vl_logic;
        k               : in     vl_logic_vector(2 downto 0);
        \out\           : out    vl_logic_vector(15 downto 0)
    );
end funnel_shifter;
