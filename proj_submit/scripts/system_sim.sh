#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
root=$PWD
rtl=$root/rtl
tb=$root/properties/system

# VCS writes its build files in the current directory.
mkdir -p "$root/reports/system"
out=$(mktemp -d "$root/reports/system/sim.XXXXXXXX")
cd "$out"

vcs -full64 -sverilog -timescale=1ns/1ps -top tb_system \
  "$rtl"/system_top.v "$rtl"/fsm/*.v "$rtl"/SRAM/*.v \
  "$tb"/cover_host.sv "$tb"/tb_system.sv \
  -R -l simulation.log

grep -q '^PLAN B PASS' simulation.log
test -s Fig8_VCS.vcd
cp simulation.log Fig8_VCS.vcd "$root/reports/system/"
