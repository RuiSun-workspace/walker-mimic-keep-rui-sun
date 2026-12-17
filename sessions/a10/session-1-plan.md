# Run 1 plan: Elements (CHANGE-BRIEF §12 run 1)

This run only read files; nothing is edited or run yet. I read CLAUDE.md, README.md, CHANGE-BRIEF.md, `project.godot`, every game script the task touches (`tuning`, `main`, `archer`, `arrow`, `scarecrow`, `crowd_steering`, `steering`, `hud`), the archer, arrow, scarecrow and main scenes, `run-all.sh`, and the tests that touch input, arrows or velocity. GDD.md and HANDOFF.md don't exist yet. As agreed, `evidence/a10-baseline/summary.txt` stands in for today's results: 41 rows, `not as expected: 0`. I haven't written HANDOFF.md because this run is read-only; I'll write it at the end of the build run.

## 1. Files and nodes

| File | Change |
|---|---|
| `godot/project.godot` | New input action `element_next`: Space (`physical_keycode` 32). Nothing else changes. |
| `godot/game/tuning.gd` | New constants: `ELEMENTS := [&"fire", &"lightning", &"ice"]`, `CHILL_DURATION := 3.0`, `CHILL_SPEED_FACTOR := 0.5`, `FIRE_ON_CHILL_DAMAGE := 25.0`, `ELEMENT_COLORS`. Existing numbers stay as they are, including `STEER_BRAKE_ZONE`. |
| `godot/game/archer.gd` | **Only writer** of `current_element` (starts `&"fire"`). `_unhandled_input` moves to the next element on `element_next`. `reset_element()` is called from `main.reset()`, so every run starts on fire. `_fire_at()` sets `arrow.element = current_element` at release. Aiming and the shot state machine don't change. |
| `godot/game/arrow.gd` | Still calls `hit(ARROW_DAMAGE, element)`. If the element isn't fire, it sets `$Sprite.modulate` to that element's colour. A fire arrow never touches `modulate`, so it stays `Color(1,1,1,1)` and looks exactly as it does today. |
| `godot/game/scarecrow.gd` | Owns Chilled: `chill_time_left` (read-only to everyone else, like `burn_time_left`) and `is_chilled()`. `hit()` applies the element. A new read-only `speed_cap()` returns `SCARECROW_SPEED * (CHILL_SPEED_FACTOR if chilled else 1.0)`. The chill counts down in `_physics_process`, so it stops while the game is paused. |
| `godot/game/crowd_steering.gd` | Reads `s.speed_cap()` where it uses `Tuning.SCARECROW_SPEED` today (seek and combine; for `steer()` see Q1). It is still the only writer of `velocity`. |
| `godot/game/main.tscn` + `hud.gd` | New Label `HUD/Element`, e.g. "Arrow: FIRE", in the element's colour. The HUD only reads `game.archer.current_element`. The `Controls` text gains "Space: switch arrow". No node is added under `World`. |
| `scripts/run-all.sh` | The new suites go in the `game` list, as CLAUDE.md says (not in `EXTRA_GAME_RUNS`). |
| `README.md` | One row in the Controls table and three lines of rules. |
| 3 new tests | See §6. |

**Rules in `scarecrow.hit(damage, element)`:**
1. If the arrow is fire and the scarecrow is chilled:
   - HP loses `damage + FIRE_ON_CHILL_DAMAGE` (10 + 25 = 35).
   - The chill ends (O1).
   - The arrow doesn't ignite, so the burn isn't started or refreshed.
2. Otherwise HP loses `damage`, and then:
   - **Fire** ignites, as today.
   - **Ice** sets `chill_time_left = 3`. A re-hit restarts the 3 s; chills don't stack.
   - **Lightning** has no other effect.

For O2 I'd put the physical damage and the reaction damage through one per-enemy factor. It is 1.0 for the scarecrow now; run 2 sets it to 0 for a standing shield and 0.2 for iron.

**Where this leaves room for run 2.** The new enemies would be scripts that `extends Scarecrow`, so the existing `as Scarecrow` casts in the archer, arrow and steering keep working. Each one overrides:
- its base speed, used by `speed_cap()`;
- its physical factor;
- its element hooks (`_on_fire`, `_on_ice`, `_on_lightning`).

Specific cases:
- **Frozen:** `speed_cap()` returns 0. CrowdSteering keeps a frozen enemy in the snapshot as a neighbour but doesn't move it.
- **Conduction:** goes in `_on_lightning`.
- **Brake zone:** becomes per enemy at that point, `MARGIN + base_speed² / MAX_FORCE`. In run 1 the only enemy is the 45 px/s scarecrow, so the constant stays correct, and a chilled scarecrow is slower than the zone assumes, which is safe.

## 2. What must not change

- `main.tscn` with no mode set must play today's wave.
- A run with no Space press must play exactly as today. The scarecrow keeps 40 HP, 45 px/s and 5 per second at the gate.
- `CrowdSteering` stays `World`'s first child and `SteeringDebug` its last (`test_steering_rules.gd:81`, `test_steering_game.gd:418`).
- An unchilled scarecrow's cap is `45 * 1.0`, which is exactly 45, so the A9 pins and the R1/R4 checks see identical numbers.
- `godot/shaders/`, `teach/` and `run-test.sh` stay untouched. No AnimationTree tracks are added. The bow string isn't tinted this run (§2.7 tints it later), so the archer rig stays the same.

## 3. Chilled and the one writer of velocity (item 1)

The chill is the scarecrow's own status. Steering only reads `speed_cap()`, so there is still exactly one writer of `velocity`.

**What a lone scarecrow's speed does tick by tick.** Physics stays at 1/60 s at 30, 60 and 144 fps, so the force limit is 120 × 1/60 = 2 px/s per tick. The result depends on which cap goes into `Steering.steer`'s final `limit_length(max_speed)`:
- **(a) Ramp:** seek and combine use the chilled cap; `steer()` keeps the base cap 45.
  - Speed falls 2 px/s per tick, 45 → 43 → … → 23.0 after 11 ticks, then 22.5 on the 12th (0.2 s), and stays there.
  - When the chill ends, speed rises back to 45 in 12 ticks.
  - A9's rule that each tick's velocity change is at most 2 px/s stays true for every enemy.
- **(b) Snap:** `steer()` also gets the chilled cap. Its final clamp then drops speed from 45 to 22.5 in one tick, which bypasses the force limit.

**How the test states it without an unnamed frame.** Ticks are counted from the `hit()` call, which the test makes itself. The checks are bounds, not a first frame:
- on every tick, speed ≤ current cap + ε and the change is ≤ 2 px/s + ε;
- while chilled, speed never rises and never drops below 22.5 − ε;
- from 0.25 s after the hit until the chill ends, speed is 22.5 ± ε;
- the chill lasts 3 s ± 1 tick;
- speed is back to 45 ± ε by 0.25 s after the chill ends.

## 4. How the player sees the element (item 2)

- **HUD:** the `HUD/Element` label, coloured fire orange, lightning yellow or ice blue. I'll give it an `accessibility_name`. I'm not certain that property exists on Control in 4.7.2, so I'll probe it with `ClassDB.class_has_property("Control", "accessibility_name")` first and report if it's missing.
- **Arrows:**
  - Fire arrows are unchanged.
  - Lightning and ice tint the whole arrow sprite through `modulate`. The arrow is grey, brown and steel with an orange flame tip, so a whole-sprite tint is the smallest readable change.
  - A headless run draws nothing, so whether it reads well is your check by eye.

## 5. Space while paused or after the run ends (item 3)

Space is handled in the archer's `_unhandled_input`. The archer sits under `World`:
- when the game is paused, the archer is a paused node;
- after a win or loss, `_end()` disables `World`.

I believe Godot 4 doesn't deliver `_unhandled_input` to a node that can't process, which blocks both cases with no extra code. I'm not 100 % sure of that, so the test proves it. If it doesn't hold, I'll add an explicit `if not can_process(): return`.

`main.reset()` calls `archer.reset_element()`, so a restart starts on fire. There are no menus yet, so nothing consumes Space as `ui_accept`.

## 6. Earlier logs (item 4)

- **Counts:** I'll run `./scripts/run-all.sh evidence/a10-run1/summary.txt` and diff it against the baseline. The 41 existing rows must match exactly; only the new rows may be extra.
- **Logs:** before editing, I'll copy `logs/` to the scratchpad, then diff it against the new logs.
  - A likely difference is printed instance ids. The new input action and the new HUD Label change the order objects are created in; A9 step D saw the same thing.
  - I'll explain every differing line.
  - Any other `ERROR:` line will be listed with what it means.

## 7. New tests

All three run at 30, 60 and 144 fps. They only read the state the test contract names: `hp`, `burn_time_left`/`is_burning()`, `chill_time_left`/`is_chilled()`, `velocity`, `position`, `current_element`, `gate_hp`, `state`. They change statuses only through `hit()`, the way `test_rules` uses `ignite()`.

**`test_elements.gd`: the scarecrow row, pinned cell by cell.** Each cell starts from a new scarecrow with 40 HP. All the hits in a cell happen inside one tick, so there is no burn tick in between and no dependence on a frame.

| Cell (hits in order) | HP | Burning | Chilled | Rule |
|---|---|---|---|---|
| fire | 30 | yes, 4 s | no | §2.2, §2.3 Burning |
| lightning | 30 | no | no | §2.3: no conduction on the scarecrow |
| ice | 30 | no | yes, 3 s | §2.3 Chilled |
| ice, fire | 40−10−35 = **−5 → dead**; see Q4 | no | no | fire on chilled (+25), O1, no burn |
| ice, lightning | 20 | no | yes | lightning doesn't end the chill |
| ice, ice | 20 | no | 3 s (restarted) | refreshed, no stacking |
| fire, fire | 20 | 4 s | no | existing refresh |
| fire, lightning | 20 | yes | no | — |
| fire, ice | 20 | **Q2** | **Q2** | not stated |

The file also checks, by time:
- the chill lasts 3 s ± 1 tick;
- a re-hit at 2 s makes it end at 5 s;
- the chill timer freezes while paused and resumes afterwards (§10.5 #3);
- after a restart, no statuses remain;
- the burn behaves exactly as in `test_rules`.

**`test_element_input.gd`: real key events.** Every key press is a printed fixture. It checks that:
- the run starts on fire;
- Space cycles fire → lightning → ice → fire;
- the HUD label follows the element;
- every arrow's element equals `current_element` at the moment `fired` is emitted;
- Space pressed 0.45 s after the previous `fired` (inside the 0.3 s draw, which the brief names) changes that arrow's element;
- Space while paused doesn't switch;
- Space after a loss doesn't switch;
- R restarts on fire;
- a fire arrow's `modulate` is `(1,1,1,1)`, and lightning and ice arrows use their colours.

**`test_chill_steering.gd`:**
- the lone-scarecrow speed profile from item 1;
- a chilled scarecrow next to an unchilled one: each stays within its own cap, and the force limit holds;
- every `position` and `velocity` is finite.

## 8. Questions

- **Q1. When chilled, does speed ramp down or snap?** §2.3 says ice "sets speed to 50 %"; §3 says a status "multiplies the max speed". I recommend (a), the 0.2 s ramp, because it keeps A9's force-limit rule true for every enemy. With (b) the speed snaps, and the tests and the A9 rule need an exception for a status change.
- **Q2. Ice on a burning straw scarecrow:** does it put the body out, as ice does for the shield, or do Burning and Chilled run together?
- **Q3. Fire on a chilled scarecrow that is already burning:** "does not apply Burning". Does the existing burn keep running without a refresh? That's my reading.
- **Q4. Ice then fire kills a new scarecrow outright** (10 + 35 = 45 > 40). That makes two arrows a guaranteed kill against fire's 3 arrows plus burning. This isn't a contradiction, just a fact for your §13 T3 numbers. Should the table cell pin "dead", or should it start from a higher HP?
- **Q5. Rates:** your template says 60 for frame-counted tests; CLAUDE.md and your filled-in values say 30, 60 and 144. I'll use 30/60/144 unless you say otherwise.

Once you approve, and answer Q1–Q3 at least, I'll implement only this task, run `./scripts/run-all.sh` plus the three new suites at all three rates through `./scripts/run-test.sh`, paste the real output, and write HANDOFF.md. Nothing gets committed.

session_id: a15b6a6b-3bd6-4616-b769-ee6a56eef8e7
