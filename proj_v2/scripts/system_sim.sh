#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD
out=$(mktemp -d "$root/reports/system/sim.XXXXXXXX")
cd "$out"
r=$root/rtl
p=$root/properties/system
vcs -full64 -sverilog -timescale=1ns/1ps -top tb_system "$r"/system_top.v "$r"/fsm/*.v "$r"/SRAM/*.v \
  "$p"/cover_host.sv "$p"/tb_system.sv -R -l simulation.log
grep -q '^PLAN B PASS' simulation.log
cp simulation.log "$root/reports/system/simulation.log"
