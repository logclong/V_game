-- Imported from Lab 6 (FIFO), Push.vhd: debounced button -> one-clock pulse per press.
-- Changes on import: entity renamed push -> debouncer; board ports became module ports
-- (KEY(0) -> rst, KEY(1) -> button, wrreq -> pressed). The state machine is unchanged.
-- Timing: DEBOUNCE counts 50000 down once per IDLE/BUTTON_PRESSED/DEBOUNCE loop (3 clocks),
-- so the button must stay low ~150,000 clocks before the pulse: 15 ms at 10 MHz, 6 ms at 25 MHz.

library ieee;
use ieee.std_logic_1164.all;   -- std_logic, std_logic_vector
use ieee.numeric_std.all;



entity debouncer is

	port (
		clk : in  std_logic; -- clock
        rst : in  std_logic; -- active low reset
        button : in  std_logic; -- active low push button
        pressed : out std_logic -- one-clock pulse per press
	);

end entity debouncer;

architecture Behavioral of debouncer is

    type state_type is (IDLE, BUTTON_PRESSED, DEBOUNCE, PUSH, DEBOUNCE_UNPRESS, RESET);
    signal current_state, next_state : state_type := IDLE;
    signal add_button : std_logic := '0';
    signal debounce_count, next_debounce_count : integer range 0 to 50000 := 100;
    signal wrreq_int, next_wrreq_int : std_logic := '0';

begin
	process (clk, rst)
	begin
        if rising_edge(clk) then
            add_button <= button;
            if rst = '0' then
                current_state <= RESET;
                debounce_count <= 50000;
                wrreq_int <= '0';
            else
                current_state <= next_state;
                debounce_count <= next_debounce_count;
                wrreq_int <= next_wrreq_int;
            end if;

        end if;

	end process;

    process (current_state, add_button, debounce_count)
    begin
        case current_state is
            when IDLE =>
                next_state <= current_state;
                next_debounce_count <= debounce_count;
                next_wrreq_int <= '0';
                if add_button = '0' then
                    next_state <= BUTTON_PRESSED;
                else
                    next_state <= IDLE;
                end if;

            when BUTTON_PRESSED =>
                next_state <= DEBOUNCE;
                next_debounce_count <= debounce_count;
                next_wrreq_int <= '0';

            when DEBOUNCE =>
                next_state <= current_state;
                next_debounce_count <= debounce_count;
                next_wrreq_int <= '0';
                if add_button = '1' then
                    next_debounce_count <= 50000;
                    next_state <= IDLE;
                elsif(debounce_count = 0) then
                    next_debounce_count <= 50000;
                    next_state <= PUSH;
                else
                    next_debounce_count <= debounce_count - 1;
                    next_state <= IDLE;
                end if;

            when PUSH =>
                next_state <= DEBOUNCE_UNPRESS;
                next_debounce_count <= debounce_count;
                next_wrreq_int <= '1';

            when DEBOUNCE_UNPRESS =>
                next_state <= current_state;
                next_debounce_count <= debounce_count;
                next_wrreq_int <= '0';
                if add_button = '1' then
                    next_state <= IDLE;
                end if;

            when RESET =>
                next_state <= IDLE;
                next_wrreq_int <= '0';
                next_debounce_count <= 50000;
        end case;
    end process;

    pressed <= wrreq_int;

end architecture Behavioral;
