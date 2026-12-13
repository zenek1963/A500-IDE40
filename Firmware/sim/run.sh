#!/usr/bin/env bash
set -euo pipefail
src=$(cd "$(dirname "$0")/.." && pwd)
temp_dir=$(mktemp -d)
trap 'rm -rf "$temp_dir"' EXIT
iverilog -g2012 -Wall -s tb_a500_ide -o "$temp_dir/test.vvp" "$src/a500_ide.v" "$src/sim/tb_a500_ide.sv"
while read -r half phase; do
    vvp "$temp_dir/test.vvp" "+HALF=$half" "+PHASE=$phase"
done <<'CASES'
70 8
69 21
71 12
CASES
