# Run 4: Modes — build finished and the run is clean

Encounter 1, Encounter 2 and Endless are built. The bot comparison passes on every seed, 1–5, with your numbers unchanged. Nothing was committed.

**Checks:**
- **run-all:** 65 rows, `not as expected: 0`.
- **Earlier counts:** the 59 earlier rows and the last line are identical to run 2.
- **Logs:** no tracked log changed. This time even the Sprite2D instance id in `test_scarecrow_walk_readback` stayed the same.
- **Errors:** no log has `SCRIPT ERROR`, `SHADER ERROR`, `Failed loading resource` or any other `ERROR:` line, so there is nothing to explain.
- **Untouched:** `godot/shaders/`, `scripts/run-test.sh` and `teach/` are unchanged.

## Changes from the plan
1. **Q10's fallback wasn't needed.** The bot suite takes 26–66 s per rate, so `run-all.sh` runs it at 30, 60 and 144 like the other frame-counted suites.
2. **One mistake in my test, now fixed.** The first `test_modes` run had 1 FAIL: expected x 1113.03765869141, got 1113.03759765625. Enemy positions are stored in single precision, and my expected value was double precision. The check now rounds the expected x the same way; it still comes from the test's own random-number generator, not from the game code. After the fix it's 26/26 at every rate.
3. **Extra `.uid` file.** The import also created `godot/audit/audit_enemies_in_play.gd.uid` for run 3's audit script, which was committed without one. Please commit it with the four new `.uid` files (listed in HANDOFF.md).

## Gate HP lost per seed (100 = the gate fell)

| | seed 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| E1 right | 0.00 | 29.17 | 7.17 | 9.25 | 0.83 |
| E1 wrong (same as naive) | 100 | 100 | 100 | 100 | 100 |
| E2 right | 7.00 | 0.08 | 1.92 | 15.00 | 13.50 |
| E2 wrong | 100 | 100 | 100 | 100 | 100 |
| E2 naive | 100 | 100 | 100 | 100 | 100 |

- **Tightest margin:** Encounter 1 seed 2, a loss of 29.17 against the limit of 50.
- **What the extra 2×2 runs show:** in both encounters, the right movement with the wrong elements still lets the gate fall on every seed. So the element choice makes most of the difference, and movement adds to it.
- **In Encounter 2's wrong policy no shield ever falls.** The gate falls at 27.47 s on every seed: the seed only shifts the group sideways, so the two shields reach the wall at the same moment each time.

## Needs your eyes
- **Nobody has played the three modes yet.** Please play them and check that the longer status line fits:
  ```
  godot --path godot res://previews/play_encounter_1.tscn
  godot --path godot res://previews/play_encounter_2.tscn
  godot --path godot res://previews/play_endless.tscn
  ```
- **Endless may be too hard (my numbers, for T3).** A bot that only chases and fires lost at 55, 66 and 81 s, soon after iron joins at 45 s and slimes at 70 s.
- **For run 5 (save):** the time survived is `game.elapsed` when the run ends in Endless. It doesn't change after the loss.

## `./scripts/run-all.sh evidence/a10-run4/summary.txt` (full output)
```
yes  godot     test_rules                     @60   exit=0 pass=23 fail=0 errlines=0 | test_rules: 23 passed, 0 failed
yes  godot     test_input                     @60   exit=0 pass=14 fail=0 errlines=0 | test_input: 14 passed, 0 failed
yes  godot     test_materials                 @60   exit=0 pass=132 fail=0 errlines=0 | test_materials: 132 passed, 0 failed
yes  godot     normal_map_check               @60   exit=0 pass=9 fail=0 errlines=0 | normal_map_check: 9 passed, 0 failed
yes  godot     test_burning_tint              @30   exit=0 pass=49 fail=0 errlines=0 | test_burning_tint: 49 passed, 0 failed
yes  godot     test_burning_tint              @60   exit=0 pass=49 fail=0 errlines=0 | test_burning_tint: 49 passed, 0 failed
yes  godot     test_burning_tint              @144  exit=0 pass=49 fail=0 errlines=0 | test_burning_tint: 49 passed, 0 failed
yes  godot     test_wall_targeting            @30   exit=0 pass=10 fail=0 errlines=0 | 10 passed, 0 failed
yes  godot     test_wall_targeting            @60   exit=0 pass=10 fail=0 errlines=0 | 10 passed, 0 failed
yes  godot     test_wall_targeting            @144  exit=0 pass=10 fail=0 errlines=0 | 10 passed, 0 failed
yes  godot     test_impact_burst_config       @60   exit=0 pass=128 fail=0 errlines=0 | test_impact_burst_config: 128 passed, 0 failed
yes  godot     test_impact_burst_state        @60   exit=0 pass=29 fail=0 errlines=0 | test_impact_burst_state: 29 passed, 0 failed
yes  godot     test_burning_embers_config     @60   exit=0 pass=156 fail=0 errlines=0 | test_burning_embers_config: 156 passed, 0 failed
yes  godot     test_burning_embers_state      @60   exit=0 pass=54 fail=0 errlines=0 | test_burning_embers_state: 54 passed, 0 failed
yes  godot     test_pins_a7                   @60   exit=0 pass=38 fail=0 errlines=0 | RESULT test_pins_a7: 38 passed, 0 failed
yes  godot     test_scarecrow_sheet           @60   exit=0 pass=36 fail=0 errlines=0 | RESULT PASS (0 failures)
yes  godot     test_scarecrow_walk_readback   @60   exit=0 pass=68 fail=0 errlines=0 | RESULT PASS (0 failures)
yes  godot     test_archer_parts              @60   exit=0 pass=13 fail=0 errlines=0 | RESULT PASS: 13 passed, 0 failed
yes  godot     test_archer_shot_readback      @60   exit=0 pass=166 fail=0 errlines=0 | RESULT PASS: 166 passed, 0 failed
yes  godot     test_archer_state_machine      @60   exit=0 pass=107 fail=0 errlines=0 | RESULT test_archer_state_machine: 107 passed, 0 failed
yes  godot     test_archer_edges              @60   exit=0 pass=325 fail=0 errlines=0 | RESULT test_archer_edges: 325 passed, 0 failed
yes  godot     test_pins_a9                   @30   exit=0 pass=17 fail=0 errlines=0 | RESULT test_pins_a9: 17 passed, 0 failed
yes  godot     test_pins_a9                   @60   exit=0 pass=17 fail=0 errlines=0 | RESULT test_pins_a9: 17 passed, 0 failed
yes  godot     test_pins_a9                   @144  exit=0 pass=17 fail=0 errlines=0 | RESULT test_pins_a9: 17 passed, 0 failed
yes  godot     test_steering_rules            @30   exit=0 pass=32 fail=0 errlines=0 | RESULT test_steering_rules: 32 passed, 0 failed
yes  godot     test_steering_rules            @60   exit=0 pass=32 fail=0 errlines=0 | RESULT test_steering_rules: 32 passed, 0 failed
yes  godot     test_steering_rules            @144  exit=0 pass=32 fail=0 errlines=0 | RESULT test_steering_rules: 32 passed, 0 failed
yes  godot     test_steering_scenarios        @60   exit=0 pass=19 fail=0 errlines=0 | RESULT test_steering_scenarios: 19 passed, 0 failed
yes  godot     test_steering_game             @60   exit=0 pass=17 fail=0 errlines=0 | RESULT test_steering_game: 17 passed, 0 failed
yes  godot     test_elements                  @30   exit=0 pass=30 fail=0 errlines=0 | RESULT test_elements: 30 passed, 0 failed
yes  godot     test_elements                  @60   exit=0 pass=30 fail=0 errlines=0 | RESULT test_elements: 30 passed, 0 failed
yes  godot     test_elements                  @144  exit=0 pass=30 fail=0 errlines=0 | RESULT test_elements: 30 passed, 0 failed
yes  godot     test_element_input             @30   exit=0 pass=14 fail=0 errlines=0 | RESULT test_element_input: 14 passed, 0 failed
yes  godot     test_element_input             @60   exit=0 pass=14 fail=0 errlines=0 | RESULT test_element_input: 14 passed, 0 failed
yes  godot     test_element_input             @144  exit=0 pass=14 fail=0 errlines=0 | RESULT test_element_input: 14 passed, 0 failed
yes  godot     test_chill_steering            @30   exit=0 pass=10 fail=0 errlines=0 | RESULT test_chill_steering: 10 passed, 0 failed
yes  godot     test_chill_steering            @60   exit=0 pass=10 fail=0 errlines=0 | RESULT test_chill_steering: 10 passed, 0 failed
yes  godot     test_chill_steering            @144  exit=0 pass=10 fail=0 errlines=0 | RESULT test_chill_steering: 10 passed, 0 failed
yes  godot     test_enemy_table               @30   exit=0 pass=115 fail=0 errlines=0 | RESULT test_enemy_table: 115 passed, 0 failed
yes  godot     test_enemy_table               @60   exit=0 pass=115 fail=0 errlines=0 | RESULT test_enemy_table: 115 passed, 0 failed
yes  godot     test_enemy_table               @144  exit=0 pass=115 fail=0 errlines=0 | RESULT test_enemy_table: 115 passed, 0 failed
yes  godot     test_enemy_steering            @30   exit=0 pass=30 fail=0 errlines=0 | RESULT test_enemy_steering: 30 passed, 0 failed
yes  godot     test_enemy_steering            @60   exit=0 pass=30 fail=0 errlines=0 | RESULT test_enemy_steering: 30 passed, 0 failed
yes  godot     test_enemy_steering            @144  exit=0 pass=30 fail=0 errlines=0 | RESULT test_enemy_steering: 30 passed, 0 failed
yes  godot     test_element_effects           @30   exit=0 pass=27 fail=0 errlines=0 | RESULT test_element_effects: 27 passed, 0 failed
yes  godot     test_element_effects           @60   exit=0 pass=27 fail=0 errlines=0 | RESULT test_element_effects: 27 passed, 0 failed
yes  godot     test_element_effects           @144  exit=0 pass=27 fail=0 errlines=0 | RESULT test_element_effects: 27 passed, 0 failed
yes  godot     test_modes                     @30   exit=0 pass=26 fail=0 errlines=0 | RESULT test_modes: 26 passed, 0 failed
yes  godot     test_modes                     @60   exit=0 pass=26 fail=0 errlines=0 | RESULT test_modes: 26 passed, 0 failed
yes  godot     test_modes                     @144  exit=0 pass=26 fail=0 errlines=0 | RESULT test_modes: 26 passed, 0 failed
yes  godot     test_encounter_bots            @30   exit=0 pass=22 fail=0 errlines=0 | RESULT test_encounter_bots: 22 passed, 0 failed
yes  godot     test_encounter_bots            @60   exit=0 pass=22 fail=0 errlines=0 | RESULT test_encounter_bots: 22 passed, 0 failed
yes  godot     test_encounter_bots            @144  exit=0 pass=22 fail=0 errlines=0 | RESULT test_encounter_bots: 22 passed, 0 failed
yes  solution  check_ex1_seek                 @60   exit=0 pass=9 fail=0 errlines=0 | RESULT check_ex1_seek: 9 passed, 0 failed
yes  solution  check_ex2_separation           @60   exit=0 pass=6 fail=0 errlines=0 | RESULT check_ex2_separation: 6 passed, 0 failed
yes  solution  check_ex3_steer                @60   exit=0 pass=3 fail=0 errlines=0 | RESULT check_ex3_steer: 3 passed, 0 failed
yes  solution  check_ex4_order                @60   exit=0 pass=3 fail=0 errlines=0 | RESULT check_ex4_order: 3 passed, 0 failed
yes  solution  check_challenge_wall           @60   exit=0 pass=8 fail=0 errlines=0 | RESULT check_challenge_wall: 8 passed, 0 failed
yes  solution  smoke_scenes                   @60   exit=0 pass=0 fail=0 errlines=0 | RESULT smoke_scenes: 6 scenes run for 240 ticks, 0 failed to load
yes  starter   check_ex1_seek                 @60   exit=1 pass=2 fail=6 errlines=0 | RESULT check_ex1_seek: 2 passed, 3 failed
yes  starter   check_ex2_separation           @60   exit=1 pass=1 fail=10 errlines=0 | RESULT check_ex2_separation: 1 passed, 5 failed
yes  starter   check_ex3_steer                @60   exit=1 pass=1 fail=4 errlines=0 | RESULT check_ex3_steer: 1 passed, 2 failed
yes  starter   check_ex4_order                @60   exit=1 pass=1 fail=4 errlines=0 | RESULT check_ex4_order: 1 passed, 2 failed
yes  starter   check_challenge_wall           @60   exit=1 pass=2 fail=6 errlines=0 | RESULT check_challenge_wall: 2 passed, 3 failed
yes  starter   smoke_scenes                   @60   exit=0 pass=0 fail=0 errlines=0 | RESULT smoke_scenes: 6 scenes run for 240 ticks, 0 failed to load
not as expected: 0
```

## New suites at 30, 60 and 144
**Comparison across rates:**
- `test_modes`: the 30 and 144 logs are byte-identical to the 60 log below (`diff` printed nothing).
- `test_encounter_bots`: the only difference is the wall-clock line.
  ```
  76c76  < INFO wall clock 37.6 s  ---  > INFO wall clock 26.2 s      (60 vs 30)
  76c76  < INFO wall clock 37.6 s  ---  > INFO wall clock 65.8 s      (60 vs 144)
  ```

**`logs/godot_test_modes_60fps.log`** (the two long spawn-list INFO lines are in the log file):
```
FIXTURE archer disabled (never moves or fires) unless stated; gate damage off unless stated
PASS main.tscn with no mode set is PROTOTYPE, with the 90 s limit
PASS PROTOTYPE, seed 7: first spawn at 1 s; every spawn in 20 s is a straw scarecrow at today's rng x (7 spawns)
PASS PROTOTYPE status line is today's format
PASS Encounter 1 status line names the mode
PASS Encounter 1 (built-in seed 1): 42 spawns, each at its table time (+-half a tick), type and rng x
PASS Encounter 1 is won at 90 s (+-1 tick)
PASS Encounter 1 win banner names the mode and the gate
PASS R restarts in Encounter 1
PASS after R the encounter replays the same spawns (first 31 s, 17 spawns)
PASS Encounter 2 (built-in seed 2): 15 spawns, each at its table time (+-half a tick), type and rng x
PASS Encounter 2 has no plain scarecrow
PASS Encounter 2 is won at 90 s (+-1 tick)
PASS endless_interval: 3.0 at 0 s, 2.0 at 90 s, 1.0 at 180 s, 0.6 at 216 s and 400 s
FIXTURE Endless: rng.seed 3 after start_mode, archer disabled, gate damage off until 100 s, then on
PASS Endless has no time limit
PASS Endless is still running after 90 s (100 s)
PASS Endless status line says Survived
INFO Endless seed 3: 38 events, 44 enemies in 100 s; first of each type { &"scarecrow": 1.0, &"shield": 21.2500000000001, &"iron": 47.5499999999986, &"slime": 77.6166666666635 }
PASS Endless: all four types appear by 100 s, none before its unlock (shield 20, iron 45, slime 70 s)
PASS Endless: first event at 1 s; every gap is endless_interval(t) (x3 after a slime pack) within one tick (worst 0.01519 s)
PASS Endless ends only when the gate falls: LOST, gate 0, mode still ENDLESS (after 100.4833 s)
PASS after the loss, elapsed (the time survived) stays 100.4833 s
PASS Endless loss banner gives the time survived
PASS R restarts Endless
INFO Endless, chase + fire only bot (gate damage on): seed 1: LOST at 55.03 s, kills 12; seed 2: LOST at 66.22 s, kills 16; seed 3: LOST at 81.13 s, kills 23
PASS start_mode(PROTOTYPE) returns to the prototype wave
PASS res://previews/play_encounter_1.tscn starts Main in mode 1, PLAYING
PASS res://previews/play_encounter_2.tscn starts Main in mode 2, PLAYING
PASS res://previews/play_endless.tscn starts Main in mode 3, PLAYING
RESULT test_modes: 26 passed, 0 failed
```

**`logs/godot_test_encounter_bots_60fps.log`** (fixture lines, then RUN/PASS/TOTAL as printed):
```
FIXTURE seeds [1, 2, 3, 4, 5]; each run: start_mode(m), rng.seed = seed, then the bot steps once before every physics tick until the run ends
FIXTURE archer starts at x 640; gate damage on; spawning on; no other write to the game
INFO E1 naive baseline (chase, fire only) is the wrong policy itself; not run twice
RUN E1 seed 1 right          move=e1_right el=e1_right loss   0.00 kills  40 survived         space   51 | slimes reached wall 0/12 | hits on frozen slime 13 (10 dmg 4, 20 dmg 9)
RUN E1 seed 1 wrong          move=chase    el=fire     loss 100.00 kills  11 gate fell 36.87 s space    0 | slimes reached wall 5/6 | hits on frozen slime 0 (10 dmg 0, 20 dmg 0)
RUN E1 seed 1 rmove+wrongel  move=e1_right el=fire     loss 100.00 kills  11 gate fell 36.87 s space    0 | slimes reached wall 5/6 | ...
RUN E1 seed 1 wrongmove+rel  move=chase    el=e1_right loss   4.53 kills  40 survived         space   48 | slimes reached wall 2/12 | hits on frozen slime 13 (10 dmg 4, 20 dmg 9)
PASS E1 seed 1: right loss 0.00 <= 0.5 x wrong loss 100.00 (= 50.00)
PASS E1 seed 1: wrong loss 100.00 >= 30
  ... seeds 2-5 as in the table above, all PASS ...
TOTAL E1 over seeds [1, 2, 3, 4, 5]: right 46.42, wrong 500.00, rmove+wrongel 500.00, wrongmove+rel 163.97
RUN E2 seed 1 right          move=e2_right el=e2_right loss   7.00 kills  15 survived         space   39 | shields fell ["7.5(1)", "9.8(1)", "31.9(26)", "33.6(26)", "58.1(51)", "60.4(51)", "81.9(76)", "83.6(76)"] | irons died ["8.4(1)", "32.8(26)", "60.2(51)", "82.8(76)"]
RUN E2 seed 1 wrong          move=e2_wrong el=e2_wrong loss 100.00 kills   0 gate fell 27.47 s space   66 | shields fell [] | irons died ["alive(1)", "alive(26)"]
RUN E2 seed 1 naive          move=chase    el=fire     loss 100.00 kills   2 gate fell 38.08 s space    0 | shields fell ["7.5(1)", "16.1(1)"] | irons died ["alive(1)", "alive(26)"]
  ... seeds 2-5 as in the table above, all PASS ...
TOTAL E2 over seeds [1, 2, 3, 4, 5]: right 37.50, wrong 500.00, rmove+wrongel 500.00, wrongmove+rel 323.58, naive 500.00
PASS E1 seed 1 right policy twice gives the same run (loss 0.0000/0.0000, kills 40/40, end 90.0167/90.0167 s)
PASS E2 seed 1 right policy twice gives the same run (loss 7.0000/7.0000, kills 15/15, end 90.0167/90.0167 s)
INFO wall clock 37.6 s
RESULT test_encounter_bots: 22 passed, 0 failed
```
The full 76-line log, with every RUN line, is `logs/godot_test_encounter_bots_60fps.log`.

HANDOFF.md is rewritten. It has the files changed, the exact commands and results, the full per-seed table, what run 5 can rely on (including the 90.0167 s win time, one tick after 90, which the prototype has always had), and what is unverified.