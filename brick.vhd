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
    signal x_shifted : unsigned(9 downto 0);

    signal wall_size : std_logic;

    begin
         --single brick generator
        brick_horizontal <= y(2 downto 0);
    
        mortar_temp <= '1' when (brick_vertical = "1111" or brick_horizontal = "111") else '0'; --Mortar indicator
        brick_temp <= '1' when (mortar_temp = '0') else '0'; --Brick indicator
       

        --Staggered brick pattern
        x_shifted <= x + 8 when (y(3) = '1') else x; --Shift x by 8 for odd rows
        brick_vertical <= x_shifted(3 downto 0);

        --wall size
        wall_size <= '1' when (y < 240) else '0'; --Wall size indicator

        --wall ouput
        brick_px <= brick_temp and wall_size;
        mortar_px <= mortar_temp and wall_size;
    
end Behavioral;