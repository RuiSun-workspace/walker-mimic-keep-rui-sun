# FACTCHECK — Mimic Keep A9 film (Steering behaviours, taught)

Every checkable claim in the narration, with its source in the repository at `9854ba6` (game source
unchanged since `a71661a`). Checked by Claude on 2026-12-12.

| Beat | Claim | Source | Status |
|---|---|---|---|
| B01 | Reynolds 1987 SIGGRAPH (flocks), 1999 GDC (steering) | the two papers, cited on screen and in teach/TUTORIAL.md | cited |
| B01 | steering force = desired − current, limited | `godot/game/steering.gd:54-56` | checked, shown in B07 |
| B02 | the learner and the five objectives | CHANGE-BRIEF.md §2–§3 (Rui's) | checked |
| B03 | 56 px radius; packs of 3, 20 px apart, from 30 s; outer two fan out within ~0.75 s | `godot/game/tuning.gd`; `logs/godot_test_steering_game_60fps.log` (R10: ≥ 40 px by tick +45) | checked, shown (take s1) |
| B04 | 12 spawned 10 px apart; from 3 s no walking pair under 40 px; closest 44 | `logs/godot_test_steering_scenarios_60fps.log` (R3: 44.016842 px) | checked, shown (take s2) |
| B05 | a walker dropped on a stander slides 38 px aside and lands | same log (R5: 38.042603 px) | checked, shown (take s3) |
| B06 | snapshot sorted by spawn order; decide; then write; difference 0 over 600 ticks | `godot/game/crowd_steering.gd:29,53-61,73`; `logs/godot_test_steering_rules_60fps.log` (R6) | checked |
| B07 | 2 px/s per tick; the first edge rule jumped 44 px/s and R4 caught it | `steering.gd:55`; commit `7a03c7e` log (dv 44.045345) | checked |
| B08 | 11 rules pass; 21 earlier runs unchanged; ≤ 7.8 µs per scarecrow at 41, budget 10 | TEST-REPORT.md A9.1–A9.3; `evidence/a9-final/summary.txt`; `evidence/a9-cost/` (max 7.79) | checked |
| B09 | starter check fails: did not move on the first tick; seek may still return zero | `logs/starter_check_ex1_seek_60fps.log` | checked, quoted |
| B10 | after the fix: 9 passed, 0 failed | `evidence/a9-teach-partials/logs/P1_check_ex1_seek.log` | checked, quoted |
| B11 | each check depends only on its own and earlier exercises; one tryout; cause named before code; none of 6 predictions appeared | `evidence/a9-teach-partials/README.md`; `evidence/a9-human/tryout-A-returned.md`; teach/REPORT.md §3 | checked |
| B12 | textbook separation: 3 walkers hang 28 px above the wall | `evidence/a9-teach-partials/logs/ALLtb_check_challenge_wall.log` | checked |
| B13 | who did what | SOURCES.md (A9 section) | checked |
