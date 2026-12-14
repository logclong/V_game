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
        ball_px : out std_logic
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
    signal vertical_dir : std_logic := '1'; -- 1 for down, 0

begin
    process(frame_clk, reset)
    begin
        

        if reset = '0' then
            ball_x_pos <= "00100111011";
            ball_y_pos <= "000011110000";
         
        elsif rising_edge(frame_clk) then
            if ball_hits_paddle = '1' then
                vertical_dir <= '1'; -- Reverse vertical direction on paddle hit
            end if;
            if ball_hits_brick = '1' then
                vertical_dir <= '0'; -- Reverse vertical direction on brick hit
            end if;
            --ball_horizontal <= y(2 downto 0);
            if ball_x_pos = 0 then
                horizontal_dir <= '1'; -- Change direction to right if ball hits left wall
            elsif ball_x_pos >= 560 then
                horizontal_dir <= '0'; -- Change direction to left if ball hits right wall
            end if;
            if horizontal_dir = '1' and ball_x_pos + ball_left_speed < 560 then
                ball_x_pos <= ball_x_pos + ball_left_speed; -- Move left based on accelerometer input
            elsif horizontal_dir = '0' and ball_x_pos > ball_right_speed then
                ball_x_pos <= ball_x_pos - ball_right_speed; -- Move right based on accelerometer input
            end if;

            if vertical_dir = '0' and ball_y_pos + ball_down_speed < 480 then
                ball_y_pos <= ball_y_pos + ball_down_speed; -- Move down based on accelerometer input
            elsif vertical_dir = '1' and ball_y_pos > ball_up_speed then
                ball_y_pos <= ball_y_pos - ball_up_speed; -- Move up based on accelerometer input
            end if;
            
           
        end if;

    end process;

    ball_right_speed <= to_unsigned(3, 11);
    ball_left_speed <= to_unsigned(3, 11);
    ball_up_speed <= to_unsigned(3, 11);
    ball_down_speed <= to_unsigned(3, 11);

    ball_px <= '1' when (x >= ball_x_pos and x < ball_x_pos + 10 and y >= ball_y_pos and y < ball_y_pos + 10) else '0';

end Behavioral;

