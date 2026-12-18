# ----------------------------------------
#  Copyright (c) 2017 Cadence Design Systems, Inc. All Rights
#  Reserved.  Unpublished -- rights reserved under the copyright
#  laws of the United States.
# ----------------------------------------

# Jasper can run a startup script with an empty [info script].
set ROOT_PATH [file normalize .]
set SCRIPT_PATH [info script]
if {$SCRIPT_PATH ne ""} {
  set ROOT_PATH [file dirname [file dirname [file normalize $SCRIPT_PATH]]]
} elseif {[file tail $ROOT_PATH] eq "scripts"} {
  set ROOT_PATH [file dirname $ROOT_PATH]
}

set RTL_PATH [file join $ROOT_PATH rtl SRAM]
set PROP_PATH [file join $ROOT_PATH properties sram_A_wrapper]

analyze -verilog $RTL_PATH/sram_behav.v
analyze -verilog $RTL_PATH/sram_A_wrapper.v
analyze -sva $PROP_PATH/v_sram_A_wrapper.sva
analyze -sva $PROP_PATH/bindings.sva

# Keep the 32,768-bit SRAM array during elaboration.
elaborate -top sram_A_wrapper -bbox_a 65536
clock clk
reset ~rst_n
get_design_info

set_prove_time_limit 90s
prove -all
report
