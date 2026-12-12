Step A is in place, but R4 fails on the R8 edge scenario, so I stopped there as you asked: the edge rule is still exactly as the brief states it. Nothing is committed.

## R4 fails at the edges

`test_steering_rules` passes 20 and fails 2 at 30, 60 and 144 fps. The three logs are identical. Both failures are R4 in the R8 scenario:

```
MEASURED R4 R8 left: 10920 scarecrow-ticks, max speed 45.000003815 px/s, max velocity change 44.045345306 px/s per tick
FAIL R4 R8 left: speed <= 45 px/s and velocity change <= 2.000000 px/s per tick on every tick (+-0.001)  0 speed and 9 change violations: [f=31 #4 dv 44.045345 from (-44.02785, 4.27039) to (0.0, 3.029324)] [f=31 #8 dv 29.452509 ...] [f=42 #0 dv 28.022528 from (-28.02253, 0.0) to (0.0, 0.0)] ...
MEASURED R4 R8 right: ... max velocity change 44.045364380 px/s per tick
FAIL R4 R8 right: ... 0 speed and 9 change violations (mirror image of the left)
RESULT test_steering_rules: 20 passed, 2 failed
```

- **The measured number:** the largest velocity change is **44.05 px/s in one tick**, against a limit of 2.0. There are 9 violations on each side, all in ticks 31 to 58.
- **The cause:** each violation is the edge rule ("v.x set to 0 if it would push past the margin") cutting a sideways velocity of up to 44 px/s to 0 in one tick. Speed never exceeds 45.
- **R8 itself passes:** x stayed within 28.000000 to 1252.000000.
- **What R4 needs from Rui:** a dated Revision that either changes the edge rule (for example, apply the margin to the desired velocity so the force limit still applies, with a braking zone) or exempts edge-clamped ticks from R4. I haven't changed either.

The R8 runs also ended `LOST` at tick 910 with 10 of 12 scarecrows at the wall, because gate damage ended the game. The gate switch in Step B would let that scenario finish.

## The rest of `test_steering_rules`

Everything else passed:

| Rule | Result |
|---|---|
| R1 | Lone scarecrow keeps x 200 and velocity (0, 45), and reaches the wall on tick 574, as before. |
| R2, side by side | After tick 1, velocities are (−1.796631, 44.1213) and (1.796631, 44.1213): exactly equal size. |
| R2, same point | The later spawn moves right; positions stay finite; both reach the wall. |
| R6 | Normal and reversed child order give identical positions over 600 ticks (largest difference 0.000000000 px). The crowd moved up to 87.35 px sideways. |
| R4, other scenarios | Pass. Largest change 2.0000019 px/s per tick, largest speed 45.0000038 px/s, both inside the 1e-3 tolerance. |

## `test_pins_a9` at 60 fps: 12 passed, 5 failed

Every failure is a CHANGES row, and the brief predicts each one:

| Failing row | Measured | Predicted by |
|---|---|---|
| (b) x equals spawn x on every tick | moves from tick 1 | R2 |
| (b) wall gap = 20.0 px | 55.998901 | R2 |
| (c) x equals spawn x on every tick | moves from tick 1 | R2 (same-point case) |
| (c) wall gap = 0.0 px | 55.999451 | R2 |
| (d) walker lands at x 640.0 | 678.04 (38.04 px aside) | R5 (≥ 35 px; prototype measured 38.0) |

- **INVARIANT rows:** all 10 pass. That covers the lone walk on tick 574, wall-standers never moving, gate HP per tick, and the 11 spawns before 30 s.
- **The two (f) CHANGES rows still pass,** because the pack spawner doesn't exist yet. Expect them to fail in Step C, then Step F re-pins them.

## The 21 earlier runs

All 21 pass with their pinned counts: 23, 14, 132, 9, 128, 29, 156, 54, 38, 36, 68, 13, 166, 107, 325. `burning_tint` is 49/0 and `wall_targeting` 10/0 at each of 30, 60 and 144.

`git diff --stat logs/` shows only `logs/godot_test_pins_a9_60fps.log` changed, so **all 21 earlier logs are identical** to the committed ones. Git's CRLF warnings are about line endings only.

I piped those runs through `tail`, which hides the wrapper's exit code. Instead I checked that every result line shows 0 failed, and that no log contains `SHADER ERROR`, `SCRIPT ERROR`, `Failed loading resource` or a line starting `ERROR`.

## What changed

- **`godot/game/steering.gd` (new):** `seek`, `separation` (hybrid, with the spawn-order tie-break), `combine`, `steer`.
- **`godot/game/crowd_steering.gd` (new):** takes a snapshot sorted by spawn index, decides every velocity, then writes `velocity` only for walking scarecrows. It has a test-only `enabled` switch and `last_push` for the future debug view.
- **`scarecrow.gd`:** adds `velocity` and `spawn_index`; moves by `velocity`.
- **`main.gd`:** `next_spawn_index`, set in `spawn_scarecrow()` and zeroed in `reset()`.
- **`tuning.gd`:** the four `STEER_*` constants. The `PACK_*` constants wait for Step C.
- **`main.tscn`:** `World/CrowdSteering` as the first child of `World`.
- **`godot/tests/test_steering_rules.gd` (new).**
- **Side effect of `--import`:** it created untracked `.uid` files for the new scripts and for `test_pins_a9.gd`. The test file itself is unchanged.
- **Unchanged:** `godot/shaders/` and `scripts/run-test.sh`.

## Still needs a human at a screen

- **The R4/R8 decision.** Rui needs to choose the Revision before Step B. Steps B to D would inherit the same edge behaviour.
- **One optional play of `main.tscn`.** Check that single scarecrows look unchanged and that the rare overlapping pair now slides apart. Headless runs draw nothing, so I can't see this.
- **The brief's visual checks wait for later steps.** Fan-out in S2/S3 comes in Step B, packs in Step C, and the debug lines in Step D.
