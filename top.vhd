-- Top level for the Brick Breaker final project.
-- Port list: VHDL version of Terasic System Builder's V_game.v (CLOCK, SDRAM, SEG7, KEY, VGA,
-- Accelerometer) plus SW, LEDR and ARDUINO_IO (speaker pin), whose pins are in V_game.qsf.
-- Body: imported from the Lab 8 top (pll_10, unsaved ADC system, in_adc -> control,
-- hex display) and the Lab 7 top (pll_1 pixel clock, flags -> screen).
library ieee;
use ieee.std_logic_1164.all;   -- std_logic, std_logic_vector
use ieee.numeric_std.all;

entity top is
    port (
        -- CLOCK
        ADC_CLK_10    : in    std_logic;
        MAX10_CLK1_50 : in    std_logic;
        MAX10_CLK2_50 : in    std_logic;
        -- SDRAM
        DRAM_ADDR     : out   std_logic_vector(12 downto 0);
        DRAM_BA       : out   std_logic_vector(1 downto 0);
        DRAM_CAS_N    : out   std_logic;
        DRAM_CKE      : out   std_logic;
        DRAM_CLK      : out   std_logic;
        DRAM_CS_N     : out   std_logic;
        DRAM_DQ       : inout std_logic_vector(15 downto 0);
        DRAM_LDQM     : out   std_logic;
        DRAM_RAS_N    : out   std_logic;
        DRAM_UDQM     : out   std_logic;
        DRAM_WE_N     : out   std_logic;
        -- SEG7
        HEX0          : out   std_logic_vector(7 downto 0);
        HEX1          : out   std_logic_vector(7 downto 0);
        HEX2          : out   std_logic_vector(7 downto 0);
        HEX3          : out   std_logic_vector(7 downto 0);
        HEX4          : out   std_logic_vector(7 downto 0);
        HEX5          : out   std_logic_vector(7 downto 0);
        -- KEY
        KEY           : in    std_logic_vector(1 downto 0);
        -- SW / LEDR
        SW            : in    std_logic_vector(9 downto 0);
        LEDR          : out   std_logic_vector(9 downto 0);
        -- VGA
        VGA_B         : out   std_logic_vector(3 downto 0);
        VGA_G         : out   std_logic_vector(3 downto 0);
        VGA_HS        : out   std_logic;
        VGA_R         : out   std_logic_vector(3 downto 0);
        VGA_VS        : out   std_logic;
        -- Accelerometer
        GSENSOR_CS_N  : out   std_logic;
        GSENSOR_INT   : in    std_logic_vector(2 downto 1);
        GSENSOR_SCLK  : out   std_logic;
        GSENSOR_SDI   : inout std_logic;
        GSENSOR_SDO   : inout std_logic;
        --(speaker)
        Arduino_IO    : inout std_logic_vector(15 downto 0)
    );
end entity top;

architecture Behavioral of top is
    -- Lab 7
    signal clk : std_logic;
    -- Lab 8
    signal clk10 : std_logic;
    signal locked : std_logic;
    signal reading : std_logic_vector(11 downto 0);
    signal valid : std_logic;
    signal ready : std_logic;
    signal output_reading : std_logic_vector(11 downto 0);
    signal sample : std_logic;
    signal done : std_logic;
    signal accelerometer_data : std_logic_vector(15 downto 0);
    signal frame_clk : std_logic;

    component unsaved is
        port (
            clk_clk                              : in  std_logic                     := 'X';             -- clk
            clk_0_clk_clk                        : out std_logic;                                        -- clk
            clk_0_clk_reset_reset_n              : out std_logic;                                        -- reset_n
            modular_adc_0_adc_pll_clock_clk      : in  std_logic                     := 'X';             -- clk
            modular_adc_0_adc_pll_locked_export  : in  std_logic                     := 'X';             -- export
            modular_adc_0_clock_clk              : in  std_logic                     := 'X';             -- clk
            modular_adc_0_command_valid          : in  std_logic                     := 'X';             -- valid
            modular_adc_0_command_channel        : in  std_logic_vector(4 downto 0)  := (others => 'X'); -- channel
            modular_adc_0_command_startofpacket  : in  std_logic                     := 'X';             -- startofpacket
            modular_adc_0_command_endofpacket    : in  std_logic                     := 'X';             -- endofpacket
            modular_adc_0_command_ready          : out std_logic;                                        -- ready
            modular_adc_0_reset_sink_reset_n     : in  std_logic                     := 'X';             -- reset_n
            modular_adc_0_response_valid         : out std_logic;                                        -- valid
            modular_adc_0_response_channel       : out std_logic_vector(4 downto 0);                     -- channel
            modular_adc_0_response_data          : out std_logic_vector(11 downto 0);                    -- data
            modular_adc_0_response_startofpacket : out std_logic;                                        -- startofpacket
            modular_adc_0_response_endofpacket   : out std_logic;                                        -- endofpacket
            reset_reset_n                        : in  std_logic                     := 'X'              -- reset_n
        );
    end component unsaved;

    begin

        -- ===== from Lab 7 (vga_flags.vhd) =====
        pll_inst : entity work.pll_1
            port map (
                inclk0 => MAX10_CLK1_50,
                c0 => clk
            );

        frame_timer_inst : entity work.frame_timer
            port map (
                clk => clk10,
                reset => KEY(0),
                start => SW(0),
                done => frame_clk
            );

        spi_controller_inst : entity work.spi_controller
            port map (
                clk => clk10,
                reset => KEY(0),
                start => frame_clk,
                tx_data => "11110010",
                sdo => GSENSOR_SDO,
                rx_data => accelerometer_data,
                done => done,
                cs_n => GSENSOR_CS_N,
                sclk => GSENSOR_SCLK,
                sdi => GSENSOR_SDI

            );

        sound_inst : entity work.sound
            port map (
                clk => clk10,
                reset => KEY(0),
                audio_out => speaker(0)
            );

        screen_inst : entity work.screen
            port map (
                clk => clk,
                reset => key(0),
                VGA_HS => VGA_HS,
                VGA_VS => VGA_VS,
                VGA_R => VGA_R,
                VGA_G => VGA_G,
                VGA_B => VGA_B,
                accel => accelerometer_data,
                frame_clk => frame_clk
            );

        -- ===== from Lab 8 (top.vhd) =====
        pll_10_inst : entity work.pll_10
            port map (
                inclk0 => MAX10_CLK1_50,
                c0 => clk10,
                locked => locked,
                areset => '0'
            );
        
        adc_inst : unsaved
            port map (
                modular_adc_0_clock_clk => MAX10_CLK1_50,
                clk_clk => MAX10_CLK1_50,
                modular_adc_0_adc_pll_clock_clk => clk10,
                modular_adc_0_adc_pll_locked_export => locked,
                reset_reset_n => KEY(0),
                modular_adc_0_reset_sink_reset_n => KEY(0),
                modular_adc_0_response_valid => valid,
                modular_adc_0_command_ready => ready,
                modular_adc_0_response_data => reading,
                modular_adc_0_command_valid => sample,
                modular_adc_0_command_channel => "00001",
                modular_adc_0_command_startofpacket => '0',
                modular_adc_0_command_endofpacket => '0'
            );
        
        control_inst : entity work.control
            port map (
                clk => MAX10_CLK1_50,
                reset => KEY(0),
                mod_response_data => reading,
                response_valid => valid,
                response_ready => ready,
                response_reading => output_reading,
                sample => sample
            );

        seg0 : entity work.segment
            port map(iDigit => std_logic_vector(accelerometer_data(3 downto 0)), oSegment => HEX0(6 downto 0));
        HEX0(7) <= '1'; -- turn off the decimal point for HEX0
        seg1 : entity work.segment
            port map(iDigit => std_logic_vector(accelerometer_data(7 downto 4)), oSegment => HEX1(6 downto 0));
        HEX1(7) <= '1'; -- turn off the decimal point for HEX1
        seg2 : entity work.segment
            port map(iDigit => std_logic_vector(accelerometer_data(11 downto 8)), oSegment => HEX2(6 downto 0));
        HEX2(7) <= '1'; -- turn off the decimal point for HEX2
        seg3 : entity work.segment
            port map(iDigit => std_logic_vector(accelerometer_data(15 downto 12)), oSegment => HEX3(6 downto 0));
        HEX3(7) <= '1'; -- turn off the decimal point for HEX3
        HEX4 <= (others => '1');
        HEX5 <= (others => '1');


end Behavioral;