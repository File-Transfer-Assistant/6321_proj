# ----------------------------------------
#  Copyright (c) 2017 Cadence Design Systems, Inc. All Rights
#  Reserved.  Unpublished -- rights reserved under the copyright 
#  laws of the United States.
# ----------------------------------------

# Jasper's startup can evaluate the script with no Tcl source path.
set ROOT_PATH [file normalize .]
set SCRIPT_PATH [info script]
if {$SCRIPT_PATH ne ""} {
  set ROOT_PATH [file dirname [file dirname [file normalize $SCRIPT_PATH]]]
} elseif {[file tail $ROOT_PATH] eq "scripts"} {
  set ROOT_PATH [file dirname $ROOT_PATH]
}
set RTL_PATH [file join ${ROOT_PATH} rtl SRAM]
set PROP_PATH [file join ${ROOT_PATH} properties]

# Analyze SRAM RTL
analyze -verilog ${RTL_PATH}/Addr_Gen.v

# Analyze property files
analyze -sva ${PROP_PATH}/addr_gen/v_addr_gen.sva
analyze -sva ${PROP_PATH}/addr_gen/bindings.sva

# Elaborate design and properties
# Match the actual width in top_sram_A.
elaborate -top Addr_Gen -parameter ADDR_WIDTH 10

# Set up Clocks and Resets
clock clk
reset ~rst_n

# Get design information to check general complexity
get_design_info

# Prove properties
prove -all

# Report proof results
report
