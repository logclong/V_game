--Logan, brick Generator
--640/16 = 40 240/8=30
--col = x/16-> x(9 downto 4) px in cell = x(3 downto 0)
--row = y/8-> y(8 downto 3) px in cell = y(2 downto 0)
--Mortar = bottom 1px and right 1px of each cell
--y(3) +8
--Bottom y = 240
--half mortar = goes black
--edge bricks = whole brick

library ieee;
use ieee.std_logic_1164.all;   -- std_logic, std_logic_vector
use ieee.numeric_std.all;

entity brick is
    port(  
        clk : in std_logic;
        reset : in std_logic;
        x, y : in unsigned(9 downto 0);
        clear_en : in std_logic;
        clear_col : in std_logic_vector(4 downto 0);
        clear_row : in std_logic_vector(5 downto 0);
        brick_px : out std_logic_vector;
        mortar_px : out std_logic_vector;
    )
end entity brick;

architecture Behavioral of brick is
    brick_px <= 0;
    mortar_px <= 0;
end Behavioral;