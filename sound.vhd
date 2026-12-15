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
        wall_hit : in std_logic;
        game_over : in std_logic
    );
end entity sound;

architecture Behavioral of sound is
    signal audio_signal : std_logic := '0';
    constant tone1_freq : integer := 25175000/(2*440); -- Clock for tone 1 (A4)
    constant tone2_freq : integer := 25175000/(2*880); -- Clock for tone 2 (A5)
    constant tone3_freq : integer := 25175000/(2*1760); -- Clock for tone 3 (A6)
    constant tone4_freq : integer := 25175000/(2*1000); -- Clock for tone 4 (A7)
    constant tone5_freq : integer := 25175000/(2*220); -- Clock for tone 5 (A8)
    constant beep_long : integer := 10000000; -- Counter for generating beep duration  
    constant beep_short : integer := 5000000; -- Counter for generating short beep duration
    signal beep_counter : integer := 0; -- Counter for generating beep duration
    signal sound_duration_counter : integer := 0; -- Counter for sound duration
    signal sound_duration : integer := 0; -- Duration of the sound to be played
    signal sound_finished : std_logic := '0'; -- Signal to indicate when the sound has finished playing
    signal sound_selected : integer range 0 to 5 := 0; -- Signal to select which sound to play
begin
    process(clk, reset)
    begin
        if reset = '0' then
            audio_signal <= '0';
            beep_counter <= 0;
            sound_duration_counter <= 0;
            sound_selected <= 0;
            
        elsif rising_edge(clk) then
            if sound_selected = 0 then
                audio_signal <= '0'; -- No sound selected, output low
                beep_counter <= 0;
                sound_duration_counter <= 0;
            end if;
            if paddle_hit = '1' then
                sound_selected <= 1;
                sound_duration <= beep_short; -- Set duration for paddle hit sound
            elsif brick_hit = '1' then
                sound_selected <= 2;
                sound_duration <= beep_short; -- Set duration for brick hit sound
            elsif dead = '1' then
                sound_selected <= 3;
                sound_duration <= beep_long; -- Set duration for dead sound
            elsif wall_hit = '1' then
                sound_selected <= 4;
                sound_duration <= beep_short; -- Set duration for wall hit sound
            elsif game_over = '1' and sound_finished = '0' then
                sound_selected <= 5;
                sound_finished <= '1'; -- Set sound finished flag to prevent repeated game over sounds
                sound_duration <= beep_long; -- Set duration for game over sound
            end if;

            if sound_selected /= 0 then
                if sound_duration_counter < sound_duration then
                    sound_duration_counter <= sound_duration_counter + 1;
                else
                    sound_selected <= 0; -- Reset sound selection after duration
                    sound_duration_counter <= 0; -- Reset duration counter
                end if;
            end if;
            
            if sound_selected = 1 then
                if beep_counter < tone1_freq then
                    beep_counter <= beep_counter + 1;
                else
                    audio_signal <= not audio_signal;
                    beep_counter <= 0;
                end if;
            elsif sound_selected = 2 then
                if beep_counter < tone2_freq then
                    beep_counter <= beep_counter + 1;
                else
                    audio_signal <= not audio_signal;
                    beep_counter <= 0;
                end if;
            elsif sound_selected = 3 then
                if beep_counter < tone3_freq then
                    beep_counter <= beep_counter + 1;
                else
                    audio_signal <= not audio_signal;
                    beep_counter <= 0;
                end if;
            elsif sound_selected = 4 then
                if beep_counter < tone4_freq then
                    beep_counter <= beep_counter + 1;
                else
                    audio_signal <= not audio_signal;
                    beep_counter <= 0;
                end if;
            elsif sound_selected = 5 then
                if beep_counter < tone5_freq then
                    beep_counter <= beep_counter + 1;
                else
                    audio_signal <= not audio_signal;
                    beep_counter <= 0;
                end if;
            end if;
        end if;
    end process;
                

    audio_out <= audio_signal when beep_counter > 0 else '0'; -- Output audio signal when beep_counter is active

end behavioral;
