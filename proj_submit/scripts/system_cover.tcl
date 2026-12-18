# Use the RTL counter and the same host as the directed simulation.
source scripts/system_sources.tcl
analyze -sv $p/system/cover_host.sv
elaborate -top cover_host
clock core_clk
reset ~rst_n
get_design_info
set_prove_time_limit 90s

# Seven explicit scenarios and the antecedents of the 14 system assertions.
set goals {}
foreach c [get_property_list -include {type {cover}} -no_task_prefix] {
  if {[string match cover_host.dut.i_system.* $c]} {
    lappend goals $c
  }
}
if {[llength $goals] != 21} {
  error "Unexpected coverage inventory: [llength $goals]"
}

prove -property $goals -covers -engine_mode {Bm}
report
set reached [get_property_list -include {type {cover} status {covered}} -no_task_prefix]
foreach c $goals {
  if {[lsearch -exact $reached $c] < 0} {
    error "Cover not reached: $c"
  }
}
puts "COVER PASS: [llength $goals] system scenarios and antecedents"
