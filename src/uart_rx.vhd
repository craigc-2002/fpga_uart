-- ==================================================
-- File: uart_rx.vhd
-- Author: Craig Cochrane
-- Date: November 2024
-- --------------------------------------------------
-- UART RECEIVER
--
-- Implements a UART receiver
-- Samples the Rx line at 16 times the baud rate with sample clock coming from Baud Generator module
-- ==================================================

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity UART_RX is
generic(
	SAMPLES_PER_BIT : positive := 16
);
port(
	CLK : in std_logic;
	RST : in std_logic;
	
	RX_IN : in std_logic;
	BAUD_CLK_IN : in std_logic;
	
	DATA_OUT : out std_logic_vector(7 downto 0);
	DATA_READY_OUT : out std_logic; -- goes high for 1 CLK pulse when data has been received
	ERROR_OUT : out std_logic
);
end entity;

architecture RTL of UART_RX is

-- CONSTANTS
constant SAMPLE_POINT : integer := integer(SAMPLES_PER_BIT/2);
constant NUMBER_OF_BITS : positive := 8; -- the total number of data and parity bits (but not including start or stop)

-- STATE MACHINE DEFINITION
type rx_state_t is (IDLE, START_BIT, RECEIVE, STOP_BIT_CHECK, STOP_BIT, ERROR);
signal RX_STATE : rx_state_t := IDLE;

-- OUTPUT SIGNALS FROM STATE MACHINE
signal SAMPLE_COUNT_EN : std_logic := '0';
signal SAMPLE_COUNT_RESET : std_logic := '0';
signal BIT_COUNT_RESET : std_logic := '0';

signal RX_EN : std_logic := '0'; -- enable the rx shift reg
signal BYTE_READY : std_logic := '0';
signal RX_ERROR : std_logic := '0';	

-- INPUT SIGNALS TO STATE MACHINE
signal SAMPLE_BIT : std_logic := '0'; -- high when sample counter is in middle of bit
signal BYTE_RECEIVED : std_logic := '0';

-- COUNTER VALUES
signal SAMPLE_COUNT : unsigned(3 downto 0) := to_unsigned(0, 4); -- unsigned so overflow behaviour defined
signal BIT_COUNT    : integer range 0 to 8 := 0;

-- SHIFT REGISTER FOR INPUT DATA
signal RX_SHIFTREG : std_logic_vector(7 downto 0);

-- SIGNALS FOR SYNCHRONISING RX_IN
signal RX : std_logic;
signal RX_D : std_logic;

begin

	-- State Machine Process to keep track of current RX state
	RX_FSM_PROC : process(CLK, RST) is
	begin
		if RST = '1' then
			RX_STATE <= IDLE;
			
			SAMPLE_COUNT_RESET <= '1';
			BIT_COUNT_RESET <= '1';
			SAMPLE_COUNT_EN <= '0';
			RX_EN <= '0';
			BYTE_READY <= '0';	 
			RX_ERROR <= '0';
			
		elsif rising_edge(CLK) and BAUD_CLK_IN = '1' then
			-- default outputs
			SAMPLE_COUNT_EN <= '0';
			SAMPLE_COUNT_RESET <= '0';
			BIT_COUNT_RESET <= '0';
			RX_EN <= '0';
			BYTE_READY <= '0';	 
			RX_ERROR <= '0';

			case RX_STATE is
			
				when IDLE =>	
					SAMPLE_COUNT_RESET <= '1';
					BIT_COUNT_RESET <= '1';
					
					if RX = '0' then -- start bit detected
						RX_STATE <= START_BIT;
						SAMPLE_COUNT_RESET <= '0'; -- restart counter from 0 when start bit detected
					else
						RX_STATE <= IDLE;
					end if;
				
				when START_BIT =>
					SAMPLE_COUNT_EN <= '1';
					
					if SAMPLE_BIT = '1' then
						if RX = '1' then -- if start bit is not still 0 in the middle, then the initial start bit was a glitch
							RX_STATE <= IDLE;
						else -- start bit is correct
							RX_STATE <= RECEIVE;
						end if;
					else
						RX_STATE <= START_BIT; -- stay in start bit state
					end if;
					
				when RECEIVE =>
					RX_EN <= '1';
					SAMPLE_COUNT_EN <= '1';
					
					if BYTE_RECEIVED = '1' then
						RX_STATE <= STOP_BIT_CHECK;
					else 
						RX_STATE <= RECEIVE;
					end if;
				
				when STOP_BIT_CHECK =>
					SAMPLE_COUNT_EN <= '1';
					
					if SAMPLE_BIT = '1' then
						if RX = '0' then -- if stop bit is not 1 in the middle then there is an error
							RX_STATE <= ERROR;
						else
							RX_STATE <= STOP_BIT;
						end if;
					else
						RX_STATE <= STOP_BIT_CHECK;
					end if;
					
				when STOP_BIT =>
					BYTE_READY <= '1'; -- set signal that byte has been received
					RX_STATE <= IDLE; -- return to IDLE
					
				when ERROR =>
					RX_ERROR <= '1'; -- set error signal
					RX_STATE <= IDLE; -- return to IDLE
			
			end case;
		
		end if;
	end process;
	
	-- Counter process for number of samples per bit
	SAMPLE_COUNTER : process(CLK, SAMPLE_COUNT_RESET) is
	begin
	
		if SAMPLE_COUNT_RESET = '1' then
			SAMPLE_COUNT <= to_unsigned(0, 4);
		elsif rising_edge(CLK) and BAUD_CLK_IN = '1' and SAMPLE_COUNT_EN = '1' then
			SAMPLE_COUNT <= SAMPLE_COUNT + 1;
		end if;
	
	end process;
	
	-- Counter process for number of bits received
	BIT_COUNTER : process(CLK, BIT_COUNT_RESET) is
	begin
	
		if BIT_COUNT_RESET = '1' then
			BIT_COUNT <= 0;
		elsif rising_edge(CLK) and BAUD_CLK_IN = '1' then
			if RX_EN = '1' and SAMPLE_BIT = '1' then
				BIT_COUNT <= BIT_COUNT + 1;
			else
				BIT_COUNT <= BIT_COUNT;	  
			end if;
		end if;
	
	end process;
	
	-- Concurrent input signals for FSM
	SAMPLE_BIT <= '1' when SAMPLE_COUNT = SAMPLE_POINT else '0';
	BYTE_RECEIVED <= '1' when BIT_COUNT = NUMBER_OF_BITS else '0';
	
	-- Process to shift received bits into rx shift register
	RECV_PROC : process(CLK, RST) is
	begin
		if RST = '1' then
			RX_SHIFTREG <= (others => '0');
		elsif rising_edge(CLK) and BAUD_CLK_IN = '1' then
			if RX_EN = '1' and SAMPLE_BIT = '1' then
				RX_SHIFTREG <= RX & RX_SHIFTREG(7 downto 1);
			else
				RX_SHIFTREG <= RX_SHIFTREG;
			end if;
		end if;
	end process;
	
	-- Output parallel data register  
	-- set the data ready signal and clear when read data acknowledgement pin high
	DATA_REG_PROC : process(CLK, RST) is
	begin
		
		if RST = '1' then
			DATA_OUT <= (others => '0');
			DATA_READY_OUT <= '0';
		elsif rising_edge(CLK) then
			if BYTE_READY = '1' then
				DATA_OUT <= RX_SHIFTREG;
				DATA_READY_OUT <= '1';	
			else
				DATA_READY_OUT <= '0';
			end if;
		end if; 
	
	end process; 	 
	
	ERROR_OUT <= RX_ERROR;
	
	-- Rx input synchroniser process
	SYNC_PROC : process(CLK, RST) is
	begin
		
		if RST = '1' then
			RX_D <= '1';
			RX <= '1'; -- default RX to idle state
		elsif rising_edge(CLK) then
			RX <= RX_D;
			RX_D <= RX_IN;
		end if;
		
	end process;	 

end RTL;