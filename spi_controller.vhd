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
        rx_data : out std_logic_vector(7 downto 0);
        done : out std_logic;
        cs_n : out std_logic;
        sclk : out std_logic;
        sdi : out std_logic
        );

end entity spi_controller;

architecture Behavioral of spi_controller is

    type state_type is (IDLE, TRANSFER);
    signal current_state : state_type := IDLE;
    signal bit_count : integer range 0 to 15 := 0;
    signal tx_shift_reg : std_logic_vector(15 downto 0) := (others => '0');
    signal rx_shift_reg : std_logic_vector(7 downto 0) := (others => '0');
    signal half_cycle : std_logic := '0';

begin

    process(clk, reset)
    begin
        if reset = '1' then
            current_state <= IDLE;
            bit_count <= 0;
            tx_shift_reg <= (others => '0');
            rx_shift_reg <= (others => '0');
            half_cycle <= '0';
        elsif rising_edge(clk) then

            case current_state is
                when IDLE =>
                    cs_n <= '1';
                    sclk <= '1';
                    done <= '0';
                    if start = '1' then
                        tx_shift_reg(15 downto 8) <= tx_data;
                        bit_count <= 0;
                        half_cycle <= '0';
                        sdi <= '0';
                        current_state <= TRANSFER;
                    end if;

                when TRANSFER =>
                    cs_n <= '0';
                    if half_cycle = '0' then
                        sclk <= '0';
                        sdi <= tx_shift_reg(15);
                        tx_shift_reg(15 downto 1) <= tx_shift_reg(14 downto 0);
                        bit_count <= bit_count + 1;
                        half_cycle <= '1';
                    else
                        sclk <= '1';
                        rx_shift_reg(bit_count) <= sdo;
                        half_cycle <= '0';
                    end if;
                    if bit_count = 16 then
                        current_state <= IDLE;
                        done <= '1';
                    else
                        done <= '0';
                    end if;
                    rx_data <= rx_shift_reg;

            end case;
        end if;
    end process;
    
end architecture Behavioral;