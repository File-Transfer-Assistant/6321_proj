# ----------------------------------------
#  Copyright (c) 2017 Cadence Design Systems, Inc. All Rights
#  Reserved.  Unpublished -- rights reserved under the copyright 
#  laws of the United States.
# ----------------------------------------

# Analyze SRAM RTL
analyze -verilog ../rtl/SRAM/Addr_Gen.v
analyze -verilog ../rtl/SRAM/sram_behav.v
analyze -verilog ../rtl/SRAM/sram_A_wrapper.v

# Analyze property files
analyze -sva ../properties/addr_gen.sva
analyze -sva ../properties/sram_A_wrapper.sva
analyze -sva ../properties/bindings.sva
  
# Elaborate design and properties
elaborate -top sram_A_wrapper

# Set up Clocks and Resets
clock clk
reset ~rst_n

# Get design information to check general complexity
get_design_info

# Prove properties
prove -all

# Report proof results
report
