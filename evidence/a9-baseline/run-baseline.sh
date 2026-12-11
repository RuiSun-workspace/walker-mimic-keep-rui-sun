#!/usr/bin/env bash
# usage: baseline.sh <outfile>
out="$1"; : > "$out"
runs="test_rules.gd:60 test_input.gd:60 test_materials.gd:60 normal_map_check.gd:60
test_burning_tint.gd:30 test_burning_tint.gd:60 test_burning_tint.gd:144
test_wall_targeting.gd:30 test_wall_targeting.gd:60 test_wall_targeting.gd:144
test_impact_burst_config.gd:60 test_impact_burst_state.gd:60
test_burning_embers_config.gd:60 test_burning_embers_state.gd:60
test_pins_a7.gd:60 test_scarecrow_sheet.gd:60 test_scarecrow_walk_readback.gd:60
test_archer_parts.gd:60 test_archer_shot_readback.gd:60 test_archer_state_machine.gd:60 test_archer_edges.gd:60"
for r in $runs; do
  t="${r%%:*}"; f="${r##*:}"
  ./scripts/run-test.sh "$t" "$f" > /dev/null 2>&1; ex=$?
  log="logs/godot_$(basename "$t" .gd)_${f}fps.log"
  p=$(grep -cE '^\s*(\[)?PASS' "$log"); fl=$(grep -cE '^\s*(\[)?FAIL' "$log")
  err=$(grep -cE "SHADER ERROR|SCRIPT ERROR|Failed loading resource|^ERROR" "$log")
  last=$(grep -E -i "pass|fail|total|result" "$log" | tail -1 | tr -d '\r')
  echo "$t @$f exit=$ex pass_lines=$p fail_lines=$fl errlines=$err | $last" | tee -a "$out"
done
