# ----------------------------------------
# Jasper Version Info
# tool      : Jasper 2024.06
# platform  : Linux 4.18.0-553.189.1.el8_10.x86_64
# version   : 2024.06p002 64 bits
# build date: 2024.09.02 16:28:38 UTC
# ----------------------------------------
# started   : 2026-12-13 22:51:33 EST
# hostname  : micro30.(none)
# pid       : 3596025
# arguments : '-label' 'session_0' '-console' '//127.0.0.1:39411' '-style' 'windows' '-data' 'AAAAkHicY2RgYLCp////PwMYMD6A0Aw2jAyoAMRnQhUJbEChGRhYYZphSkAaOBh0GdIYChjKgGwZhhKGfCA7nqGYoYghkSEXyHJk0AOKJjPkgHUAAMwxDdU=' '-proj' '/homes/user/stud/fall25/cs4634/jasper_tutorial/CNN_project/scripts/jgproject/sessionLogs/session_0' '-init' '-hidden' '/homes/user/stud/fall25/cs4634/jasper_tutorial/CNN_project/scripts/jgproject/.tmp/.initCmds.tcl' 'top_sram_A.tcl'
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
