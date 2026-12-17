# HANDOFF — A10 run 2 (Enemies), 2026-12-17

Written by the run-2 build session (Claude, Opus 5.5). Task: CHANGE-BRIEF.md §12 run 2 with Revisions 1
and 2: wooden-shield scarecrow, iron, water slime, per-enemy steering, the full damage table, plus the
presentation Rui asked for after playing run 1 (ice and lightning hit effects, status display). Plan:
`sessions/a10/session-2-plan.*`. Nothing was committed. Run 1's handoff is at `git show HEAD:HANDOFF.md`.

## Start-of-run check

`./scripts/run-all.sh <scratchpad>/pre-summary.txt` before any edit: 50 rows, `not as expected: 0`,
`diff` against `evidence/a10-run1/summary.txt` printed nothing; `git diff --stat -- logs/` empty.

## Deviations from the approved plan (read these first)

1. **No PNG sprites.** The sandbox refused to run any Godot tool script directly (only
   `./scripts/run-test.sh` and the exact `godot --headless --path godot --import` were allowed), so the
   planned `tools/make_enemy_sprites.gd` could not be run. I deleted it, unrun, and drew the stand-ins in
   code instead: `game/enemy_body.gd` (`_draw()`, pose read from the sibling Sprite's `frame`, which the
   A7 AnimationPlayer still writes). Iron and the slime hide the inherited straw Sprite. The shield
   enemy shows the straw Sprite plus a drawn shield while the shield stands. No PNG or `.import` was
   added. A later run can swap them for PNG sheets. ATTRIBUTION.md labels all three as stand-ins.
2. **The import ran twice.** Rui approved one import (Q9). My first call was meant as a permission
   probe, but it was allowed and ran a full import *before* the three enemy scenes existed. Its console
   output had three `SCRIPT ERROR: Parse Error: Preload file "res://game/…tscn" does not exist`
   (`main.gd:14-16`) and `ERROR: Failed to load script "res://game/main.gd"`. Those came from the
   editor import of a half-written project and are not in any test log. That output was not saved.
   After all files existed I ran it once more, with the log kept:
   `godot --headless --path godot --import > evidence/a10-run2/import.log 2>&1`. That log has no
   `ERROR`, `WARNING` or `Failed` line.
3. **Preview-check seed.** The preview smoke check (`test_element_effects`) first used seed 7. Seed 7's
   first 24 interleaved `randi_range(0,4)`/`randf_range` draws never give 4 (slime): printed
   `[3,1,1,0,3,0,0,1,2,1,2,0,1,0,0,2,0,2,2,3,2,2,2,1]`, with a 1000-draw histogram
   `[209,202,197,203,189]`, so the RNG is fine. I changed the fixture to seed 1 (30 s), which spawns all
   four types. This is a fixture of a preview check, not a brief claim.

## Files changed

| File | Change |
|---|---|
| `godot/game/tuning.gd` | new constants for shield (speed 40, 5 s to break, gate 5 *assumed*), iron (120 HP, 20 px/s, gate 10, armour 0.2, conduction 20), slime (50 HP, 130 px/s, gate 8, conduction 10), freeze 3 s, immunity 2 s, a radius per type (all 56); `static func brake_zone(speed)` |
| `godot/game/scarecrow.gd` | base of every type. Hooks: `enemy_type()`, `max_hp()`, `base_speed()`, `speed_cap()`, `physical_factor()`, `conduction_bonus()`, `gate_dps()`, `steer_radius()`, `raises_straw_chips()`, `is_frozen()`, `is_freeze_immune()`, `is_shield_standing()`, `is_shield_burning()`, `_apply_element()`, `_tick_statuses()`. `_init()` sets `hp` and the initial `velocity` from the hooks. New signal `struck(position, element, conducted)`. A frozen enemy never moves, and gate damage of 0 emits nothing. Straw numbers unchanged |
| new `godot/game/shield_scarecrow.gd` + `.tscn` | `ShieldScarecrow` (`shield_burn_left`, `shield_burning`, signals `shield_ignited/extinguished/fell`); the scene inherits `scarecrow.tscn` and adds `Body` (look `shield`) and `ShieldEmbers` (the unchanged `burning_embers.tscn`) |
| new `godot/game/iron.gd` + `.tscn` | `Iron`; the scene inherits `scarecrow.tscn`, hides `Sprite`, and adds `Body` (look `iron`) |
| new `godot/game/water_slime.gd` + `.tscn` | `WaterSlime` (`freeze_time_left`, `freeze_immune_left`, signals `frozen_started/thawed`); the scene inherits `scarecrow.tscn`, hides `Sprite`, and adds `Body` (look `slime`) |
| new `godot/game/enemy_body.gd` | the drawn stand-in looks (deviation 1) |
| new `godot/game/status_view.gd` | `StatusView` draws chilled / frozen / immune / shield bar. `display_state()` is for tests |
| `godot/game/scarecrow.tscn` | two new children: `ElementHitSpawner`, `StatusView` (`z_index 1`). `load_steps` 14 → 16. Nothing else changed |
| `godot/game/crowd_steering.gd` | brake zone from each enemy's own `base_speed()`; `Steering.separation_radii` with each enemy's radius. A frozen enemy's velocity is set to 0 at once (**the only force-limit exception, Revision 2.1**, stated in the header); a frozen enemy pushes others only sideways |
| `godot/game/steering.gd` | new `separation_radii()` (pair radius = mean). `separation()` untouched |
| `godot/game/steering_debug.gd` | push scaled by `push_scale(s)` = 2 × `speed_cap()` (run 1's 2× line for a chilled enemy, fixed); each enemy's own radius; frozen enemies drawn grey like wall-standers |
| `godot/game/main.gd` | `ENEMY_SCENES`; `spawn_scarecrow(at, type := &"scarecrow")`; `spawn_table` (empty = today's wave, same rng calls); `_spawn_pack(type)`; `_spawn_from_table()` |
| `godot/effects/impact_spawner.gd` | if the enemy's `raises_straw_chips()` is false (iron, slime), only the Flash emits and the burst frees on `Flash.finished` (Revision 2.4). `impact_burst.tscn` untouched |
| new `godot/effects/element_hit.gd`, `ice_hit.tscn`, `lightning_hit.tscn`, `element_hit_spawner.gd` | ice and lightning hit effects under `World/Effects`; a conducting lightning hit draws a bigger branched bolt plus a spark ring |
| new `godot/effects/shield_embers_driver.gd` | shield flames: emitting exactly while `is_shield_burning()` |
| new `godot/previews/enemy_playground.gd` + `.tscn` | the temporary way to play the new enemies: `main.tscn` with `spawn_table = [scarecrow, scarecrow, shield, iron, slime]` |
| new `godot/tests/test_enemy_table.gd` (115 checks), `test_enemy_steering.gd` (30), `test_element_effects.gd` (27) | see below |
| `scripts/run-all.sh` | the three suites at 30/60/144 |
| `README.md` | enemy rule lines and how to launch the playground (only those) |
| `godot/assets/sprites/ATTRIBUTION.md` | A10 run 2 section: the three code-drawn stand-ins, labelled stand-ins |
| new `evidence/a10-run2/summary.txt`, `evidence/a10-run2/import.log` | |
| `logs/` | rewritten by run-all; one tracked log changed (below); nine new logs |

**`.uid` files created by the import** (all new, all should be committed):
`godot/effects/element_hit.gd.uid`, `godot/effects/element_hit_spawner.gd.uid`,
`godot/effects/shield_embers_driver.gd.uid`, `godot/game/enemy_body.gd.uid`, `godot/game/iron.gd.uid`,
`godot/game/shield_scarecrow.gd.uid`, `godot/game/status_view.gd.uid`, `godot/game/water_slime.gd.uid`,
`godot/previews/enemy_playground.gd.uid`, `godot/tests/test_element_effects.gd.uid`,
`godot/tests/test_enemy_steering.gd.uid`, `godot/tests/test_enemy_table.gd.uid`.
Most of these were first created by the premature import, the rest by the logged one. Neither import
created a `.uid` for the `.tscn` files (scenes carry no uid header here). The premature import also
created `.uid` files for my unused `make_enemy_sprites.gd` and `shield_sprite.gd`; I deleted them along
with those two scripts.

Not touched: `godot/shaders/`, `scripts/run-test.sh`, `teach/`, the A7 clips, `effects/impact_burst.tscn`,
`effects/burning_embers.tscn`, `effects/burning_embers_driver.gd`, `game/burning_tint.gd`,
`game/archer.gd`, `game/arrow.gd`, `game/hud.gd`. Checked with `git diff --stat HEAD -- godot/shaders/
scripts/run-test.sh teach/ godot/effects/impact_burst.tscn godot/effects/burning_embers.tscn
godot/effects/burning_embers_driver.gd` (empty) and `git status` (nothing untracked there).
**No shader parameter is set anywhere** (`burn_mix` is still written only by `burning_tint.gd`).

## Exact commands and real results

```bash
./scripts/run-all.sh evidence/a10-run2/summary.txt
```
59 rows, `not as expected: 0`, every row `errlines=0`. The 50 earlier rows are byte-identical to run 1
(`grep -vE 'test_enemy_table|test_enemy_steering|test_element_effects' evidence/a10-run2/summary.txt |
diff - evidence/a10-run1/summary.txt` printed nothing; the last line, `not as expected: 0`, matches too).
New rows:

```
yes  godot     test_enemy_table               @30   exit=0 pass=115 fail=0 errlines=0 | RESULT test_enemy_table: 115 passed, 0 failed
yes  godot     test_enemy_table               @60   exit=0 pass=115 fail=0 errlines=0 | RESULT test_enemy_table: 115 passed, 0 failed
yes  godot     test_enemy_table               @144  exit=0 pass=115 fail=0 errlines=0 | RESULT test_enemy_table: 115 passed, 0 failed
yes  godot     test_enemy_steering            @30   exit=0 pass=30 fail=0 errlines=0 | RESULT test_enemy_steering: 30 passed, 0 failed
yes  godot     test_enemy_steering            @60   exit=0 pass=30 fail=0 errlines=0 | RESULT test_enemy_steering: 30 passed, 0 failed
yes  godot     test_enemy_steering            @144  exit=0 pass=30 fail=0 errlines=0 | RESULT test_enemy_steering: 30 passed, 0 failed
yes  godot     test_element_effects           @30   exit=0 pass=27 fail=0 errlines=0 | RESULT test_element_effects: 27 passed, 0 failed
yes  godot     test_element_effects           @60   exit=0 pass=27 fail=0 errlines=0 | RESULT test_element_effects: 27 passed, 0 failed
yes  godot     test_element_effects           @144  exit=0 pass=27 fail=0 errlines=0 | RESULT test_element_effects: 27 passed, 0 failed
```

**Across rates:** `test_enemy_table` and `test_enemy_steering` logs are byte-identical at 30/60/144
(`diff -q` silent). `test_element_effects` differs in two printed numbers only:
- the process frames until all effects free themselves: 26 / 49 / 117. That is the render clock, about
  0.8 s at each rate.
- the shield time left printed in one PASS label: 3.9500 / 3.9833 / 4.0167 s. The `_drawn()` waits
  cover a different number of physics ticks per rate. The check itself, "progress unchanged", holds at
  every rate.

**Error lines:** no log in `logs/` has `SCRIPT ERROR`, `SHADER ERROR`, `Failed loading resource` or
any other `ERROR:` line (`grep -lE` over `logs/*.log` printed nothing). The only error lines this run
produced were in the console of the premature first import (deviation 2) and in my own drafts, all fixed
before the recorded runs:
- a test parse error (an untyped `Dictionary` value inferred with `:=`);
- four failing checks that were fixture mistakes:
  - ice on a fresh slime freezes rather than chills, so the chill case needs an immune slime;
  - `process_frame` is emitted *before* `_process`;
  - firing on the tick the chill ends is still the O2 trap;
  - the seed-7 preview draw (deviation 3).

**Log diff against git:** `git diff --stat -- logs/` showed one file,
`logs/godot_test_scarecrow_walk_readback_60fps.log | 4 ++--`:
```
-PASS walk track node "Sprite" resolves (Sprite:<Sprite2D#30802970067>)
+PASS walk track node "Sprite" resolves (Sprite:<Sprite2D#32581354963>)
-PASS hold track node "Sprite" resolves (Sprite:<Sprite2D#30802970067>)
+PASS hold track node "Sprite" resolves (Sprite:<Sprite2D#32581354963>)
```
This is the printed instance id of the scarecrow's Sprite2D, and the PASS lines and count are unchanged.
The id moved because more objects now exist before it: two new nodes and two new script resources in
`scarecrow.tscn`, plus more classes. This is the same effect as A9 step D and run 1.

## Measured facts the next run may rely on

- Damage table (each cell from a fresh enemy, all hits between two ticks; `test_enemy_table`):

  | Enemy | Cells |
  |---|---|
  | Standing shield | every cell 0 damage. Fire → shield burning (5 s left). Ice → chilled 3 s. Ice→fire → nothing (chill used up, not lit). Fire→ice → shield out, 5 s kept, chilled. Fire→fire → no change |
  | Fallen shield | the straw row exactly |
  | Iron | fire 118 · lightning 98 · ice 118 (chilled) · ice→fire 113 · ice→lightning 96 · ice→ice 116 · fire→fire 116 · fire→lightning 96 · fire→ice 116 · lightning×2 76 · never burns |
  | Slime | fire 40 · lightning 30 · ice 40 (frozen 3 s, not chilled) · ice→fire 30 (frozen) · ice→lightning 20 · ice→ice 30 (freeze not refreshed) · fire→fire 30 · fire→lightning 20 · fire→ice 30 (frozen) · lightning×2 10 |

- Timing:
  - The shield falls after 300 ticks of burning. Fire, 2 s, ice leaves 3.0000 s; the next fire hit
    falls it 180 ticks later.
  - Freeze is 180 ticks, then 120 ticks of immunity.
  - Ice on a slime frozen 1 s ago keeps `freeze_time_left` 2.0000.
  - O4 chill, then fire = 25 (reaction applies).
  - Every timer stops while paused, and `reset()` clears everything.
- Gate damage over 1 s: straw 5, shield 5, iron 10, slime 8. A chilled enemy deals the same. A frozen
  slime deals 0 over 2 s.
- Burn deaths: an ice kill of a burning scarecrow emits `burning_ended` then `died`. A burn-tick kill
  emits only `died`, because `burn_time_left` is still > 0. In both cases the A6 embers end detached
  with emission off.
- Steering:
  - `brake_zone(45) == STEER_BRAKE_ZONE` exactly. The other zones: iron 31.33, shield 41.33,
    slime 168.83 px.
  - `separation_radii` equals `separation` exactly, on 14 of 14 agents.
  - A lone enemy of each type walks at exactly (0, own speed).
  - A lone slime from x 60 (inside its zone) reaches the wall after 264 ticks (570/130 s = 263.08).
  - Chill settle times, derived as (top − top/2)/120 and printed in the log: iron 0.0833 s, shield
    0.1667 s, slime 0.5417 s (not 1.1 s, Revision 2.6). Max |dv| is 2.000000 for each.
  - Freeze: velocity is (0,0) on the tick after the hit (|dv| 130, the one exception), with 0 px of
    movement for 180 ticks. The thaw ramp 0 → 130 takes 1.0833 s with |dv| ≤ 2.
  - A frozen slime inside a pack moves 0 px; the other two pass it (closest approach 25.48 px).
  - Slime packs at either edge stay in x [60, 142.47] / [1137.53, 1220]. They never move outward
    inside the 168.83 px zone.
  - A mixed crowd of 7 reaches the wall in 12 s with every limit held; the closest two enemies came
    was 12.473 px. Rui's §6 audit should look at this.
- Presentation:
  - Every hit still makes one A6 burst. Straw chips appear only on straw and the shield.
  - Ice adds one `IceHit`. Lightning adds one `LightningHit`, conducting on iron and the slime.
  - All effects free themselves.
  - The shield's flames stop on the first drawn frame after an ice hit and when the shield falls.
  - `StatusView.display_state()` follows the timers (for example chill 0.5, freeze 0.5 and shield
    0.3 used, 1.5 s in).
- `main.tscn` with an empty `spawn_table` is today's wave. The A9 and A7 pins, rules, scenarios and
  game tests are unchanged.

## Unverified / for Rui

- **How it looks.** Headless draws nothing, so every look is a human check: the three stand-in bodies
  (can the four types be told apart in a crowd?), the hit effects, the status ring, ice block, dashed
  immunity ring and shield bar, and the shield's flames. Launch `godot --path godot
  res://previews/enemy_playground.tscn`.
- The drawn bodies follow the walk only through `Sprite.frame`. The shield disk's bob is approximate.
  The slime is drawn round the hit centre, not on the straw scarecrow's feet line.
- **Cost not measured.** `StatusView` and `EnemyBody` call `queue_redraw()` every frame on every enemy.
  `cost_effects.gd` / `cost_steering.gd` were not run this time.
- Shield gate damage of 5 /s is still Claude's assumption (§2.4). All new numbers are Rui's to tune
  (T3).
- Nearest-target aiming still fires at a frozen slime while another one runs (§10, a Claude failure
  case). It was not changed and not tested.
- The cast `as Scarecrow` now covers all four types. Arrows hit every type within `ARROW_HIT_RADIUS`
  26 px of its centre.
- No balance simulation. Encounters, modes, cards and menus are later runs.

## Next run starts with

```bash
./scripts/run-all.sh        # expect 59 rows, "not as expected: 0", rows equal to evidence/a10-run2/summary.txt
```
