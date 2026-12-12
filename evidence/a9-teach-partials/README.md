# Partial learner projects (Claude, 2026-12-12)

CHANGE-BRIEF.md §4.5 says each exercise check depends only on its own exercise and the earlier ones.
To test that, Claude built scratch copies of `teach/starter/` with the solution's code for some
exercises only, and ran the checks on them headless at `--fixed-fps 60`. The scratch projects are
not committed. They are rebuilt with `build_partials.py <repo> <outdir>`; the two textbook
variants replace the solution's hybrid wall branch in `separation()` with
`away = d / dist if dist > 0.0 else tie`.

| Project | Learner code from the solution | ex1 | ex2 | ex3 | ex4 | challenge |
|---|---|---|---|---|---|---|
| P1 | seek | PASS 9/0 | FAIL 1/5 | | | |
| P2 | + separation, combine | PASS 9/0 | PASS 6/0 | FAIL 2/1 | | |
| P3 | + steer | PASS 9/0 | PASS 6/0 | PASS 3/0 | FAIL 1/2 | |
| P4only | the coordinator only | FAIL 2/3 | | | PASS 3/0 | |
| P3tb | P3, textbook 2-D separation | | PASS 6/0 | | | FAIL 2/3 |
| ALLtb | all four, textbook 2-D separation | PASS 9/0 | PASS 6/0 | PASS 3/0 | PASS 3/0 | FAIL 2/3 |

No run printed a SCRIPT ERROR. Each check passes as soon as its own exercise and the earlier ones are
done, and fails only on the next one. A learner who finishes all four exercises with textbook
separation passes every exercise but fails the challenge: three walkers stop 28 px above the wall,
which is the challenge the tutorial sets (§5).

One message to revisit: on the untouched starter the challenge check says to look at the push from
the agent below, but those walkers never moved because seek is still zero (450 px above the wall).
