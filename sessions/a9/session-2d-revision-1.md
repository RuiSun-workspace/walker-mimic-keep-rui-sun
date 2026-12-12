Revision 1 is in, and R4 and R8 now both pass in the edge scenario. Nothing is committed.

## What changed (2 files)

- **`godot/game/tuning.gd`:** `STEER_BRAKE_ZONE` is computed from the revision's formula, `STEER_EDGE_MARGIN + 2.0 * SCARECROW_SPEED * SCARECROW_SPEED / (2.0 * STEER_MAX_FORCE)`, and the comment cites Revision 1. The exact value is **44.875 px**, so the right-hand zone starts at x > 1235.125. The revision rounds these to 45 and 1235.
- **`godot/game/crowd_steering.gd`:** inside the zone, the desired velocity's x is clipped before `steer()`: `maxf(desired.x, 0)` at the left edge, `minf(desired.x, 0)` at the right. The hard `v.x = 0` at the margin stays as the safety net, with a comment citing Revision 1.

## The edge scenario

| | Step A (`7a03c7e`) | Revision 1 |
|---|---|---|
| R4, largest velocity change in one tick | 44.05 px/s (9 violations per side) | **2.0000014 px/s** (left), **2.0000017 px/s** (right); limit 2 + 1e-3 |
| R4, largest speed | 45.0000038 | 45.0000038 |
| R8, left edge, x range | 28.000000 to 169.96 | **40.000000 to 198.600372** |
| R8, right edge, x range | 1110.04 to 1252.000000 | **1081.398682 to 1240.000000** |

No scarecrow now moves outward of its spawn column. The extreme x values are the spawn columns themselves, 40 and 1240.

**The safety clamp never fired.** To check, I added one temporary `print` line in the clamp branch of `crowd_steering.gd`. I ran `test_steering_rules.gd` at 60 with it: 22/0, and no clamp line was printed. Then I removed it before the official runs. `crowd_steering.gd` has no `print` left. That check covers only that test file; nothing reports the clamp in the other tests.

## Results

- **`test_steering_rules`:** 22 passed, 0 failed at 30, 60 and 144 fps. Everything outside the edge scenario has the same numbers as in Step A.
- **`test_pins_a9` at 60:** 12 passed, 5 failed. These are the same five CHANGES rows as in Step A, all predicted by the brief: (b) x and (b) gap 55.998901, (c) x and (c) gap 55.999451, (d) lands 38.04 px aside. All INVARIANT rows pass.
- **The 21 earlier runs:** all pass with their pinned counts: 23, 14, 132, 9, 128, 29, 156, 54, 38, 36, 68, 13, 166, 107, 325, `burning_tint` 49/0 and `wall_targeting` 10/0 at each of 30, 60 and 144. None of the three long logs I scanned (`pins_a7`, `archer_state_machine`, `archer_edges`) contains an error line.

`git diff --stat logs/` (against `7a03c7e`):

```
 logs/godot_test_steering_rules_144fps.log | 14 +++++++-------
 logs/godot_test_steering_rules_30fps.log  | 14 +++++++-------
 logs/godot_test_steering_rules_60fps.log  | 14 +++++++-------
```

Only the three `test_steering_rules` logs changed: the R8 rows now show the new x ranges and passing R4 results. All 21 earlier logs and the `test_pins_a9` log are byte-identical to the commit.

## Still needs a human at a screen

- **How the braking looks.** Headless runs draw nothing, so whether the slowdown near the screen edge looks natural or reads as an invisible wall needs a look. Step B's crowd preview (S2) is the first scene that can show it.
- **The R8 scenario still ends in a loss** after about 921 ticks, with 10 (left) and 9 (right) of 12 scarecrows at the wall. Gate damage ends the run before the rest land. The bounds and limits held for the whole run, and the gate switch in Step B will let the scenario finish.
