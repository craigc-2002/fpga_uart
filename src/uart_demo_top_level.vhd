-- ==================================================
-- File: uart_demo_top_level.vhd
-- Author: Craig Cochrane
-- Date: May 2025
-- --------------------------------------------------
-- Top level entity to demonstrate UART engine
--
-- Tested on Lattice iCE40HX8K FPGA on Alchitry Cu board
-- Each byte received is echoed and set onto the 8 on-board LEDs
-- ==================================================
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity UART_DEMO is
port(
	CLK : in std_logic;
	NRST : in std_logic;
	
	RX_IN : in std_logic;
	TX_OUT : out std_logic;
	
	LED : out std_logic_vector(7 downto 0)
);
end entity;

architecture DEMO of UART_DEMO is

-- CONSTANTS
constant BAUD_RATE : integer := 9600;

-- SIGNALS
signal RST : std_logic := '1'; -- start with UUT reset
signal DATA : std_logic_vector(7 downto 0);	
signal DATA_READY : std_logic;
signal RX_ERROR : std_logic;


component UART is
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
end component UART; 


begin

UART_ENGINE : UART
generic map(
	BAUD_RATE => BAUD_RATE
)
port map(
	CLK => CLK,
	RST => RST,
	
	TX => TX_OUT,
	RX => RX_IN,
	
	TX_DATA_IN => DATA,
	TX_SEND_DATA_IN => DATA_READY,
	TX_SEND_COMPLETE_OUT => open,
	
	RX_DATA_OUT => DATA,
	RX_DATA_READY_OUT => DATA_READY,
	RX_ERROR_OUT => RX_ERROR
);


-- process to update led output when data_ready or error signal goes high
OUTPUT_PROC : process(CLK, RST) is
begin
	if RST = '1' then
		LED <= (others => '0'); 
	elsif rising_edge(CLK) then
		if DATA_READY = '1' then
			LED <= DATA;
		end if;
		
		if RX_ERROR = '1' then
			LED <= (others => '1');
		end if;
	end if;

end process;

RST <= not(NRST);

end DEMO;
