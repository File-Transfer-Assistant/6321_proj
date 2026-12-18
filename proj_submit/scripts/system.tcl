source scripts/system_sources.tcl
elaborate -top system_top
clock core_clk
reset ~rst_n
get_design_info
set_prove_time_limit 120s

set protocol {}
set memory {}
foreach a [get_property_list -include {type {assert}} -no_task_prefix] {
  if {[string match system_top.u_sram_a.* $a]} {
    lappend memory $a
  } else {
    lappend protocol $a
  }
}
if {[llength $protocol] != 81 || [llength $memory] != 62} {
  error "Unexpected assertion inventory"
}

proc check_proofs {targets} {
  set proven [get_property_list -include {type {assert} status {proven}} -no_task_prefix]
  foreach a $targets {
    if {[lsearch -exact $proven $a] < 0} {
      error "Unresolved assertion: $a"
    }
  }
}

# Stage 1. The control proof must hold for any sequence of counter values.
stopat u_sram_a.u_addr_gen.counter
prove -property $protocol -asserts -engine_mode {Hp Mp N}
report
check_proofs $protocol

# Check these by name before reusing them at the SRAM A boundary.
set guarantees {
  system_top.i_system.a_legal_start
  system_top.i_system.a_no_restart
  system_top.i_system.a_stable_transaction_select
  system_top.i_system.a_hold_read_return
}
check_proofs $guarantees

# Stage 2. Restore the RTL counter and free only the command and handshake inputs.
stopat -clear
if {[llength [stopat -list_user -silent]]} {
  error "Counter abstraction still active"
}
stopat sram_a_start sram_a_layer_sel sram_a_data_sel sram_a_pass_id \
       sram_a_data_ready sram_a_pool_valid
foreach a $guarantees {
  assume -from_assert $a
}

prove -property $memory -asserts -engine_mode {Hp Mp N AM}
report
check_proofs $memory
puts "SYSTEM PASS: [llength $protocol] control + [llength $memory] SRAM A assertions, [llength $guarantees] discharged assumptions"
