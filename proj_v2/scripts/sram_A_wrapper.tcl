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

# Default: prove control and pin behavior with the original SRAM.
# Optional -define RAM_MODE projected|full also checks write/read pairs.
if {![info exists RAM_MODE]} {set RAM_MODE control}
set CHECKER [file join $PROP_PATH sram_A_wrapper]
switch -- $RAM_MODE {
  control - full {analyze -verilog ${RTL_PATH}/sram_behav.v}
  projected {analyze -sv ${CHECKER}/last_write_model.sv}
  default {error "Unknown RAM_MODE $RAM_MODE"}
}
analyze -verilog ${RTL_PATH}/sram_A_wrapper.v
if {$RAM_MODE eq "control"} {
  analyze -sva ${CHECKER}/v_sram_A_wrapper.sva
} else {
  analyze -sva +define+CHECK_SRAM_A_READBACK ${CHECKER}/v_sram_A_wrapper.sva
}
analyze -sva ${CHECKER}/bindings.sva

# Retain the 32,768-bit array when using the original memory.
elaborate -top sram_A_wrapper -bbox_a 65536

# Set up Clocks and Resets
clock clk
reset ~rst_n

# Get design information to check general complexity
get_design_info

# Prove properties
set_prove_time_limit 90s
prove -all

# Report proof results
report
