# 从 project/ 启动，真实连接两个 FSM，外部反馈不加约束。
set root [file normalize .]
if {[info script] ne ""} {
  set root [file dirname [file dirname [file normalize [info script]]]]
} elseif {[file tail $root] eq "scripts"} {
  set root [file dirname $root]
}
set rtl [file join $root rtl fsm]
set prop [file join $root properties]
analyze -sv $rtl/top_fsm.v $rtl/layer_runner_fsm.v $prop/control_subsystem/formal_top.sv
analyze -sva +define+CHECK_RUNNER_RESPONSE $prop/top_fsm/v_top_fsm.sva
analyze -sva $prop/top_fsm/bindings.sva
foreach target {layer_runner_fsm control_subsystem} {
  analyze -sva $prop/$target/v_$target.sva $prop/$target/bindings.sva
}
elaborate -top control_subsystem
clock clk
reset ~rst_n
get_design_info
set_prove_time_limit 90s
prove -all
report
