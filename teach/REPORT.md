# Pedagogical report — steering behaviours in Mimic Keep

**Authorship.** The learner, the learning objectives, the exercise designs and the predicted learner
challenges are Rui's (CHANGE-BRIEF.md §2, §3, §5, §6; written in Chinese, translated by Claude). Some
exercise-design changes are Claude's wording, adopted by Rui; the brief marks them *(review change)*.
Claude drafted this report from the project's records (CHANGE-BRIEF.md, TEST-REPORT.md §A9,
FRICTIONAL.md, `evidence/`). Rui reviewed it on 2026-12-12 and asked for no changes. Every number below comes from a committed log
or record, and the commit is cited.

**Evidence base, stated up front.** One real participant tried the teaching, on exercise 1 only
(TEST-REPORT A9.8). Rui also followed the tutorial from a fresh clone (A9.7). Claims about how well the
teaching works rest on those two sessions and are labelled **observed (n = 1)**. Everything else about
effectiveness is labelled **predicted**.

---

## 1. Learner, objectives, and the reasons for the progression

### The learner (Rui, brief §2)
A programmer who can write Godot 4 / GDScript but has never implemented game AI. They can use nodes,
scenes and `_physics_process`, add and subtract `Vector2` values and call `length()`, and run a project
and a check from a terminal. They do not yet know:
- steering behaviours;
- weighted combination;
- `limit_length` for speed and force;
- why a multi-agent update must compute everything before moving anything;
- how to read a check's failure message to find a vector or unit mistake.

### Objectives (Rui, brief §3), each with its exercise and check

| # | After the tutorial, the learner can… | Exercise | Check |
|---|---|---|---|
| 1 | write seek's desired velocity from target − position, capped at max speed | 1 | `check_ex1_seek.gd` |
| 2 | sum separation from neighbours within the radius (away, stronger when closer), handle coincident agents, and combine it with seek by weight | 2 | `check_ex2_separation.gd` |
| 3 | compute the steering force as desired − velocity and limit both the per-tick change and the final speed | 3 | `check_ex3_steer.gd` |
| 4 | update a group in two phases (snapshot, decide all, then move all), so that node order does not matter | 4 | `check_ex4_order.gd` |
| 5 | use the debug view and failure messages to tell whether a mistake is in a direction, `delta`, a weight or the update order, and explain the fix | 1–4 | the tryout: does the learner name the cause *before* looking at the code? |

### Why this order
- **One idea per exercise, in the order the data flows.** Each tick, a decision goes seek →
  separation → combine → steer, and the coordinator runs that decision for every agent. The
  exercises follow the same path, so each one adds the next stage of a pipeline the learner can already
  run.
- **Each exercise runs on its own (a review change Rui adopted).** In the starter, the later parts are
  not empty but deliberately naive:
  - `combine` returns seek alone;
  - `steer` jumps straight to the desired velocity;
  - the coordinator moves each agent as soon as it decides.

  So a correct exercise 1 is visible at once. Each check depends only on its own exercise and the
  earlier ones. Claude tested this with partial projects: each passes its own checks and fails exactly
  the next (`evidence/a9-teach-partials/`). Exercise 4 uses a test-only behaviour (move toward the other
  agents' average x), so it can be checked without the learner's seek or separation.
- **Each check fails on the starter for the right reason.** All four fail on assertions, never on a
  script error, and the failure line names the likely cause. For example: "seek may still return
  Vector2.ZERO", or "velocity changed 90.0 px/s in one tick; limits are 45 and 2" (TEST-REPORT A9.4).
- **The challenge comes after the exercises, on purpose.** The learner's exercise 2 is textbook 2-D
  separation. With it, every exercise check passes, but the wall scene strands walkers 28 px above the
  wall (measured, A9.4). Getting from "the rule works" to "the rule fits this game" is the step the game
  itself needed (§2, F3).
- **The same numbers as the game.** 45 px/s, 56 px, weight 2 and 120 px/s² are the game's values, so
  what the learner builds is a smaller copy of what the scarecrows do. Pressing F3 in the game shows the
  full version.

---

## 2. Implementation analysis

### Architecture (in the game)
- **Decide.** `World/CrowdSteering` (`godot/game/crowd_steering.gd`) is `World`'s first child, so it runs
  each physics tick after `Main` spawns and before any scarecrow moves. It:
  1. takes a snapshot of every live scarecrow's position, velocity, `at_wall` and `spawn_index`, sorted
     by spawn index;
  2. decides every walking scarecrow's new velocity from that snapshot only, using `Steering.seek`,
     `separation`, `combine` and `steer` (`godot/game/steering.gd`, pure static functions);
  3. writes only `velocity`.
- **Move.** `scarecrow.gd` remains the only writer of `position`. A lone scarecrow keeps (0, 45) and walks
  exactly as before A9: the wall on tick 574, as pinned before the change (R1).
- **Hybrid separation.** Between walkers the push is 2-D. From a scarecrow standing at the wall, only the
  sideways part counts, and a walker never moves up. Coincident scarecrows separate by spawn order,
  never by child order.
- **Edges (Revision 1).** Within 44.875 px of a screen edge, the outward part of the *desired* velocity
  is removed before `steer()`, so the ordinary force limit does the braking. A hard clamp remains as a
  safety net, and it never fires in the tests.
- **Pack spawns (Rui's choice).** From 30 s, every third spawn event places three scarecrows 20 px apart.
  The next spawn then waits three intervals, so the wave still totals 41 scarecrows.
- **Debug view.** `World/SteeringDebug`: F3 (`toggle_ai_debug`), `PROCESS_MODE_ALWAYS` so it works after
  game over, drawing on the render clock and only reading.
- **The teaching projects** hold the same functions and coordinator, with greybox agents and six scenes.
  Two things differ:
  - the coordinator moves the agents itself;
  - the debug push line is drawn as push × 45, not × weight × 45, so the drawing does not give away
    `combine`.

### Clock and determinism
- Steering decides on the physics clock: 60 ticks/s, the clock the walk has always used. The debug view
  draws on the render clock.
- Steering uses no randomness. The only random input is the spawn x, from `main.gd`'s seeded `rng`.
- Two seed-7 runs with scripted input match on all 13,817 scarecrow-ticks (R7).
- Reversing the child order changes nothing (R6: largest difference 0.000000000 px over 600 ticks).

### Measured cost (TEST-REPORT A9.3)
Six fresh processes at `--fixed-fps 60`, with an empty-scene baseline, 60 warm-up and 300 timed frames,
and the debug view hidden. At 41 scarecrows, the most alive at once:
- **7.00–7.79 µs per scarecrow per frame** when every scarecrow has a neighbour in range, against a
  budget of 10 µs. The worst case is about 0.32 ms, 1.9 % of a 16.7 ms frame.
- About 5.5 µs with no neighbour in range. Most of the price is the O(n²) pair loop (41 × 40 = 1,640
  pair checks per tick), the snapshot and the sort, not the separation terms.

### Limits
- **O(n²).** Fine at 41 agents; a much larger crowd would need a spatial grid.
- **Local only.** Steering does not plan paths. Here every scarecrow seeks straight down, so nothing more
  is needed.
- **Symmetry.** An exactly mirror-symmetric crowd funnels two walkers to 22 px just above the wall,
  because equal and opposite pushes cannot break the tie. With ±0.5 px of seeded jitter, the closest pair
  is 43.8–44.7 px in 12 of 12 seeds. This is kept as a named, tested known limit (Revision 2).
- **Difficulty.** Rui judged pack difficulty "no obvious change" in play, and the scripted stand-ins won
  8 of 8 seeds. Nobody else has played it.
- **Measurement.** The cost is CPU only, because headless mode draws nothing.

### Predicted implementation failures (brief §7) and what happened
| # | Predicted | What happened |
|---|---|---|
| F1 | compute and move in one loop | not in the game (R6 passes). It is the starter's deliberate coordinator, and check 4 catches it |
| F2 | the lone scarecrow changes | did not happen: R1 passes and all 21 earlier logs are unchanged |
| F3 | pure 2-D push strands walkers above the wall | **happened** in the first prototype (4 of 12 never landed). Prevented by the hybrid push. It became the tutorial's challenge |
| F4 | `normalized()` of a zero vector when two agents coincide | guarded by the spawn-index tie-break; R2's same-point case passes |
| F5 | no final speed cap | did not happen (R4: max 45.0000038) |
| F6 | the debug view reads stale data or writes state | R11: a run with the view on is identical. Rui checked the drawing at a screen |
| F7 | packs change the early spawns | did not happen (R9; `test_rules` 23/0) |

**Not predicted, and found:**
- the brief's own edge rule broke the force limit (Revision 1);
- the mirror-symmetric crowd (Revision 2);
- a test that could not fail (the R8 crowd started inside the brake zone);
- an unsupported `%e` format that `run-test.sh` does not flag;
- an instance-id change in one log after adding an input action.

All are in `teach/DEBUGGING.md`.

---

## 3. Predicted learner challenges against what was observed

Sources:
- the tryout (one participant, exercise 1, `evidence/a9-human/tryout-A-returned.md`);
- Rui's fresh-clone walkthrough (`evidence/a9-human/fresh-clone-walkthrough-zh.md`);
- the partial projects, which are measurements of code, not of a learner.

| # | Predicted (Rui, brief §6) | Observed |
|---|---|---|
| 1 | seek written as position − target; separation reversed | **Not observed.** The participant wrote target − position first time and passed 9/0. Exercise 2 was not attempted |
| 2 | dividing by a zero distance, or normalising the zero vector, for coincident agents | **Not observed** in a learner. Exercise 1 handles the zero case, and the participant did ("on the target, return zero"). Exercise 2 was not attempted |
| 3 | forgetting `delta`, or using it twice | **Not observed**: exercise 3 was not attempted |
| 4 | adding seek and separation without matching units | **Not observed**: exercise 2 was not attempted |
| 5 | computing and moving in one loop | **Not observed** in a learner. The starter's version fails check 4 by 0.01 px, which the tutorial calls out as invisible on screen |
| 6 | textbook 2-D separation strands agents above the wall | **Confirmed by measurement, not by a learner**: with textbook separation, all four checks pass and the wall check fails at 28 px. No learner attempted the challenge |

**What was observed instead:**
- **The environment, not the steering, was where the tutorial broke.** In the fresh-clone walkthrough:
  - `godot` was not on the PATH in PowerShell;
  - a full path in the outer command did not reach the wrapper's inner `godot`;
  - skipping `--import` stopped the first check with `Could not find base class "Scenario"`.

  None of these were among the predictions. All three were fixed in the tutorial before the tryout. The
  participant then said the environment set-up went smoothly, and singled out the note that `godot` must
  be found in the same Git Bash session (**observed, n = 1**).
- **Objective 5, observed (n = 1).** Both times a check failed, the participant named the cause before
  looking at the code. Once it was "seek() still returns the zero vector". Once it was "not reaching the
  target is a consequence of the first failure, not a second problem". Both were right. The debug view
  was not used, so whether it helps form the right understanding is still **predicted**.
- **Feedback that changed the teaching.**
  - The participant named the "later targets are not tested" line as the least helpful output, because
    it states a consequence, not a cause. Claude rewrote it to point at the first failure (`924530e`).
  - The participant found §2 long before exercise 1. Rui added a short reading path for exercise 1
    (`55ce072`).

**What this does and does not show.**
- A passing check shows that code meets the check, and the partial projects show that each check
  isolates its exercise.
- One participant passing exercise 1 without getting stuck shows that the first exercise and the set-up
  can work for a programmer close to the target learner. This participant had "a little" Godot, a
  partial match.
- It says nothing yet about exercises 2–4, about the predicted mistakes, or about the debug view's
  teaching value. Those remain **predicted** until more learners try more of the exercises.
- **Next step:** a second tryout through exercise 3. That is where predictions 1–4 would show up, if
  they are right.
