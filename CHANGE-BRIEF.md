# CHANGE-BRIEF — Assignment 9: Teach One Game-AI Technique

**Author:** Rui Sun
**Course:** CSYE 7270, Fall 2026
**Project:** Mimic Keep (`walker-mimic-keep-rui-sun`)
**Engine:** Godot 4.7.2 (`4.7.2.stable.official.ed1daf0bf`), Forward+
**Date:** 2026-12-12 (original). Revisions are added under "Revisions" with their dates.

The Assignment 7 brief is preserved at tag `a7`. The Assignment 8 final pitch was not a teaching package
or an AI system, so this assignment is not its first piece.

**How this brief was written.**

- **What Rui wrote.** The assignment reserves three things for Rui, in Rui's own words: the learning
  objectives (§3), the exercise designs (§5) and the predicted learner challenges (§6). Rui also wrote
  the learner (§2) and Q4 (§8). Rui answered in Chinese in `prompts/a9/brief-questions-zh.md`, and
  Claude translated the answers into English without adding to them. That file is committed with this
  brief, together with the concept notes Claude gave Rui beforehand
  (`prompts/a9/brief-star-hints-zh.md`).
- **Claude's review and the changes Rui adopted.** Claude reviewed Rui's answers and found that the
  four exercises blocked each other in the starter. Claude proposed changes, and Rui adopted them
  ("按建议改", 2026-12-12). They are recorded in "第 2 轮" at the end of the questionnaire. **The wording
  of those changes is Claude's.** They concern objectives 2, 3 and 5, the starter versions and checks
  in §5, and turning challenge 6 into the tutorial's challenge. Each place is marked *(review change)*.
- **What Claude drafted.** Rui asked Claude to do every part the assignment allows. Claude Code drafted
  the technique (§1), the implementation specification (§4), the implementation failure cases (§7) and
  Q1–Q3, and Rui reviewed them (questionnaire part C: "无", nothing to change).
- **Design choices.** Rui chose steering (2026-12-11), pack spawns (2026-12-12), the hybrid separation,
  F3, and scarecrows that stay still at the wall (C1–C3).
- **Numbers.** Every number in §4 comes from the probes in `evidence/a9-probes/` (summary.md §1–§5).

## 1. The technique

**What it is.** Steering behaviours (C. Reynolds, "Steering Behaviors For Autonomous Characters", Game
Developers Conference 1999, which builds on his "Flocks, Herds, and Schools: A Distributed Behavioral
Model", SIGGRAPH 1987). Each agent keeps a velocity. Every decision tick:

1. Each behaviour proposes a *desired velocity*.
2. The proposals are added with weights.
3. The steering force is `desired − velocity`, truncated to a maximum force.
4. The new velocity is truncated to a maximum speed.

This build uses two behaviours: **seek**, and **separation** from nearby agents. The tutorial's
challenge is the wall problem, where the textbook separation strands agents above the wall (§6, item 6).

**Why it is worth teaching.** The method is small enough to write in an afternoon, yet it uses the ideas
most game AI depends on:

- vectors as decisions;
- a fixed decision clock;
- truncation as a physical limit;
- several behaviours that pull against each other.

It also contains a mistake that is easy to make and hard to see: every agent must decide from the
same snapshot of the world before any agent moves. Its result shows on screen, because a crowd fans
out, and it can be measured, because every distance, speed and tick can be counted.

**Where it does real work.** On the scarecrows, the enemies the player does not control.

- **Today** each scarecrow only walks straight down at 45 px/s to y 530 (`godot/game/scarecrow.gd:68-69`)
  and knows nothing about the others. Scarecrows that arrive at the wall together overlap, so two or
  three threats read as one sprite.
- **A9 adds pack spawns** (Rui's choice, §4.1 R9). From 30 s on, some spawns put three scarecrows
  20 px apart. Without steering they would walk down as one overlapping blob.
- **With steering**, each scarecrow seeks the wall point straight below it and separates from the
  scarecrows near it. A pack fans out as it walks, and scarecrows that reach an occupied stretch of
  wall slide aside instead of stacking.

**What it replaces.** The fixed straight-down step in `scarecrow.gd`. A scarecrow now moves by its own
`velocity`. A new decide-then-move node sets every scarecrow's velocity before any scarecrow moves.

**The property that keeps the old game intact.** A scarecrow with no other scarecrow within the
separation radius has a seek velocity of exactly (0, 45) px/s and a steering force of zero, so it walks
exactly as it does today, tick for tick. The prototype sweep showed this for every radius tried
(summary §4.1).

## 2. The learner

**Who.** A programmer who can write Godot 4 / GDScript but has never implemented game AI.

**What they already know.** They can use nodes and scenes and `_physics_process`. They can add and
subtract `Vector2` values and call `length()`. They can run a project and a check from a terminal.

**What they don't know yet.**

- steering behaviours;
- combining several behaviours with weights;
- using `limit_length` to cap speed and steering force;
- why a multi-agent update has to compute everything first and then move;
- how to use a check's failure message to locate a vector or unit mistake.

## 3. Learning objectives

After the tutorial, the learner can:

1. Write seek's desired velocity from "target position minus current position", with the right
   direction and a speed that does not exceed the cap. → **Exercise 1**, the single-agent movement check.
2. Sum the separation vectors of the neighbours within the radius, so that the push points away from
   each neighbour and grows stronger the closer the neighbour is. Handle two agents that sit on exactly
   the same point. Add separation to seek with a weight to form the desired velocity.
   → **Exercise 2**, the crowd spacing check. *(Review change: the weighted sum moved here from
   objective 3.)*
3. Compute the steering force as `desired − velocity`, and limit both the per-tick velocity change and
   the final speed. → **Exercise 3**, the turn-around and speed-limit check. *(Review change.)*
4. Use a two-phase update: save every position, compute every new velocity, then move them all
   together, so that the result does not depend on node order. → **Exercise 4**, the forward/reversed
   order check.
5. Use the debug view and the checks' failure messages to tell whether a mistake comes from a vector's
   direction, `delta`, a behaviour's weight or the update order, and explain why the fix works.
   → **Exercises 1–4** and the real tryout. In the tryout, the thing to watch is whether the learner,
   after reading a failure message, can name the likely cause *before* looking at the code. *(Review
   change: the observation was added.)*

## 4. Implementation specification

### 4.0 Design and constants

New constants go in `godot/game/tuning.gd`. The prototype values are listed here. The variant is the
**hybrid** separation: Claude recommended it and Rui chose it (C3).

| Name | Value | Meaning |
|---|---|---|
| max speed | `SCARECROW_SPEED` = 45 px/s | unchanged; the speed cap |
| `STEER_RADIUS` | 56 px | separation acts on scarecrows closer than this (sprite width) |
| `STEER_SEP_WEIGHT` | 2.0 | separation's weight against seek (weight 1) |
| `STEER_MAX_FORCE` | 120 px/s² | largest change of velocity per second |
| `STEER_EDGE_MARGIN` | 28 px | steering never pushes a scarecrow's x beyond [28, 1252] |
| `PACK_START` | 30 s | packs only from this elapsed time on |
| `PACK_EVERY` | 3 | every Nth spawn event after `PACK_START` is a pack |
| `PACK_SIZE` | 3 | scarecrows in a pack |
| `PACK_GAP` | 20 px | horizontal spacing inside a pack at spawn |
| `PACK_TIMER_SCALE` | 3 | the next spawn waits this many normal intervals after a pack |

**The decision, per walking scarecrow, per physics tick.** All of it is computed from positions at the
start of the tick.

- `seek` = the direction to (x, 530), times 45. That is always (0, 45) while walking.
- `separation` = the sum, over every other live scarecrow closer than R, of `away × (R − d) / R`.
  - For a **walking** neighbour, `away` is the 2-D unit vector pointing from the neighbour to this
    scarecrow.
  - For a neighbour **standing at the wall**, `away` is only its sideways part, (±1, 0).
  - When two scarecrows are at exactly the same point, the tie is broken by spawn order: the later one
    is pushed right.
- `desired = (seek + W_SEP × 45 × separation)`, truncated to 45.
- `velocity += (desired − velocity)`, truncated to `MAX_FORCE × delta`. The velocity is then truncated
  to 45, its y set to `max(y, 0)` (never walk back up), and its x set to 0 if it would push past the
  edge margin.

**Why it is hybrid and not pure Reynolds.** With pure 2-D separation, a scarecrow directly above one at
the wall is pushed up exactly as hard as seek pulls it down. It then hovers and never attacks the gate.
The prototype left 4 of 12 crowd scarecrows stranded this way for 60 s (summary §4.2), a real
gameplay change. Taking only the sideways part from scarecrows at the wall removes the upward push.

**Nodes.**

- `godot/game/steering.gd` (`class_name Steering`): pure functions (`seek`, `separation`, `combine`, `steer`).
  These functions are what the learner writes in `teach/`.
- `World/CrowdSteering` (`godot/game/crowd_steering.gd`): the first child of `World`. It runs after
  `Main` spawns and before any scarecrow moves (summary §3). It reads every scarecrow's position and
  `at_wall`, and writes only each walking scarecrow's `velocity`.
- `scarecrow.gd`: gains `var velocity := Vector2(0, SCARECROW_SPEED)`. While walking it moves
  `position.x += velocity.x * delta` and `position.y = minf(position.y + velocity.y * delta, 530)`. It
  is still the only writer of its `position`.
- `World/SteeringDebug` (`godot/game/steering_debug.gd`, Node2D, hidden by default): draws, per
  scarecrow, the velocity (as a 1-second line), the separation circle of radius R, and the separation
  push. It is toggled by the new input action `toggle_ai_debug` (F3). It only reads.
- `main.gd`: the pack spawner (R9). `reset()` zeroes the spawn counter.

**Scenarios** (more than one, as the assignment asks):

- **S1, the game.** `main.tscn` with pack spawns.
- **S2, crowd.** `godot/previews/crowd_preview.tscn`: 12 scarecrows spawned 10 px apart, archer off,
  no gate loss.
- **S3, wall arrival.** `godot/previews/wall_arrival_preview.tscn`: a row of scarecrows standing at the
  wall, and walkers dropping straight onto them.

The debug view toggles with F3 in every scenario.

### 4.1 Observable rules

The physics clock runs at the project's 60 ticks/s. The tests pin it with `--fixed-fps`.

| # | Rule |
|---|---|
| R1 | **Lone identity.** A scarecrow with no other scarecrow closer than R keeps its spawn x and moves down `45 × delta` per tick, reaching y 530 on the same tick as before A9, at 30, 60 and 144 fps. |
| R2 | **Separation within one tick.** Two walking scarecrows placed side by side 20 px apart: on the first tick that `CrowdSteering` runs after both exist, the left one's `velocity.x` < 0, the right one's > 0, and the two are equal in size. Placed at the same point: they still separate (by spawn order), and every position stays finite. |
| R3 | **A crowd fans out.** In S2 (12 scarecrows 10 px apart): from 3 s on, no two walking scarecrows are closer than 40 px; every scarecrow reaches the wall within 16 s; no scarecrow's y ever decreases. |
| R4 | **Limits.** Every tick, for every scarecrow: speed ≤ 45 px/s, and the velocity change ≤ `MAX_FORCE × delta` (tolerance 1e-3). |
| R5 | **The wall.** A scarecrow at the wall never moves again, and it deals `SCARECROW_GATE_DPS` as before. A walker dropped onto the exact x of a scarecrow at the wall reaches the wall at least 35 px to its side, and is never pushed upward (S3). |
| R6 | **Decide, then move.** S2 run twice, once with the `Enemies` children in spawn order and once in reverse order, gives identical positions on every tick, matched by spawn index. |
| R7 | **Determinism.** Two runs of S1 with the same seed and the same scripted input give identical scarecrow positions on every tick. |
| R8 | **Edges.** A crowd spawned against a screen edge (x 40) never has a scarecrow's x pushed outside [28, 1252]. |
| R9 | **Pack spawns.** Before `PACK_START`, spawning is exactly as today: first spawn at 1 s, the same interval, one scarecrow per event. From `PACK_START` on, every `PACK_EVERY`-th spawn event places `PACK_SIZE` scarecrows `PACK_GAP` apart at y −40, centred at an `rng` x. The next spawn then waits `PACK_TIMER_SCALE` intervals. |
| R10 | **Packs fan out in play.** In S1 with steering, within 1.0 s of spawning, every pair in a pack is at least 40 px apart. With steering switched off (test-only flag), the same seed keeps them 20 px apart. That contrast is what the steering does. |
| R11 | **The debug view.** Pressing F3 (`Input.parse_input_event`) flips `SteeringDebug.visible`; pressing it again flips it back. A seeded S1 run gives identical positions with the view on and with it off. |

### 4.2 Boundaries (must not change)

- **Player movement and input.** `archer.gd` and the four existing actions are untouched. `toggle_ai_debug`
  is added; its only effect is the debug view's visibility.
- **Collision and hits.** These are distance-based, as before (`arrow.gd`).
- **Game-state authority (A7).** `main.gd` still owns the run state, spawning, `rng`, gate HP and the end.
  The one gameplay change is R9. `CrowdSteering` reads positions and writes only `velocity`, and
  `scarecrow.gd` remains the only writer of a scarecrow's `position`, which is the A7 one-authority
  rule in `CLAUDE.md`. Game over still disables `World`, which freezes steering with it.
- **Earlier effects and animations.** The A6 hit burst and embers, and the A7 walk and shot clips, are
  unchanged. `WalkPresenter` still reads only `at_wall`.
- **Earlier tests.** All 21 runs (`evidence/a9-baseline/summary.txt`) keep their counts and their logs.
  The prototype sweep kept every log identical (summary §4.1, §5). Every test that spawns scarecrows
  sets `spawning_enabled = false`, except `test_rules`' 1.1 s spawn check, which ends before
  `PACK_START`.
- **Difficulty.** The packs change balance, and that is intended. The stand-in results with and without
  packs are in summary §5. Rui judges the result in play (TEST-REPORT, human check).

### 4.3 Evidence split

| Rule | Machine check (headless, through `scripts/run-test.sh`) | Human check |
|---|---|---|
| R1 | `test_steering_rules.gd` at 30, 60, 144 fps, plus the 21 earlier runs unchanged | — |
| R2, R4, R6, R8 | `test_steering_rules.gd` at 60 | — |
| R3, R5 | `test_steering_scenarios.gd` at 60 (S2, S3) | watch S2 and S3 with F3 on: does the fan-out look like the numbers? |
| R7, R9, R10 | `test_steering_game.gd` at 60 (S1, seeded, scripted A/D input through `Input.parse_input_event`) | play S1 several times: do the packs read as three threats? Is it fair? |
| R11 | `test_steering_game.gd` (visibility flips; positions equal on/off) | with F3 on, do the lines show the decision the tests assert (push direction, velocity)? |
| Budget | `cost_steering.gd` (§4.4) | — |

No test calls a `Steering` function or `CrowdSteering` directly. Every test spawns scarecrows through
`Game.spawn_scarecrow()` or the real spawner and lets the physics loop run.

### 4.4 Budget

- **Agent count.** At most 41 scarecrows can be alive at once: one 90 s wave with packs, with
  nothing killed (summary §5). In play, the stand-ins peaked at 8.
- **Target.** 60 fps, so a 16.7 ms frame.
- **Budget.** Steering costs at most **10 µs per scarecrow per frame at 41 scarecrows**. That is
  0.41 ms in total, 2.5 % of the frame, measured headless with the debug view off.
- **Method.** The A6 cost-script method, in `godot/tests/cost_steering.gd`:
  1. an empty-scene baseline;
  2. 60 warm-up frames, then 300 timed frames;
  3. three fresh processes at `--fixed-fps 60`;
  4. cases "steering off" and "steering on" with the same scarecrows.

  The price is the difference between the two cases.
- **Prototype measurement.** ≈ 7.1 µs per scarecrow at 41 (summary §4.3).

### 4.5 The teaching projects (structure)

- **`teach/solution/`.** A standalone Godot 4.7.2 project with greybox shapes only: circles for agents,
  lines for the wall. It holds the same `steering.gd` and decide-then-move node as the game, one scene
  per scenario, and the same debug drawing with its own F3 action.
- **`teach/starter/`.** A copy of the solution in which each part the learner writes (§5) is replaced
  by a version that parses and runs but is incomplete. *(Review change.)* Later parts are not empty:
  they are deliberately naive, so an earlier exercise can be checked on its own. The naive versions are
  wrong ways of doing the job, not the answer.

  | Part | Exercise | In the starter |
  |---|---|---|
  | `seek()` | 1 | returns `Vector2.ZERO` |
  | `separation()` | 2 | returns `Vector2.ZERO` |
  | `combine()` | 2 | returns the seek velocity unchanged, ignoring separation |
  | `steer()` | 3 | returns the desired velocity: the velocity jumps there at once, with no limits |
  | the coordinator | 4 | a one-pass loop that computes and moves each agent in turn |

  **Rule for every check:** it depends only on its own exercise and the ones before it, never on a later one.
- **Separation at the wall.** The solution's separation takes only the sideways part from neighbours
  standing at the wall, as the game does. The learner's version from exercise 2 is the textbook 2-D
  version, so it strands agents above the wall in the wall scene. Fixing that is the tutorial's
  challenge. The challenge may have its own check, but it is not one of the required exercises.
- **The checks.** Each exercise's check lives as the same file in both projects' `tests/`. The same
  wrapper runs it:

  ```bash
  GODOT_PROJECT=teach/solution ./scripts/run-test.sh <check>.gd 60
  GODOT_PROJECT=teach/starter ./scripts/run-test.sh <check>.gd 60
  ```

- **The licence.** `teach/` carries MIT for code and CC BY 4.0 for text.

## 5. Exercise plan

The *(review change)* items are Claude's wording, adopted by Rui. Every other item is Rui's answer in
translation. The exact distances and times each check uses are set when the teaching projects are
built (Step 3). If one of them differs from a number here, it is recorded as a revision.

### Exercise 1 — seek

- **The starter provides.** One agent. At least two targets in different directions (for example up-left,
  then right), set one after the other *(review change)*. The fixed physics-tick update. Movement and
  stopping logic. A `seek` function that returns `Vector2.ZERO`, and the starter versions of the other
  parts (§4.5).
- **The learner writes.** The desired velocity pointing from the current position to the target. Also the
  case where the current position equals the target.
- **The check asserts.** For each target:
  - the agent moves toward the target from the first tick;
  - its speed never exceeds 45 px/s;
  - it reaches the target within the set time.

  When the agent is placed on its target, its velocity is zero and its coordinates are finite.
  *(Review change: Rui's "x does not drift" was dropped, because a diagonal target must change x, and a
  second direction was added, so a hard-coded `Vector2(0, 45)` fails.)*
- **Failure message for a typical wrong answer.** `FAIL: agent moved away from the target after 60 ticks;
  expected movement toward the target. Check whether seek uses target - position instead of
  position - target.`

### Exercise 2 — separation, and combining it with seek by weight

- **The starter provides.** Seek (the learner's own from exercise 1; *review clarification*), a snapshot of the neighbours' positions, the separation radius, the
  weight, a stable spawn index, and a crowd scene. `separation` returns a zero vector. `combine` returns
  seek unchanged *(review change)*.
- **The learner writes.** A loop over the neighbours within the radius that adds up a push away from each
  one, strong when close and weak when far. Two agents at exactly the same point are handled with the
  spawn index. *(Review change: the learner also writes `combine`, which is seek + weight × max speed ×
  separation.)*
- **The check asserts.**
  - Two agents 20 px apart, with no target, get opposite sideways velocities after the first
    computation, equal in size within 10 % *(review change: exact equality belongs to exercise 4)*.
  - Two coincident agents still separate, and their coordinates stay finite.
  - Twelve agents with no target are at least 40 px apart pairwise after 3 s.
  - *(Review change)* An agent with a target straight below and a neighbour beside it moves down and
    sideways at once. This assertion needs exercise 1 to be done.
- **Failure message for a typical wrong answer.** `FAIL: closest pair is still 20 px after 180 ticks;
  expected at least 40 px. Separation may be zero or pointing toward the neighbour—check
  self_position - neighbour_position and the zero-distance tie-break.` *(Review change: when the last
  assertion fails, the message adds "if the agent does not move down at all, finish exercise 1 first".)*

### Exercise 3 — the steering force and its two limits

- **The starter provides.** *(Review change)* One agent that starts out moving right at 45 px/s, with its
  target to its left. `steer` is the starter version (§4.5).
- **The learner writes.** `desired - current_velocity` as the steering force. The velocity change is
  limited to `max_force * delta`, and then the final speed is limited. *(Review change: the weighted
  desired velocity moved to exercise 2.)*
- **The check asserts, every tick.**
  - The speed never exceeds 45 px/s.
  - At 60 Hz, the velocity changes by no more than 2 px/s per tick.
  - *(Review change)* The agent turns around and reaches its target within the set time, so a version
    that simply returns the current velocity also fails.

  *(Review change: Rui's "all agents reach the wall within 16 s" was dropped, because it depends on
  exercises 1 and 2.)*
- **Failure message for a typical wrong answer.** `FAIL: speed reached 61.4 px/s and velocity changed
  45 px/s in one tick; limits are 45 and 2. Subtract current velocity, apply max_force * delta, then
  cap final speed.`

### Exercise 4 — decide, then move

- **The starter provides.** The list of agents, the earlier exercises' function interfaces, and the
  movement method. The coordinator is the one-pass loop that computes and moves each agent in turn
  *(review change; Rui's design had an empty two-phase skeleton)*. The agents in this check's scene use
  a test-only simple behaviour, such as "move toward the neighbours' average x", so the check does not
  depend on the learner's seek or separation *(review change)*.
- **The learner writes.** First save every agent's position and state at the start of the tick, then
  compute every new velocity from that one snapshot, then write them back and move all agents
  together.
- **The check asserts.**
  - The same initial state is run twice, once in child order and once in reversed order. Compared tick
    by tick by spawn index, the two runs must give exactly the same positions.
  - *(Review change)* Two agents 20 px apart get velocities of exactly equal size after the first
    computation.
  - The agents really moved, so a version where nothing moves fails.

  *(Review change: Rui's "spacing and speed limits still hold" was dropped, because the test-only
  behaviour does not use the learner's separation or limits. Exercises 2 and 3 check those.)*
- **Failure message for a typical wrong answer.** `FAIL: spawn #7 differs by 0.38 px at tick 24 after child
  order was reversed. An agent may be reading a neighbour that already moved this tick—snapshot first,
  then apply.`

### The challenge (beyond the exercises)

Rui's challenge 6 (§6) becomes the tutorial's challenge *(review change)*. In the wall scene, agents
using the learner's textbook 2-D separation get stuck above the wall. The task is to get every agent
onto the wall. The game's answer is to take only the sideways part of a push from a neighbour that
stands at the wall.

## 6. Predicted learner challenges

1. The learner may write seek as `position - target`, so the agent moves away from its target. Or they
   may reverse separation's direction, so the crowd keeps getting tighter.
2. When two agents sit on exactly the same point, the learner may still divide by the distance, which
   gives invalid numbers. Or they may normalise the zero vector directly, so the two agents stay on top
   of each other forever.
3. The learner may read 120 px/s² as "the velocity can grow by 120 px/s every tick" and forget to
   multiply by `delta`. Or they may multiply by `delta` twice. Either way, movement is about 60 times
   too fast or too slow.
4. The learner may add the raw seek and separation vectors without noticing that their units and sizes
   differ, so one behaviour completely overpowers the other.
5. The learner may compute and move each agent inside the same loop, believing that all of them still
   use data from the same tick. Later agents then read neighbours that have already moved, and the
   result changes when the node order is reversed.
6. The learner may use plain 2-D separation, so the agents standing at the wall push upward. When that
   push cancels seek, an agent approaching the wall stops above it. That is why this project keeps only
   the sideways part of a wall neighbour's push. *(Review note: no required exercise reaches this
   point, so it can be observed only if a learner attempts the challenge. The tryout report will say
   so.)*

## 7. Predicted failure cases in the implementation

| # | Failure | The check that would catch it |
|---|---|---|
| F1 | Steering computes and moves in the same loop, so later scarecrows react to neighbours that have already moved this tick. The crowd then depends on child order. | R6 (reversed child order must give identical positions) |
| F2 | The lone scarecrow changes. Possible causes: `velocity` starts at zero (the first tick is slow), an "arrive" slowdown near the wall, or moving with a float32 `Vector2` sum instead of today's float64 `minf`. | R1, and `test_pins_a7` (wall at frame 174) among the 21 earlier runs |
| F3 | Pure 2-D push from scarecrows at the wall strands walkers above the wall. This happened in the prototype. | R3 (every scarecrow lands within the time limit), R5 |
| F4 | `normalized()` of a zero vector when two scarecrows share a point (a pack or a test), giving no push or NaN. | R2's same-point case (separate, finite) |
| F5 | The final speed truncation is missing, so separation adds speed and scarecrows reach the wall early. | R4 |
| F6 | The debug view draws from stale data or writes state. Or a test counts pushes while nothing visible moves (counting is not watching). | R11 (positions equal with the view on and off), and the human debug-view check |
| F7 | The pack spawner draws from `rng` or changes the timer before `PACK_START`, so early spawns and `test_rules` change. | R9, `test_rules` 23/0 unchanged |

## 8. Answers

**Q1. Is the technique built into Godot?** No. Godot 4.7 has no seek or separation behaviours. The
closest built-in feature is velocity-based avoidance (RVO) in `NavigationAgent2D` and `NavigationServer2D`.
It adjusts a velocity you supply so that agents avoid each other, but it gives you neither the
behaviours nor the way they are combined. The tutorial names it once as the built-in alternative.
Everything the learner writes is their own code.

**Q2. On which clock does the AI decide, and what does that cost?** On every physics tick (60 per
second). `CrowdSteering._physics_process` runs before the scarecrows' own `_physics_process` in the same
tick, which is the clock the walk has used since A5. This matters for the same reason as A7's two
clocks: the movement is on the physics clock, so a decision on the render clock would lag it or repeat
for no reason. The debug view draws on the render clock (`queue_redraw()` in `_process`) and only reads.
The cost is O(n²) per tick: 41 scarecrows make 1640 pair checks. The prototype measured
≈ 7.1 µs per scarecrow per frame at 41, within the 10 µs budget. The real figure comes from
`cost_steering.gd`.

**Q3. What makes the behaviour deterministic enough to test?** Steering itself has no randomness. The
only random input is the spawn x from `main.gd`'s `rng`, which tests seed after `reset()` as
`tools/balance_sim.gd` does. Tests pin the clock with `--fixed-fps`, and input comes as scripted
`Input.parse_input_event` calls. Ties between coincident scarecrows break by spawn order, not by chance.
Decide-then-move removes any dependence on child order (R6). All runs happen on one machine with one
Godot build, so floating-point results repeat bit for bit; R7 checks this.

**Q4. Which objectives can a headless check verify, and which only a real learner?** Headless checks can
verify what is observable in objectives 1–4:

- whether an agent moves toward its target;
- whether the crowd reaches the required spacing;
- whether the speed and the per-tick velocity change stay within their limits;
- whether coincident agents keep finite coordinates;
- whether the trajectories are identical when the node order is reversed.

The checks can also reveal the mistakes that objective 5 is about. They cannot prove that the learner
actually understood the failure message. Nor can they prove that the learner understands why
`desired - velocity`, `delta` or "decide, then move" fixes the problem. The learner's diagnosis, their
ability to explain it, and whether the debug view helped them form the right understanding can only
be seen by watching a real tryout.

## Revisions

### Revision 1 — 2026-12-12: the edge rule brakes instead of stopping

**Decided by** Rui ("改成提前刹车", 2026-12-12), choosing between two options Claude set out. The text is
Claude's. The original rule in §4.0 is unchanged above, and this revision replaces it.

**Why.** Step A implemented §4.0 literally: "its x set to 0 if it would push past the edge margin". R4
then failed in the R8 edge scenario. The rule cut a sideways velocity of up to 44.05 px/s to 0 in one
tick, against R4's limit of `MAX_FORCE × delta` = 2 px/s, and it did so on 9 ticks per side
(`7a03c7e`, `logs/godot_test_steering_rules_60fps.log`). R8 itself passed. The other option, exempting
edge ticks from R4, was rejected because it would make R4 untrue on some ticks. It would also break the
idea the tutorial teaches, that every change of velocity goes through the force limit.

**New rule (replaces the last clause of the decision in §4.0).**

- **Brake zone.** `STEER_BRAKE_ZONE` = 45 px, set by this formula: `STEER_EDGE_MARGIN` +
  2 × `SCARECROW_SPEED`² / (2 × `STEER_MAX_FORCE`) = 28 + 2 × 8.44 ≈ 45. The stopping distance
  8.44 px is for braking that is purely sideways. It is doubled because the force limit is shared
  between x and y, so a scarecrow that is also walking down brakes sideways more slowly.
- **What changes in the zone.** For a walking scarecrow at x < 45, the desired velocity's x is set to
  `max(desired.x, 0)`. At x > 1235, it is set to `min(desired.x, 0)`. This happens before `steer()`,
  so the ordinary force limit does the braking.
- **What does not change.** A scarecrow whose desired velocity does not point outward is untouched.
  A lone scarecrow's desired x is 0, so R1 and the earlier tests are unaffected, including
  `test_burning_tint`'s lone walker at x 1240.
- **The old clamp becomes a safety net.** The hard `v.x = 0` at the margin stays, and it should
  never fire. If it does, R4 reports it.

**Rules.** R4 and R8 keep their wording and numbers. If R4 or R8 still fails with the 45 px zone, the
measured number is reported and a further revision decides. Nobody widens the zone quietly just to
make a test pass.

### Revision 2 — 2026-12-12: S2 gets a small seeded jitter; the exact mirror layout stays as a known limit

**Decided by** Rui ("抖动布局并保留对称用例", 2026-12-12), choosing between two options Claude set out. The
text is Claude's. R3 in §4.1 and S2 in §4.0 are unchanged above; this revision amends them.

**Why.** Step B's `test_steering_scenarios` failed R3 (`e2af44c`). The closest walking pair from 3 s on
was 21.97 px against 40. A diagnosis (`e036414`, `evidence/a9-probes/summary.md` §7) found that S2's
4x3 block is exactly mirror-symmetric about x 640. The middle pair stays mirrored: the standers below
push each one inward with equal force, and their push on each other is purely sideways, so nothing
breaks the tie. They slide together into the gap between two standers just before landing. With each
spawn x moved by a seeded amount of up to ±0.5 px, the closest pair was 43.79–44.74 px in 12 of 12
seeds. Lowering the threshold to 20 px was rejected, because it would let a real regression through.

**S2, amended.** The 12 spawn points are the same 4x3 block, 10 px apart. Each point's x is moved by
`rng.randf_range(-0.5, 0.5)` from one `RandomNumberGenerator` with a fixed seed, in spawn order. That
seed is a constant in `crowd_preview.gd`, and the preview and the test use the same function, so the
test measures what a human watches. R3 is asserted unchanged on this layout: 40 px from 3 s on, all
at the wall within 16 s, y never decreases.

**S2-mirror, a named known limit.** The exact symmetric layout (no jitter) stays in
`test_steering_scenarios.gd` as its own case. The test does not hide it. It prints the measured closest
walking pair (21.97 px today) and asserts:

- every scarecrow reaches the wall within 16 s;
- y never decreases, and positions stay `is_finite()`;
- while both members of a pair are above y = `SCARECROW_STOP_Y` − `STEER_RADIUS` (474), they are
  ≥ 40 px apart (measured 44.71 px).

The last assertion is what still holds: the funnelling happens only within one radius of the wall.

**Where else it goes.** This is a failure that really happened, so it is a candidate for
`teach/DEBUGGING.md` (symmetric forces cancel and the agents slide together). Nothing in the game
code changes.
