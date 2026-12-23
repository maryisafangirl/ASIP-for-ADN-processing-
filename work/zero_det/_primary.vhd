library verilog;
use verilog.vl_types.all;
entity zero_det is
    port(
        v               : in     vl_logic_vector(15 downto 0);
        z               : out    vl_logic
    );
end zero_det;
