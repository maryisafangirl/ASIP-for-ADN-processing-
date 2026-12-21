library verilog;
use verilog.vl_types.all;
entity counter_5bit is
    port(
        clk             : in     vl_logic;
        rst             : in     vl_logic;
        start           : in     vl_logic;
        under_16        : in     vl_logic;
        count           : out    vl_logic_vector(4 downto 0)
    );
end counter_5bit;
