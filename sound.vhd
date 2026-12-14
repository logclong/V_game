--hits paddle
--hits brick
--dead
--hits wall

--10Mhz clock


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
    signal tone : std_logic;
    signal audio_signal : std_logic := '0';

    constant tone1_freq : integer := 440; -- Frequency for tone 1 (A4)
    constant tone2_freq : integer := 880; -- Frequency for tone 2 (A5)
    constant tone3_freq : integer := 1760; -- Frequency for tone 3 (A6)
    constant tone4_freq : integer := 3520; -- Frequency for tone 4 (A7)
begin
    process(clk, reset)
    begin
        if reset = '0' then
            audio_signal <= '0';
        elsif rising_edge(clk) then
            -- Generate a simple square wave for audio output
            audio_signal <= not audio_signal;
            if paddle_hit = '1' then
                tone <= '1'; -- Play tone 1 when paddle is hit
             elsif brick_hit = '1' then
                tone <= '0'; -- Play tone 2 when brick is hit
             elsif dead = '1' then
                tone <= '1'; -- Play tone 3 when player is dead
            elsif wall_hit = '1' then
                tone <= '0'; -- Play tone 4 when wall is hit
             end if;
        end if;
    end process;

    audio_out <= audio_signal;

end behavioral;
