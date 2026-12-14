-- Imported from Lab 7 (VGA flags), flags.vhd: sync counters, HS/VS, x/y.
-- Changes on import: entity renamed flags -> screen; the KEY and flag ports and the
-- flag-drawing case statement removed. Visible-area colour logic goes where marked.

library ieee;
use ieee.std_logic_1164.all;   -- std_logic, std_logic_vector
use ieee.numeric_std.all;

entity screen is 

    port (
        clk : in std_logic;
        reset : in std_logic;
        VGA_HS : out std_logic;
        VGA_VS : out std_logic;
        VGA_R : out std_logic_vector(3 downto 0);
        VGA_G : out std_logic_vector(3 downto 0);
        VGA_B : out std_logic_vector(3 downto 0)
    );

end entity screen;

architecture Behavioral of screen is
signal h_count : unsigned(12 downto 0) := (others => '0');
signal v_count : unsigned(12 downto 0) := (others => '0');
signal red : std_logic_vector(3 downto 0) := (others => '0');
signal green : std_logic_vector(3 downto 0) := (others => '0');
signal blue : std_logic_vector(3 downto 0) := (others => '0');
signal x : unsigned(12 downto 0) := (others => '0');
signal y : unsigned(12 downto 0) := (others => '0');
signal brick_px, mortar_px : std_logic;


begin
    brick_inst : entity work.brick
        port map (
            clk => clk,
            reset => reset,
            x => x(9 downto 0),
            y => y(9 downto 0),
            clear_en => '0',
            clear_col => (others => '0'),
            clear_row => (others => '0'),
            brick_px => brick_px,
            mortar_px => mortar_px
        );



process(clk)
    begin
        if rising_edge(clk) then
            h_count <= h_count + 1;
            if h_count = 799 then
                h_count <= (others => '0');
                v_count <= v_count + 1;
                if v_count = 524 then
                    v_count <= (others => '0');
                end if;
            end if;

            if h_count >= 16 and h_count < 112 then
                VGA_HS <= '0';
            else
                VGA_HS <= '1';
            end if;

            if v_count >= 10 and v_count < 12 then
                VGA_VS <= '0';
            else
                VGA_VS <= '1';
            end if;
            -- x = 640
            -- y = 480
            if h_count >= 160 and v_count >= 45 then
                -- visible area (Lab 7 flag case removed): game pixel colours go here
                
                
                
                --^Ball and Paddle Above this line;
                if(brick_px = '1') then
                    red <= "1111";
                    green <= "0000";
                    blue <= "0000";
                elsif(mortar_px = '1') then-- white
                    red <= "1111";
                    green <= "1111";
                    blue <= "1111";
                else --black
                    red <= "0000";
                    green <= "0000";
                    blue <= "0000";
                end if;
            else
                red <= (others => '0');
                green <= (others => '0');
                blue <= (others => '0');
            end if;
        end if;
    end process;
                        
    VGA_R <= red;
    VGA_G <= green;
    VGA_B <= blue;

    x <= h_count - 160;
    y <= v_count - 45;

end architecture Behavioral;