# CLAUDE.md — Mimic Keep

Updated for Assignment 10 on 2026-12-16 by Claude (the A9 version: `git show a9:CLAUDE.md`).

## Start of every run

1. Read this file, then `HANDOFF.md` (written by the previous run; absent before run 1), `README.md`,
   `CHANGE-BRIEF.md` (imported below), `godot/project.godot`, and every script and test the task touches.
2. Rerun every test `HANDOFF.md` lists (before run 1: `./scripts/run-all.sh`). If any fails, stop and report.
3. End the run by rewriting `HANDOFF.md`: files changed, exact test commands and their real results, what
   the next run may rely on, what is unverified.

## Project context

- **Engine:** Godot 4.7.2 stable, `4.7.2.stable.official.ed1daf0bf`. **Renderer:** Forward+, the default, so
  `rendering_method` is absent (`config/features` "4.7", "Forward Plus"). Physics 60/s. Windows 11.
- **Game:** `godot/game/`. `main.tscn` / `main.gd` own the run (state PLAYING/WON/LOST, gate HP, elapsed
  time, kills, spawning, `rng`, pack spawns). `archer.gd` moves on A/D and auto-fires at the nearest enemy in
  a 120° upward cone (`nearest_target()`); `arrow.gd` hits the first enemy within `ARROW_HIT_RADIUS` and calls
  `Scarecrow.hit(damage, element)`; `scarecrow.gd` owns HP, Burning and the walk; `hud.gd` owns the labels
  and pause (Esc/P). Every gameplay number is in `tuning.gd`.
- **A9 technique (steering):** `World/CrowdSteering` (`crowd_steering.gd`, first child of `World`) decides every
  walking scarecrow's velocity from one snapshot, then they move (seek down + hybrid separation, force limit,
  edge brake zone); `steering.gd` holds the pure functions; `World/SteeringDebug` (F3) only draws.
- **Other layers:** `godot/shaders/` (A5, Rui's), A6 effects (impact burst, burning embers), A7 archer rig
  with AnimationTree and scarecrow walk sheet, `godot/showcase/` (A5 shield room), `godot/tools/`,
  `godot/previews/` (A9 scenario scenes), `teach/solution` and `teach/starter` (A9 teaching package).

## Checks — always through scripts/run-test.sh, from the repository root

`scripts/run-test.sh <test.gd> <fps|realtime> [timeout-s=120]` runs `godot --headless [--fixed-fps <fps>]
--path "${GODOT_PROJECT:-godot}" --script res://tests/<test>`, tees `logs/<project>_<test>_<fps>fps.log`, and
exits 1 on a non-zero exit or on `SHADER ERROR` / `SCRIPT ERROR` / `Failed loading resource`.

**A10 run 5: never start Godot without the scratch user:// folder.** On Windows, user:// is
`%APPDATA%\Godot\app_userdata\Mimic Keep`; a plain headless run writes and rotates logs there
(`evidence/a10-run5/appdata-override-check.md`). `scripts/scratch-env.sh` points `APPDATA` at
`../scratch-home`; `run-all.sh`, `run-one.sh` and `import.sh` source it. Use `./scripts/run-one.sh` (same
arguments as `run-test.sh`) for a single rerun and `./scripts/import.sh [log]` for the import; do not
call `run-test.sh` or `godot` directly.

```bash
./scripts/import.sh [import.log]              # fresh clone or emptied godot/.godot (scratch user://)
./scripts/run-one.sh <test.gd> <fps> [timeout] # one test (scratch user://)
./scripts/run-all.sh [summary.txt]            # every check below, one line each, "not as expected: 0" at the end
```
`run-all.sh` runs the 29 game runs (the A5–A9 suites; `test_burning_tint`, `test_wall_targeting`,
`test_pins_a9`, `test_steering_rules` at 30/60/144, the rest at 60), then the six `teach/` checks with
`GODOT_PROJECT=teach/solution` (must pass) and `teach/starter` (must fail on an assertion, except
`smoke_scenes`). The A10 baseline at `f54e58a` is `evidence/a10-baseline/summary.txt`; counts must stay
identical unless the brief or HANDOFF.md explains the change. Add each new suite to the `game` list in
`run-all.sh` with its rates (frame-counted tests at 30, 60 and 144). Cost scripts are measurements:
`./scripts/run-test.sh cost_effects.gd 60 300`, `./scripts/run-test.sh cost_steering.gd 60 300`.

A run is clean only if every test exits 0 and its log has no `SCRIPT ERROR`, `SHADER ERROR` or
`Failed loading resource`; list every other `ERROR:` line and say what it means.

## Headless facts (probed on this machine, Godot 4.7.2)

- A headless run draws nothing (display `headless`, viewport image null): how anything looks is a human check.
- Key times are 32-bit floats; compare with a tolerance. Headless `--write-movie` crashes.
- `--fixed-fps N` keeps physics at 1/60 s per tick, so physics-timed rules give the same ticks at 30/60/144.
- Adding an input action changed one log only by a printed Sprite2D instance id (A9 step D); explain such diffs.
- Seed `game.rng.seed` after `reset()` (`godot/tools/balance_sim.gd`, `test_rules.gd`).
- `Vector2(0, 0) / 0.0` = `(nan, nan)` with no error line: assert `is_finite()`. `Vector2.ZERO.normalized()` = `(0, 0)`.
- `PROCESS_MODE_ALWAYS` runs under a DISABLED parent and a paused tree.

## Current change

@CHANGE-BRIEF.md

## Ownership

- Files in `godot/shaders/` are hand-written by Rui and never edited by an agent — not created, modified,
  renamed, reformatted or deleted. If a shader looks wrong, report it and stop. `scripts/check-session.sh`
  checks that `godot/shaders/` and `scripts/run-test.sh` are unchanged.
- `teach/` is finished A9 work: never edit `teach/starter`, `teach/solution` or `teach/TUTORIAL.md`.
- Rui's, never written by an agent: design decisions and numbers in CHANGE-BRIEF.md (report a measured
  difference; Rui records a dated Revision), Rui's predictions, playtest words, FRICTIONAL experience.
- A7 clips and their state machine stay resources, never built in code at runtime.
- Never weaken an expected value or delete a failing assertion to get green.

## One authority

Exactly one node writes each property. Never add a second writer to one that has one.
- Enemy `position`: the enemy's own script (walk), set once at spawn by `main.gd`. Never steering or tests.
- Enemy `velocity`: `World/CrowdSteering` only, for walking enemies only; the enemy script only reads it.
- Enemy HP and statuses (burning, and every status the brief adds): the enemy's own script, changed through
  its public methods (`hit()`, `ignite()`, …); arrows call `hit()`, nothing else writes them.
- The current arrow element: one owner (the archer); the HUD and tests only read it.
- Spawning, `rng`, spawn counters, gate HP, run state, mode: `main.gd`. `SteeringDebug` writes no game state.
- `Scarecrow/Sprite.frame`: `Scarecrow/AnimationPlayer`; `burning_tint.gd` writes only `burn_mix`.
- Archer rig parts and `release_window`: `Archer/AnimationTree`. `Archer.position`: `archer.gd` and `reset()`.

## Godot 4 names

Godot 4.7.2 only; never Godot 3 names. If unsure a name exists, say so instead of guessing.
- Vector2 `limit_length()` (not `clamped()`), `normalized()`, `length()`, `distance_to()`, `is_finite()`.
- `_draw()` + `queue_redraw()` (not `update()`); `draw_line`, `draw_arc`, `draw_circle(position, radius, color,
  filled, width, antialiased)`. Text a player must read goes in a `Label`/`Button`, not `draw_string`.
- Test input: `InputEventKey.new()`, `physical_keycode` (not `scancode`), `pressed`, `Input.parse_input_event()`.
- `process_mode = PROCESS_MODE_DISABLED` (not `pause_mode`), `Time.get_ticks_usec()`, `grab_focus.call_deferred()`.

## Rules for agent runs

- Do not open a Godot window. Do not commit. Do not run `git` commands that change anything.
- No test touches the real `user://`; a save path must be injectable (CHANGE-BRIEF.md §7).
- No process control from inside Godot (`OS.execute`, `OS.kill`, `OS.create_process`).
