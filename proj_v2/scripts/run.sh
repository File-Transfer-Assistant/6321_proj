#!/usr/bin/env bash
# 从任意目录启动。新一轮运行保留旧的报告目录。
set -euo pipefail
cd "$(dirname "$0")/.."
mode=${1:-all}
case "$mode" in base|system|negative|all) ;; *) echo "Usage: $0 [base|system|negative|all]" >&2; exit 2;; esac
run() {
  local dst="reports/$1" tcl="scripts/$2.tcl"
  shift 2
  mkdir -p "$(dirname "$dst")"
  if [[ -e "$dst" ]]; then
    mkdir -p reports/history
    mv "$dst" "$(mktemp -d reports/history/previous.XXXXXXXX)/"
  fi
  echo "Running $dst"
  jg -batch -fpv -no_wait -proj "$dst" "$@" -tcl "$tcl" > "$dst.console" 2>&1 || { tail -30 "$dst.console"; exit 1; }
  mv "$dst.console" "$dst/console.log"
  if [[ $dst == reports/subsystems/no_* ]]; then
    grep -E '^\[[0-9]+\].* +cex +' "$dst/jg.log"
  else
    grep -E '(^SYSTEM PASS|^COVER PASS|^ +- (proven |cex |covered |undetermined ))' "$dst/jg.log" | tail -12
    if grep -Eq '^ +- (cex|undetermined|error|unknown|bounded_proven.*) +: [1-9]' "$dst/jg.log"; then exit 1; fi
  fi
}
if [[ $mode == base || $mode == all ]]; then
  for t in top_fsm layer_runner_fsm addr_gen sram_A_controller sram_A_wrapper; do run modules/"$t" "$t"; done
  for t in control_subsystem sram_A_subsystem; do run subsystems/"$t" "$t"; done
fi
if [[ $mode != system ]]; then
  for t in no_legal no_serial no_hold no_return; do run subsystems/"$t" sram_A_subsystem -define SRAM_CASE "$t"; done
fi
if [[ $mode == system || $mode == all ]]; then
  run system/safety system
  run system/coverage system_cover
fi
