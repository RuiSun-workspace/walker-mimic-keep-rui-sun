70393ed8-39ea-45a3-9418-57d9e482ac76
I've only read files so far: nothing is edited, nothing is run and nothing is committed. The plan is below. It also has four open questions that I need you to answer before Step A.

# Part 1: what exists today

## Where the scarecrow lives and what decides its movement

The steering will replace one line of code. Nothing in the game decides anything for a scarecrow today.

- **The movement step.** `godot/game/scarecrow.gd:65-69`. A walking scarecrow runs `position.y = minf(position.y + Tuning.SCARECROW_SPEED * delta, Tuning.SCARECROW_STOP_Y)` and sets `at_wall` when y reaches 530. It never moves in x and never looks at other scarecrows. A scarecrow at the wall only emits `attacking_gate` (:66). Burn and death run first (:52-64), and `at_wall` is also set at spawn (:23).
- **The numbers.** `godot/game/tuning.gd:18` sets the speed to 45 px/s. `tuning.gd:24` sets the stop line to `WALL_TOP - 70` = 530.
- **The spawner.** `godot/game/main.gd`:
  - `_physics_process` (:68-79) counts `spawn_timer` down. Each time it runs out, it adds `spawn_interval()` (:61-65, which lerps 3.0 s down to 1.5 s) and spawns one scarecrow at x = `rng.randf_range(60, 1220)`, y = −40.
  - `rng.randomize()` runs in `_ready` (:31). `reset()` sets `spawn_timer = 1.0` (:44).
  - `spawn_scarecrow()` (:52-58) is the only place a scarecrow's position is set from outside the scarecrow.
- **Tick order.** `godot/game/main.tscn:9-28` gives `Main` → `World/Enemies` → `Arrows` → `Archer` → `Effects`. `World` has no node in front of `Enemies` yet.
- **What reads scarecrows.** `scarecrow_walk_presenter.gd:12-15` reads only `at_wall`. The archer's targeting and `arrow.gd` read positions. Both are out of scope.
- **Input actions.** `project.godot:24-49` has `move_left`, `move_right`, `pause`, `restart`. F3 is free. Pause is `hud.gd:17-19`, which sets `get_tree().paused`; the HUD runs with `PROCESS_MODE_ALWAYS` (:12). Game over disables `World` (`main.gd:96`).

## Tests that cover this today

| Test | What it covers in the movement or spawning |
|---|---|
| `test_pins_a9.gd` (17/0 at 30, 60, 144) | Pinned on purpose before this change. **INVARIANT** rows: a lone scarecrow reaches the wall on tick 574 (:43, :262-302); a wall-stander never moves; gate HP per tick (:376-395); the 11 spawn events before 30 s (:45-48). **CHANGES** rows: the pair 20 px apart, the coincident pair, the drop onto a wall-stander, spawns after 30 s, the seed-7 ending (:50-67). |
| `test_pins_a7.gd` | Reaches the wall at frame 174 (:47); the wall-stander checks (:293-298). |
| `test_rules.gd` | The first spawn after 1 s with seed 7 (:91-97); the spawn interval endpoints (:100-104). |
| `test_archer_edges`, `test_wall_targeting`, `test_input`, `test_burning_tint`, `test_impact_burst_state`, `test_burning_embers_state`, `test_archer_state_machine` | Spawn scarecrows with `spawn_scarecrow()`, mostly at y 530, with `spawning_enabled = false`. Their logs must stay identical. |

After this change the CHANGES rows in `test_pins_a9` **will fail by design**: (b), (c) and (d) after Step A, and (f) after the packs. The INVARIANT rows must keep passing. I won't re-pin the CHANGES rows unless you approve it as its own step.

# Part 2: the proposed plan

## Nodes and scripts

| File | Change |
|---|---|
| `tuning.gd` | Add the `STEER_*` and `PACK_*` constants from brief §4.0. |
| `steering.gd` (new) | `class_name Steering` with pure static functions: `seek(pos, target, max_speed)`, `separation(pos, index, others, radius)` (hybrid version; others carry position, spawn index and at_wall), `combine(seek_v, sep, weight, max_speed)`, `steer(vel, desired, max_force, max_speed, delta)`. |
| `crowd_steering.gd` (new) | Node at `World/CrowdSteering`, index 0. Has `@export var enabled := true`, a test-only switch for R10 and the cost run. |
| `scarecrow.gd` | Add `var velocity := Vector2(0, SCARECROW_SPEED)` and `var spawn_index := -1`. Line 68 becomes `position.x += velocity.x * delta` plus the same `minf` on y, using `velocity.y`. |
| `main.gd` | `spawn_scarecrow()` assigns `spawn_index` from a counter before `add_child`, the same way it sets position. Add the pack spawner (R9). `reset()` zeroes both counters. |
| `main.tscn` | Declare `CrowdSteering` (first child of `World`) and `SteeringDebug` (last child) in the scene file rather than adding them in code. This settles the "Unconfirmed" item in CLAUDE.md, and the previews inherit both nodes. |
| `crowd_preview.tscn`, `wall_arrival_preview.tscn` (new) | Each instances `main.tscn`. Its script turns spawning off, disables the archer, and spawns its layout with `game.spawn_scarecrow()`. The layouts are `const`s that the tests also read, so the tests measure exactly what you watch. |

## How the AI reads game state without writing it

`CrowdSteering._physics_process` runs after `Main` has spawned and before any scarecrow moves:

1. **Snapshot.** It collects the live scarecrows (not dead, not queued for deletion), sorted by `spawn_index`, and copies each one's `position`, `at_wall`, `spawn_index` and `velocity` into arrays.
2. **Decide.** For each walking scarecrow it calls `seek`, `separation`, `combine` and `steer` on the snapshot only. Then it applies the game-only rules: y ≥ 0, and v.x = 0 if `x + v.x·delta` would leave [28, 1252].
3. **Write.** It writes only `velocity`, and only on walking scarecrows. It also keeps the separation push per scarecrow in a variable of its own (`last_push`) for the debug view.

`scarecrow.gd` stays the only writer of `position`. The tie-break uses `spawn_index`, not the child index, which fixes the problem the prototype had with R6 (summary §5 Limits).

## Debug view and its input action

- **Input action.** Add `toggle_ai_debug` to `project.godot`, mapped to physical key F3 (4194334).
- **Node.** `steering_debug.gd` is a Node2D, `visible = false` by default.
- **Toggle.** Its own `_unhandled_input` flips `visible` on `toggle_ai_debug`.
- **Drawing.** `_process` calls `queue_redraw()`. `_draw()` draws, per scarecrow:
  - the velocity as a 1-second line (`draw_line(p, p + v)`);
  - the radius-56 circle (`draw_arc` over 0..TAU);
  - the push, read from `CrowdSteering.last_push`.
- **Pause.** I'd set it to `PROCESS_MODE_ALWAYS` so F3 works while paused. It writes nothing anyway. I'm not sure `ALWAYS` overrides a `DISABLED` parent (`World` after game over) in 4.7.2. I'll check that rather than assume it.

## One test per rule

All tests go through `./scripts/run-test.sh` and run the real `main.tscn` (or the previews built on it):

- `spawning_enabled = false`, the archer disabled where a test doesn't need it;
- scarecrows only from `spawn_scarecrow()` or the real spawner;
- `game.rng.seed` set after `reset()`;
- `--fixed-fps` pinned;
- archer input as A/D through `Input.parse_input_event`, F3 the same way.

No test calls `Steering` or `CrowdSteering` code. The only thing a test sets on `CrowdSteering` is the `enabled` switch, for R10.

I'm keeping the brief's three file names (§4.3) with one named section per rule:

| Rule | File and fps | Assertion |
|---|---|---|
| R1 | `test_steering_rules` at 30/60/144 | Lone scarecrow: x unchanged on every tick, dy = 45·tick, wall on tick 574. Also all 21 earlier logs unchanged. |
| R2 | `test_steering_rules` at 60 | Pair 20 px apart: after tick 1, `velocity.x` is < 0 on the left and > 0 on the right, with equal size. Coincident pair: the later spawn goes right, they separate, positions stay `is_finite()`. |
| R4 | `test_steering_rules` at 60 | In every tick of every scenario in the file: speed ≤ 45 and \|Δv\| ≤ 2 px/s (tolerance 1e-3). |
| R6 | `test_steering_rules` at 60 | S2 plus one coincident pair, run twice. In the second run the `Enemies` children are reversed with `move_child` before tick 1. Positions must be equal on every tick, matched by `spawn_index`. |
| R8 | `test_steering_rules` at 60 | A crowd spawned at x 40: x stays in [28, 1252] on every tick. |
| R3 | `test_steering_scenarios` at 60 | S2: from 3 s on, no walking pair is under 40 px apart; all reach the wall within 16 s; y never decreases. |
| R5 | `test_steering_scenarios` at 60 | S3: wall-standers never move and the gate drop per tick is unchanged; the dropped walker lands ≥ 35 px aside and is never pushed up. |
| R7 | `test_steering_game` at 60 | S1, seed fixed, scripted A/D chase, run twice: identical positions on every tick. |
| R9 | `test_steering_game` at 60 | Spawn events before 30 s equal the 11 pinned events. From 30 s on: the pack pattern, 20 px gap, y −40, and the next wait of 3 intervals. |
| R10 | `test_steering_game` at 60 | Same seed: every pack pair is ≥ 40 px apart within 1.0 s with steering on, and stays 20 px apart with `enabled = false`. |
| R11 | `test_steering_game` at 60 | F3 flips `visible`, a second F3 flips it back. A seeded run with the view on gives the same positions as one with it off. |
| Budget | `cost_steering.gd` at 60, ×3 fresh processes | Steering off vs on, at 8 and 41 scarecrows. The difference must be ≤ 10 µs per scarecrow at 41. Each run's log is copied to `evidence/a9-cost/run<N>.log`. |

## What only a human can check

Headless runs draw nothing, so whether anything reads on screen has to be judged at a screen:

- S2 and S3 with F3 on: does the fan-out look like the numbers?
- S1 played several times: do packs read as three threats, and is it fair? Your call on difficulty (§4.2).
- With F3 on: do the lines show the push direction and velocity the tests assert?

## Steps (each needs your approval)

- **A. Core steering.** Constants, `steering.gd`, `crowd_steering.gd`, `velocity` and `spawn_index`, and `CrowdSteering` in `main.tscn`. Run `test_steering_rules` (R1, R2, R4, R6, R8), all 21 baseline runs, and `test_pins_a9`, where only the (b)/(c)/(d) CHANGES rows should fail.
- **B. Scenarios.** The two previews, plus `test_steering_scenarios` (R3, R5).
- **C. Packs.** The pack spawner, plus R7, R9 and R10 in `test_steering_game`.
- **D. Debug view.** `SteeringDebug` and the F3 action, plus R11.
- **E. Cost.** `cost_steering.gd`, three runs, copied to evidence.
- **F. Re-pin (optional).** Update the `test_pins_a9` CHANGES rows.

The `teach/` projects stay in your Step 3.

New `class_name` scripts probably need one `godot --headless --path godot --import` before a `--script` run can resolve `Steering`. I'll run that import when it's needed; it isn't a check.

## Decisions I need from you

1. **R4 and the edge rule can conflict.** The brief sets v.x = 0 at the edge margin. If a scarecrow is moving sideways at, say, 30 px/s when it reaches the edge, that is a 30 px/s change in one tick, above the 2 px/s limit. I'll implement the brief literally and run R4 on the R8 scenario. If it fails, I'll stop and report the measured number for you to record as a Revision. I won't change the rule myself.
2. **S2 and S3 need "no gate loss."** With 12 scarecrows at the wall the gate falls in under 2 s, `World` freezes, and R3 can't be measured. My recommendation is a test-only `@export var gate_damage_enabled := true` in `main.gd`, like `spawning_enabled`, so `main.gd` stays the only writer of `gate_hp`. But gate damage is on CLAUDE.md's out-of-scope list, so I need your OK. The other option is for the preview or test to disconnect each scarecrow's `attacking_gate` signal.
3. **What "every 3rd spawn event" counts from.** The prototype (`proto.diff`) counts spawn events from the start of the run, so the first event after 30 s is already a pack. The brief's §5 numbers come from that version, so I recommend it. The other reading counts from 30 s.
4. **What R6 actually catches in the game.** Scarecrows move in their own step, after `CrowdSteering` has finished. So even a one-pass loop inside `CrowdSteering` couldn't depend on child order unless it also moved positions. In the game, R6 mainly guards the spawn-index tie-break and catches any position write in the wrong place. The learner-facing version of this failure (F1) really lives in `teach/`.

## Godot names I'm not sure of on 4.7.2

- Whether `_draw()` and the `draw` signal fire headless. R11 would count the signal read-only. If they don't fire, R11 checks only visibility and equal positions.
- Whether `PROCESS_MODE_ALWAYS` overrides a `DISABLED` parent.

Everything else I plan to use is in CLAUDE.md's "Godot 4 names" list, or in code that already runs.
