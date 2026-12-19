# Run 8: the cards are built and every check passes

I did all of Revision 14, including item 7. The run is clean. Before any edit, `./scripts/run-all.sh` gave the same result as the last run: 78 rows, all as expected. After the change it gives 81 rows, `not as expected: 0`. Every row has `errlines=0`, and no log has a `SCRIPT ERROR`, `SHADER ERROR`, `Failed loading resource` or any other `ERROR:` line. Nothing is committed; HANDOFF.md is rewritten.

## Three things to look at first

1. **Quick Shot Lv 2 and Lv 3 did nothing at first.** The new test measured 32 ticks between arrows at every level. The archer's shooting animation lasts 0.5 s, and a new shot could only start after it finished, so about 0.53 s was the fastest possible. I changed `archer.gd` to end the animation's last frames early when the next shot is due.
   - Without the card this never happens (at 0.6 s the animation has already ended), and all the archer test suites are unchanged.
   - Shots now come every 36 / 32 / 28 / 23 ticks (0.600 / 0.533 / 0.467 / 0.383 s) for no card / Lv 1 / Lv 2 / Lv 3. The game counts in 1/60 s ticks, so 0.45 s becomes 0.467 s.
   - At Lv 2 and 3 the end of the bow animation is cut short. Please check how that looks in play.
2. **The pool has 15 cards, not "15 plus Storm".** Item 3 lists 12 cards plus Storm and item 5 adds 2, so that is 14 cards plus Storm, 41 levels in all. I did not invent a card to make it 16.
3. **A struck shield that is itself burning:** item 7 blows its shield off, so item 5's "a burning shield keeps burning" can never happen. The test checks that it bursts, the shield falls and the body takes 0.

## Full `run-all.sh` output (`evidence/a10-run8/summary.txt`)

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
yes  godot     test_cards                     @30   exit=0 pass=36 fail=0 errlines=0 | RESULT test_cards: 36 passed, 0 failed
yes  godot     test_cards                     @60   exit=0 pass=36 fail=0 errlines=0 | RESULT test_cards: 36 passed, 0 failed
yes  godot     test_cards                     @144  exit=0 pass=36 fail=0 errlines=0 | RESULT test_cards: 36 passed, 0 failed
yes  godot     test_presentation              @30   exit=0 pass=30 fail=0 errlines=0 | RESULT test_presentation: 30 passed, 0 failed
yes  godot     test_presentation              @60   exit=0 pass=30 fail=0 errlines=0 | RESULT test_presentation: 30 passed, 0 failed
yes  godot     test_presentation              @144  exit=0 pass=30 fail=0 errlines=0 | RESULT test_presentation: 30 passed, 0 failed
yes  godot     test_card_effects              @30   exit=0 pass=78 fail=0 errlines=0 | RESULT test_card_effects: 78 passed, 0 failed
yes  godot     test_card_effects              @60   exit=0 pass=78 fail=0 errlines=0 | RESULT test_card_effects: 78 passed, 0 failed
yes  godot     test_card_effects              @144  exit=0 pass=78 fail=0 errlines=0 | RESULT test_card_effects: 78 passed, 0 failed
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

## The new and changed suites

| Suite | 30 fps | 60 fps | 144 fps |
|---|---|---|---|
| `test_card_effects` (new) | 78 passed, 0 failed | 78 passed, 0 failed | 78 passed, 0 failed |
| `test_cards` (rewritten) | 36 passed, 0 failed | 36 passed, 0 failed | 36 passed, 0 failed |
| `test_presentation` (fixture changed) | 30 passed, 0 failed | 30 passed, 0 failed | 30 passed, 0 failed |

Item 7 at each level, from the test log:
```
Overload Lv 1 (20 within 60 px): A lost 30.0 (burning false), B 20.0, C 0.0, iron 10.00, shield standing false body 40.0, slime 20.0, HitFx +1
Overload Lv 2 (30 within 80 px): A lost 40.0 (burning false), B 30.0, C 0.0, iron 15.00, shield standing false body 40.0, slime 30.0, HitFx +1
Overload Lv 3 (40 within 100 px): A lost 50.0 (burning false), B 40.0, C 0.0, iron 20.00, shield standing false body 40.0, slime 40.0, HitFx +1
```
A is the struck straw scarecrow, B is straw exactly at the radius, C is straw 1 px outside it. Iron loses exactly half the burst. The shield inside the burst falls and its body stays at 40.

`test_card_effects` also covers each of the other cards at every level, and checks that a run with no card still gives today's numbers.

**`test_cards` changes.** The old stand-in checks are rewritten to the Revision 14 rules, not loosened:
- The stand-in order, "(stand-in)" names, Mend, Mend II, Breather and "a card every 10 kills" become the seeded draw, "Name  Lv n", levels up to each maximum, and thresholds 10, 25, 45, 70, 100, 135, 175, 220, 270.
- Every card-screen flow check is kept: the 0.5 s input guard, Space taking a card without switching the element, moving along the row, Restart clearing the cards, and no cards in the encounters.
- New: the cards never use the spawn generator, and a 60 s Endless spawn list is identical with no cards and with two different card seeds.

## Log diffs

`git diff --stat -- logs/` shows 13 changed logs plus 4 new ones (`test_card_effects` ×3, `cost_cards`). Every changed line is explained:
- **`test_cards` ×3:** the rewritten suite.
- **`test_presentation` ×3:** the new card fixture lines (widest name "Chain Lightning  Lv 2" needs 204 of 240 px) and one new status line with "Next card in 99" (787 of 884 px).
- **`test_encounter_bots` ×3:** only the `INFO wall clock` line.
- **`test_save_game` ×3:** a warning's stack-trace line moved from `main.gd:102` to `:115` because lines were added above it.
- **`test_scarecrow_walk_readback`:** a printed Sprite2D instance id, the same kind of change as A9 step D.

## Cost (`./scripts/run-one.sh cost_cards.gd 60 300`)

```
case  frame us: mean   median      p95      max | TIME_PHYSICS ms mean | peak arrows effects hitfx enemies | kills
none          1649.9   1653.0   1891.0    11292 |              69.3473 |           1       4     1      40 | 1
max           3059.6   2817.0   4556.0    10809 |               7.0869 |          15     649     6      40 | 4575
compare none -> max: frame mean +1409.6 us (x1.85), p95 +2665.0 us; budget at 60 fps is 16667 us per frame
```
- With every card at its maximum, a frame costs about 1.4 ms more CPU on average (worst 5 % of frames 4.6 ms). That is well inside the 16.7 ms budget.
- The field reached 649 effect nodes at once, mostly from Storm. Headless runs draw nothing, so the drawing cost is not measured; it needs a check in play.
- The `TIME_PHYSICS` column is not meaningful here (69 ms with no cards, 7 ms with all of them); use the frame times.
- The 4575 kills include the 4510 throwaway enemies the script killed to reach the 41 card offers.

## Other choices to check

- Chain Lightning's later jumps measure their range from the enemy struck last.
- Homing stops steering after an arrow's first hit, so a piercing arrow then flies straight.
- Chain and Storm hits show the lightning effect but not the Assignment 6 straw burst.
- The Overload burst, Storm flash and Repairer worker are drawn in code and nobody has seen them yet.

## Not verified

- No one has played this build or looked at the new icons and effects.
- The "after" snapshot of the real save folder could not be taken outside Godot: this session wasn't allowed to run the hashing command. Inside Godot, `test_save_game` and `test_front_door` checked the real folder was unchanged and passed at all three rates.
- `godot/shaders/`, `scripts/run-test.sh` and `teach/` are unchanged (`git diff --stat HEAD` prints nothing for them).
- The new `.uid` files exist and need to be included in the commit.