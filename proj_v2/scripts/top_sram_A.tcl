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
analyze -v2k ${RTL_PATH}/Addr_Gen.v
analyze -v2k ${RTL_PATH}/sram_A_wrapper.v
analyze -v2k ${RTL_PATH}/top_sram_A.v
analyze -v2k ${RTL_PATH}/sram_behav.v
analyze -v2k ${RTL_PATH}/sram_A_controller.v

# Analyze property files
analyze -sva ${PROP_PATH}/addr_gen/v_addr_gen.sva
analyze -sva ${PROP_PATH}/addr_gen/bindings.sva
analyze -sva ${PROP_PATH}/sram_A_wrapper/v_sram_A_wrapper.sva
analyze -sva ${PROP_PATH}/sram_A_wrapper/bindings.sva
analyze -sva ${PROP_PATH}/top_sram_A/v_top_sram_A.sva
analyze -sva ${PROP_PATH}/top_sram_A/bindings.sva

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
