-- ==================================================
-- File: uart_tx.vhd
-- Author: Craig Cochrane
-- Date: December 2024
-- --------------------------------------------------
-- UART TRANSMITTER
--
-- Implements a UART transmitter
-- ==================================================

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity UART_TX is
generic(
	SAMPLES_PER_BIT : positive := 16
);
port(
	CLK : in std_logic;
	RST : in std_logic;
	
	TX_OUT : out std_logic;
	BAUD_CLK_IN : in std_logic;
	
	DATA_IN : in std_logic_vector(7 downto 0);
	SEND_DATA_IN : in std_logic; -- data is latched in and transmitted on rising edge
	SEND_COMPLETE_OUT : out std_logic -- goes high for 1 CLK pulse when data has been sent
);
end entity;

architecture RTL of UART_TX is

-- CONSTANTS
constant NUMBER_OF_BITS : positive := 8; -- the total number of data and parity bits (but not including start or stop)

-- STATE MACHINE DEFINITION
type tx_state_t is (IDLE, START_BIT, TRANSMIT, STOP_BIT);
signal TX_STATE : tx_state_t := IDLE;

-- OUTPUT SIGNALS FROM STATE MACHINE
signal SAMPLE_COUNT_EN : std_logic := '0';
signal SAMPLE_COUNT_RESET : std_logic := '0';
signal BIT_COUNT_RESET : std_logic := '0';	 
signal BIT_COUNT_EN : std_logic := '0';
signal TX_DONE : std_logic := '0';

-- INPUT SIGNALS TO STATE MACHINE
signal NEXT_BIT : std_logic := '0';
signal BYTE_SENT : std_logic := '0'; 

-- COUNTER VALUES
signal SAMPLE_COUNT : unsigned(3 downto 0); -- unsigned so overflow behaviour defined
signal BIT_COUNT    : integer range 0 to 8 := 0;

-- SHIFT REGISTER FOR INPUT DATA
signal TX_SHIFTREG : std_logic_vector(7 downto 0);

begin

	TX_FSM_PROC : process(CLK, RST) is
	begin
	
		if RST = '1' then
			SAMPLE_COUNT_EN <= '0';
			SAMPLE_COUNT_RESET <= '1';
			BIT_COUNT_RESET <= '1';
			BIT_COUNT_EN <= '0';
			TX_DONE <= '0';

		elsif rising_edge(CLK) and BAUD_CLK_IN = '1' then
			-- default values
			SAMPLE_COUNT_EN <= '1';
			SAMPLE_COUNT_RESET <= '0';
			BIT_COUNT_RESET <= '0';	  
			BIT_COUNT_EN <= '0';
			TX_DONE <= '0';

			case TX_STATE is

				when IDLE =>
					SAMPLE_COUNT_EN <= '0';
					SAMPLE_COUNT_RESET <= '1';
					BIT_COUNT_RESET <= '1';

					TX_OUT <= '1';

					if SEND_DATA_IN = '1' then
						TX_STATE <= START_BIT;
						TX_SHIFTREG <= DATA_IN;
					end if;

				when START_BIT =>
					TX_OUT <= '0';
					
					if NEXT_BIT = '1' then
						TX_STATE <= TRANSMIT;
					end if;

				when TRANSMIT =>
					BIT_COUNT_EN <= '1';
				
					TX_OUT <= TX_SHIFTREG(0);
				
					if BYTE_SENT = '1' then
						TX_STATE <= STOP_BIT;
					elsif NEXT_BIT = '1' then
						TX_SHIFTREG <= '1' & TX_SHIFTREG(7 downto 1);
					end if;
				   
				when STOP_BIT =>
					TX_OUT <= '1';
					TX_DONE <= '1';	
					
					if NEXT_BIT = '1' then
						TX_STATE <= IDLE;	
					end if;


			end case;
			
		end if;
	
	end process;
	
	-- Counter process for number of baud clock ticks per bit
	SAMPLE_COUNTER : process(CLK, SAMPLE_COUNT_RESET) is
	begin
	
		if SAMPLE_COUNT_RESET = '1' then
			SAMPLE_COUNT <= to_unsigned(0, 4);
		elsif rising_edge(CLK) and BAUD_CLK_IN = '1' and SAMPLE_COUNT_EN = '1' then
			SAMPLE_COUNT <= SAMPLE_COUNT + 1;
		end if;
	
	end process;

	-- Counter process for number of bits sent
	BIT_COUNTER : process(CLK, BIT_COUNT_RESET) is
	begin
	
		if BIT_COUNT_RESET = '1' then
			BIT_COUNT <= 0;
		elsif rising_edge(CLK) and BAUD_CLK_IN = '1' then
			if BIT_COUNT_EN = '1' and NEXT_BIT = '1' then
				BIT_COUNT <= BIT_COUNT + 1;
			else
				BIT_COUNT <= BIT_COUNT;	  
			end if;
		end if;
	
	end process;
	
	-- Concurrent signals
	NEXT_BIT <= '1' when SAMPLE_COUNT = SAMPLES_PER_BIT-1 else '0';
	BYTE_SENT <= '1' when BIT_COUNT = NUMBER_OF_BITS else '0';

	SEND_COMPLETE_OUT <= TX_DONE;

end RTL;