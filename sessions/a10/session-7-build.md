# Run 7 build: arrow looks, element disk, hit effects, Fredoka

The full check set passes: 78 rows, `not as expected: 0`, and every row shows `errlines=0`. That is the 75 earlier rows plus the new `test_presentation` suite at 30, 60 and 144 fps. The 75 earlier rows are byte-identical to `evidence/a10-rev9/summary.txt`. Nothing was committed, no window was opened, and the capture script was not run. Godot was started only through `run-all.sh`, `run-one.sh` and `import.sh`.

**Before any edit**, `./scripts/run-all.sh` gave 75 rows, `not as expected: 0`, identical to the rev9 summary.

## What was built

- **Element disk:** `HUD/ElementDisk`, top right. It shows the three element icons on a round disk with the current one at the top, and turns 120° per Space press in 0.2 s. It replaces the "Arrow: FIRE" label. Its accessibility name is "Arrow element: Fire/Lightning/Ice".
- **Arrows:** each arrow has its own trail and head, drawn in code over the unchanged sprite and tint:
  - fire: a flickering flame ribbon and a flame head;
  - lightning: a zigzag trail and a bolt head;
  - ice: twin frost lines with flakes and a crystal head.
- **Bow string:** tinted with the current element by `Archer/StringTint`, its only writer.
- **New hit effects, in the new `World/HitFx`:**
  - fire flames on straw and the wooden shield;
  - a grey fizzle on iron and the slime;
  - a steam burst for fire on a chilled enemy.
- **Steam signal:** a presentation-only `reacted(position)` signal in `scarecrow.gd`. It is emitted on the line where the reaction uses the chill up, before `hit_taken` and `struck`, whose order is unchanged. No damage or status line changed; `test_elements` and `test_enemy_table` keep their counts and results.
- **Ice and lightning effects:** redrawn in place, still in `World/Effects`:
  - ice: a flash and six ice spikes;
  - lightning: a flickering bolt and a star flash;
  - conducting lightning: branches and arcs crawling round the enemy.
- **A6 straw burst:** not edited.
- **Font:** Fredoka is the project default at weight 500. The title, the screen headings and the result banner use weight 600.
- **Text fit:** nothing overflowed, so no font size was changed. The tightest measured widths are the HUD status line (667 of 884 px), the banner (640 of 800 px) and the controls line (657 of 884 px).

## Full `./scripts/run-all.sh evidence/a10-run7/summary.txt` output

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
yes  godot     test_presentation              @30   exit=0 pass=30 fail=0 errlines=0 | RESULT test_presentation: 30 passed, 0 failed
yes  godot     test_presentation              @60   exit=0 pass=30 fail=0 errlines=0 | RESULT test_presentation: 30 passed, 0 failed
yes  godot     test_presentation              @144  exit=0 pass=30 fail=0 errlines=0 | RESULT test_presentation: 30 passed, 0 failed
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

## New suite: `test_presentation`

Real output at 60 fps (the `at:` and `FIT` lines are left out here; they are in the log):

```
INFO Godot 4.7.2-stable (official); fixture: archer at x 640, no movement keys; hits by Enemy.hit(10, element)
---- P1 disk: Space tapped three times, then R after a lost run ----
PASS P1 HUD/Element (the run-1 label) is gone; HUD/ElementDisk replaces it
PASS P1 a run starts on fire: the disk shows fire at rest, named "Arrow element: Fire"
PASS P1 each press: the disk's element, rim colour and accessibility_name follow current_element
PASS P1 a restart snaps the disk to fire with no turn (angle 0, not turning)
PASS P1 the disk's key hint is a Label with an accessibility_name
---- P2 disk turn: one press, then five presses on five consecutive frames ----
INFO one press: turning true, settled after 0.1833 s of process time (frame 0.0167 s, TURN_TIME 0.20 s)
PASS P2 one press turns the disk and it settles within TURN_TIME + 2 frames, at the resting angle of lightning
PASS P2 five fast presses: the element and the disk's name are right at once (ice)
INFO five presses: settled 0.2000 s after the last press frame
PASS P2 five fast presses: the disk settles within TURN_TIME + 2 frames of the last press, at the resting angle of ice
---- P3 the disk overlaps nothing on the HUD ----
INFO disk rect [P: (1132.0, 10.0), S: (132.0, 150.0)]; archer band [P: (0.0, 532.0), S: (1280.0, 200.0)]
PASS P3 the disk is inside the 1280 x 720 view, overlaps no HUD label, and stays above the archer's band
---- P4 arrows: scarecrow at (640, 150), archer x 640; one arrow of each element ----
INFO fire: trail fire head fire, trail 60.0 px; lightning: trail lightning head lightning, trail 60.0 px; ice: trail ice head ice, trail 60.0 px
PASS P4 every arrow carries Trail (under the sprite) and Head (over it) with its own element; the trail is 0-88 px and goes with the arrow
---- P5 bow string: Space tapped three times ----
PASS P5 the bow string's self_modulate follows the element, three different colours
PASS P5 the string's modulate (the AnimationTree's side) is untouched (1, 1, 1, 1)
---- P6 what one hit adds under World/Effects and World/HitFx ----
PASS P6 World/HitFx is a Node2D in group "hitfx", after World/Effects; SteeringDebug stays World's last child
PASS P6 scarecrow hit by fire: 1 new A6 burst in Effects; HitFx: 1 fire, 0 fizzle, 0 steam, at the enemy; signals hit_taken, struck
PASS P6 shield hit by fire: 1 new A6 burst in Effects; HitFx: 1 fire, 0 fizzle, 0 steam, at the enemy; signals hit_taken, struck
PASS P6 iron hit by fire: 1 new A6 burst in Effects; HitFx: 0 fire, 1 fizzle, 0 steam, at the enemy; signals hit_taken, struck
PASS P6 slime hit by fire: 1 new A6 burst in Effects; HitFx: 0 fire, 1 fizzle, 0 steam, at the enemy; signals hit_taken, struck
PASS P6 scarecrow hit by ice: 1 new A6 burst in Effects; HitFx: 0 fire, 0 fizzle, 0 steam, at the enemy; signals hit_taken, struck
PASS P6 iron hit by lightning: 1 new A6 burst in Effects; HitFx: 0 fire, 0 fizzle, 0 steam, at the enemy; signals hit_taken, struck
PASS P6 scarecrow (chilled) hit by fire: 1 new A6 burst in Effects; HitFx: 0 fire, 0 fizzle, 1 steam, at the enemy; signals reacted, hit_taken, struck
PASS P6 shield (chilled) hit by fire: 1 new A6 burst in Effects; HitFx: 0 fire, 0 fizzle, 1 steam, at the enemy; signals reacted, hit_taken, struck
PASS P6 iron (chilled) hit by fire: 1 new A6 burst in Effects; HitFx: 0 fire, 0 fizzle, 1 steam, at the enemy; signals reacted, hit_taken, struck
---- P6 every new effect frees itself; paused and after game over it freezes ----
INFO 12 effects (3 in HitFx: fire, fizzle, steam; 9 in Effects: A6 bursts, ice, bolts) all freed after 0.817 s of process time
PASS P6 fire, fizzle and steam (HitFx) and every Effects child all free themselves within 1.2 s
PASS P6 120 paused frames: the fire effect is still there and its age did not move (0.0333 s)
PASS P6 after the loss (World disabled) a new effect does not age (60 frames)
PASS P6 after R the frozen effect runs out and World/HitFx is empty within 1.2 s (0.550 s)
INFO particles allocated per effect: fire_hit.tscn 10 (cap 20), fizzle_hit.tscn 0 (cap 20), steam_hit.tscn 8 (cap 20), ice_hit.tscn 24 (cap 26), lightning_hit.tscn 36 (cap 36)
PASS P6 no new hit effect allocates more particles than its cap
---- P7/P8 fonts and text fit: ... ----
INFO 51 Labels and Buttons read
PASS P7 every Label and Button (title, enemy card, Settings, HUD, pause, end, card row) uses Fredoka: weight 600 for [&"GameTitle", &"Heading", &"SettingsTitle", &"CardTitle", &"Banner"], 500 for the rest
PASS P8 every judged text fits its box on one line (widths printed as FIT lines)
PASS P9 no new run-7 script (nor hud.gd) calls draw_string (7 files read)
RESULT test_presentation: 30 passed, 0 failed
```

At 30 and 144 fps the result is also 30 passed, 0 failed. The only lines that differ are measured times:

| Line | 60 fps | 30 fps | 144 fps |
|---|---|---|---|
| one press settled after | 0.1833 s | 0.1667 s | 0.1875 s |
| five presses settled after | 0.2000 s | 0.2000 s | 0.1944 s |
| all 12 effects freed after | 0.817 s | 0.867 s | 0.812 s |
| paused fire effect's age | 0.0333 s | 0.0667 s | 0.0139 s |
| HitFx empty after R | 0.550 s | 0.567 s | 0.556 s |

`test_element_input` is still 14/14 at all three rates, with its five display checks now reading the disk under the same rule.

## Error lines

- **Logs:** no log has a `SCRIPT ERROR`, `SHADER ERROR`, `Failed loading resource` or any other `ERROR:` line.
- **Import:** the one import printed 5 `ERROR:` lines: no loader for `Fredoka-Variable.ttf`, the two references to it from `fredoka_body.tres`, "Failed loading resource", and "Error loading custom project font".
  - **What they mean:** the engine loads the project font at startup, before that same import has imported the newly added `.ttf`. The log then imports it, and every later start is clean, including all 78 runs.
  - **Clean-clone consequence:** a fresh clone's first `./scripts/import.sh` will print these same 5 lines. This is unverified, and the gate should check it.

## Changed tracked logs

- `test_element_input` ×3: the 4 renamed PASS lines (count unchanged).
- `test_encounter_bots` ×3: `INFO wall clock` only.
- `test_scarecrow_walk_readback`: two printed Sprite2D instance ids. This is the known A9 kind of diff: `scarecrow.tscn` has one more node, so ids shift.

## `cost_effects.gd` at 60 fps

These are headless numbers, so they price only the CPU side, not GPU work. A and B are the A6 numbers the script prints. I added an `R7` case for the run-7 effects (3 live: fire, ice, lightning in turn); the empty, off, A and B cases are unchanged.

| Case | Frame µs mean | sd | Change from off |
|---|---|---|---|
| empty | 6.5 | 3.2 | – |
| off | 321.0 | 45.1 | – |
| A (A6 burst) | 339.0 | 43.5 | +17.9 µs |
| B (A6 embers) | 373.9 | 47.9 | +52.8 µs |
| **R7** | **435.5** | 84.3 | **+114.5 µs** |

- **Cost:** R7 is the most expensive case on the CPU, at +0.11 ms of a 16.7 ms frame. The new effects redraw in code every frame, and ice and lightning now redraw for their whole life rather than only during the bolt.
- **Caveat:** the script's `TIME_PROCESS` and `TIME_PHYSICS` columns show R7 identical to B and "off" at 0, so they are not separating the cases. Use the frame µs.

## Still to check by eye

How anything looks is unseen, since headless runs draw nothing:
- the trails at 900 px/s;
- the disk and its turn;
- the flames, fizzle, steam, spikes and bolts;
- whether weights 500 and 600 actually render differently.

Run the capture script with a window:
```bash
source scripts/scratch-env.sh && godot --path godot --script res://tools/capture_run7.gd
```
It writes `evidence/a10-run7/captures/`, including the steam on a chilled scarecrow and a chilled shield at 2 and 6 frames. It has never run, so its timings may need fixing.

**Two choices of mine inside Revision 10 that Rui may change:**
- I counted the result banner as a heading (weight 600).
- The key hint under the disk reads "Space".

`HANDOFF.md` has been rewritten with the files changed, every command and result, and what the next run may rely on. The next run expects 78 rows equal to `evidence/a10-run7/summary.txt`.