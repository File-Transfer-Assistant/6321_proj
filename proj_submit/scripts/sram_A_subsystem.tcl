set root [file normalize .]
if {[info script] ne ""} {
  set root [file dirname [file dirname [file normalize [info script]]]]
} elseif {[file tail $root] eq "scripts"} {
  set root [file dirname $root]
}
set rtl [file join $root rtl SRAM]
set prop [file join $root properties]

# Each negative test drops one of the four interface assumptions.
if {![info exists SRAM_CASE]} {
  set SRAM_CASE contract
}
switch -- $SRAM_CASE {
  contract  {set flags {}}
  no_legal  {set flags +define+DROP_LEGAL}
  no_serial {set flags +define+DROP_SERIAL}
  no_hold   {set flags +define+DROP_ACTIVE_HOLD}
  no_return {set flags +define+DROP_RETURN}
  default   {error "Unknown SRAM_CASE $SRAM_CASE"}
}

analyze -v2k $rtl/Addr_Gen.v $rtl/sram_A_controller.v $rtl/sram_behav.v \
             $rtl/sram_A_wrapper.v $rtl/top_sram_A.v

# Check the address generator length against the actual decoder output.
analyze -sva +define+CHECK_ADDR_LENGTH $prop/addr_gen/v_addr_gen.sva
analyze -sva $prop/addr_gen/bindings.sva
foreach target {sram_A_wrapper top_sram_A} {
  analyze -sva {*}$flags $prop/$target/v_$target.sva $prop/$target/bindings.sva
}
analyze -sva $prop/sram_A_controller/v_sram_A_controller.sva
analyze -sva {*}$flags $prop/sram_A_subsystem/v_sram_A_subsystem.sva
analyze -sva $prop/sram_A_subsystem/bindings.sva

elaborate -top top_sram_A
clock clk
reset ~rst_n
get_design_info

set_prove_time_limit 90s

# In a negative test, run only the assertion that should fail.
switch -- $SRAM_CASE {
  contract  {prove -all}
  no_legal  {prove -property top_sram_A.u_addr_gen.i_addr_gen.a_valid_length}
  no_serial {prove -property top_sram_A.i_memory.a_step}
  no_hold   {prove -property top_sram_A.i_memory.a_word_address}
  no_return {prove -property top_sram_A.i_memory.a_read_completion}
}
report
