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
        new_ball_key : in std_logic;
        accel : in std_logic_vector(15 downto 0);
        frame_clk : in std_logic;
        VGA_HS : out std_logic;
        VGA_VS : out std_logic;
        VGA_R : out std_logic_vector(3 downto 0);
        VGA_G : out std_logic_vector(3 downto 0);
        VGA_B : out std_logic_vector(3 downto 0);
        gpio : out std_logic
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
signal paddle_px : std_logic;
signal ball_px : std_logic;
signal ball_hits_paddle : std_logic;
signal ball_hits_brick : std_logic;
signal clear_en_bricks : std_logic := '0';

signal sound_paddle : std_logic;
signal sound_brick : std_logic;
signal sound_wall : std_logic;
signal sound_lose_life : std_logic;
signal sound_game_over: std_logic;

signal new_ball : std_logic;


begin
    brick_inst : entity work.brick
        port map (
            clk => clk,
            reset => reset,
            x => x(9 downto 0),
            y => y(9 downto 0),
            clear_en => clear_en_bricks,
            clear_col => (others => '0'),
            clear_row => (others => '0'),
            brick_px => brick_px,
            mortar_px => mortar_px
        );

    paddle_inst : entity work.paddle
        port map (
            clk => clk,
            reset => reset,
            accel => accel,
            frame_clk => frame_clk,
            x => x(9 downto 0),
            y => y(9 downto 0),
            paddle_px => paddle_px
        );

    ball_inst : entity work.ball
        port map (
            clk => clk,
            reset => reset,
            accel => accel,
            frame_clk => frame_clk,
            x => x(9 downto 0),
            y => y(9 downto 0),
            ball_px => ball_px,
            ball_hits_paddle => ball_hits_paddle,
            ball_hits_brick => ball_hits_brick,
            sound_wall => sound_wall,
            sound_lose_life => sound_lose_life,
            new_ball => new_ball,
            game_over => sound_game_over
        );

        sound_inst : entity work.sound
            port map (
                clk => clk,
                reset => reset,
                audio_out => gpio,
                paddle_hit => sound_paddle,
                brick_hit => sound_brick,
                dead => sound_lose_life,
                wall_hit => sound_wall,
                game_over => sound_game_over
            );
    debounce_inst : entity work.debouncer
        port map (
            clk => frame_clk,
            rst => reset,
            button => new_ball_key,
            pressed => new_ball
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
                if brick_px = '1' and ball_px = '1' then
                    clear_en_bricks <= '1';
                    sound_brick <= '1';
                else
                    clear_en_bricks <= '0';
                    sound_brick <= '0';
                end if;

                if paddle_px = '1' and ball_px = '1' then
                    sound_paddle <= '1';
                else
                    sound_paddle <= '0';
                end if;
                
                if brick_px = '1' and ball_px = '1' then
                    ball_hits_brick <= '1';
                    ball_hits_paddle <= '0';
                end if;

                if paddle_px = '1' and ball_px = '1' then
                    ball_hits_paddle <= '1';
                    ball_hits_brick <= '0';
                end if;
                
                
                --^Ball and Paddle Above this line;
                if(brick_px = '1') then
                    red <= "1111";
                    green <= "0000";
                    blue <= "0000";
                elsif(mortar_px = '1') then-- white
                    red <= "1111";
                    green <= "1111";
                    blue <= "1111";
                elsif(paddle_px = '1') then --blue
                    red <= "1000";
                    green <= "0101";
                    blue <= "0010";
                elsif(ball_px = '1') then --white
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