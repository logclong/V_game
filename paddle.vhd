library ieee;
use ieee.std_logic_1164.all;   -- std_logic, std_logic_vector
use ieee.numeric_std.all;

entity paddle is 

    port(
        clk : in std_logic;
        frame_clk : in std_logic;
        reset : in std_logic;
        accel : in std_logic_vector(15 downto 0);
        x, y : in unsigned(9 downto 0);
        paddle_px : out std_logic
    );
end entity paddle;

architecture Behavioral of paddle is

    signal paddle_vertical : unsigned(5 downto 0);
    signal paddle_horizontal : unsigned(40 downto 0);

    signal paddle_x_pos : unsigned(10 downto 0) := "00100111011";
    signal paddle_y_pos : unsigned(11 downto 0) := "000111010000";

    signal paddle_right_speed : unsigned(10 downto 0);
    signal paddle_left_speed : unsigned(10 downto 0);

begin
    
    process(frame_clk, reset)
    begin
        if reset = '0' then
            paddle_x_pos <= (others => '0');
         
        elsif rising_edge(frame_clk) then
            --paddle_horizontal <= y(2 downto 0);
            if accel(15) = '1' and paddle_x_pos + paddle_left_speed < 600 then
                paddle_x_pos <= paddle_x_pos + paddle_left_speed; -- Move left based on accelerometer input
            elsif accel(15) = '0' and paddle_x_pos > paddle_right_speed then
                paddle_x_pos <= paddle_x_pos - paddle_right_speed; -- Move right based on accelerometer input
            elsif accel(15) = '1' and paddle_x_pos + paddle_left_speed >= 600 then
                paddle_x_pos <= to_unsigned(600, 11); -- Limit to right edge
            elsif accel(15) = '0' and paddle_x_pos <= paddle_right_speed then
                paddle_x_pos <= (others => '0'); -- Limit to left edge
            end if;
            
           
        end if;
    end process;

    paddle_right_speed <= unsigned(accel(13 downto 3));
    paddle_left_speed <= shift_right(2047 - unsigned(accel(10 downto 0)), 3);

    paddle_px <= '1' when (x >= paddle_x_pos and x < paddle_x_pos + 40 and y >= paddle_y_pos and y < paddle_y_pos + 5) else '0';

end Behavioral;



