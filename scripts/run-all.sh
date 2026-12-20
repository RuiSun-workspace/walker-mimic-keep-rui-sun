#!/usr/bin/env bash
# scripts/run-all.sh [summary-file]
# Runs every documented pass/fail check through scripts/run-test.sh, from the repository root:
# the game suites at their pinned rates, then Assignment 9's teach/ checks on solution and starter.
# A game run or a solution check passes when run-test.sh exits 0 (which already fails on
# SCRIPT ERROR / SHADER ERROR / Failed loading resource). A starter check passes when it exits
# non-zero on an assertion: its log has a FAIL line and none of the three error markers.
# Every other "ERROR:" line is counted in the errlines column; read those logs.
# Cost scripts (cost_effects.gd, cost_steering.gd) are measurements, not checks, and are not run here.
out="${1:-/dev/null}"; : > "$out"
# A10 run 5 (Claude, CHANGE-BRIEF.md §7 backstop): every Godot run gets a scratch user:// folder.
# On Windows, user:// is %APPDATA%\Godot\app_userdata\<project>; without this line every headless run
# writes and rotates logs in the player's real folder (evidence/a10-run5/appdata-override-check.md).
# Printed to stdout only, so the summary rows do not change.
source "$(dirname "$0")/scratch-env.sh"
echo "run-all: APPDATA=$APPDATA (scratch user:// folder)"
game="test_rules:60 test_input:60 test_materials:60 normal_map_check:60
test_burning_tint:30 test_burning_tint:60 test_burning_tint:144
test_wall_targeting:30 test_wall_targeting:60 test_wall_targeting:144
test_impact_burst_config:60 test_impact_burst_state:60
test_burning_embers_config:60 test_burning_embers_state:60
test_pins_a7:60 test_scarecrow_sheet:60 test_scarecrow_walk_readback:60
test_archer_parts:60 test_archer_shot_readback:60 test_archer_state_machine:60 test_archer_edges:60
test_pins_a9:30 test_pins_a9:60 test_pins_a9:144
test_steering_rules:30 test_steering_rules:60 test_steering_rules:144
test_steering_scenarios:60 test_steering_game:60
test_elements:30 test_elements:60 test_elements:144
test_element_input:30 test_element_input:60 test_element_input:144
test_chill_steering:30 test_chill_steering:60 test_chill_steering:144
test_enemy_table:30 test_enemy_table:60 test_enemy_table:144
test_enemy_steering:30 test_enemy_steering:60 test_enemy_steering:144
test_element_effects:30 test_element_effects:60 test_element_effects:144
test_modes:30:600 test_modes:60:600 test_modes:144:600
test_encounter_bots:30:600 test_encounter_bots:60:600 test_encounter_bots:144:600
test_save_file:60
test_save_game:30:600 test_save_game:60:600 test_save_game:144:600
test_front_door:30:600 test_front_door:60:600 test_front_door:144:600
test_cards:30:600 test_cards:60:600 test_cards:144:600
test_presentation:30:300 test_presentation:60:300 test_presentation:144:300
test_card_effects:30:600 test_card_effects:60:600 test_card_effects:144:600
test_target_lock:30:300 test_target_lock:60:300 test_target_lock:144:300
test_bosses:30:600 test_bosses:60:600 test_bosses:144:600
test_auto_aim:30:300 test_auto_aim:60:300 test_auto_aim:144:300 test_sfx:30:300 test_sfx:60:300 test_sfx:144:300
test_main_extra:30:300 test_main_extra:60:300 test_main_extra:144:300
test_homing:30:300 test_homing:60:300 test_homing:144:300"
# Revision 27: fan Homing counts physics ticks (turn rates, first contact), so it runs at 30, 60 and 144.
# Revision 26: Mimi's Blessing, volleys, Pierce falloff and the pulse count physics ticks, so they run at 30, 60 and 144.
# A10 run 8d: the straight-shot aim (Revision 19.1) counts draw and release ticks, so it runs at 30, 60 and 144.
# A10 run 8c: the mouse target lock (Revision 17.1) drives real mouse clicks through frames, and the bosses
# (Revision 17.6) count summon and status ticks: both run at 30, 60 and 144.
# A10 run 8: every card's effect at every level (Revision 14) counts ticks, so it runs at 30, 60 and 144.
# The card cost script (cost_cards.gd) is a measurement and is not run here.
# A10 run 7: the presentation checks (element disk, arrow looks, bow string, hit effects, fonts) count
# frames, so they run at 30, 60 and 144.
# A10 run 6: the front door (front/app.tscn) and the card flow drive real key presses through frames,
# so both run at 30, 60 and 144.
# A10 run 5: test_save_file drives SaveStore directly (no frames), so it runs at 60 only;
# test_save_game plays main.tscn, so it runs at 30, 60 and 144.
# A10 run 4: an optional third field is the timeout in seconds passed to run-test.sh (default 120).
# The two run-4 suites take well under a minute each (measured), so Revision 4.5 Q10's "60 only if slow"
# fallback is not used: they run at 30, 60 and 144 like every frame-counted suite.
# New suites are appended to EXTRA_GAME_RUNS (same "name:fps[:timeout]" form) as later runs add them.
game="$game ${EXTRA_GAME_RUNS:-}"
teach="check_ex1_seek check_ex2_separation check_ex3_steer check_ex4_order check_challenge_wall smoke_scenes"
bad=0
row() { # project expect test fps [timeout]
  local project="$1" expect="$2" t="$3" f="$4" to="${5:-120}" ex log p fl err ok last
  GODOT_PROJECT="$project" ./scripts/run-test.sh "$t.gd" "$f" "$to" > /dev/null 2>&1; ex=$?
  log="logs/$(basename "$project")_${t}_${f}fps.log"
  p=$(grep -cE '^\s*(\[)?PASS' "$log"); fl=$(grep -cE '^\s*(\[)?FAIL' "$log")
  err=$(grep -cE '^ERROR|ERROR:' "$log")
  ok=yes
  if [ "$expect" = pass ]; then [ "$ex" -eq 0 ] || ok=NO
  else
    { [ "$ex" -ne 0 ] && [ "$fl" -gt 0 ] && ! grep -qE "SHADER ERROR|SCRIPT ERROR|Failed loading resource" "$log"; } || ok=NO
  fi
  [ "$ok" = yes ] || bad=$((bad+1))
  last=$(grep -E 'RESULT|passed|failed' "$log" | tail -1 | tr -d '\r')
  printf '%-4s %-9s %-30s @%-4s exit=%s pass=%s fail=%s errlines=%s | %s\n' \
    "$ok" "$(basename "$project")" "$t" "$f" "$ex" "$p" "$fl" "$err" "$last" | tee -a "$out"
}
for r in $game; do
  IFS=: read -r rt rf rto <<< "$r"
  row godot pass "$rt" "$rf" "$rto"
done
for t in $teach; do row teach/solution pass "$t" 60; done
for t in $teach; do
  if [ "$t" = smoke_scenes ]; then row teach/starter pass "$t" 60; else row teach/starter fail "$t" 60; fi
done
echo "not as expected: $bad" | tee -a "$out"
[ "$bad" -eq 0 ]
