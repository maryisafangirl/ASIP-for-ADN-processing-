library verilog;
use verilog.vl_types.all;
entity mux4_1 is
    generic(
        w               : integer := 16
    );
    port(
        i0              : in     vl_logic_vector;
        i1              : in     vl_logic_vector;
        i2              : in     vl_logic_vector;
        i3              : in     vl_logic_vector;
        sel             : in     vl_logic_vector(1 downto 0);
        \out\           : out    vl_logic_vector
    );
end mux4_1;
