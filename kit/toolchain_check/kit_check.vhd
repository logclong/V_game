-- THROWAWAY TOOLCHAIN CHECK -- written by Claude, NOT part of the final project.
-- Purpose: prove that the Lab 7 pixel PLL (pll_1, 25.17 MHz), the Lab 8 ADC clock
-- PLL (pll_10, 10 MHz) and the Lab 8 ADC system (unsaved) fit together on the
-- 10M50 with a speaker pin on ARDUINO_IO(0). It draws nothing and plays nothing.
-- check.py refuses to run if this marker shows up inside ..\FinalProject.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity kit_check is
    port (
        MAX10_CLK1_50 : in  std_logic;
        KEY           : in  std_logic_vector(1 downto 0);
        LEDR          : out std_logic_vector(9 downto 0);
        VGA_HS        : out std_logic;
        VGA_VS        : out std_logic;
        VGA_R, VGA_G, VGA_B : out std_logic_vector(3 downto 0);
        ARDUINO_IO    : inout std_logic_vector(15 downto 0)
    );
end entity kit_check;

architecture keepalive of kit_check is
    component unsaved is
        port (
            clk_clk                              : in  std_logic;
            clk_0_clk_clk                        : out std_logic;
            clk_0_clk_reset_reset_n              : out std_logic;
            modular_adc_0_adc_pll_clock_clk      : in  std_logic;
            modular_adc_0_adc_pll_locked_export  : in  std_logic;
            modular_adc_0_clock_clk              : in  std_logic;
            modular_adc_0_command_valid          : in  std_logic;
            modular_adc_0_command_channel        : in  std_logic_vector(4 downto 0);
            modular_adc_0_command_startofpacket  : in  std_logic;
            modular_adc_0_command_endofpacket    : in  std_logic;
            modular_adc_0_command_ready          : out std_logic;
            modular_adc_0_reset_sink_reset_n     : in  std_logic;
            modular_adc_0_response_valid         : out std_logic;
            modular_adc_0_response_channel       : out std_logic_vector(4 downto 0);
            modular_adc_0_response_data          : out std_logic_vector(11 downto 0);
            modular_adc_0_response_startofpacket : out std_logic;
            modular_adc_0_response_endofpacket   : out std_logic;
            reset_reset_n                        : in  std_logic
        );
    end component unsaved;

    signal pix_clk, adc_clk, adc_locked : std_logic;
    signal adc_valid : std_logic;
    signal adc_data  : std_logic_vector(11 downto 0);
    signal held      : std_logic_vector(11 downto 0) := (others => '0');
    signal pix_cnt   : unsigned(23 downto 0) := (others => '0');
    signal sys_cnt   : unsigned(15 downto 0) := (others => '0');
begin
    pix_pll : entity work.pll_1  port map (inclk0 => MAX10_CLK1_50, c0 => pix_clk);
    adc_pll : entity work.pll_10 port map (areset => '0', inclk0 => MAX10_CLK1_50,
                                           c0 => adc_clk, locked => adc_locked);
    adc : unsaved port map (
        clk_clk => MAX10_CLK1_50, clk_0_clk_clk => open, clk_0_clk_reset_reset_n => open,
        modular_adc_0_adc_pll_clock_clk => adc_clk,
        modular_adc_0_adc_pll_locked_export => adc_locked,
        modular_adc_0_clock_clk => MAX10_CLK1_50,
        modular_adc_0_command_valid => '1',
        modular_adc_0_command_channel => "00001",
        modular_adc_0_command_startofpacket => '1',
        modular_adc_0_command_endofpacket => '1',
        modular_adc_0_command_ready => open,
        modular_adc_0_reset_sink_reset_n => KEY(0),
        modular_adc_0_response_valid => adc_valid,
        modular_adc_0_response_channel => open,
        modular_adc_0_response_data => adc_data,
        modular_adc_0_response_startofpacket => open,
        modular_adc_0_response_endofpacket => open,
        reset_reset_n => KEY(0));

    -- keep-alive registers so synthesis does not prune the PLLs and ADC
    process (MAX10_CLK1_50) begin
        if rising_edge(MAX10_CLK1_50) then
            sys_cnt <= sys_cnt + 1;
            if adc_valid = '1' then held <= adc_data; end if;
        end if;
    end process;
    process (pix_clk) begin
        if rising_edge(pix_clk) then pix_cnt <= pix_cnt + 1; end if;
    end process;

    LEDR <= held(11 downto 2);
    VGA_HS <= pix_cnt(23);  VGA_VS <= pix_cnt(22);
    VGA_R <= (others => '0'); VGA_G <= (others => '0'); VGA_B <= (others => '0');
    ARDUINO_IO <= (0 => sys_cnt(15), others => 'Z');
end architecture keepalive;
