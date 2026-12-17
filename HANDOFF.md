# HANDOFF — A10 run 1 (Elements), 2026-12-16

Written by the run-1 build session (Claude, Opus 5.5). Task: CHANGE-BRIEF.md §12 run 1 with
Revision 1 (fire on chilled +15, ice puts a burning scarecrow out, chill slows through the force
limit, 30/60/144). Plan: `sessions/a10/session-1-plan.*`. Nothing was committed.

## Start-of-run check

`./scripts/run-all.sh <scratch>/pre-summary.txt` before any edit: identical to
`evidence/a10-baseline/summary.txt` (`diff` printed nothing; 41 rows, `not as expected: 0`), and
`git diff --stat -- logs/` showed no content change (only CRLF warnings).

## Files changed

| File | Change |
|---|---|
| `godot/project.godot` | new input action `element_next` = Space (`physical_keycode` 32), appended after `toggle_ai_debug` |
| `godot/game/tuning.gd` | `ELEMENTS` (fire, lightning, ice), `CHILL_DURATION` 3.0, `CHILL_SPEED_FACTOR` 0.5, `FIRE_ON_CHILL_DAMAGE` 15.0, `ELEMENT_COLORS` (display only) |
| `godot/game/scarecrow.gd` | owns `chill_time_left` / `is_chilled()`; public `chill()`, `extinguish()`; read-only `base_speed()`, `speed_cap()`, `physical_factor()` (1.0); `hit()` applies the element rules; chill counts down in `_physics_process` (stops while paused) |
| `godot/game/crowd_steering.gd` | seek and combine use `speed_cap()`; `steer()` truncates at `base_speed()`. Still the only writer of `velocity`. Brake zone unchanged |
| `godot/game/archer.gd` | `current_element` (only writer), `_unhandled_input` cycles on `element_next`, `reset_element()`, `_fire_at()` stamps the arrow's element at release |
| `godot/game/arrow.gd` | `_ready()` tints `$Sprite.modulate` for lightning/ice only; a fire arrow's modulate is never written |
| `godot/game/main.gd` | `reset()` calls `archer.reset_element()` |
| `godot/game/main.tscn` | new `HUD/Element` Label ("Arrow: FIRE"); `Controls` text gains "Space: switch arrow". No node added under `World` |
| `godot/game/hud.gd` | reads `game.archer.current_element` into `HUD/Element` (text and colour); sets `accessibility_name` if the property exists |
| `scripts/run-all.sh` | three new suites at 30/60/144 in the `game` list |
| `README.md` | Controls row for Space; three rule lines |
| new `godot/tests/test_elements.gd` | scarecrow row of the damage table, status timing (30 checks) |
| new `godot/tests/test_element_input.gd` | Space by real key events (14 checks) |
| new `godot/tests/test_chill_steering.gd` | chill through steering, bounds only (10 checks) |
| new `evidence/a10-run1/summary.txt` | the run-all summary below |
| `logs/` | every log rewritten by run-all; only one tracked log differs in content (below); nine new logs |

Not touched: `godot/shaders/`, `scripts/run-test.sh`, `teach/`, the A7 clips, `steering.gd`, `steering_debug.gd`.

## Exact commands and real results

```bash
./scripts/run-all.sh evidence/a10-run1/summary.txt
```
50 rows, `not as expected: 0`. The 41 earlier rows are byte-identical to the baseline (checked with
`grep -vE 'test_elements|test_element_input|test_chill_steering|not as expected' ... | diff` against
the baseline minus its last line: no output). New rows:

```
yes  godot     test_elements                  @30   exit=0 pass=30 fail=0 errlines=0 | RESULT test_elements: 30 passed, 0 failed
yes  godot     test_elements                  @60   exit=0 pass=30 fail=0 errlines=0 | RESULT test_elements: 30 passed, 0 failed
yes  godot     test_elements                  @144  exit=0 pass=30 fail=0 errlines=0 | RESULT test_elements: 30 passed, 0 failed
yes  godot     test_element_input             @30   exit=0 pass=14 fail=0 errlines=0 | RESULT test_element_input: 14 passed, 0 failed
yes  godot     test_element_input             @60   exit=0 pass=14 fail=0 errlines=0 | RESULT test_element_input: 14 passed, 0 failed
yes  godot     test_element_input             @144  exit=0 pass=14 fail=0 errlines=0 | RESULT test_element_input: 14 passed, 0 failed
yes  godot     test_chill_steering            @30   exit=0 pass=10 fail=0 errlines=0 | RESULT test_chill_steering: 10 passed, 0 failed
yes  godot     test_chill_steering            @60   exit=0 pass=10 fail=0 errlines=0 | RESULT test_chill_steering: 10 passed, 0 failed
yes  godot     test_chill_steering            @144  exit=0 pass=10 fail=0 errlines=0 | RESULT test_chill_steering: 10 passed, 0 failed
```

After run-all, one check *label* in `test_elements.gd` was reworded ("40 - 10 - 25 = 5" →
"40 - 10 - (10 + 15) = 5"; no logic change) and the suite was rerun:
`./scripts/run-test.sh test_elements.gd 30|60|144` → `RESULT test_elements: 30 passed, 0 failed` at
each rate, 0 lines matching `SCRIPT ERROR|SHADER ERROR|Failed loading resource|ERROR:`. The three
logs in `logs/` are from that rerun; the summary rows are from run-all (same counts).

**Error lines:** none. Every log in the run has `errlines=0`; no `SCRIPT ERROR`, `SHADER ERROR`,
`Failed loading resource` or other `ERROR:` line. (During development, two parse errors in my own new
tests, a guessed `ClassDB.class_has_property` that does not exist and an untyped-Array inference, were
fixed before the recorded runs.)

**Log diff against git:** `git diff --stat -- logs/` → only
`logs/godot_test_scarecrow_walk_readback_60fps.log | 4 ++--`. The two changed lines are
`PASS walk/hold track node "Sprite" resolves (Sprite:<Sprite2D#30786192850>)` →
`<Sprite2D#30802970067>`: the printed instance id of the scarecrow's Sprite2D. Object ids depend on
how many objects were created before it; the new input action, the new HUD Label and the new
Tuning dictionary shift them. Same PASS, same count — the A9 step D effect CLAUDE.md records.

## Measured facts the next run may rely on

- A lone chilled scarecrow's speed per tick after the hit: 43, 41, …, 23, 22.5 (12 ticks, 0.2 s), then
  22.5 until the chill ends at 3.000 s, then back to 45 the same way. Max |Δv| 2.000000 px/s per tick
  (lone), 2.000001 (pair, float residue, under the 1e-3 tolerance). Identical at 30/60/144.
- Unchilled, `speed_cap() == base_speed() == 45.0` exactly; the A9 pins and steering rules are unchanged.
- `Control.accessibility_name` exists in 4.7.2 (`ClassDB.class_get_property_list("Control")`, printed by
  `test_element_input`); `HUD/Element` has it set to "Current arrow element".
- `ClassDB.class_has_property` does **not** exist in 4.7.2 (parse error).
- `_unhandled_input` is not delivered to the archer while the tree is paused or after `World` is disabled
  (Space test passes with no explicit guard).
- Scarecrow row (each cell from 40 HP, hits in one tick): fire 30 + Burning 4 s; lightning 30; ice 30 +
  Chilled 3 s; ice→fire 5, no status; ice→lightning 20 chilled; ice→ice 20 chilled 3 s; fire→fire 20
  burning 4 s; fire→lightning 20 burning; fire→ice 20, burning_ended ×1, chilled 3 s.
- Room for run 2: new enemy types `extends Scarecrow` and override `base_speed()`, `physical_factor()`
  and the element handling in `hit()`; CrowdSteering already reads per-enemy `speed_cap()` / `base_speed()`.

## Unverified / for Rui

- **How it looks** (headless draws nothing): the lightning/ice arrow tints (whole sprite modulated by
  `ELEMENT_COLORS`), the `HUD/Element` label position (y 68–98, under Controls) and colours. Human check.
- `.uid` files for the three new test scripts were **not** created (no `--import` in this run, which
  only calls Godot through `run-test.sh`). Run `godot --headless --path godot --import` once before
  committing, and commit the `.uid` files it creates (§10.3).
- `STEER_BRAKE_ZONE` is still derived from 45 px/s; correct for run 1 (chilled is slower), must become
  per type in run 2 (§3 item 2).
- `SteeringDebug` draws the separation push scaled by `SCARECROW_SPEED`; for a chilled scarecrow the
  orange line is twice the push actually used. Debug only, not changed.
- An ice hit that kills a burning scarecrow emits `burning_ended` just before `died`; harmless for the
  embers driver (it turns emission off, then the death tail runs) but not covered by a test.
- Space while a Button has focus (§10.5 #1) cannot be tested until the menus exist (run 6).
- No playtest. The +15 and 0.5 numbers are Rui's; balance not simulated.

## Next run starts with

```bash
./scripts/run-all.sh        # expect 50 rows, "not as expected: 0", rows equal to evidence/a10-run1/summary.txt
```
