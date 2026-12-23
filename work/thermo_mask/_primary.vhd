library verilog;
use verilog.vl_types.all;
entity thermo_mask is
    port(
        k               : in     vl_logic_vector(3 downto 0);
        m               : out    vl_logic_vector(7 downto 0)
    );
end thermo_mask;
