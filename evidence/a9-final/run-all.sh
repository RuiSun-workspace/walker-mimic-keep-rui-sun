#!/usr/bin/env bash
# A9 final run: every earlier test, every A9 game test, every exercise check on both projects.
# usage (repo root): bash evidence/a9-final/run-all.sh <summary-file>
out="$1"; : > "$out"
echo "revision $(git rev-parse --short HEAD), $(date '+%F %T %z'), $(godot --version)" | tee -a "$out"
row() { # <project-label> <log> <exit>
  local p=$(grep -cE '^\s*(\[)?PASS' "$2"); local f=$(grep -cE '^\s*(\[)?FAIL' "$2")
  local e=$(grep -cE 'SHADER ERROR|SCRIPT ERROR|Failed loading resource|^ERROR' "$2")
  echo "$1 exit=$3 pass=$p fail=$f errorlines=$e" | tee -a "$out"; }
echo "== earlier suites (A5-A7)" | tee -a "$out"
for r in test_rules.gd:60 test_input.gd:60 test_materials.gd:60 normal_map_check.gd:60 \
  test_burning_tint.gd:30 test_burning_tint.gd:60 test_burning_tint.gd:144 \
  test_wall_targeting.gd:30 test_wall_targeting.gd:60 test_wall_targeting.gd:144 \
  test_impact_burst_config.gd:60 test_impact_burst_state.gd:60 \
  test_burning_embers_config.gd:60 test_burning_embers_state.gd:60 \
  test_pins_a7.gd:60 test_scarecrow_sheet.gd:60 test_scarecrow_walk_readback.gd:60 \
  test_archer_parts.gd:60 test_archer_shot_readback.gd:60 test_archer_state_machine.gd:60 test_archer_edges.gd:60; do
  t="${r%%:*}"; f="${r##*:}"; ./scripts/run-test.sh "$t" "$f" > /dev/null 2>&1; ex=$?
  row "game $t @$f" "logs/godot_$(basename "$t" .gd)_${f}fps.log" $ex; done
echo "== A9 game tests" | tee -a "$out"
for r in test_steering_rules.gd:30 test_steering_rules.gd:60 test_steering_rules.gd:144 \
  test_steering_scenarios.gd:60 test_steering_game.gd:60 \
  test_pins_a9.gd:30 test_pins_a9.gd:60 test_pins_a9.gd:144; do
  t="${r%%:*}"; f="${r##*:}"; ./scripts/run-test.sh "$t" "$f" > /dev/null 2>&1; ex=$?
  row "game $t @$f" "logs/godot_$(basename "$t" .gd)_${f}fps.log" $ex; done
echo "== exercise checks" | tee -a "$out"
for c in smoke_scenes check_ex1_seek check_ex2_separation check_ex3_steer check_ex4_order check_challenge_wall; do
  for p in solution starter; do
    GODOT_PROJECT=teach/$p ./scripts/run-test.sh $c.gd 60 > /dev/null 2>&1; ex=$?
    row "$p $c @60" "logs/${p}_${c}_60fps.log" $ex; done; done
