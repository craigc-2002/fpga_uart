-- ==================================================
-- File: uart_clk_gen.vhd
-- Author: Craig Cochrane
-- Date: December 2024
-- --------------------------------------------------
-- TEST BENCH FOR UART
--
-- ==================================================
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity UART_TB is
end entity;

architecture TEST of UART_TB is	   

-- GENERATE TEST RX SIGNALS WITH CORRECT TIMING
constant BAUD_RATE : integer := 9600;
constant BIT_TIME : time := 1sec / (BAUD_RATE); -- time between each bit

signal CLK : std_logic := '0';
signal RST : std_logic := '1'; -- start with UUT reset
signal EN : std_logic := '1';
signal BAUD_CLK : std_logic; 
  
signal RX_LINE : std_logic := '1'; 	   
signal TX_LINE : std_logic;

signal RX_DATA : std_logic_vector(7 downto 0);	
signal DATA_READY : std_logic;
signal RX_ERROR : std_logic;

signal TX_DATA : std_logic_vector(7 downto 0) := "10101010";
signal TX_SEND : std_logic := '0';
signal TX_COMPLETE : std_logic;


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

UUT : UART
generic map(
	BAUD_RATE => BAUD_RATE
)
port map(
	CLK => CLK,
	RST => RST,
	
	TX => TX_LINE,
	RX => RX_LINE,
	
	TX_DATA_IN => TX_DATA,
	TX_SEND_DATA_IN => TX_SEND,
	TX_SEND_COMPLETE_OUT => TX_COMPLETE,
	
	RX_DATA_OUT => RX_DATA,
	RX_DATA_READY_OUT => DATA_READY,
	RX_ERROR_OUT => RX_ERROR
);

CLK <= not(CLK) after 5ns;
RST <= '0' after 4ns;	 
--RX_LINE <= '0' after 50us, '1' after 258us, '0' after 362us, '1' after 466us, '0' after 1000us, '1' after 1105us;   -- fake UART Rx signal (transmitting 11111010) with error at stop bit
RX_LINE <= '0' after BIT_TIME*0.25, '1' after BIT_TIME, '0' after BIT_TIME*2, '1' after BIT_TIME*4;   -- fake UART Rx signal (transmitting 11111010)
--READ_DATA <= '1' after 1150us,'0' after 1200us;
TX_SEND <= '1' after 142us, '0' after 160us;

end TEST;