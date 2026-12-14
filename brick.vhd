--Logan, brick Generator
--640/16 = 40 240/8=30
--col = x/16-> x(9 downto 4) px in cell = x(3 downto 0)
--row = y/8-> y(7 downto 3) px in cell = y(2 downto 0)
--Mortar = bottom 1px and right 1px of each cell
--y(3) +8
--Bottom y = 240
--half mortar = goes black
--edge bricks = whole brick
-- Cell 0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15
-- 0    R R R R R R R R R R R  R  R  R  R  W
-- 1    R R R R R R R R R R R  R  R  R  R  W
-- 2    R R R R R R R R R R R  R  R  R  R  W
-- 3    R R R R R R R R R R R  R  R  R  R  W
-- 4    R R R R R R R R	R R	R  R  R  R  R  W
-- 5   	R R	R R	R R	R R	R R	R  R  R  R  R  W
-- 6    W W W W W W W W W W W  W  W  W  W  W

library ieee;
use ieee.std_logic_1164.all;   -- std_logic, std_logic_vector
use ieee.numeric_std.all;

entity brick is
    port(  
        clk : in std_logic;
        reset : in std_logic;
        x, y : in unsigned(9 downto 0);
        clear_en : in std_logic;
        clear_col : in std_logic_vector(5 downto 0);
        clear_row : in std_logic_vector(4 downto 0);
        brick_px : out std_logic;
        mortar_px : out std_logic
    );
end entity brick;

architecture Behavioral of brick is
    signal brick_vertical : unsigned(3 downto 0); --0-15 #15
    signal brick_horizontal : unsigned(2 downto 0); --0-6 #7

    signal brick_temp, mortar_temp : std_logic;

    begin
        


        brick_vertical <= y(3 downto 0);
        brick_horizontal <= x(2 downto 0);
    
        mortar_temp <= '1' when (brick_vertical = "111" or brick_horizontal = "1111") else '0'; --Mortar indicator
        brick_temp <= '1' when (mortar_temp = '0') else '0'; --Brick indicator

        mortar_px <= mortar_temp;
        brick_px <= brick_temp;

end Behavioral;