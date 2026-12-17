# 用同一个 system_top 分两步证明，避免用待证明的地址计数结果约束控制协议。
source scripts/system_sources.tcl
elaborate -top system_top
clock core_clk
reset ~rst_n
get_design_info
set_prove_time_limit 120s
set protocol {}
set memory {}
foreach a [get_property_list -include {type {assert}} -no_task_prefix] {
  if {[string match system_top.u_sram_a.* $a]} {lappend memory $a} else {lappend protocol $a}
}
if {[llength $protocol]!=81 || [llength $memory]!=62} {error "Unexpected assertion inventory"}
proc check_proofs {targets} {
  set proven [get_property_list -include {type {assert} status {proven}} -no_task_prefix]
  foreach a $targets {
    if {[lsearch -exact $proven $a]<0} {error "Unresolved assertion: $a"}
  }
}

# 第一步：允许地址计数任意变化，证明更宽泛时序下的控制顺序和接口保证。
stopat u_sram_a.u_addr_gen.counter
prove -property $protocol -asserts -engine_mode {Hp Mp N}
report
check_proofs $protocol
set guarantees {
  system_top.i_system.a_legal_start
  system_top.i_system.a_no_restart
  system_top.i_system.a_stable_transaction_select
  system_top.i_system.a_hold_read_return
}
check_proofs $guarantees

# 第二步：恢复真实计数器，只在存储器入口开放命令和握手，复用已证明的四条保证。
stopat -clear
if {[llength [stopat -list_user -silent]]} {error "Counter abstraction still active"}
stopat sram_a_start sram_a_layer_sel sram_a_data_sel sram_a_pass_id sram_a_data_ready sram_a_pool_valid
foreach a $guarantees {assume -from_assert $a}
prove -property $memory -asserts -engine_mode {Hp Mp N AM}
report
check_proofs $memory
puts "SYSTEM PASS: [llength $protocol] control + [llength $memory] SRAM A assertions, [llength $guarantees] discharged assumptions"
