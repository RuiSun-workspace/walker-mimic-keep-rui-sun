Run 6 is built, but **the run is not clean**. `run-all.sh` gives 77 rows and `not as expected: 2`: `test_front_door` at 30 and at 60 each fail one check. That check exposed a bug in run 5's save file, not in the menus. I haven't fixed it or loosened the check; it needs your decision (below).

## The failing check

At 30 and 60, `test_front_door` fails "the save file reloads the Endless best exactly (Revision 6.1)". Godot 4.7.2's JSON parser reads some numbers back as the next value up, a difference of about 2e-16 s:

| rate | Endless best in memory | written to save.json | read back as |
|---|---|---|---|
| 30 | 1.74999999999999870 | `1.7499999999999987` | 1.74999999999999890 |
| 60 | 1.71666666666666550 | `1.7166666666666655` | 1.71666666666666570 |
| 144 | 1.69999999999999880 | `1.6999999999999988` | 1.69999999999999880 (exact) |

The written text is correct; the parser rounds it the wrong way. Run 5's own tests used values that happen to read back exactly, so they never showed this. `save_store.gd` is outside this task, so I left it alone. Your options:

1. **After each write, the store keeps the value as it will read back.** Memory and file always agree, at most about 2e-16 s from the real time. This is my recommendation.
2. **Write the number in a form that reads back exactly** (adjust it by the smallest step until it does). The file stays version 1.
3. **Change Revision 6.1 to "within 1e-9"** in a dated revision. That is your call, and the check would change with it.

## Full `run-all.sh evidence/a10-run6/summary.txt` output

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
NO   godot     test_front_door                @30   exit=1 pass=57 fail=1 errlines=0 | RESULT test_front_door: 57 passed, 1 failed
NO   godot     test_front_door                @60   exit=1 pass=57 fail=1 errlines=0 | RESULT test_front_door: 57 passed, 1 failed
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
not as expected: 2
```

- **Earlier rows:** all 69 are identical to `evidence/a10-run5/summary.txt`. A diff with the 6 new rows removed differs only in the last line.
- **Error lines:** no log has `SCRIPT ERROR`, `SHADER ERROR`, `Failed loading resource` or any other `ERROR:` line. The only warning is the expected "save file was damaged" one, from a check that loads a broken file on purpose.
- **Tracked logs** (`git diff --stat -- logs/`), every changed line:
  - `test_encounter_bots` at 30 and 144: the known wall-clock line.
  - `test_save_game`, all three rates: the "save files before" line now lists a `save.json` in the **scratch** folder. It was there before this session started; most likely the gate's headless launch check from run 5 wrote it.
  - `test_save_game`, all three rates: one backtrace line moved from `main.gd:81` to `:102` because `main.gd` grew.
  - `test_scarecrow_walk_readback`: unchanged, including its printed instance id.

## New suites, real output

**`test_front_door` @60** (30 is the same apart from the numbers in the failing line; 144 has 58 passed, 0 failed):
```
PASS user:// is not the player's real folder (the scratch backstop is active)
PASS S0 in a test session the title opens no save file (save_store null)
PASS S0 the injected save path loads (missing file: defaults)
PASS T1 the title is open and Encounter 1 has focus (grab_focus on open)
PASS T1 every control on the title has an accessibility_name
PASS T1 Level 1 and Level 2 are shown disabled and cannot take focus (coming soon until run 7)
PASS T1 Down walks Encounter 2, Endless, Settings, Quit and wraps to Encounter 1 (Levels skipped)
PASS T1 Up goes the other way (Quit, Settings)
PASS T1 empty save: Not cleared yet x2, No best time yet, no warning
PASS T1 Esc on the title does nothing (Revision 7.3)
PASS T2 Godot's built-in ui_accept includes Space (so a focused button takes it, §2.1)
PASS T2 Space on Encounter 1 opens its enemy card, Start has focus
PASS T2 Encounter 1's card lists the scarecrow and the slime with Revision 7.2's lines and their icons
PASS T2 every control on the enemy card has an accessibility_name
PASS T2 enemy card focus order Start, Back (wraps)
PASS T2 Esc on the enemy card goes back to the title, focus on the button that opened it
PASS T2 Enter on Encounter 1 opens the card again
PASS T2 Space on Start starts Encounter 1 (PLAYING), nothing has focus, and the element is still fire
PASS T2 the run uses the session's store (one store per session, §7)
PASS T2 in play, with nothing focused, Space switches the element (lightning)
PASS T3 P pauses and opens the pause menu with Resume focused
PASS T3 every control on the pause menu has an accessibility_name
PASS T3 pause focus order Resume, Restart, Settings, Quit to title (wraps)
PASS T3 120 ticks paused: elapsed, the scarecrow's position, HP and chill time do not change (§10.5 #3)
PASS T3 Space on Resume resumes, closes the menu, drops focus, and does not switch the element (still lightning)
PASS T3 the chill runs again after the resume
PASS T3 Esc pauses, and Esc on the pause menu resumes
PASS T4 Settings from the pause menu opens the panel over the paused run, slider focused
PASS T4 every control on Settings has an accessibility_name
PASS T4 settings focus order MasterVolume, Back (wraps)
PASS T4 Left x2 sets the volume to 0.9: two slider steps, two writes (Revision 7.3), file reloads equal
PASS T4 the Master bus volume follows: linear_to_db(0.9) within 0.001 dB, not muted
PASS T4 Esc closes Settings only: still paused, pause menu open, focus back on its Settings button
PASS T4 P on Settings closes it and does not resume the run
PASS T4 Back with no change closes Settings and writes nothing
PASS T4 Restart from the pause menu: a fresh Encounter 1, unpaused, nothing saved (§7)
PASS (setup) Quit to title is focused
PASS T5 Quit to title shows the title (Encounter 1 focused), unpaused, no game
PASS T5 the run is gone: Main, every enemy, arrow and effect freed, the enemies group empty, statuses gone with them
PASS T5 an abandoned run records nothing (no write, file unchanged)
PASS T6 Endless's card lists all four enemies with Revision 7.2's lines
PASS T6 every control on the Endless enemy card has an accessibility_name
PASS T6 Space on Start starts Endless
PASS T6 the loss opens the end-of-run menu with Retry focused
PASS T6 every control on the end menu has an accessibility_name
PASS T6 end focus order Retry, Title (wraps)
PASS T6 Esc on the end screen does nothing (Revision 7.3)
PASS T6 the Endless loss saved its time (1.7167 s)
PASS T6 Space on Retry restarts Endless on fire, menu closed, nothing focused
PASS T6 Enter on Title from the end menu shows the title with the session's Endless best (0:01)
FAIL T6 the save file reloads the Endless best exactly (Revision 6.1)  memory 1.71666666666666550 reload 1.71666666666666570
PASS T7 Settings from the title opens the panel, slider focused, showing the saved 0.9
PASS T7 Right saves 0.95 (one write), Esc returns to the title with Settings focused
PASS T8 the title shows each record: Encounter 1 cleared with best gate 62 / 100, Encounter 2 not cleared, Endless best 1:23
PASS T8 loading a file applies its saved volume to the Master bus (0.5)
PASS T8 a damaged save file's warning is shown on the title (and the records fall back to defaults)
PASS T9 no menu or HUD script calls draw_string (9 files read)
PASS the player's real folder is unchanged from start to end (91 files: path, size, SHA-256)
RESULT test_front_door: 57 passed, 1 failed
```
The log also prints every control and its accessibility name (`A11Y` lines) and every screen's focus order (`FOCUS` lines), as you asked.

**`test_cards`**: 23 passed, 0 failed at 30, 60 and 144. The @60 log was pasted in full above, before the icon-name fix.

## Two things I got wrong along the way

- **My planned input routing was wrong.** In Godot 4.7.2 a focused button acts on Space/Enter but doesn't stop the key there. On the end screen, Enter on Title also triggered the R/Enter restart, which restarted the run before the button could act. I fixed it in `run_menus.gd`: while one of its menus is open, Space/Enter stop after the button has acted.
- **One expected value in my new test was wrong.** It wanted the timer at exactly 0 two frames after Retry. Two frames hold a different number of ticks at each rate, so it now checks for a fresh run: under 0.1 s, and less than the first run's time.

All other changes, files and checks are listed in `HANDOFF.md`. Things I couldn't check headless, for you to look at:
- how the screens look;
- the quit, relaunch and confirm check, which needs a window. A normal launch uses your real save folder, so do it after the outside snapshot;
- mouse use;
- the real Quit button.

Nothing was committed.