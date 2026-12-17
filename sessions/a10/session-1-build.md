The full suite is running in the background (4 of 50 rows done). I'll continue when it finishes.
Run 1 (Elements) is built, and the run is clean. All 50 rows pass, `not as expected: 0`. The 41 earlier rows are byte-identical to `evidence/a10-baseline/summary.txt`. No log has a `SCRIPT ERROR`, `SHADER ERROR`, `Failed loading resource` or any other `ERROR:` line. Nothing is committed. HANDOFF.md is written.

**Before editing**, I reran `./scripts/run-all.sh`. Its summary was identical to the baseline, and no log changed content (`git diff --stat -- logs/` showed only line-ending warnings).

## `./scripts/run-all.sh evidence/a10-run1/summary.txt` (full output)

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

## The new suites at 30, 60 and 144

For each suite, `diff` shows the 30, 60 and 144 fps logs are byte-identical, so I paste each once.

After run-all I changed one check name in `test_elements` (the logic is the same). It used to read "40 - 10 - 25 = 5", which looked like the old +25 reaction; it now reads "40 - 10 - (10 + 15) = 5". I reran that suite at all three rates: 30 passed, 0 error lines at each. The log below is from that rerun.

**`test_elements` (scarecrow row of the damage table, and status timing)**
```
INFO physics tick 0.01666666666666667 s; fixture: archer disabled (no arrows), spawning off, hits by Scarecrow.hit(10, element)
INFO scarecrow row: HP 40, physical 10 per arrow, reaction +15, chill 3 s x 0.50, burn 4 dps x 4 s
PASS table [fire]: hp 30, burning true (4 s), chilled false (0 s), burning_started x1, burning_ended x0  (§2.2 + Burning)
PASS table [fire]: never burning and chilled at once (Revision 1.2)
PASS table [lightning]: hp 30, burning false (0 s), chilled false (0 s), burning_started x0, burning_ended x0  (§2.3: the scarecrow does not conduct)
PASS table [lightning]: never burning and chilled at once (Revision 1.2)
PASS table [ice]: hp 30, burning false (0 s), chilled true (3 s), burning_started x0, burning_ended x0  (§2.3 Chilled)
PASS table [ice]: never burning and chilled at once (Revision 1.2)
PASS table [ice then fire]: hp 5, burning false (0 s), chilled false (0 s), burning_started x0, burning_ended x0  (fire on chilled = 10 + 15, ends the chill (O1), no Burning; Revision 1.1)
PASS table [ice then fire]: never burning and chilled at once (Revision 1.2)
PASS table [ice then lightning]: hp 20, burning false (0 s), chilled true (3 s), burning_started x0, burning_ended x0  (lightning leaves the chill)
PASS table [ice then lightning]: never burning and chilled at once (Revision 1.2)
PASS table [ice then ice]: hp 20, burning false (0 s), chilled true (3 s), burning_started x0, burning_ended x0  (re-hit refreshes, no stacking)
PASS table [ice then ice]: never burning and chilled at once (Revision 1.2)
PASS table [fire then fire]: hp 20, burning true (4 s), chilled false (0 s), burning_started x1, burning_ended x0  (existing burn refresh)
PASS table [fire then fire]: never burning and chilled at once (Revision 1.2)
PASS table [fire then lightning]: hp 20, burning true (4 s), chilled false (0 s), burning_started x1, burning_ended x0  (lightning leaves the burn)
PASS table [fire then lightning]: never burning and chilled at once (Revision 1.2)
PASS table [fire then ice]: hp 20, burning false (0 s), chilled true (3 s), burning_started x1, burning_ended x1  (ice puts the burn out, then chills; Revision 1.2)
PASS table [fire then ice]: never burning and chilled at once (Revision 1.2)
PASS table [ice then fire then fire]: the reaction is used up, the next fire hit is plain physical and kills (5 - 10)
PASS Chilled lasts 3 s of physics time (180 ticks +-1)
PASS the chill deals no damage of its own and ends at chill_time_left 0
PASS an ice re-hit at 2 s sets chill_time_left back to 3 s (was 1.0000)
PASS after the re-hit the chill ends 3 s later, at 5 s from the first hit (+-1 tick)
PASS fire on a chilled scarecrow 1 s into the chill: hp 40 - 10 - (10 + 15) = 5, chill over, not burning
PASS no burn damage follows the reaction (hp still 5 one second later)
PASS ice 1 s into a burn: burn_time_left 0, burning_ended once, chilled 3 s
PASS through the whole chill: no burn damage (hp 16.0), never burning and chilled, burning_ended still once
PASS chill_time_left is frozen over 60 paused ticks (§10.5 #3)
PASS the chill counts down again after unpause
PASS after reset() the chilled scarecrow is gone and a new one starts unchilled at full HP
RESULT test_elements: 30 passed, 0 failed
```

**`test_element_input` (Space switch, real key events)**
```
INFO "accessibility_name" in ClassDB.class_get_property_list("Control") = true (Godot 4.7.2-stable (official))
PASS HUD/Element has accessibility_name "Current arrow element"
---- start and cycle: no enemies, Space tapped three times ----
PASS a run starts on fire, and the HUD label says so
PASS Space cycles fire -> lightning -> ice -> fire, the HUD label follows each press (text and colour)
---- release-time element: scarecrow at (640, 200), archer x 640; Space 27 ticks after arrow 1, 6 ticks after arrow 2 ----
INFO arrows: ["fire", "lightning", "ice"]
PASS arrow 1 is fire and its sprite modulate is (1, 1, 1, 1), the look of today's arrow
PASS Space mid-draw (arrow 2 not yet released when pressed) gives arrow 2 the new element, lightning
PASS Space in the cooldown gives arrow 3 ice
PASS every arrow's element equals current_element at its release
PASS lightning and ice arrows are tinted with their element colours
PASS the ice arrow on the burning scarecrow puts it out and chills it (Revision 1.2, real arrows)
---- paused: P, Space, P, then Space ----
PASS Space while paused does not switch (still fire during and after the pause)
PASS Space after resuming switches again (lightning)
---- after a loss: Space twice (ice), 12 scarecrows at the wall, Space after the loss, then R ----
PASS (setup) the run is lost
PASS Space after the run ended does not switch (still ice)
PASS R restarts the run on fire, and the HUD label says so
RESULT test_element_input: 14 passed, 0 failed
```

**`test_chill_steering` (the chill through the A9 force limit)**
```
INFO tick 0.01666666666666667 s; cap 45.0, chilled cap 22.50, force limit 2.0000 px/s per tick; fixture: archer disabled, spawning off
---- lone scarecrow at (640.0, 100.0), ice hit after 0.5 s of walking ----
PASS unchilled lone scarecrow keeps velocity (0, 45) exactly, as in A9
INFO lone: speed reached 22.50 at 0.2000 s after the hit (informational); chill ended at 3.0000 s; max |dv| 2.000000 per tick
INFO lone: speed on the first 14 ticks after the hit: 43.00, 41.00, 39.00, 37.00, 35.00, 33.00, 31.00, 29.00, 27.00, 25.00, 23.00, 22.50, 22.50, 22.50
PASS while chilled the speed never rises
PASS while chilled the speed never drops below 22.50
PASS from 0.25 s after the hit until the chill ends the speed is 22.50 (+-0.001)
PASS the chill ends 3 s after the hit (+-2 ticks)
PASS from 0.25 s after the chill ends the speed is back to 45 (+-0.001)
PASS every tick: speed <= 45 and |velocity change| <= 2.0000 px/s (A9 force limit, no exception)
PASS the lone scarecrow walks straight down throughout (velocity.x 0, position finite)
---- pair (620.0, 100.0) and (660.0, 100.0) (40 px apart, inside STEER_RADIUS), only A chilled ----
INFO pair: from 0.50 s after the hit, A's top speed 22.5000, B's top speed 45.0000; max |dv| 2.000001
PASS pair: from 0.50 s after the hit the chilled one stays within its chilled cap 22.50
PASS pair: every tick both speeds <= 45 and |velocity change| <= 2.0000, all finite
RESULT test_chill_steering: 10 passed, 0 failed
```

## Earlier logs and error lines

- **Logs that changed:** `git diff --stat -- logs/` lists one file, `godot_test_scarecrow_walk_readback_60fps.log`, with two lines changed. In both, the printed Sprite2D id went from `#30786192850` to `#30802970067`. The new input action, HUD Label and Tuning dictionary create objects earlier, which shifts later ids. Same PASS lines, same count. This is the A9 step D effect CLAUDE.md describes.
- **`ERROR:` lines:** none in any log. My new tests had two parse errors during development, both fixed before the recorded runs. One was a function I guessed, `ClassDB.class_has_property`, which doesn't exist in 4.7.2. The other was a type inference on an untyped Array.

## What changed in the game

- **Scarecrow:** it owns the chill (`chill_time_left`, `is_chilled()`), and all the element rules sit in `hit()`.
- **Steering:** seek and combine use the scarecrow's `speed_cap()`, and `steer()` uses its `base_speed()`. That is how the chill slows through the force limit. `CrowdSteering` is still the only writer of `velocity`.
- **Archer:** it owns `current_element` and switches on Space. The arrow gets the element at release.
- **HUD:** a new `HUD/Element` label shows the current element, and the Controls line mentions Space.
- **Elsewhere:** `element_next` in `project.godot`, new constants in `tuning.gd`, the three suites added to `run-all.sh`, and the README Controls row plus three rule lines.

## Before committing

- **`.uid` files:** none were created for the three new test scripts, because this run calls Godot only through `run-test.sh`. Run `godot --headless --path godot --import` once and commit the `.uid` files it makes.
- **How it looks:** a headless run draws nothing, so you need to check by eye the lightning and ice arrow tints and the position and colours of the `HUD/Element` label.
- **Session check:** `godot/shaders/` and `scripts/run-test.sh` are untouched (`git status` lists neither). `scripts/check-session.sh` still needs the session file, so that part is yours to run.

HANDOFF.md also records three loose ends for run 2:
- the brake zone is still derived from 45 px/s;
- the F3 debug view draws a chilled scarecrow's push at twice its real size;
- the order of `burning_ended` before `died`, when an ice hit kills a burning scarecrow, has no test.
