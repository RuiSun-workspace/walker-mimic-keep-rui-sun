# A9 phase-0 probes (2026-12-11)

Source: `e3ef452` (godot/ identical to tag a7 `39f3fe8`). Godot 4.7.2.stable.official.ed1daf0bf, headless,
`--fixed-fps 60`, Windows 11, AMD Ryzen 7 5800H (16 threads). Written and run by Claude Code before the
A9 brief, to give the brief measured numbers. They change no game file.

Run each from the repository root (Git Bash):

```bash
godot --headless --fixed-fps 60 --path godot --script "$(pwd -W)/evidence/a9-probes/probe_agent_count.gd"
godot --headless --fixed-fps 60 --path godot --script "$(pwd -W)/evidence/a9-probes/probe_cost_today.gd"
```

## 1. How many scarecrows are alive at once — `probe_agent_count.gd` / `.log`

The real `main.tscn` was played for whole 90-second runs with seeds 1–8 and three stand-in players. None of
them is a human player.

| Stand-in | Result | Peak alive | Peak standing at the wall | Spawned |
|---|---|---|---|---|
| idle (the archer stands still and auto-fires) | 1 won, 7 lost (at 36–62 s) | 4–8 | 2–3 | 14–41 |
| chase (holds A/D toward the scarecrow nearest the wall) | 8/8 won | 6–8 | 0 | 41 |
| nofire (archer disabled, gate refilled each tick, probe-only) | 8/8 reach 90 s | **41** | 34 | 41 |

- In play, at most **8** scarecrows are alive at once.
- **41** is the upper bound: one 90 s wave spawns 41, and in the nofire run they are all alive at the
  end. This matches the formula ∫₀⁹⁰ dt / (3 − t/60) = 60 ln 2 ≈ 41.6.
- Spawn x comes from `main.gd`'s `rng`. `_ready()` calls `rng.randomize()` (main.gd:31), so a test
  has to set `game.rng.seed` after `reset()`, which is what `tools/balance_sim.gd` does.

## 2. CPU price of today's scarecrows, with no AI — `probe_cost_today.gd`, `_run1..3.log`

Each case was built in a fresh scene: 60 warm-up frames, then 300 timed frames, measuring the
whole-frame time between `process_frame` signals. The script ran in three fresh processes. Spawning was
off, the archer was disabled, and no scarecrow reached the wall during the timing.

| Case | Mean frame µs (run 1 / 2 / 3) | Minus empty |
|---|---|---|
| empty | 4.2 / 4.3 / 4.3 | — |
| 8 scarecrows | 51.1 / 53.5 / 54.5 | 46.9 / 49.1 / 50.2 |
| 41 scarecrows | 225.8 / 215.3 / 225.8 | 221.5 / 211.0 / 221.6 |

- "Minus empty" also includes the `main.tscn` scene itself (HUD, background, disabled archer). The
  slope between 8 and 41 scarecrows isolates the scarecrows: (221.5 − 46.9) / 33 ≈ **5.3 µs per
  scarecrow per frame** today. That cost covers the walk, the burn timer, and the scarecrow's
  AnimationPlayer, WalkPresenter and effect nodes. Rendering is not included, because the renderer is
  a dummy in headless mode.
- 41 scarecrows cost about 0.22 ms per frame against a 16.7 ms frame at 60 fps.
- The A9 AI's price is the extra over these numbers, at the same agent count and with the debug
  view off. The A9 cost script must re-measure this "AI off" case itself rather than reuse these
  numbers.

## 3. Facts from reading the code (not probes)

- **Tick order** (main.tscn:9-28): `Main._physics_process` (spawning) → `World/Enemies` children (each
  scarecrow moves itself, scarecrow.gd:68) → `World/Arrows` → `World/Archer` → `World/Effects`.
  A behaviour that reads the positions of other scarecrows (separation, for example) would see some
  of them already moved this tick and some not. The result would depend on child order unless
  every agent's decision is computed before any agent moves.
- **Scarecrow movement today:** only `position.y += SCARECROW_SPEED * delta` up to `SCARECROW_STOP_Y`
  530 (scarecrow.gd:68-69). There is no x movement and no awareness of other scarecrows, so they
  overlap freely.
- **Keys in use** (project.godot `[input]`): A, D, Left, Right (move), P and Esc (pause), R and Enter
  (restart). F1–F12 are free for a debug-view toggle action.
