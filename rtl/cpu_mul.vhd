library IEEE;
use IEEE.std_logic_1164.all;  
use IEEE.numeric_std.all;   

-- FES: upstream's altera_mult_add settings (64 x 64, signed or unsigned, no
-- input register, one output register) written as RTL for Agilex 5.
entity cpu_mul is
   port 
   (
      clk       : in  std_logic;
      sign      : in  std_logic;
      value1_in : in  std_logic_vector(63 downto 0);        
      value2_in : in  std_logic_vector(63 downto 0);      
      result    : out std_logic_vector(127 downto 0)
   );
end entity;

architecture arch of cpu_mul is
   signal value1  : signed(64 downto 0);
   signal value2  : signed(64 downto 0);
   signal product : signed(129 downto 0) := (others => '0');
begin 

   value1 <= signed((sign and value1_in(63)) & value1_in);
   value2 <= signed((sign and value2_in(63)) & value2_in);

   process (clk)
   begin
      if rising_edge(clk) then
         product <= value1 * value2;
      end if;
   end process;
   
   result <= std_logic_vector(product(127 downto 0));

end architecture;
