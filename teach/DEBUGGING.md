# Debugging guide — steering behaviours

Every entry below **actually happened** while this project was built, in December 2026: in the game
(Mimic Keep, `godot/`), in the teaching projects (`teach/`), or in a test written for them. Each entry
gives what you see, how it was found (the real check output or observation, with the commit or log
that holds it), why it happens, and the fix. Entries from the learner tryout will be added after it.

This guide was drafted by Claude (an AI assistant) from the project's records (`FRICTIONAL.md`,
`evidence/`, the commit history). Rui has not reviewed it yet. The tutorial (`TUTORIAL.md`) is Rui's.

| # | Symptom | Exercise |
|---|---|---|
| 1 | Velocity jumps far more than 2 px/s in one tick | 3 |
| 2 | Two agents slide together instead of apart | 2 |
| 3 | Reversing the node order changes the result by a hair | 4 |
| 4 | Agents stop above the wall and never land | challenge |
| 5 | A check passes but tests nothing | writing your own checks |
| 6 | The log has an ERROR line, but the check still "passes" | all |
| 7 | A log changed, but no number did | all |
| 8 | A failure message points at the wrong cause | challenge |

---

## 1. The velocity jumps far more than 2 px/s in one tick

**What you see.**
```
FAIL: speed reached 45.0 px/s and velocity changed 90.0 px/s in one tick (tick 1); limits are 45 and 2. Subtract current velocity, apply max_force * delta, then cap final speed.
```
This is `check_ex3_steer.gd` on a project where exercises 1 and 2 are done and `steer()` is still the
starter's version (`evidence/a9-teach-partials/logs/P2_check_ex3_steer.log`). The agent starts moving
right at 45 px/s, and its target is to its left. In one tick its velocity became 45 px/s to the left,
a change of 90.

The same mistake happened in the game, in a different place (`7a03c7e`,
`logs/godot_test_steering_rules_60fps.log` at that commit):
```
FAIL R4 R8 left: ... 9 change violations: [f=31 #4 dv 44.045345 from (-44.02785, 4.27039) to (0.0, 3.029324)] ...
```
An extra rule set a scarecrow's sideways velocity to 0 when it reached the edge of the screen. That is
a change of 44 px/s in one tick.

**Why.** The force limit only works if every change of velocity goes through `steer()`. Returning the
desired velocity, or writing `velocity.x = 0` anywhere else, skips the limit.

**Fix.**
- In exercise 3, compute the force as `desired - velocity`, cap it at `max_force * delta`, add it,
  then cap the speed.
- In the game, the edge rule was changed (CHANGE-BRIEF.md, Revision 1). The rule no longer writes the
  velocity. Near the edge it removes the outward part of the *desired* velocity, and `steer()` slows
  the scarecrow down within the limit. The zone is wide enough to stop in: 28 px +
  2 × 45² / (2 × 120) ≈ 45 px. After the fix, the largest change was 2.0000017 px/s.

If the numbers are about 60 times too large or too small, check `delta`: 120 px/s² at 60 ticks/s is
2 px/s per tick.

## 2. Two agents slide together instead of apart

**What you see.** In the game's crowd preview, two scarecrows ended 22 px apart just above the wall,
against a rule of at least 40 px (`e2af44c`):
```
FAIL R3 from 3 s on, no two walking scarecrows are under 40 px apart  (closest 21.974976 px, #1 and #2 at tick 849)
```

**How it was found.** A throw-away prototype had measured 44.1 px on the same layout, so the code was
suspected first. The same probe on both builds gave 21.975 px and 44.083 px. Positions were identical
up to tick 700, then split when one walker was exactly above an agent standing at the wall
(`evidence/a9-probes/summary.md` §7).

**Why.** The 4 × 3 crowd was exactly mirror-symmetric. The two middle walkers stayed mirror images all
the way down. The agents standing below pushed each of them inward with equal force. Their own push on
each other was purely sideways and equal, so nothing could break the tie, and they slid into the same
gap.

**Fix.** The steering was not changed. Real spawns are never exactly symmetric. With each start
position moved by a seeded random amount of up to ±0.5 px, the closest pair was 43.79–44.74 px in 12
of 12 seeds. The crowd scene now uses that jitter (seed 1, 44.02 px). The exact mirror layout stays in
the test as a named known limit (CHANGE-BRIEF.md, Revision 2).

**Lesson.** Equal and opposite forces cancel. If your crowd looks stuck in a perfect pattern, nudge
one agent by a fraction of a pixel and run it again. If the problem disappears, it was symmetry, not a
sign error.

## 3. Reversing the node order changes the result by a hair

**What you see.** This is `check_ex4_order.gd` on the starter, whose coordinator moves each agent as
soon as it decides (`logs/starter_check_ex4_order_60fps.log`):
```
FAIL: spawn #4 differs by 0.01 px at tick 52 after child order was reversed. An agent may be reading a neighbour that already moved this tick—snapshot first, then apply.
FAIL: two agents 20 px apart got speeds 20.0000 and 19.6667 px/s (difference 0.3333); they are mirror images, so the speeds must be exactly equal. ...
```
A difference of 0.01 px cannot be seen on screen. Only the check shows it.

**Why.** In a one-pass loop, the second agent decides after the first has already moved, so it reads
a position from the next tick. Which agent goes first depends on the child order.

**Fix.** Three phases: copy every agent's state into a snapshot, decide every new velocity from that
one snapshot, then write and move them all. Sort by spawn index, so the order in which the sums are
added cannot change the result either.

## 4. Agents stop above the wall and never land (the challenge)

**What you see.** All four exercises pass, but in `wall_scene` three agents hang just above the wall:
```
FAIL: walker #5 stopped 28.0 px above the wall, over the agent standing at x 520. Turn on F3 in wall_scene and look at the push it gets from the agent below it, and at its seek.
```
This is a project that finished all four exercises with textbook separation
(`evidence/a9-teach-partials/logs/ALLtb_check_challenge_wall.log`). It also happened in the first game
prototype. There, 4 of 12 crowd scarecrows never reached the wall in 60 s, and in a full wave only
24–30 of 34 did (`evidence/a9-probes/summary.md` §4.2).

**Why.** Look at the orange push line with F3 on. Compare it with the seek direction.

**Fix.** This is the tutorial's challenge, so the answer is not written here. The game's answer is in
`godot/game/steering.gd`; try the challenge before you read it.

## 5. A check passes but tests nothing

**What you see.** Nothing: every line says PASS. That is the problem.

**How it was found.** The game's edge test (R8) spawned its crowd at x 40. That point is already inside
the 44.875 px braking zone, so no scarecrow ever entered the zone at speed, and the test would have passed
with no braking at all. Claude noticed this while reading the test, not from its output. A separate
probe started crowds outside the zone and showed that they enter at up to 32.9 px/s and stop by
x 38.9 (`240737d`).

A second case was Claude's own. To test the symmetry idea in entry 2, the first sweep moved the whole
crowd sideways by amounts from −2.5 to +5 px. All 13 results were identical. Moving every agent by the same amount
changes no distance between them, so the sweep could not have shown anything. The second sweep moved
each agent by its own random amount (`evidence/a9-probes/summary.md` §7). The
failed first sweep is kept, labelled, in `evidence/a9-probes/r3/probe_r3_translate_sweep.gd` and `.log`.

**Fix.** Make every check able to fail:
- Assert that the situation you meant to test actually happened. The R8 test now asserts that some
  scarecrow entered the zone faster than 20 px/s.
- Run the check once against code you know is wrong. Every exercise check in `teach/` fails on the
  starter, and each passes only once its own exercise is done
  (`evidence/a9-teach-partials/README.md`).

## 6. The log has an ERROR line, but the check still "passes"

**What you see.** A check prints its PASS and FAIL lines as usual, but the log also contains:
```
ERROR: String formatting error: unsupported format character.
```
This happened in a test written for the game (`sessions/a9/session-2e-step-B.jsonl`). A format string
used `%e` (scientific notation), which GDScript's `%` operator does not support.
`scripts/run-test.sh` looks only for `SCRIPT ERROR`, `SHADER ERROR` and `Failed loading resource`, so
it did not flag the line.

**Fix.** Use `%f` or `%.6f`. Read the whole log, not just the PASS and FAIL lines. A line that starts
with `ERROR:` means some printed number may be missing or wrong.

## 7. A log changed, but no number did

**What you see.** Adding the F3 input action to the game's `project.godot` changed one earlier test's
log. Every assertion still passed (68/0), but two lines printed a different object ID
(`585ada6`):
```
-PASS walk track node "Sprite" resolves (Sprite:<Sprite2D#30769415633>)
+PASS walk track node "Sprite" resolves (Sprite:<Sprite2D#30786192850>)
```

**How it was found.** The old `project.godot` was put back, and the log was identical again. With the
new action, the ID was the same on every run. The new input event is one more object created when the
engine starts, so every later ID shifts.

**Fix.** Nothing to fix in the game. When you compare logs line by line, expect object IDs
(`#30769415633`) to change whenever the project creates a different number of objects at start-up. Do
not print them in a check unless you need them.

## 8. A failure message points at the wrong cause

**What you see.** On the untouched starter, the challenge check says:
```
FAIL: walker #5 stopped 450.0 px above the wall, over the agent standing at x 520. Turn on F3 in wall_scene and look at the push it gets from the agent below it, and at its seek.
```
But these walkers never moved at all. `seek()` still returns zero (`logs/starter_check_challenge_wall_60fps.log`).

**Why.** The message was written for a learner who has finished exercises 1–4. It assumes the agent
walked and then stopped.

**What to do.** Finish exercises 1–4 before you try the challenge. If an agent's distance to the wall
is the same as where it started (450 px here), it never moved: go back to exercise 1. Whether to
change the message is decided after the tryout.

---

## Two silent behaviours of Godot 4.7.2 (measured by a probe, not failures we hit)

These were measured on 4.7.2 before any steering code was written (`evidence/a9-probes/summary.md`
§6, `probe_names.log`). They are listed because they explain how exercises 1 and 2 can fail without any
error message.

- `Vector2.ZERO.normalized()` returns `(0, 0)` and prints nothing. Two agents on the same point then
  get no push from each other and stay stacked.
- `Vector2(0, 0) / 0.0` returns `(nan, nan)` and prints **no error line**, so `run-test.sh` cannot catch
  it. The checks therefore assert `is_finite()` on positions.
