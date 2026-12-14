--hits paddle
--hits brick
--dead
--hits wall

--25.175Mhz clock


library ieee;
use ieee.std_logic_1164.all;   -- std_logic, std_logic_vector
use ieee.numeric_std.all;

entity sound is
    port (
        clk : in std_logic;
        reset : in std_logic;
        audio_out : out std_logic;
        paddle_hit : in std_logic;
        brick_hit : in std_logic;
        dead : in std_logic;
        wall_hit : in std_logic
    );
end entity sound;

architecture Behavioral of sound is
    signal audio_signal : std_logic := '0';
    constant tone1_freq : integer := 25175000/(2*440); -- Clock for tone 1 (A4)
    constant tone2_freq : integer := 25175000/(2*880); -- Clock for tone 2 (A5)
    constant tone3_freq : integer := 25175000/(2*1760); -- Clock for tone 3 (A6)
    constant tone4_freq : integer := 25175000/(2*3520); -- Clock for tone 4 (A7)
    constant beep_long : integer := 10000000; -- Counter for generating beep duration  
    constant beep_short : integer := 5000000; -- Counter for generating short beep duration
    signal beep_counter : integer := 0; -- Counter for generating beep duration

begin
    process(clk, reset)
    begin
        if reset = '0' then
            audio_signal <= '0';
            beep_counter <= 0;
        elsif rising_edge(clk) then
            -- Generate a simple square wave for audio output
            audio_signal <= not audio_signal;

            if paddle_hit = '1' then
                beep_counter <= beep_short;
                -- Play tone 1 when paddle is hit
             elsif brick_hit = '1' then
                beep_counter <= beep_short;
                 -- Play tone 2 when brick is hit
             elsif dead = '1' then
                beep_counter <= beep_long;
                 -- Play tone 3 when player is dead
            elsif wall_hit = '1' then
                beep_counter <= beep_short;
                -- Play tone 4 when wall is hit
            else
                if beep_counter > 0 then
                    beep_counter <= beep_counter - 1;
                else
                    audio_signal <= '0'; -- Stop sound when no event is detected
                end if;
            end if;
        end if;
    end process;
                

    audio_out <= audio_signal when beep_counter > 0 else '0'; -- Output audio signal when beep_counter is active

end behavioral;
