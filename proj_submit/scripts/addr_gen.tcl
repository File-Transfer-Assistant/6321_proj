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
set PROP_PATH [file join $ROOT_PATH properties]

analyze -verilog $RTL_PATH/Addr_Gen.v
analyze -sva $PROP_PATH/addr_gen/v_addr_gen.sva
analyze -sva $PROP_PATH/addr_gen/bindings.sva

# Use the same counter width as top_sram_A.
elaborate -top Addr_Gen -parameter ADDR_WIDTH 10
clock clk
reset ~rst_n
get_design_info

prove -all
report
