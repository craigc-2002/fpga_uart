-- ==================================================
-- File: uart_clk_gen.vhd
-- Author: Craig Cochrane
-- Date: November 2024
-- --------------------------------------------------
-- UART BAUD GENERATOR
--
-- Generate a pulse 1 system clock cycle in length at 16 times the UART baud rate
-- ==================================================

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity UART_BAUD_GEN is
generic (
	SYS_CLOCK_MHZ : integer := 100; -- system clock rate in MHz
	BAUD_RATE     : integer := 9600;
	SAMPLES_PER_BIT  : integer := 16
);
port(
	CLK : in std_logic;
	RST : in std_logic;
	EN  : in std_logic;
	
	BAUD_CLK : out std_logic
);
end entity;

architecture RTL of UART_BAUD_GEN is

constant BIT_TIMER_COUNT : integer := ((SYS_CLOCK_MHZ * 1000000) / (BAUD_RATE * SAMPLES_PER_BIT)) - 1; -- maximum counter value for overflow at baud rate

signal COUNTER : integer range 0 to BIT_TIMER_COUNT;
signal NEXT_COUNT : integer range 0 to BIT_TIMER_COUNT;

begin

	COUNT_PROC : process(CLK, RST) is
	begin
	
		if RST = '1' then
			COUNTER <= 0;
			
		elsif rising_edge(CLK) and EN = '1' then
			COUNTER <= NEXT_COUNT;
			
		end if;
	
	end process COUNT_PROC;
	
	NEXT_COUNT <= 0 when COUNTER = BIT_TIMER_COUNT else COUNTER + 1;
	BAUD_CLK <= '1' when COUNTER = BIT_TIMER_COUNT else '0';

end RTL;