# Jasper's startup can evaluate the script with no Tcl source path.
set ROOT_PATH [file normalize .]
set SCRIPT_PATH [info script]
if {$SCRIPT_PATH ne ""} {
  set ROOT_PATH [file dirname [file dirname [file normalize $SCRIPT_PATH]]]
} elseif {[file tail $ROOT_PATH] eq "scripts"} {
  set ROOT_PATH [file dirname $ROOT_PATH]
}
set RTL_PATH [file join ${ROOT_PATH} rtl SRAM]
set PROP_PATH [file join ${ROOT_PATH} properties sram_A_controller]

# Analyze design and property files separately.
analyze -sv \
  ${RTL_PATH}/sram_A_controller.v

analyze -sv ${PROP_PATH}/formal_top.sv

analyze -sva \
  ${PROP_PATH}/bindings.sva \
  ${PROP_PATH}/v_sram_A_controller.sva

elaborate -top controller_formal

clock clk
reset -none

get_design_info
prove -all
report
