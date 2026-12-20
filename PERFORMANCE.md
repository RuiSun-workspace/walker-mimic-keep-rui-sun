# Performance — Assignment 10 final build (game source `d356dd0`)

Measured by Claude Code on 20 December 2026, Windows 11, Godot 4.7.2.stable.official.ed1daf0bf, headless at
`--fixed-fps 60` through `./scripts/run-one.sh <script> 60 600`, on an otherwise idle machine (after the clean-clone
run finished; nothing else of ours running). Three fresh processes per script. Headless prices the **CPU only**:
drawing, the GPU and the new Revision 31 art's texture cost are not measured here. Logs:
[evidence/a10-final-perf/](evidence/a10-final-perf/).

## Assignment 6 particle cost (`godot/tests/cost_effects.gd`)

Frame-time means in µs (each process: five timed runs; "off" = the game scene with both effects off).

| Case | Final build, runs 1 / 2 / 3 (mean of the five run means) | At `a6` (agent run / Claude rerun) |
|---|---|---|
| empty scene (control) | 5.9 / 6.3 / 5.9 | 5.8 / 6.2 |
| game, effects off | 811.7 / 798.3 / 801.0 | 56.9 / 64.2 |
| off → Effect A (impact burst) | +10.0 / +22.8 / +21.2 (runs 1 and 3 within noise) | +20 to +25 |
| off → Effect B (burning embers) | +36.6 / +64.0 / +59.4 | +43 to +49 |
| off → R7 (both, with the run-7 hit effects) | +75.5 / +105.6 / +88.0 | — (R7 case added in A10) |

The effects themselves cost about what they cost at `a6`. What grew is the game scene without them: from about 60 to
about 800 µs per frame, because the A10 game carries much more per frame (four enemy types with statuses, cards,
bosses, the HUD and card views, the sound router, the Revision 31 presentation scripts). 0.8 ms is 4.8 % of a 16.7 ms
frame on this CPU.

## Assignment 9 steering cost (`godot/tests/cost_steering.gd`)

Price of steering per enemy per frame (on − off), µs; budget ≤ 10 µs at 41 enemies (CHANGE-BRIEF §4.4).

| At 41 enemies | Final build, runs 1 / 2 / 3 | At `a9` (six runs) |
|---|---|---|
| dense (every enemy has a neighbour within 56 px) | **11.01 / 10.87 / 11.16 — over budget** | 7.27, 7.27, 7.00, 7.18, 7.79, 7.31 (pass) |
| spread (no neighbour in range) | 8.74 / 8.84 / 8.90 | 5.45 to 5.62 |

**The final build misses the Assignment 9 steering budget** by about 1 µs per enemy in the dense case: the script's
own budget check fails in all three runs (exit 1; the script is a measurement, not part of `run-all.sh`, and its budget
was not changed). In frame terms the worst run is 11.16 × 41 ≈ 0.46 ms, 2.7 % of a 16.7 ms frame. The likely cause is
that A10 made steering per enemy type (each type's own speed cap, brake zone and status factors, read through virtual
calls) and added statuses (chill, freeze, haste) that the A9 scarecrow did not have; that cause is an inference from
the code, not a profile. An earlier A10 measurement taken while the machine was busy (`evidence/a10-perf/`, 12.21 µs)
is superseded by these idle runs.

## What this does not show

GPU time and the frame rate of the exported game with the new art; a dense late Endless wave in real time. Rui's play
of the exported build is the only real-time observation (TEST-REPORT.md).
