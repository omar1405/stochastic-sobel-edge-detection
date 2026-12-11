#**************************************************************
# This .sdc file is created by Terasic Tool.
# Users are recommended to modify this file to match users logic.
#**************************************************************

#**************************************************************
# Create Clock
#**************************************************************
#create_clock -period "130.0MHz" [get_ports clk]
create_clock -period "256.0MHz" [get_ports k_clk]
#create_clock -period "100.0MHz" [get_ports b_clk];	#count=32
#create_clock -period "8.0MHz" [get_ports b_clk];	#count=16
#create_clock -period "16.0MHz" [get_ports b_clk];	#count=8
#create_clock -period "64.0MHz" [get_ports b_clk];	#count=4
#create_clock -period "128.0MHz" [get_ports b_clk];	#count=2
create_clock -period "256.0MHz" [get_ports b_clk];#count=1

#create_clock -period "24.0 MHz" [get_ports a_clk]
#create_clock -period "24.0 MHz" [get_ports wclk]
#create_clock -period "96.0 MHz" [get_ports rclk]

#create_clock -period "10.0 MHz" [get_ports ADC_CLK_10]
#create_clock -period "50.0 MHz" [get_ports MAX10_CLK1_50]
#create_clock -period "24.0 MHz" [get_ports clk_024_MHz_locked]
#create_clock -period "25.0 MHz" [get_ports clk_025_MHz_locked]
#create_clock -period "150.0 MHz" [get_ports clk_150_MHz_locked]
#create_clock -period "50.0 MHz" [get_ports MAX10_CLK2_50]

#**************************************************************
# Create Generated Clock
#**************************************************************
derive_pll_clocks



#**************************************************************
# Set Clock Latency
#**************************************************************



#**************************************************************
# Set Clock Uncertainty
#**************************************************************
derive_clock_uncertainty



#**************************************************************
# Set Input Delay
#**************************************************************



#**************************************************************
# Set Output Delay
#**************************************************************



#**************************************************************
# Set Clock Groups
#**************************************************************



#**************************************************************
# Set False Path
#**************************************************************



#**************************************************************
# Set Multicycle Path
#**************************************************************



#**************************************************************
# Set Maximum Delay
#**************************************************************



#**************************************************************
# Set Minimum Delay
#**************************************************************



#**************************************************************
# Set Input Transition
#**************************************************************



#**************************************************************
# Set Load
#**************************************************************



