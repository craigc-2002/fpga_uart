-- ==================================================
-- File: uart.vhd
-- Author: Craig Cochrane
-- Date: November 2024
-- --------------------------------------------------
-- FULL DUPLEX UART ENGINE
--
-- Implements a full duplex UART connection
--
-- CLK : system clock
-- RST : active high reset signal
--
-- TX : UART transmit signal
-- RX : UART receive signal
-- ==================================================

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity UART is
generic(
	SYS_CLOCK_MHZ : integer := 100;
	BAUD_RATE     : integer := 9600;
	SAMPLES_PER_BIT : integer := 16
);
port(
	CLK : in std_logic;
	RST : in std_logic;
	
	TX : out std_logic; -- UART signal lines
	RX : in  std_logic; -- RX line is buffered internally to the RX module
	
	TX_DATA_IN : in std_logic_vector(7 downto 0);
	TX_SEND_DATA_IN : in std_logic;
	TX_SEND_COMPLETE_OUT : out std_logic;
	
	RX_DATA_OUT : out std_logic_vector(7 downto 0);
	RX_DATA_READY_OUT : out std_logic;
	RX_ERROR_OUT : out std_logic
);
end entity UART;

architecture RTL of UART is

signal UART_CLK : std_logic;

begin
	-- --------------------------------------------------
	-- INSTANTIATE THE BAUD GENERATOR
	-- UART baud clock goes high for one system clock cycle at 16 times the baud rate
	-- --------------------------------------------------
	BAUD_GEN: entity work.UART_BAUD_GEN
	generic map(
		SYS_CLOCK_MHZ => SYS_CLOCK_MHZ,
		BAUD_RATE     => BAUD_RATE,
		SAMPLES_PER_BIT => SAMPLES_PER_BIT
	)
	port map(
		CLK => CLK,
		RST => RST,
		EN => '1',
		BAUD_CLK => UART_CLK
	);

	-- --------------------------------------------------
	-- INSTANTIATE THE RECEIVER
	-- --------------------------------------------------
	RECEIVER : entity work.UART_RX
	port map(
		CLK => CLK,
		RST => RST,
		
		RX_IN  => RX,
		BAUD_CLK_IN => UART_CLK,
		
		DATA_OUT => RX_DATA_OUT,
		DATA_READY_OUT => RX_DATA_READY_OUT,
		ERROR_OUT => RX_ERROR_OUT  
	);
	
	-- --------------------------------------------------
	-- INSTANTIATE THE TRANSMITTER
	-- --------------------------------------------------
	TRANSMITTER : entity work.UART_TX
	port map(
		CLK => CLK,
		RST => RST,
		
		TX_OUT  => TX,
		BAUD_CLK_IN => UART_CLK,
	
		DATA_IN => TX_DATA_IN,
		SEND_DATA_IN => TX_SEND_DATA_IN,
		SEND_COMPLETE_OUT => TX_SEND_COMPLETE_OUT
	);

end RTL;