# CLAUDE.md — Mimic Keep

## Project context

- **Engine:** Godot 4.7.2 stable, `4.7.2.stable.official.ed1daf0bf` (README.md:18). **Renderer:** Forward+, the
  default, so `rendering_method` is absent (README.md:19-20; `config/features` "4.7", "Forward Plus",
  godot/project.godot:16). Physics 60/s: no `physics_ticks_per_second` key. No `AGENTS.md`, so no `@AGENTS.md` line.
- **AI character: the scarecrows** (CHANGE-BRIEF.md:58-67). **Today** nothing decides: each steps
  `position.y = minf(y + SCARECROW_SPEED * delta, SCARECROW_STOP_Y)` (45 px/s to y 530; scarecrow.gd:65-69,
  tuning.gd:18, :24), no x motion, blind to the others; `main.gd` spawns one at `rng` x in [60, 1220], y −40
  (main.gd:75-79), `rng.randomize()` in `_ready` (:31). Tick order: `Main` → `World/Enemies` → `Arrows` →
  `Archer` → `Effects` (main.tscn:9-28; evidence/a9-probes/summary.md §3).
- **The brief adds** (CHANGE-BRIEF.md:154-177; none exists yet): `godot/game/steering.gd` (`class_name Steering`:
  `seek`, `separation`, `combine`, `steer`); `World/CrowdSteering` (`crowd_steering.gd`, first child of `World`,
  decide-then-move); `velocity` on `scarecrow.gd`; `World/SteeringDebug` (`steering_debug.gd`, Node2D, hidden,
  action `toggle_ai_debug` = F3); pack spawner in `main.gd`; constants in `tuning.gd`; previews
  `godot/previews/crowd_preview.tscn`, `wall_arrival_preview.tscn`; `teach/solution/`, `teach/starter/` (:245-276).

### Checks — always through scripts/run-test.sh, from the repository root
`scripts/run-test.sh <test.gd> <fps|realtime> [timeout-s=120]` runs `godot --headless [--fixed-fps <fps>] --path
"${GODOT_PROJECT:-godot}" --script res://tests/<test>`, tees `logs/<basename of project>_<test>_<fps>fps.log`, exits 1
on a non-zero exit or `SHADER ERROR` / `SCRIPT ERROR` / `Failed loading resource` (scripts/run-test.sh:2, :5, :7-16).

**Game (godot/)** — the 21 baseline runs at their pinned rates (evidence/a9-baseline/summary.txt:7-27, run-baseline.sh:4-15):
```bash
godot --headless --path godot --import        # fresh clone / emptied godot/.godot (README.md:69)
for t in test_rules test_input test_materials normal_map_check test_impact_burst_config test_impact_burst_state \
    test_burning_embers_config test_burning_embers_state test_pins_a7 test_scarecrow_sheet \
    test_scarecrow_walk_readback test_archer_parts test_archer_shot_readback test_archer_state_machine \
    test_archer_edges; do ./scripts/run-test.sh $t.gd 60; done                  # logs/godot_<t>_60fps.log
for t in test_burning_tint test_wall_targeting; do for f in 30 60 144; do
    ./scripts/run-test.sh $t.gd $f; done; done                                 # logs/godot_<t>_<f>fps.log
```
Passed/failed in order: 23, 14, 132, 9, 128, 29, 156, 54, 38, 36, 68, 13, 166, 107, 325 / 0; burning_tint 49/0,
wall_targeting 10/0 per rate; logs unchanged (summary.txt:4). New (CHANGE-BRIEF.md:215-224): `test_steering_rules.gd`
at 30/60/144; `test_steering_scenarios.gd`, `test_steering_game.gd`, `cost_steering.gd` at 60 → `logs/godot_<name>_<fps>fps.log`.
`cost_steering.gd`: its 3 fresh-process runs (brief §4.4) overwrite one log; copy it to `evidence/a9-cost/run<N>.log` each time.

**Solution and starter** — do not exist yet; check names come in Step 3 (CHANGE-BRIEF.md:280-282). Command form
(CHANGE-BRIEF.md:271-274; log name from run-test.sh:12). One file per check, the same in both `tests/` (:268-269):
```bash
GODOT_PROJECT=teach/solution ./scripts/run-test.sh <check>.gd 60   # logs/solution_<check>_60fps.log
GODOT_PROJECT=teach/starter  ./scripts/run-test.sh <check>.gd 60   # logs/starter_<check>_60fps.log
```

### Headless facts (probed on this machine, Godot 4.7.2)
A7 (logs in evidence/a7-probes/):
- A headless run advances clips and reads their structure. It draws nothing, so whether the motion
  reads is not observable here (probe_headless.log: display `headless`, viewport image null).
- Key times are 32-bit floats; compare them with a tolerance (a saved `.tres` reads 8/30 as 0.26666668).
- `value_track_get_update_mode` applies only to value tracks (elsewhere: `ERROR:` unseen by run-test.sh, returns 0).
- Frame strips come from a windowed Movie Maker run, which I start (headless `--write-movie` crashes).
- `travel("shoot")` → `archer.gd` reads the 8/30 s key 18 ticks later, `.tres` clip too;
  `playback.start("idle")` acts in the same tick (probe_tick_order_tres.log, prompts/a7/probes/).

A9 (evidence/a9-probes/summary.md, section in brackets; logs beside it and in proto/logs/):
- Peak alive 8 in play, ≤ 41 per wave, also with packs ×3 (§1, §5.1). Seed `game.rng.seed` after `reset()`
  (§1; godot/tools/balance_sim.gd:30, test_rules.gd:93). A node at `World` index 0 runs before every scarecrow (proto.diff:22-26).
- Cost ≈ 5.3 µs/scarecrow/frame today; hybrid R 56 adds ≈ 7.1 µs each at 41, quadratic; rendering uncounted (§2, §4.3).
- Moving by `velocity` (0, 45) is tick-identical to today; all 21 logs stayed identical with the prototype (§4.1, §5.3).
- Pure 2-D separation strands 4 of 12 above wall-standers for 60 s; hybrid lands all by 14.4 s, min walking
  pair 44.1 px (§4.2). A drop onto a wall-stander lands 38.0 px aside; a pack is ≥ 40 px apart at tick 46 (§5.2).
- The prototype's coincident tie-break by child index would fail R6; use a spawn index (§5 Limits).
- `Vector2(0, 0) / 0.0` = `(nan, nan)` with no error line (run-test.sh misses it: assert `is_finite()`);
  `Vector2.ZERO.normalized()` = `(0, 0)`, silently (probe_names.log).

## Current change

@CHANGE-BRIEF.md

## Ownership

- Files in `godot/shaders/` are hand-written by Rui and never edited by an agent — not created,
  modified, renamed, reformatted or deleted. If a shader looks wrong, report it and stop.
  `scripts/check-session.sh` checks `godot/shaders/` and `scripts/run-test.sh` are unchanged (:29-33).
- Rui's, never edited by an agent: the tutorial prose `teach/TUTORIAL.md`, the learning objectives
  (CHANGE-BRIEF.md §3), the exercise designs (§5) and the predicted learner challenges (§6). If one seems
  wrong or a measured number differs, report it; Rui records changes as a dated Revision (:280-282, :446).
- A7 clips and their state machine stay resources, never built in code at runtime (no `Animation.new()` etc.).

## One authority

Exactly one node writes each property. Never add a second writer to one that has one.
- `Scarecrow.position`: `scarecrow.gd` only (walking: `x += velocity.x * delta`, `y = minf(…, 530)`; today :68),
  set once at spawn by `Game.spawn_scarecrow()` (main.gd:54); never steering, debug or tests (CHANGE-BRIEF.md:161-163).
- `Scarecrow.velocity`: `World/CrowdSteering` only, for walking scarecrows only; it starts at the declared
  `Vector2(0, SCARECROW_SPEED)`, and `scarecrow.gd` only reads it (CHANGE-BRIEF.md:158-163).
- `SteeringDebug` writes no game state (:164-166). Spawning, `rng`, spawn counter, gate HP, run state: `main.gd` (:202-205).
- `Scarecrow/Sprite.frame`: `Scarecrow/AnimationPlayer` (`walk`, `hold`). `WalkPresenter` only calls
  `play()` from `at_wall`; `burning_tint.gd` writes only the material's `burn_mix` (burning_tint.gd:13).
- Rig parts and `Archer.release_window`: `Archer/AnimationTree` (`archer.gd` only reads `release_window`).
  `Archer.position`: `archer.gd` and `main.gd` `reset()` (:45). State machine state: only `archer.gd`.

## Godot 4 names

Godot 4.7.2 only; never Godot 3 names.
- Vector2 `limit_length(max)` (not Godot 3 `clamped()`), `normalized()`, `length()`, `distance_to()`; the first
  two ran on this build (proto/steering_proto.gd.txt:30, :42-44); `is_finite()`, `Vector2.is_finite()` exist.
- Overlay: Node2D `_draw()` + `queue_redraw()` (not Godot 3 `update()`); `draw_line(from, to, color, width,
  antialiased)`, `draw_arc(center, radius, start_angle, end_angle, point_count, color, width, antialiased)`, `draw_circle(
  position, radius, color, filled, width, antialiased)`. Test input: `InputEventKey.new()`, `physical_keycode` (not
  `scancode`; `KEY_F3` = 4194334), `pressed`, `Input.parse_input_event(ev)` (test_input.gd:47-51; names: probe_names.log).
- `process_mode = PROCESS_MODE_DISABLED` (not `pause_mode`; main.gd:96), `move_child()`, `Time.get_ticks_usec()`
  (not `OS.get_ticks_usec`; probe_cost_today.gd:66). A7 animation names: `git show 996d07d:CLAUDE.md`.

## Out of scope

- The archer (`archer.gd`, rig, clips, state machine), the four input actions; new `toggle_ai_debug` only toggles the view.
- Hits and collision (`arrow.gd`), HP, burn, damage, gate DPS, win/loss, pause, `hud.gd`, the A6 effects, the
  A7 clips and `WalkPresenter`, `godot/shaders/`, `scripts/run-test.sh`; changing the 21 earlier runs or logs.
- Gameplay beyond steering and the R9 packs; spawning before `PACK_START` exactly as today. No "arrive"
  slow-down, no upward step, no motion once at the wall, no randomness inside steering.
- `NavigationAgent2D` / RVO as the technique; tests that call `Steering` or `CrowdSteering` directly
  (CHANGE-BRIEF.md:226-227); game art in `teach/` (greybox only, :247-249); GDD systems (README.md:254-261).

## Unconfirmed

- `teach/` check names, distances, times, and whether it needs `--import` first (Step 3). README.md:90 (old log name).
- Which script handles `toggle_ai_debug`; `CrowdSteering`/`SteeringDebug` in `main.tscn` or added in code (Step 2 plan).
