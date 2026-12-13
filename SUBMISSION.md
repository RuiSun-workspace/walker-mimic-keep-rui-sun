# SUBMISSION — CSYE 7270 Assignment 9

**Assignment:** Assignment 9 - Teach One Game-AI Technique: Explain, Show, Try

**Student:** Rui Sun

**Project name:** `walker-mimic-keep-rui-sun` (game: *Mimic Keep*)

**GitHub repository URL:** https://github.com/RuiSun-workspace/walker-mimic-keep-rui-sun

**Git tag and submitted commit SHA:** tag `a9`, on the commit that adds this file. A commit cannot contain its
own SHA: run `git rev-parse a9^{commit}` on the clone, and see the Canvas note.

**Game-source revision shown in the film:** `a71661a`. No file under `godot/game/` changed after it:
`git diff --stat a71661a a9 -- godot/game godot/project.godot` prints nothing. Later commits add tests' printed
text, `teach/`, documents, the capture script `godot/tools/capture_a9_film.gd` and `youtube/claude-liam-walker-mimic-keep-a9-gamedev/`.

**Godot version, renderer, and operating system:** Godot `4.7.2.stable.official.ed1daf0bf`, Forward+, Windows 11.

**Technique, and where it works in the game:** Steering behaviours (Reynolds): seek, hybrid separation, a
limited steering force, and decide-then-move. They run in `World/CrowdSteering`, which decides every walking
scarecrow's velocity each physics tick; scarecrows spread out instead of stacking, and packs of three fan out
within 0.75 s. Debug view: F3.

**Learner (target audience):** a Godot 4 / GDScript programmer who has never written game AI.

**Exercises and their checks (starter: all FAIL; solution: all PASS):**

| Check | Solution | Starter |
|---|---|---|
| `check_ex1_seek.gd` | 9/0 PASS | 2/3 FAIL (assertion) |
| `check_ex2_separation.gd` | 6/0 PASS | 1/5 FAIL (assertion) |
| `check_ex3_steer.gd` | 3/0 PASS | 1/2 FAIL (assertion) |
| `check_ex4_order.gd` | 3/0 PASS | 1/2 FAIL (assertion) |
| `check_challenge_wall.gd` (optional) | 8/0 PASS | 2/3 FAIL (assertion) |

**Measured cost per agent, at how many agents, on what machine:** 7.00–7.79 µs per scarecrow per frame (worst
layout, six fresh processes) at 41 scarecrows, the most alive at once; budget 10 µs. AMD Ryzen 7 5800H, 16
threads, headless, `--fixed-fps 60` (CPU only).

**Tryout:** one participant, a classmate of Rui's, 2026-12-12, exercise 1: passed 9/0 without getting stuck,
named both failure causes before reading the code; anonymous quotes with consent. Tutorial and check message
changed in response (TEST-REPORT.md A9.8).

**Final film URL and filename:** https://northeastern-my.sharepoint.com/:v:/g/personal/sun_r3_northeastern_edu/IQDpIeyzQyhzQ5fJI72RL-QNAbeaOzZPmyQwYp9gj4XZ2oo?nav=eyJyZWZlcnJhbEluZm8iOnsicmVmZXJyYWxBcHAiOiJPbmVEcml2ZUZvckJ1c2luZXNzIiwicmVmZXJyYWxBcHBQbGF0Zm9ybSI6IldlYiIsInJlZmVycmFsTW9kZSI6InZpZXciLCJyZWZlcnJhbFZpZXciOiJNeUZpbGVzTGlua0NvcHkifX0&e=Wznxlz — `claude-liam-walker-mimic-keep-a9-gamedev.mp4`

**Final film SHA-256:** `5de0e0842b33391d067d0515f20333c1e36fb864335feb546e7eadaf4f9eecac` (23,095,610 bytes,
3840×2160, 214.9 s)

**Summary of my work:**
- Rui wrote the learner, the learning objectives, the exercise designs, the predicted learner challenges and
  the tutorial (`teach/TUTORIAL.md`). Rui decided both brief revisions, ran the in-play human checks and the
  fresh-clone walkthrough, and organised the tryout.
- Claude Code (Opus 5.5) did the rest: it drafted the brief's specification, built the steering, tests,
  teaching projects and exercise checks through agent sessions (prompts in `prompts/a9/`, transcripts in
  `sessions/a9/`), wrote the probes, TEST-REPORT, DEBUGGING and the REPORT draft, and built the film.
- Rui reviewed and approved each step (SOURCES.md, FRICTIONAL.md).

**Known limitations:**
- An exactly mirror-symmetric crowd funnels two walkers to 22 px above the wall. This is a tested known
  limit.
- Pack difficulty was judged by Rui alone.
- There was only one tryout participant, on exercise 1, so the six predicted learner mistakes are unobserved.
- The cost figures exclude rendering.
- The film's captures use scripted key input, labelled on screen.
