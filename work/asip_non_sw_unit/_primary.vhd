library verilog;
use verilog.vl_types.all;
entity asip_non_sw_unit is
    port(
        clk             : in     vl_logic;
        rst             : in     vl_logic;
        flag_en         : in     vl_logic;
        ac              : in     vl_logic_vector(15 downto 0);
        x               : in     vl_logic_vector(15 downto 0);
        y               : in     vl_logic_vector(15 downto 0);
        r_val           : in     vl_logic_vector(15 downto 0);
        k               : in     vl_logic_vector(3 downto 0);
        win_ord         : in     vl_logic;
        bmatch_sel      : in     vl_logic;
        pop_sel         : in     vl_logic_vector(1 downto 0);
        res_sel         : in     vl_logic_vector(1 downto 0);
        asip_res        : out    vl_logic_vector(15 downto 0);
        flag_z_asip     : out    vl_logic
    );
end asip_non_sw_unit;
