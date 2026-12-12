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

## 4. Design probes with a throw-away steering prototype (2026-12-12, after Rui chose steering)

These ran in a scratch git worktree only. Nothing here is in `godot/`. The prototype is
`proto/steering_proto.gd.txt`, and `proto/proto.diff` holds its 3-line hooks in `scarecrow.gd` and
`main.gd`. In the prototype, each walking scarecrow seeks the wall point straight below it, and
separates from scarecrows within R. A decide-then-move node, the first child of `World`, sets every
velocity before any scarecrow moves. The speed cap is 45 px/s, `W_SEP` 2, `MAX_FORCE` 120 px/s².
Scarecrows at the wall do not move.

The probe is `proto/probe_steering_proto.gd`, and every log is in `proto/logs/`. The `steer_*` logs
came from earlier versions of the probe and the prototype (no `MODE` switch, no stacked or chase
metrics). The `steer2_*` logs came from the final versions, which are the ones saved here.

**4.1 Earlier tests.** For R = 0, 40, 48, 56 and 64 with the first (2-D) prototype, all 21 baseline runs
exited 0, and every log equals the committed baseline ignoring CR (`proto/logs/sweep_R*.txt`). R = 0
also shows that moving by a `velocity` of (0, 45) is tick-for-tick identical to today's step.
**Limit:** this sweep ran before the `noup`, `lateral` and `hybrid` variants existed. They must be swept
again before any of them is adopted.

**4.2 What each variant did** (R in px).

| Variant | Crowd: 12 spawned 10 px apart | Wave: seeds 1–8, nofire, at 90 s |
|---|---|---|
| off (today) | all at wall at 12.0 s; walking min distance stays 10 px; at the wall min x gap 0 px | 34 at wall; 6–11 gaps < 10 px per seed |
| 2-D separation (Reynolds), R 40–64 | **4 never reach the wall in 60 s**; 146–466 upward ticks | only 24–30 of 34 reach the wall: the rest queue above it |
| 2-D + never move up (`noup`) | still 2–4 stuck | 24–31 at wall |
| lateral only, R 56 | all at wall at 13.9 s; walking min 23.8 px; wall gap ≥ 33 px | 34 at wall; 1–5 gaps < 10 |
| **hybrid** (2-D between walkers, lateral push from wall-standers, never move up), R 56 | all at wall at 14.4 s; **walking min 44.1 px**; wall gap ≥ 11.3 px; 0 upward | 34 at wall; 1–5 gaps < 10 |

- In the pure 2-D variant, a walker directly above a scarecrow at the wall is pushed up by exactly as
  much as seek pulls it down, so it stops and waits there. That is a real game change, because those
  scarecrows never attack the gate. The hybrid variant avoids it, because a scarecrow at the wall only
  pushes sideways.
- **Real-play finding.** In the chase runs (seeds 1–8, every variant, including off), no two *walking*
  on-screen scarecrows ever came within **71.6 px** of each other, and no tick had a pair under 28 px.
  Spawns are at least 1.5 s apart, which at 45 px/s is at least 67 px vertically, and the archer kills
  them before they bunch. **With today's spawner, separation only acts at the wall**, where scarecrows
  the archer missed pile up (in the idle runs of §1, 2–3 at the wall at once). For it to work while
  scarecrows walk in normal play, scarecrows must spawn close together. That would be a spawner change,
  and it is Rui's decision.

**4.3 CPU price of the hybrid prototype, R 56** (`probe_cost_today.gd`: 60 warm-up and 300 timed frames, 3 fresh processes per row, `--fixed-fps 60`).

| | 8 scarecrows, mean frame µs over empty | 41 scarecrows, mean frame µs over empty |
|---|---|---|
| prototype off (R 0) | 54.8 / 51.3 / 52.5 | 245.4 / 232.8 / 227.3 |
| hybrid R 56 | 72.8 / 75.2 / 75.0 | 539.2 / 523.2 / 522.0 |
| difference = steering | ≈ +21 µs ≈ **2.6 µs per scarecrow** | ≈ +293 µs ≈ **7.1 µs per scarecrow** |

The growth is quadratic, because every walking scarecrow checks every other scarecrow:
41 × 40 = 1640 pair checks per tick. 293 µs is 1.8 % of a 16.7 ms frame. Rendering is not counted,
because the renderer is a dummy in headless mode.

## 5. Pack spawns (2026-12-12, after Rui chose "加成群刷怪")

The prototype spawner was added to the scratch `main.gd` and is shown in `proto/proto.diff`. From
`PACK_START` on, every `PACK_EVERY`-th spawn event places `PACK_SIZE` scarecrows `PACK_GAP` px apart at
y −40, centred at an `rng` x. The next spawn then waits `PACK_MULT` normal intervals. Before
`PACK_START`, spawning is exactly as before.

**5.1 Difficulty and crowding** (`proto/probe_packs.gd`, `proto/logs/packs_*.log`, summary
`packs_summary.txt`). Seeds 1–8; packs of 3, 20 px apart, from 30 s, every 3rd spawn event.

| Config | idle wins | chase wins (gate left) | Peak alive: play / nofire | Walking on screen: ticks with a pair < 28 px; min pair |
|---|---|---|---|---|
| today (no packs, no steering) | 1/8 | 8/8 (100 ×8) | 8 / 41 | 0 %; 71.6 px |
| packs ×1, no steering | 0/8 | **0/8** (lost at 64–68 s) | 15 / 61 | 49 %; 20 px |
| packs ×1, steering | 0/8 | **0/8** | 15 / 61 | 0 %; 44.4 px |
| packs ×2, no steering | 0/8 | 0/8 (lost at 80–87 s) | 14 / 49 | 55 %; 20 px |
| packs ×2, steering | 0/8 | 0/8 | 15 / 49 | 0 %; 44.1 px |
| **packs ×3, no steering** | 0/8 | 8/8 (92–100) | 8 / 41 | **46 %**; 20 px |
| **packs ×3, steering (hybrid R 56)** | 0/8 | 8/8 (98–100) | 8 / 41 | **0 %**; 47.5 px |

- With ×1 and ×2, packs add scarecrows, and even the chase stand-in loses every seed. With **×3**, a
  pack replaces three single spawns, so the total stays 41 per wave. The chase stand-in still wins
  8/8, and the idle stand-in drops from 1/8 to 0/8.
- With packs ×3 and no steering, some walking pair is under 28 px apart (two threats read as one) on
  46 % of chase-run ticks. With steering it happens on 0 %.
- The stand-ins are scripts, not players. These numbers only rank options. Rui's playtest decides.

**5.2 Landing and fan-out, hybrid R 56** (`proto/probe_landing_and_packs.gd`, `proto/logs/landing_R*.log`).

- **A walker dropped onto a scarecrow standing at (640, 530).** At dx 0, 5, 10, 20, 30 and 40 px it lands
  **38.0**, 39.7, 41.4, 44.0, 46.7 and 49.3 px to the side, 0.03–0.30 s later than alone (12.67 s). It
  never moves up, and the scarecrow at the wall never moves. At dx 0, the spawn-order tie-break is
  what pushes it. With steering off, it lands at its own dx.
- **A pack of 3, 20 px apart, alone.** Every pair is ≥ 28 px apart at tick 23, ≥ 40 px at tick 46
  (0.77 s), and ≥ 44 px at tick 57. At 3 s the closest pair is 55.6 px. At 10 s the pack sits at x
  585 / 640 / 695. With steering off it stays 20 px apart.

**5.3 Earlier tests with the final prototype** (hybrid R 56, packs 3 / every 3rd / 20 px / ×3, from
30 s): all 21 runs exit 0, and every log equals the committed baseline ignoring CR
(`proto/logs/sweep_final.txt`).

**Limits.** The prototype's coincident-point tie-break uses the child index, not a spawn index.
Rule R6 (reversed child order must give identical positions) would therefore fail on coincident
scarecrows until the real build uses a spawn index. The price of steering does not depend on packs,
because the per-scarecrow work is the same, so §4.3 still applies. With ×3 the peak stays 41.

## 6. Godot names for the CLAUDE.md review (2026-12-12) — `probe_names.gd` / `.log`

The Step 1 agent draft listed five names as unconfirmed on 4.7.2. A probe in this build settled them:
- `Vector2.ZERO.normalized()` returns `(0, 0)` with no error, so a missing zero-distance tie-break fails
  silently and the two agents stay stacked.
- `Vector2(0, 0) / 0.0` returns `(nan, nan)` and prints **no error line**, so `run-test.sh` cannot catch a
  division by a zero distance. Checks must assert `is_finite()` on positions.
- `is_finite()` and `Vector2.is_finite()` exist. `KEY_F3` = 4194334.
- `CanvasItem.draw_circle(position, radius, color, filled, width, antialiased)`,
  `draw_arc(center, radius, start_angle, end_angle, point_count, color, width, antialiased)`,
  `draw_line(from, to, color, width, antialiased)`, `queue_redraw()`.

## 7. Why R3 fails in S2 (2026-12-12, after Step B) — `r3/`

Step B's `test_steering_scenarios` fails R3: the closest walking pair from 3 s on is **21.97 px**
(#1 and #2 at tick 849), against the brief's 40 px. The 40 px came from the prototype's 44.1 px on
the same layout (§4).

- **Same procedure, both builds.** `r3/probe_r3.gd` repeats the prototype probe's crowd procedure
  unchanged. On the game it gives 21.975 px (`r3/probe_r3_game.log`). `r3/probe_r3_proto.gd` is the
  same probe without `spawn_index`, run in the prototype worktree with R 56, hybrid; it gives 44.083 px
  (`r3/probe_r3_proto.log`). The probe's method is not the cause.
- **Where they part.** Both builds print identical positions at ticks 600 and 700. By then walker #1
  is directly above wall-stander #9 (x 612.0). By tick 780 the game has pushed #1 right (612.7) and
  the prototype has pushed it left (611.3). Walker #1 and walker #2 then fall into the gap between
  standers #9 and #10 in the game, but not in the prototype. The likely cause is the prototype's
  0.001 px dead zone (`absf(d.x) > 0.001`, else the tie-break, which pushes #1 left). The game uses
  `d.x != 0.0` instead. This is unverified: no probe isolated it.
- **The layout is a mirror-symmetric special case.** S2's 4x3 block is symmetric about x 640.
  In the game, walkers #1 and #2 stay exact mirror images: x 629.0125 and 650.9874, velocity x ±3.19.
  Each one's push from the nearer stander is equal and opposite to the other's. Their push on each
  other is purely sideways, so it cannot break the tie, and they slide together into the gap.
- **Any asymmetry removes it.** `r3/probe_r3_jitter.gd` moves each scarecrow's spawn x by a seeded
  amount of up to ±0.5 px (seeds 1–12). The closest walking pair from 3 s on is then
  **43.79–44.74 px** in all 12 runs. With seed 0 (no jitter) it is 21.97 px. Landing stays at tick
  860–863. Measured only while both are above y 474 (one radius above the wall), the closest pair is
  44.59–44.90 px in all 13 runs, seed 0 included (`r3/probe_r3_jitter.log`).
- **Real play.** The real spawner draws x from `randf_range`, so an exactly mirrored pair above two
  standers is very unlikely but not impossible. The prototype's 0.001 px dead zone did not prevent
  it either; it only broke this one layout's tie by chance.
- **Side note.** The closest x gap between two scarecrows at the wall, once all have landed, is
  9.45–11.43 px with jitter and 17.03 px without. No rule covers it. Scarecrows at the wall overlap,
  as before A9 (§4: 6–11 near-overlaps per run with steering off).

## 8. PROCESS_MODE_ALWAYS under a DISABLED parent (2026-12-12, Step D pre-check) — `probe_process_always.gd` / `.log`

At game over, `main.gd:119` sets `World` to `PROCESS_MODE_DISABLED`. On 4.7.2, a child with
`PROCESS_MODE_ALWAYS` still ran `_process` on 10 of 10 frames and saw 10 of 10 F3 presses sent through
`Input.parse_input_event`. That held under a DISABLED parent, under a paused tree, and under both. An
INHERIT child under a DISABLED parent saw 0 of 10. So `SteeringDebug` with ALWAYS keeps F3 working after
game over and while paused.
