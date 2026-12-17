# A10 audit: the enemies in real play (CHANGE-BRIEF.md §6)

Written by Claude (Opus 5.5) on 2026-12-17, outside the build agents' runs, at commit `3ab1c74`
(run 2). Script: `godot/audit/audit_enemies_in_play.gd`. It measures and prints; it does not pass or
fail. The gap it probes is Rui's prediction §10.1 (one speed cap for every enemy), now that run 2 has
made the cap per type, plus what run 2's tests never did: **real spawning, real arrows and real
element hits for minutes at a time**, and a restart in the middle of a fight.

```bash
./scripts/run-test.sh ../audit/audit_enemies_in_play.gd 60 900   # also 30 and 144
```

Logs: `evidence/a10-audit/godot_audit_enemies_in_play_{30,60,144}fps.log`. Every run exited 0 with no
`SCRIPT ERROR`, `SHADER ERROR`, `Failed loading resource` or other `ERROR:` line. 144 fps printed the
same numbers as 60; 30 fps differs only in the second decimal of some closest distances (minimums
sampled on a coarser tick), and its totals match within one shot.

**Fixture (printed in the log):** the playground's spawn table `[scarecrow, scarecrow, shield, iron,
slime]`, seeds 1 to 8, 60 s per run; the archer stands still at x 640 and auto-fires; one element held
for the whole run, set by real Space key events; gate damage off, so enemies that reach the wall stay
there and the crowd is denser than in real play. 3 elements × 8 seeds = 24 runs.

## What held (measured, not assumed)

| Claim | Measured over 24 runs × 60 s |
|---|---|
| No enemy goes faster than its own top speed | largest `|v| − top` **+0.0000 px/s** for every type |
| Velocity changes by at most 2 px/s per tick, except the freeze tick | no tick over the limit for any type; the A9 edge safety net (`crowd_steering.gd`, `v.x = 0`) **never fired** |
| A frozen slime does not move | largest move while frozen **0.000 px** |
| A restart mid-fight leaves nothing behind | before: straw burning, shield burning, iron chilled, a slime frozen, element ice, 6 enemies, `spawn_events` 3, `next_spawn_index` 6. One tick after `reset()`: 0 enemies, 0 arrows, counters 0, element fire. 2 s later: 0 effects, 0 emitters still emitting |

## Findings

### F1. The archer wastes ice arrows on frozen slimes while another slime runs

With ice held, **48 of 759 shots (6.3 %)** went to a slime that was already frozen while an unfrozen
slime walked inside the archer's cone (per seed: 0, 6, 11, 11, 0, 8, 0, 12). Since Revision 2.2 an ice
arrow on a frozen slime only deals its 10 physical damage, so each of those shots is a freeze that did
not happen.

Cause: the archer aims at the **nearest** enemy in its cone (`archer.gd` `nearest_target()`, A7/A8).
A frozen slime stops, and the running ones are often still further away, so the frozen one stays the
nearest. Claude's hand estimate in brief §2.4 assumed the opposite ("the moving ones pass the frozen
one and become the nearest target, so nearest-target aiming spreads the freezes by itself"). The
audit shows that is only partly true. Claude listed this as a possible failure in §10; run 2 neither
changed nor tested it.

Why it matters: Encounter 1 ("freezing a fast enemy buys time") depends on spreading freezes across a
pack. **Rui's decision** (it changes a rule the player feels):
- (a) keep nearest-target; the player has to move to aim at the runner, which is itself a tactic;
- (b) the archer skips a frozen enemy when another target is in the cone (every element);
- (c) skip a frozen enemy only while ice is selected.

### F2. A fast slime overlaps slower enemies on screen

In 21 of 24 runs two walking enemies were closer than 28 px (half a sprite width) on 1–5 % of ticks.
Most of it is a slime pack right after it spawns: the three slimes start `PACK_GAP` = 20 px apart (an
A9 number chosen for 45 px/s scarecrows) and separation pulls them apart within about 0.4 s, mostly
above the top of the screen. But on screen a slime came within **10.47 px of a shield** (ice seed 6)
and **13.41–16.61 px of iron** (seed 8): at 130 px/s it closes on a slow enemy faster than separation,
limited to 2 px/s per tick, can steer it aside, so it runs through for up to about 1 s (59 ticks).

The run-2 test saw 12.47 px in a scripted crowd and passed, because it checks limits, not spacing. No
rule is broken; this is a look problem. **Rui's decision:** leave it (a small blob passing a tall
enemy may read fine), or widen the slime pack's spawn gap and/or the slime's separation radius.

## Side data for run 4 (not a claim; same fixture, archer standing still)

Slimes that reached the wall, one element held for the whole run: **fire 59 of 78, lightning 44 of
78, ice 38 of 78.** Holding ice alone does not stop the packs, because frozen slimes are not killed;
the encounter needs freeze-then-switch. Run 4's bot comparison (§5) is the real test.

## A mistake in the audit itself, caught and fixed

The first version pressed Space for the restart check *after* disabling the archer, so the key never
reached it and the "before" line printed `element fire`: the check that the restart puts the element
back to fire could not have failed. Claude noticed the line while writing this report, moved the two
Space presses before the archer is disabled, and reran all three rates; the "before" line now prints
`element ice` and the "after" line `element fire`.

## Not covered

- The archer never moved, so the player's own aiming is not measured.
- Gate damage was off.
- In these seeds no enemy came closer than about 61 px to an edge; slime packs at the edges are only
  covered by run 2's scripted `test_enemy_steering` (x stayed in [60, 142.47] / [1137.53, 1220]).
- Returning to the title in the middle of a fight: the title screen arrives in run 6. Rerun this audit
  then.

## Rui's decisions (2026-12-17)

- **F1: keep nearest-target aiming** (option a). To freeze the running slime the player has to move;
  that is part of the tactic the instructor asked for (choosing the target). Run 4's bot comparison
  for Encounter 1 counts moving as part of the right policy.
- **F2: leave it for now.** It breaks no rule; it is recorded as a known limitation and looked at again
  when the effects and looks are redone.
- Rui's remark that "the numbers are a bit off" waits for the encounters of run 4 (brief §13 T3).
