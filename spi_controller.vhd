library ieee;
use ieee.std_logic_1164.all;   -- std_logic, std_logic_vector
use ieee.numeric_std.all;


entity spi_controller is

    port(
        clk : in std_logic;
        reset : in std_logic;
        -- SPI interface
        start : in std_logic;
        tx_data : in std_logic_vector(7 downto 0);
        sdo : in std_logic;
        rx_data : out std_logic_vector(15 downto 0);
        done : out std_logic;
        cs_n : out std_logic;
        sclk : out std_logic;
        sdi : out std_logic
        );

end entity spi_controller;

architecture Behavioral of spi_controller is

    type state_type is (IDLE, TRANSFER);
    signal current_state : state_type := IDLE;
    signal bit_count : integer range 0 to 24 := 0;
    signal tx_shift_reg : std_logic_vector(15 downto 0) := "1000000000000000"; -- 16 bits for transmission (8 bits data + 8 bits padding)
    signal rx_shift_reg : std_logic_vector(15 downto 0) := (others => '0');
    signal half_cycle : std_logic := '0';
    signal sclk_reg : std_logic := '1';
    signal power_ctl_sent : std_logic := '0';
    signal DEVID_sent : std_logic := '0';
    signal cs_init : std_logic := '0';
    signal start_init : std_logic := '0';
    signal sending_command : std_logic := '0';

begin

    process(clk, reset)
    begin
        if reset = '0' then
            current_state <= IDLE;
            bit_count <= 0;
            cs_n <= '1';
            done <= '0';
            sdi <= '0';
            sclk_reg <= '1';
            tx_shift_reg <= "1000000000000000";
            rx_shift_reg <= (others => '0');
            half_cycle <= '0';
            power_ctl_sent <= '0';
            DEVID_sent <= '0';
            cs_init <= '0';
            start_init <= '0';
        elsif rising_edge(clk) then

            case current_state is
                when IDLE =>
                    cs_n <= '1';
                    cs_init <= '0';
                    done <= '0';
                    if start = '1' and start_init = '1' then
                        tx_shift_reg(15 downto 8) <= tx_data;
                        tx_shift_reg(7 downto 0) <= (others => '0'); -- padding with zeros
                        bit_count <= 0;
                        half_cycle <= '0';
                        sdi <= '0';
                        if DEVID_sent = '0' then
                            tx_shift_reg <= "1000000000000000"; -- DEVID command
                            sending_command <= '1';
                            DEVID_sent <= '1';
                        elsif power_ctl_sent = '0' then
                            tx_shift_reg <= "0010110100001000"; -- DEVID_sent/POWER_CTL command
                            sending_command <= '1';
                            power_ctl_sent <= '1';
                        else
                            sending_command <= '0';
                        end if;
                        current_state <= TRANSFER;
                    end if;
                    start_init <= '1'; -- Ensure that the start signal is only considered after the first clock cycle

                when TRANSFER =>
                    cs_n <= '0';
                    start_init <= '0'; -- Reset start_init to allow for new start signal detection
                    if cs_init = '1' then
                        sclk_reg <= not sclk_reg;
                    
                    
                        if half_cycle = '0' then
                            half_cycle <= '1';
                            sdi <= tx_shift_reg(15);
                            tx_shift_reg(15 downto 1) <= tx_shift_reg(14 downto 0);
                            bit_count <= bit_count + 1;
                        else
                            if(bit_count > 8) then
                                if bit_count > 16 then
                                    rx_shift_reg(32 - bit_count) <= sdo;
                                else
                                    rx_shift_reg(16 - bit_count) <= sdo;
                                end if;
                            end if;
                            half_cycle <= '0';
                        end if;
                        
                        if sending_command = '1' and bit_count = 16 then
                            current_state <= IDLE;
                            done <= '1';
                        elsif bit_count = 24 then
                            current_state <= IDLE;
                            done <= '1';
                        else
                            done <= '0';
                        end if;
            
                    end if;
                    cs_init <= '1';
                    
                    end case;
            end if;
        end process;
        rx_data <= rx_shift_reg;
        sclk <= sclk_reg;
end architecture Behavioral;