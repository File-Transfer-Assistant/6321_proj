# Both system runs load these files from the project root.
set r [file normalize rtl]
set p [file normalize properties]

analyze -sv $r/fsm/top_fsm.v $r/fsm/layer_runner_fsm.v
analyze -sv $r/SRAM/Addr_Gen.v $r/SRAM/sram_A_controller.v $r/SRAM/sram_behav.v \
            $r/SRAM/sram_A_wrapper.v $r/SRAM/top_sram_A.v $r/system_top.v

# The connected modules must satisfy both standalone assumptions.
analyze -sva +define+CHECK_RUNNER_RESPONSE $p/top_fsm/v_top_fsm.sva $p/top_fsm/bindings.sva
analyze -sva +define+CHECK_ADDR_LENGTH $p/addr_gen/v_addr_gen.sva $p/addr_gen/bindings.sva
foreach t {layer_runner_fsm sram_A_wrapper} {
  analyze -sva $p/$t/v_$t.sva $p/$t/bindings.sva
}

# Prove all four SRAM A contracts at the mux output before assuming any of them.
analyze -sva +define+DROP_ACTIVE_HOLD $p/top_sram_A/v_top_sram_A.sva $p/top_sram_A/bindings.sva
analyze -sva $p/sram_A_controller/v_sram_A_controller.sva
analyze -sva +define+DROP_LEGAL+DROP_SERIAL+DROP_RETURN \
             $p/sram_A_subsystem/v_sram_A_subsystem.sva
analyze -sva $p/sram_A_subsystem/bindings.sva $p/control_subsystem/v_control_subsystem.sva

analyze -sva $p/system/v_system.sva $p/system/bindings.sva
