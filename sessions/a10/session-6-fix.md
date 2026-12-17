The run is clean now: 75 check rows, `not as expected: 0`, every row `errlines=0`. In my last message I said 77 rows; the right count is 69 earlier + 6 new = 75, and `HANDOFF.md` now says 75 too.

## The fix
- **`godot/game/save_store.gd`:** after each successful write, it re-reads `save.json`, runs the same parse and whole-file check as loading, and keeps the values it reads back. Version-first reading, whole-file validation, tmp-then-rename and every §7 case are unchanged.
- **One effect you should know about:** at the *next* write of any field, the earlier value is re-saved from memory, so its text moves one step and then stays put. For example, `"best_time": 1.7166666666666655` becomes `…657` when the volume is next saved. Memory and the file agree at every moment.

## Tests
- **`test_save_file` F11** (new, 6 checks; 38 → 44): two values that don't round-trip, `1.7166666666666655` and `1.7499999999999987`. For each one:
  - a pin check that it really doesn't round-trip;
  - right after the record, the file text equals `JSON.stringify(value, "", false, true)`, for both the Endless time and the gate HP;
  - the store equals the reloaded file, exactly.

  Two of my own mistakes on the way, both in the test, not the fix:
  - **The literal value.** I first wrote the value as a GDScript literal. Godot's script parser makes the same rounding mistake, so the literal was already `…657` and the pin checks failed. The values are now built the way the game builds `elapsed`, as 103 and 105 steps of 1/60 s, and the test checks their text first.
  - **Reading the file too late.** I read the file only after both records, so it already showed the moved text. Each text is now read right after its own write.
- **`test_save_game` G3:** restated as you asked. The file holds the full-precision decimal of `game.elapsed`, the store equals the reloaded file, and both numbers are printed (`23.13333333333330100` written as `23.1333333333333`).
- **`test_front_door` T6 had to change too.** Your note assumed T6 already checked memory against the reloaded file, but it compared the store and the file with `game.elapsed`. So the first full run after the fix failed 3 checks at 30 and 60. I restated those three the same way as G3; the check count stays 58.

## Full `run-all.sh evidence/a10-run6/summary.txt` output
I copied the failing summary first to `evidence/a10-run6/summary-failing.txt`, with the two failing `test_front_door` logs beside it.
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
yes  godot     test_save_file                 @60   exit=0 pass=44 fail=0 errlines=0 | RESULT test_save_file: 44 passed, 0 failed
yes  godot     test_save_game                 @30   exit=0 pass=12 fail=0 errlines=0 | RESULT test_save_game: 12 passed, 0 failed
yes  godot     test_save_game                 @60   exit=0 pass=12 fail=0 errlines=0 | RESULT test_save_game: 12 passed, 0 failed
yes  godot     test_save_game                 @144  exit=0 pass=12 fail=0 errlines=0 | RESULT test_save_game: 12 passed, 0 failed
yes  godot     test_front_door                @30   exit=0 pass=58 fail=0 errlines=0 | RESULT test_front_door: 58 passed, 0 failed
yes  godot     test_front_door                @60   exit=0 pass=58 fail=0 errlines=0 | RESULT test_front_door: 58 passed, 0 failed
yes  godot     test_front_door                @144  exit=0 pass=58 fail=0 errlines=0 | RESULT test_front_door: 58 passed, 0 failed
yes  godot     test_cards                     @30   exit=0 pass=23 fail=0 errlines=0 | RESULT test_cards: 23 passed, 0 failed
yes  godot     test_cards                     @60   exit=0 pass=23 fail=0 errlines=0 | RESULT test_cards: 23 passed, 0 failed
yes  godot     test_cards                     @144  exit=0 pass=23 fail=0 errlines=0 | RESULT test_cards: 23 passed, 0 failed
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
- **Earlier rows:** all are byte-identical to the run-5 summary, except `test_save_file`, which went from 38 to 44 with F11.
- **Error lines:** no log has `SCRIPT ERROR`, `SHADER ERROR`, `Failed loading resource` or any other `ERROR:` line. The only warnings are the expected `WARNING: Save: …` lines from tests that load broken files on purpose.

## Every changed tracked log line (`git diff -- logs/` against HEAD)
- **`test_encounter_bots` @30 and @144:** `INFO wall clock` (64.7 → 64.8 s, 24.3 → 24.4 s).
- **`test_save_file` @60:**
  - 34 backtrace lines of expected warnings shift by one line, for example `test_save_file.gd:199` → `:200` and `save_store.gd:271` → `:272`. One call line was added in each file above them.
  - `RESULT … 38 passed` is replaced by the 12 new F11 lines (6 INFO, 6 PASS) and `RESULT … 44 passed, 0 failed`.
- **`test_save_game` @30/60/144:**
  - The G3 PASS line is replaced by the new INFO line (`game.elapsed … 23.13333333333330100, written as "best_time": 23.1333333333333; store …, reloaded file …`) and the restated PASS line.
  - Backtrace lines move: `main.gd:81` → `:102` because `main.gd` grew, and `test_save_game.gd:252/241` → `:260/249` because G3 grew.
- **`test_save_game`'s `INFO user:// save files before:` line no longer differs from HEAD.** Earlier in this session it listed the leftover scratch `save.json`. Since you deleted that file, the line is back to `save.json=absent`, exactly as committed; the handoff explains this.

`HANDOFF.md` now records the failure, your decision, the fix, the measured one-step drift, the corrected test history and every command with its result. Godot was started only through `run-all.sh`, `run-one.sh` and `import.sh`, and nothing was committed.