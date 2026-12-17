# Jasper's startup can evaluate the script with no Tcl source path.
set ROOT_PATH [file normalize .]
set SCRIPT_PATH [info script]
if {$SCRIPT_PATH ne ""} {
  set ROOT_PATH [file dirname [file dirname [file normalize $SCRIPT_PATH]]]
} elseif {[file tail $ROOT_PATH] eq "scripts"} {
  set ROOT_PATH [file dirname $ROOT_PATH]
}
set RTL_PATH [file join ${ROOT_PATH} rtl fsm]
set PROP_PATH [file join ${ROOT_PATH} properties layer_runner_fsm]

# Analyze design and property files separately.
analyze -sv \
  ${RTL_PATH}/layer_runner_fsm.v

analyze -sva \
  ${PROP_PATH}/bindings.sva \
  ${PROP_PATH}/v_layer_runner_fsm.sva

elaborate -top layer_runner_fsm

clock clk
reset ~rst_n

get_design_info
prove -all
report
