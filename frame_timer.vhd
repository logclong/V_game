library ieee;
use ieee.std_logic_1164.all;   -- std_logic, std_logic_vector
use ieee.numeric_std.all;


entity frame_timer is
    
    port(
        clk : in std_logic;
        reset : in std_logic;
        start : in std_logic;
        done : out std_logic
    );
end entity frame_timer;

architecture Behavioral of frame_timer is

    signal counter : integer range 0 to 100000000 := 0; -- 1 second at 100 MHz
    signal running : std_logic := '0';

begin

    process(clk, reset)
    begin
        if reset = '0' then
            counter <= 0;
            running <= '0';
            done <= '0';
        elsif rising_edge(clk) then
            if start = '1' and running = '0' then
                running <= '1';
                counter <= 0;
                done <= '0';
            elsif running = '1' then
                if counter < 100000 then
                    counter <= counter + 1;
                else
                    done <= '1';
                    running <= '0';
                end if;
            end if;
        end if;
    end process;

end architecture Behavioral;