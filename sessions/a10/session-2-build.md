Run 2 (Enemies) is built and the whole suite is green. `./scripts/run-all.sh` gives 59 rows and `not as expected: 0`. The 50 earlier rows are byte-identical to run 1, and the three new suites pass at 30, 60 and 144 fps. Nothing was committed and no Godot window was opened.

Before reading the output, there are three places where I didn't follow the approved plan:

1. **No PNG sprites.** The sandbox only lets me run `./scripts/run-test.sh` and the exact import command, so I couldn't run a generator script. The three stand-ins are drawn in code instead, by `godot/game/enemy_body.gd`. The pose still follows `Sprite.frame`, which the A7 AnimationPlayer writes. ATTRIBUTION.md labels all three as stand-ins. A later run can swap in PNG sheets.
2. **The import ran twice.** I meant my first call as a permission check, but it was allowed and ran a full import before the three enemy scenes existed. Its console showed parse errors for those three preloads in `main.gd:14-16`, and I didn't save that output. I then ran it once more with everything in place: `evidence/a10-run2/import.log` has no error, warning or `Failed` line. Together they created 12 `.uid` files, listed in HANDOFF.md.
3. **Preview-check seed.** The check that the playground spawns all four types first used seed 7. Its first 24 spawn draws never pick the slime; I printed the draw sequence, and a 1000-draw histogram shows the RNG itself is fine. I switched that check to seed 1 (30 s). It is a preview smoke check, not a claim from the brief.

## `./scripts/run-all.sh evidence/a10-run2/summary.txt` (full output)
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

- **Clean run:** every test exited 0 (the starter rows fail on assertions, as they should). No log has `SCRIPT ERROR`, `SHADER ERROR`, `Failed loading resource` or any other `ERROR:` line.
- **Earlier rows:** filtering out the three new suites and diffing against `evidence/a10-run1/summary.txt` printed nothing.
- **Changed earlier log:** only `logs/godot_test_scarecrow_walk_readback_60fps.log`, in two lines. Both are the printed Sprite2D instance id (`#30802970067` → `#32581354963`); the PASS lines and count are the same. It moved because more objects now exist before that sprite: two new nodes in `scarecrow.tscn` and the new classes. This is the same effect A9 step D and run 1 recorded.

## New suites' output
- **Rates:** `test_enemy_table` and `test_enemy_steering` produce byte-identical logs at 30, 60 and 144 (`diff -q` silent), so the 60 fps logs below are also the 30 and 144 output.
- **`test_element_effects` across rates** differs only in two numbers that come from the render clock rather than physics:
  - the frames until all effects free themselves: 26 at 30, 49 at 60, 117 at 144 (about 0.8 s each time);
  - one printed shield time left: 3.9500 / 3.9833 / 4.0167 s. The check on that line ("progress unchanged") passes at every rate.

**test_enemy_table (115/115):**
```
INFO physics tick 0.01666666666666667 s; fixture: archer disabled (no arrows), spawning off, hits by Enemy.hit(10, element)
INFO numbers: physical 10; reaction +15 (Revision 1.1); shield physical factor 0 while standing, 5 s to break;
INFO   iron HP 120, armour x0.2 (10 -> 2, reaction 15 -> 3), conduction +20; slime HP 50, conduction +10, freeze 3 s, immunity 2 s
PASS each spawned type reports its enemy_type(), HP and speed (§2.4): scarecrow: type scarecrow hp 40 base_speed 45; shield: type shield hp 40 base_speed 40; iron: type iron hp 120 base_speed 20; slime: type slime hp 50 base_speed 130
---- wooden shield, shield standing (40 HP, physical x0, reaction x0) ----
PASS shield [fire]: shield_burning true  (fire ignites the shield, never the body; 0 damage)
PASS shield [lightning]: every status as before the hits (hp 40)  (no element effect, 0 damage)
PASS shield [ice]: chilled true, chill_left 3.0  (chills, 0 damage)
PASS shield [ice then fire]: every status as before the hits (hp 40)  (O2 trap: reaction blocked (0), chill used up (O1), nothing lit)
PASS shield [ice then lightning]: chilled true, chill_left 3.0  (lightning leaves the chill)
PASS shield [ice then ice]: chilled true, chill_left 3.0  (re-hit refreshes, no stacking)
PASS shield [fire then fire]: shield_burning true, shield_left 5.0  (fire on a burning shield changes nothing (Revision 2.5))
PASS shield [fire then lightning]: shield_burning true  (lightning leaves the shield burning)
PASS shield [fire then ice]: shield_burning false, shield_left 5.0, chilled true, chill_left 3.0  (ice puts the shield out, progress kept, then chills)
---- wooden shield after the shield fell (an ordinary 40 HP scarecrow: the straw row) ----
PASS shield fell after one fire hit + 5 s, at full HP, body not burning, speed 45 (Revision 2.5, §2.4)   [printed before each of the 9 cells]
PASS shield(fallen) [fire]: hp 30.0, burning true, burn_left 4.0  (§2.2 + Burning)
PASS shield(fallen) [lightning]: hp 30.0  (no conduction)
PASS shield(fallen) [ice]: hp 30.0, chilled true, chill_left 3.0  (chills)
PASS shield(fallen) [ice then fire]: hp 5.0  (40 - 10 - (10 + 15) = 5, chill used up, no Burning)
PASS shield(fallen) [ice then lightning]: hp 20.0, chilled true, chill_left 3.0  (lightning leaves the chill)
PASS shield(fallen) [ice then ice]: hp 20.0, chilled true, chill_left 3.0  (refresh, no stacking)
PASS shield(fallen) [fire then fire]: hp 20.0, burning true, burn_left 4.0  (burn refresh)
PASS shield(fallen) [fire then lightning]: hp 20.0, burning true, burn_left 4.0  (lightning leaves the burn)
PASS shield(fallen) [fire then ice]: hp 20.0, chilled true, chill_left 3.0  (ice puts the burn out, then chills)
---- iron (120 HP, physical x0.2, conduction +20, never burns) ----
PASS iron [fire]: hp 118.0  (10 x 0.2 = 2, never ignites)
PASS iron [lightning]: hp 98.0  (2 + 20 conduction = 22)
PASS iron [ice]: hp 118.0, chilled true, chill_left 3.0  (2, chills)
PASS iron [ice then fire]: hp 113.0  (2 + (10 + 15) x 0.2 = 2 + 5: the pair is 7 (Revision 1.1), chill used up)
PASS iron [ice then lightning]: hp 96.0, chilled true, chill_left 3.0  (2 + 22, still chilled)
PASS iron [ice then ice]: hp 116.0, chilled true, chill_left 3.0  (refresh, no stacking)
PASS iron [fire then fire]: hp 116.0  (2 + 2, never burns)
PASS iron [fire then lightning]: hp 96.0  (2 + 22)
PASS iron [fire then ice]: hp 116.0, chilled true, chill_left 3.0  (2 + 2, chilled)
PASS iron [lightning then lightning]: hp 76.0  (22 + 22, no chaining)
---- water slime (50 HP, physical x1, conduction +10, never burns, freezes) ----
PASS slime [fire]: hp 40.0  (10, never ignites)
PASS slime [lightning]: hp 30.0  (10 + 10 conduction)
PASS slime [ice]: hp 40.0, frozen true, freeze_left 3.0  (freezes for 3 s, not chilled (O3))
PASS slime [ice then fire]: hp 30.0, frozen true, freeze_left 3.0  (fire on frozen = 10 and nothing else (O3))
PASS slime [ice then lightning]: hp 20.0, frozen true, freeze_left 3.0  (10 + 10, still frozen)
PASS slime [ice then ice]: hp 30.0, frozen true, freeze_left 3.0  (10; ice on frozen does not refresh (Revision 2.2, timed below))
PASS slime [fire then fire]: hp 30.0  (10 + 10)
PASS slime [fire then lightning]: hp 20.0  (10 + 20)
PASS slime [fire then ice]: hp 30.0, frozen true, freeze_left 3.0  (10 + 10, frozen)
PASS slime [lightning then lightning]: hp 10.0  (20 + 20, no chaining)
   [each cell above is followed by: PASS <cell>: never burning and chilled at once, never frozen and chilled at once]
---- shield: 5 s of accumulated burning; ice keeps the progress ----
PASS one fire hit: the shield falls after 5 s of burning (300 ticks +-1); burning never stops by itself
PASS ice after 2 s of burning: shield out, 3.0000 s left (3 +- 1 tick), chilled
PASS 1 s later the put-out shield still has exactly 3.0000 s left and stands (progress kept, no burning)
PASS fire on the chilled, put-out shield: chill used up, shield NOT relit (O2), progress unchanged
PASS the next fire hit continues from 3.0000 s: the shield falls 180 ticks later (+-1); 2 + 3 = 5 s in all
PASS when the shield falls: hp 40, body not burning, base_speed 45, shield_burn_left 0 (Revision 2.5)
---- slime: freeze 3 s, immunity 2 s, ice on frozen does not refresh, O3, O4 ----
PASS Frozen lasts 3 s (180 ticks +-1)
PASS at the thaw it is immune and not chilled
PASS freeze immunity lasts 2 s after the thaw (120 ticks +-1)
PASS after the immunity an ice hit freezes it again
PASS ice on a slime frozen 1 s ago: 10 damage, freeze_time_left stays 2.0000 (not refreshed, Revision 2.2)
PASS so the freeze still ends 3 s after the FIRST ice hit (120 more ticks +-1)
PASS O4: ice during the immunity chills (3 s) instead of freezing
PASS fire on the chilled slime: 10 + 15 = 25, chill over, no Burning (Revision 2.5)
PASS O3: chilled when the immunity ends (true), the next ice hit freezes and ends the chill
---- gate damage per type; a frozen slime deals none, a chilled enemy deals its normal amount ----
PASS scarecrow at the wall: gate loss over 1 s = 5 (+-0.01) (§2.4)
PASS chilled scarecrow at the wall: gate loss over 1 s still 5 (+-0.01) (Revision 2.3)
PASS shield at the wall: gate loss over 1 s = 5 (+-0.01) (§2.4)
PASS chilled shield at the wall: gate loss over 1 s still 5 (+-0.01) (Revision 2.3)
PASS iron at the wall: gate loss over 1 s = 10 (+-0.01) (§2.4)
PASS chilled iron at the wall: gate loss over 1 s still 10 (+-0.01) (Revision 2.3)
PASS slime at the wall: gate loss over 1 s = 8 (+-0.01) (§2.4)
PASS frozen slime at the wall: gate loss over 2 s of its freeze = 0 exactly (Revision 2.3)
---- freeze, immunity and shield timers stop while paused (§10.5 #3) ----
PASS over 60 paused ticks: freeze_time_left 2.5000, shield_burn_left 1.5000, freeze_immune_left 1.5000 unchanged, frozen slime unmoved
PASS after unpause they count down again
PASS after reset() the frozen slime and burning shield are gone; new ones start with no status
---- burning_ended before died (HANDOFF run 1 loose end) ----
PASS an ice arrow that kills a burning scarecrow emits burning_ended then died, once each
PASS its embers end detached under World/Effects with Embers and Smoke not emitting (A6 B4)
PASS a burn tick that kills emits died once and no burning_ended (the burn had time left); embers off, detached
RESULT test_enemy_table: 115 passed, 0 failed
```
For length I folded two repeated lines into the bracketed notes: the 38 "never burning and chilled / frozen and chilled at once" lines and 8 of the 9 identical "shield fell" lines. The full log is `logs/godot_test_enemy_table_60fps.log`.

**test_enemy_steering (30/30, full):**
```
INFO tick 0.01666666666666667 s; force limit 120 px/s^2 = 2.0000 px/s per tick; fixture: archer disabled, spawning off
INFO brake_zone(v) = 28 + 2 v^2 / (2 x 120): iron 20 -> 31.3333, shield 40 -> 41.3333, straw 45 -> 44.8750, slime 130 -> 168.8333 px
PASS brake_zone(45) == STEER_BRAKE_ZONE exactly (44.87500000000000000), so the straw scarecrow's zone is the A9 one
PASS the slime's zone is 28 + 130^2 / 120 = 168.8333 px (+-1e-9)
PASS separation_radii with every radius 56 == separation(..., 56) exactly (14 of 14 agents in 3 crowds)
PASS a pair with radii 56 and 72 acts within their mean 64: 60 px apart gives push (-(64-60)/64, 0) = (-0.062500, 0)
---- lone enemy of each type, unchilled: velocity (0, its own speed) exactly, x unchanged ----
PASS lone scarecrow from (640.0, -40.0): velocity exactly (0, 45) and x unchanged on every walking tick
PASS lone shield from (640.0, -40.0): velocity exactly (0, 40) and x unchanged on every walking tick
PASS lone iron from (640.0, 400.0): velocity exactly (0, 20) and x unchanged on every walking tick
PASS lone slime from (60.0, -40.0): velocity exactly (0, 130) and x unchanged on every walking tick
INFO slime arrival: 570 px at 130 px/s = 4.3846 s = 263.0769 ticks; at_wall became true after 264 ticks
PASS lone slime spawned inside its own brake zone (x 60 < 168.8) reaches the wall after 263.08 ticks (ceil, +-1)
INFO shield: chilled cap 40 x 0.5 = 20.0; settle time (40 - 20.0) / 120 = 0.1667 s (10.00 ticks); the same back up after the chill
PASS shield chilled: speed never rises and never drops below 20.0; from 0.2000 s (settle + 2 ticks) to the chill's end it is 20.0 +-0.001
PASS shield after the chill (ended 3.0000 s after the hit): back to 40 from 0.2000 s later
PASS shield: every tick speed <= 40 and |velocity change| <= 2.0000 (force limit, no exception for a chill; max 2.000000)
INFO iron: chilled cap 20 x 0.5 = 10.0; settle time (20 - 10.0) / 120 = 0.0833 s (5.00 ticks); the same back up after the chill
PASS iron chilled: speed never rises and never drops below 10.0; from 0.1167 s (settle + 2 ticks) to the chill's end it is 10.0 +-0.001
PASS iron after the chill (ended 3.0000 s after the hit): back to 20 from 0.1167 s later
PASS iron: every tick speed <= 20 and |velocity change| <= 2.0000 (force limit, no exception for a chill; max 2.000000)
INFO slime fixture: frozen, thawed, back to 130.0000 px/s, immune true before the chilling ice hit
INFO slime: chilled cap 130 x 0.5 = 65.0; settle time (130 - 65.0) / 120 = 0.5417 s (32.50 ticks); the same back up after the chill
PASS slime chilled: speed never rises and never drops below 65.0; from 0.5750 s (settle + 2 ticks) to the chill's end it is 65.0 +-0.001
PASS slime after the chill (ended 3.0000 s after the hit): back to 130 from 0.5750 s later
PASS slime: every tick speed <= 130 and |velocity change| <= 2.0000 (force limit, no exception for a chill; max 2.000000)
---- lone slime frozen while walking (Revision 2.1) ----
INFO slime thaw ramp: 0 -> 130 at 120 px/s^2 = 1.0833 s (65.00 ticks)
INFO frozen for 180 ticks; velocity before the hit (0.0, 130.0), on the freeze tick (0.0, 0.0)
PASS the tick after the ice hit is the freeze tick: velocity (0, 0) at once (|dv| 130.0, the one exception)
PASS while frozen: position exactly unchanged (moved 0 px) and velocity (0, 0) on every tick
PASS after the thaw it speeds up through the force limit (|dv| <= 2.0000 every tick) and is at 130 from 1.1167 s (ramp + 2 ticks)
---- a frozen slime inside a pack of three (CHANGE-BRIEF.md §3 item 3, Revision 2.5) ----
INFO pack: frozen slime at (620.0, -361.0002); the others ended at y 16.3 and 16.3; closest approach to it 25.48 px
PASS the frozen slime moves 0 px during its whole freeze, though its neighbours push (expected 0, §6)
PASS the two moving slimes pass it (both end below it)
PASS pack: every tick |dv| <= 2.0000 except the frozen slime's freeze tick; speeds <= own top; x in [28, 1252]
MEASURED slime pack at the left edge: x range 60.0000..142.4715 over 292 ticks; largest outward velocity inside its 168.83 px zone -0.000000
PASS slime pack at the left edge: every slime's x stays in [28, 1252], |dv| <= 2.0000 every tick, all reach the wall
PASS slime pack at the left edge: inside its own brake zone no slime ever moves outward (max -0.000000 px/s)
MEASURED slime pack at the right edge: x range 1137.5292..1220.0000 over 292 ticks; largest outward velocity inside its 168.83 px zone 0.000000
PASS slime pack at the right edge: every slime's x stays in [28, 1252], |dv| <= 2.0000 every tick, all reach the wall
PASS slime pack at the right edge: inside its own brake zone no slime ever moves outward (max 0.000000 px/s)
---- a mixed crowd: two straw, one shield, one iron, three slimes, close together ----
MEASURED mixed crowd over 12 s: 7 of 7 at the wall; closest distance between two enemies 12.473 px
PASS mixed crowd: every tick finite, |dv| <= 2.0000, each speed <= its own top, x in [28, 1252]
PASS F3 view scales the push by STEER_SEP_WEIGHT x speed_cap(): 90.0 unchilled (A9: 2 x 45), 45.0 chilled (2 x 22.5)
RESULT test_enemy_steering: 30 passed, 0 failed
```

**test_element_effects (27/27, full, 60 fps):**
```
INFO fixture: archer disabled (no arrows), spawning off, hits by Enemy.hit(10, element)
---- one hit of each element on each type; what appears under World/Effects ----
PASS scarecrow hit by fire: 1 A6 burst (flash true, straw chips true), 0 ice effect, 0 lightning effect, all at the enemy
PASS scarecrow hit by ice: 1 A6 burst (flash true, straw chips true), 1 ice effect, 0 lightning effect, all at the enemy
PASS scarecrow hit by lightning: 1 A6 burst (flash true, straw chips true), 0 ice effect, 1 lightning effect, all at the enemy
PASS shield hit by fire: 1 A6 burst (flash true, straw chips true), 0 ice effect, 0 lightning effect, all at the enemy
PASS shield hit by ice: 1 A6 burst (flash true, straw chips true), 1 ice effect, 0 lightning effect, all at the enemy
PASS shield hit by lightning: 1 A6 burst (flash true, straw chips true), 0 ice effect, 1 lightning effect, all at the enemy
PASS iron hit by fire: 1 A6 burst (flash true, straw chips false), 0 ice effect, 0 lightning effect, all at the enemy
PASS iron hit by ice: 1 A6 burst (flash true, straw chips false), 1 ice effect, 0 lightning effect, all at the enemy
PASS iron hit by lightning: 1 A6 burst (flash true, straw chips false), 0 ice effect, 1 lightning effect (conducting variant), all at the enemy
PASS slime hit by fire: 1 A6 burst (flash true, straw chips false), 0 ice effect, 0 lightning effect, all at the enemy
PASS slime hit by ice: 1 A6 burst (flash true, straw chips false), 1 ice effect, 0 lightning effect, all at the enemy
PASS slime hit by lightning: 1 A6 burst (flash true, straw chips false), 0 ice effect, 1 lightning effect (conducting variant), all at the enemy
INFO 7 effects (3 flash-only bursts: iron x2, slime; 1 straw burst; 2 bolts; 1 ice) all freed after 49 process frames
PASS every new effect and every flash-only burst frees itself (World/Effects empty again, 49 frames)
---- shield flames stop with the burning state and the progress ----
PASS an unlit shield: its flames are off
PASS fire on the shield: shield flames on, the body's A6 embers stay off (the body cannot burn)
PASS ice: on the next drawn frame the flames are off and is_shield_burning() is false
PASS 1 s later: flames still off, progress unchanged (3.9833 s left)
PASS fire again after the chill: flames back on
PASS when the shield falls: its flames go off with it
---- StatusView.display_state() ----
PASS an untouched straw scarecrow shows nothing
PASS an unlit standing shield shows its bar with 0 used, not burning
PASS right after the hits: chilled ring full (1.0), frozen block full (1.0), shield burning
PASS 1.5 s later: chill 0.5 left, freeze 0.5 left, shield 0.3 used (+-0.01)
PASS the put-out shield keeps its used part and shows it not burning
PASS after the thaw: no ice block, the immunity ring full (1.0)
PASS stand-in looks: scarecrow: straw sprite shown, drawn look ''; shield: straw sprite shown, drawn look 'shield'; iron: straw sprite hidden, drawn look 'iron'; slime: straw sprite hidden, drawn look 'slime'
enemy_playground: spawn_table = [&"scarecrow", &"scarecrow", &"shield", &"iron", &"slime"]
INFO spawn order: shield, iron, scarecrow, shield, iron, iron, iron, scarecrow, shield, scarecrow, slime, slime, slime (spawn events 11)
INFO enemy_playground (seed 1, archer disabled, gate damage off, 30 s): types seen [&"slime", &"iron", &"shield", &"scarecrow"]; game state PLAYING
PASS previews/enemy_playground.tscn sets Main.spawn_table and spawns all four types (seed 1, 30 s)
RESULT test_element_effects: 27 passed, 0 failed
```

## Your answers, as built
- **Q1:** a frozen slime's velocity goes to 0 on the tick after the ice hit. `crowd_steering.gd` states this as the only exception to the force limit, and the test allows exactly that one tick. After the thaw it speeds back up within the limit.
- **Q2:** ice on a frozen slime deals 10 and the freeze keeps its remaining time. It is pinned in the table and in the timing checks.
- **Q3:** fire on a slime chilled during its immunity deals 10 + 15 and ends the chill.
- **Q4:** a frozen slime pushes its neighbours only sideways, like an enemy at the wall.
- **Q5:** a frozen slime deals no gate damage; a chilled enemy at the wall deals its normal amount. Both are tested.
- **Q6:** all three rules confirmed and tested.
- **Q7:** iron and the slime show only the flash on a hit, no straw chips. `impact_spawner.gd` checks a per-type flag; `impact_burst.tscn` is unchanged and the A6 counts are the same.
- **Q8:** the type is read through `enemy_type()`.
- **Q9:** see deviation 2.
- **Q10:** every settle time is derived from the rules and printed. A slime's chill takes 0.5417 s.

The three run-1 loose ends are closed: the brake zone is computed per enemy type, the F3 debug push line is no longer drawn twice as long for a chilled enemy, and the order of `burning_ended` before `died` is now tested.

## For you to check
- **How it looks:** run `godot --path godot res://previews/enemy_playground.tscn` and judge whether the four types read apart in a crowd. Also check the ice and lightning hits, the chill ring, the ice block, the immunity ring, the shield bar and the shield's flames.
- **Not measured:** the status display and the drawn bodies redraw every frame on every enemy, and I didn't run the cost scripts.
- **Still assumed:** the wooden shield's gate damage of 5 /s is my assumption from the brief, still marked TBD.
- **Not changed or tested:** the archer still aims at a frozen slime while another slime runs.

HANDOFF.md has the file list, the deviations and what the next run can rely on.