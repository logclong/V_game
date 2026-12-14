-- Imported from Lab 3 (Random Number Generator), random_gen.vhd: 16-bit LFSR with zero insertion.
-- Changes on import: board ports became module ports (MAX10_CLK1_50 -> clk, KEY(0) -> reset);
-- the KEY(1) start/stop gate removed so it runs every clock; the HEX0/HEX1 displays removed and
-- the register brought out on rand_out instead. The LFSR logic itself is unchanged.

library ieee;
use ieee.std_logic_1164.all;   -- std_logic, std_logic_vector
use ieee.numeric_std.all;

entity random_gen is

	port (
		clk : in  std_logic; -- clock
		reset : in  std_logic; -- active low reset
		rand_out : out std_logic_vector(15 downto 0) -- current random number
	);
end entity random_gen;

architecture Behavioral of random_gen is

signal rand_num : std_logic_vector(15 downto 0) := x"5555"; -- initial random number
signal carry_bit : std_logic := '0'; -- feedback bit for LFSR
signal zero_bit : std_logic := '0'; -- to check if all bits are zero

begin
	process (clk, reset)
	begin
		if reset = '0' then
            rand_num <= x"5555";
            carry_bit <= '0';
            zero_bit <= '0';
		elsif rising_edge(clk) then
		    -- x^16 + x^11 + x^8 + x^5 + x^3 + 1
            carry_bit <= rand_num(11) xor rand_num(8) xor rand_num(5) xor rand_num(3) xor rand_num(0);
            if rand_num = x"0001" then
                zero_bit <= '1';
            end if;

            if zero_bit = '1' then
                if rand_num = x"0000" then
                    rand_num <= x"8000";
                    zero_bit <= '0';
                    carry_bit <= '0';
                else
                    rand_num <= x"0000";
                end if;

            else
                rand_num <= std_logic_vector(shift_right(unsigned(rand_num), 1));
                rand_num(15) <= carry_bit;
            end if;

		end if;


	end process;

    rand_out <= rand_num;

end architecture Behavioral;
