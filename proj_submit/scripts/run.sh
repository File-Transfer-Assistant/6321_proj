#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
mode=${1:-all}
case "$mode" in
  base|system|negative|all) ;;
  *)
    echo "Usage: $0 [base|system|negative|all]" >&2
    exit 2
    ;;
esac

run() {
  local dst="reports/$1" tcl="scripts/$2.tcl"
  shift 2

  # Keep earlier runs separate from the log we are about to check.
  mkdir -p "$(dirname "$dst")"
  if [[ -e "$dst" ]]; then
    mkdir -p reports/history
    mv "$dst" "$(mktemp -d reports/history/previous.XXXXXXXX)/"
  fi

  echo "Running $dst"
  if ! jg -batch -fpv -no_wait -proj "$dst" "$@" -tcl "$tcl" > "$dst.console" 2>&1; then
    tail -n 30 "$dst.console"
    exit 1
  fi
  mv "$dst.console" "$dst/console.log"

  # Each no_* case drops one assumption and must produce a counterexample.
  if [[ $dst == reports/subsystems/no_* ]]; then
    grep -E '^\[[0-9]+\].* +cex +' "$dst/jg.log"
  else
    grep -E '(^SYSTEM PASS|^COVER PASS|^ +- (proven |cex |covered |undetermined ))' \
      "$dst/jg.log" | tail -n 12
    if grep -Eq '^ +- (cex|undetermined|error|unknown|bounded_proven.*) +: [1-9]' "$dst/jg.log"; then
      exit 1
    fi
  fi
}

if [[ $mode == base || $mode == all ]]; then
  for module in top_fsm layer_runner_fsm addr_gen sram_A_controller sram_A_wrapper; do
    run "modules/$module" "$module"
  done
  for subsystem in control_subsystem sram_A_subsystem; do
    run "subsystems/$subsystem" "$subsystem"
  done
fi

if [[ $mode != system ]]; then
  for test in no_legal no_serial no_hold no_return; do
    run "subsystems/$test" sram_A_subsystem -define SRAM_CASE "$test"
  done
fi

if [[ $mode == system || $mode == all ]]; then
  run system/safety system
  run system/coverage system_cover
fi
