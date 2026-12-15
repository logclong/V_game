library ieee;
use ieee.std_logic_1164.all;   -- std_logic, std_logic_vector
use ieee.numeric_std.all;

entity ball is 

    port(
        clk : in std_logic;
        frame_clk : in std_logic;
        reset : in std_logic;
        accel : in std_logic_vector(15 downto 0);
        x, y : in unsigned(9 downto 0);
        ball_hits_paddle : in std_logic;
        ball_hits_brick : in std_logic;
        ball_px : out std_logic;
        game_over : out std_logic;
        sound_wall : out std_logic;
        sound_lose_life : out std_logic;
        new_ball : in std_logic
    );
end entity ball;


architecture Behavioral of ball is

    signal ball_vertical : unsigned(5 downto 0);
    signal ball_horizontal : unsigned(40 downto 0);

    signal ball_x_pos : unsigned(10 downto 0) := "00100111011";
    signal ball_y_pos : unsigned(11 downto 0) := "000011110000";

    signal ball_right_speed : unsigned(10 downto 0);
    signal ball_left_speed : unsigned(10 downto 0);
    signal ball_up_speed : unsigned(10 downto 0);
    signal ball_down_speed : unsigned(10 downto 0);

    signal horizontal_dir : std_logic := '1'; -- 1 for right, 0 for left
    signal vertical_dir : std_logic := '0'; -- 0 for down
    signal fall_straight : std_logic := '1'; -- 1 for straight down, 0 for diagonal

    signal reset_ball : std_logic := '1';
    signal lives : unsigned(3 downto 0) := "0100"; -- 5 lives

    signal rand : std_logic_vector(15 downto 0);
    signal new_rand : std_logic_vector(15 downto 0);
    signal rand_right : unsigned(10 downto 0);
    signal rand_left : unsigned(10 downto 0);

    signal game_over_reg : std_logic := '0';
    signal starting_ball : std_logic := '1';

begin

    random_gen_inst : entity work.random_gen
        port map (
            clk => clk,
            reset => reset,
            rand_out => rand
        );
    process(frame_clk, reset)
    begin

        if reset = '0' then
            ball_x_pos <= "00100111011";
            ball_y_pos <= "000011110100";
            horizontal_dir <= '1';
            starting_ball <= '1';
            vertical_dir <= '0';
            lives <= "0100"; -- Reset lives to 5
            game_over_reg <= '0';
            sound_wall <= '0';
            sound_lose_life <= '0';
            fall_straight <= '1';
            reset_ball <= '1'; -- Reset the ball position on reset
         
        elsif rising_edge(frame_clk) then
            if reset_ball = '1' then
                ball_x_pos <= "00100111011";
                ball_y_pos <= "000011110100";
                horizontal_dir <= '1';
                vertical_dir <= '0';
                fall_straight <= '1';
                if new_ball = '1' then
                    reset_ball <= '0'; -- Clear the reset signal after resetting the ball position
                end if;
                sound_lose_life <= '0'; -- Clear the lose life sound signal after resetting the ball position
            else
            
                if ball_hits_paddle = '1' and vertical_dir <= '0' then
                    new_rand <= rand; -- Capture the random value when the ball hits the paddle
                    ball_right_speed <= rand_right; -- Randomize speed on paddle hit
                    ball_left_speed <= rand_left; -- Randomize speed on paddle hit
                    fall_straight <= '0';
                    vertical_dir <= '1'; -- Reverse vertical direction on paddle hit
                end if;
                if ball_hits_brick = '1' then
                    vertical_dir <= '0'; -- Reverse vertical direction on brick hit
                end if;
                --ball_horizontal <= y(2 downto 0);
                if ball_x_pos < 10 then
                    horizontal_dir <= '1'; -- Change direction to right if ball hits left wall
                    sound_wall <= '1'; -- Trigger wall hit sound
                elsif ball_x_pos >= 630 then 
                    horizontal_dir <= '0'; -- Change direction to left if ball hits right wall
                    sound_wall <= '1'; -- Trigger wall hit sound
                else
                    sound_wall <= '0'; -- No wall hit sound
                end if;
                
                if fall_straight = '0' and game_over_reg = '0' then
                    if horizontal_dir = '1' and ball_x_pos + ball_right_speed < 640 then
                        ball_x_pos <= ball_x_pos + ball_right_speed; -- Move left based on accelerometer input
                    elsif horizontal_dir = '0' and ball_x_pos > ball_left_speed then
                        ball_x_pos <= ball_x_pos - ball_left_speed; -- Move right based on accelerometer input
                    end if;
                end if;

                if vertical_dir = '0' and ball_y_pos + ball_down_speed < 480 then
                    ball_y_pos <= ball_y_pos + ball_down_speed; -- Move down based on accelerometer input
                elsif vertical_dir = '1' and ball_y_pos > ball_up_speed then
                    ball_y_pos <= ball_y_pos - ball_up_speed; -- Move up based on accelerometer input
                end if;

                if vertical_dir = '1' and ball_y_pos <= ball_up_speed then
                    vertical_dir <= '0'; -- Change direction to down if ball hits top wall
                end if;

                if ball_y_pos + ball_down_speed >= 480 then
                    if lives = 0 then
                        game_over_reg <= '1'; -- Game over if no lives left
                    else
                        reset_ball <= '1'; -- Ball has fallen below the paddle, reset ball position
                        lives <= lives - 1; -- Decrease lives by 1
                        sound_lose_life <= '1'; -- Trigger lose life sound
                        starting_ball <= '0'; -- Set starting_ball to '1' to indicate the ball is being reset
                    end if;
                end if;
            end if;
            
           
        end if;

    end process;

    ball_up_speed <= to_unsigned(2, 11);
    ball_down_speed <= to_unsigned(2, 11);

    game_over <= game_over_reg;

    rand_right <= to_unsigned(to_integer(unsigned(new_rand(0 downto 0))), 11)+1; -- Randomize speed on paddle hit
    rand_left <= to_unsigned(to_integer(unsigned(new_rand(1 downto 1))), 11)+1;

    ball_px <= '1' when (x >= ball_x_pos and x < ball_x_pos + 10 and y >= ball_y_pos and y < ball_y_pos + 10 and ((reset_ball = '0' and game_over_reg = '0') or starting_ball = '1')) else '0';

end Behavioral;

