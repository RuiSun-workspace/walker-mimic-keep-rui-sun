Run 5 (Save) is done and clean. The full check set gives 69 rows, `not as expected: 0`, and every row has `errlines=0`. The 65 earlier rows are byte-identical to `evidence/a10-e1-retune/summary-after.txt`. Nothing was committed.

**One mistake to know about.** I started the opening `run-all` in the background and then edited `main.gd` while it was still running, so that run doesn't count. I stopped it and put `main.gd` back to HEAD. Then I reran the full check on the unchanged tree: 65 rows, identical to `summary-after.txt`, and only the bot logs' wall-clock line changed. After that I restored my edits. HANDOFF.md records all of this.

## `./scripts/run-all.sh evidence/a10-run5/summary.txt`
```
run-all: APPDATA=C:/Users/18500/Desktop/7270/Assignment5/scratch-home (scratch user:// folder)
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
yes  godot     test_save_file                 @60   exit=0 pass=38 fail=0 errlines=0 | RESULT test_save_file: 38 passed, 0 failed
yes  godot     test_save_game                 @30   exit=0 pass=12 fail=0 errlines=0 | RESULT test_save_game: 12 passed, 0 failed
yes  godot     test_save_game                 @60   exit=0 pass=12 fail=0 errlines=0 | RESULT test_save_game: 12 passed, 0 failed
yes  godot     test_save_game                 @144  exit=0 pass=12 fail=0 errlines=0 | RESULT test_save_game: 12 passed, 0 failed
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

## New suites, real output
**`test_save_file` @60: 38 passed, 0 failed.** The full PASS list is in the single-run output above; that run had the same 38 checks.
- It also records what I measured in Godot 4.7.2:
  - JSON ints parse as `float`.
  - `full_precision` exists and round-trips exactly.
  - `DirAccess.rename_absolute` overwrites an existing `save.json` on Windows (fallback count 0).
  - Failed file calls print no `ERROR:` line.
  - `1e999` parses to `inf` with a `WARNING: Exponent too high`, and the store rejects it as corrupt.

**`test_save_game` @60** (`logs/godot_test_save_game_60fps.log`):
```
PASS user:// is not the player's real folder (the scratch backstop is active)
INFO real folder at start: 91 files
PASS G1 in a test session main.tscn opens no save file (save_store is null)
PASS G1 after an Encounter 2 win and an Endless loss with no injected path, user:// save files are as before
PASS G2 use_save_file() loads the injected file (encounter_1 best 50)
PASS G2 an Encounter 1 win saves the gate HP at state_changed(WON) as the new best (100.00 > 50)
PASS G3 an Endless loss saves game.elapsed at state_changed(LOST) exactly as the best time (23.1333 s)
PASS G3 the same Endless run again (same seed, same 23.1333 s) is no new record: no write, file unchanged
PASS G4 an Encounter 2 loss saves nothing (after 25.28 s)
PASS G4 no warning was shown in G2-G4
PASS G5 a corrupt save is announced once on the HUD (SaveNotice) and kept as save.json.bad
PASS G5 the game keeps playing, and the notice is gone after 10 s (elapsed 11.02 s)
PASS the player's real folder is unchanged from start to end (91 files: path, size, SHA-256)
RESULT test_save_game: 12 passed, 0 failed
```
The 30 and 144 fps logs are identical except for the printed elapsed time in the last G5 line (11.03 and 11.00 s). That comes from the test waiting two drawn frames first, and it doesn't affect the check.

## Error lines
No log in `logs/` has `SCRIPT ERROR`, `SHADER ERROR`, `Failed loading resource` or any `ERROR:` line. The new logs have two kinds of `WARNING:` line, both expected:
- `WARNING: Save: …` is the store's warning, by design.
- `WARNING: Exponent too high` comes from the `1e999` test case.

My first `test_save_file` run printed two `ERROR: String formatting error` lines. They came from `%.17g` in the test's own print text (GDScript has no `%g`). I changed those to `%.14f`; no check changed.

The only tracked logs that changed are the two `test_encounter_bots` logs, and only their wall-clock line.

## Still open
- **Outside snapshot:** the before/after comparison of the real folder against `real-save-folder-before-build.txt` is yours at the gate.
- **Normal launch:** I haven't checked that a normal launch saves. The play previews write to the real `save.json`, so play one only after you take the snapshot.
- **Two untested cases:** a locked file (unreadable) and a failed rename to `.bad` are in the code, but no test produces them.

HANDOFF.md has the file list, the schema, the measured 4.7.2 behaviour and the rule-to-check mapping.