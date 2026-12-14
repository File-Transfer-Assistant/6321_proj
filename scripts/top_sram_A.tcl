# ----------------------------------------
#  Copyright (c) 2017 Cadence Design Systems, Inc. All Rights
#  Reserved.  Unpublished -- rights reserved under the copyright 
#  laws of the United States.
# ----------------------------------------

# Analyze SRAM RTL using Verilog-2001 syntax
analyze -v2k ../rtl/SRAM/Addr_Gen.v
analyze -v2k ../rtl/SRAM/sram_A_wrapper.v
analyze -v2k ../rtl/SRAM/top_sram_A.v
analyze -v2k ../rtl/SRAM/sram_behav.v
analyze -v2k ../rtl/SRAM/sram_A_controller.v

# Analyze property files
analyze -sva ../properties/addr_gen.sva
analyze -sva ../properties/sram_A_wrapper.sva
analyze -sva ../properties/bindings.sva
analyze -sva ../properties/top_sram_A.sva
  
# Elaborate design and properties
elaborate -top top_sram_A

# Set up Clocks and Resets
clock clk
reset ~rst_n

# Get design information to check general complexity
get_design_info

# Prove properties
prove -all

# Report proof results
report
