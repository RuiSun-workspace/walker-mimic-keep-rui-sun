# SUBMISSION — CSYE 7270 Assignment 10

Facts filled in by Claude Code on 2026-12-20; the fields marked *Rui* are his to write. The Assignment 9 record below is
historical.

```text
Assignment: Assignment 10 - Final Project: From Brief to Export
Student: Rui Sun
Project name: Mimic Keep
GitHub repository URL: https://github.com/RuiSun-workspace/walker-mimic-keep-rui-sun
Tag a10 commit SHA: (the final submitted commit; put it in the Canvas note, not in this file)
Game-source revision shown in both films: d356dd0
Godot version, renderer, and operating system: Godot 4.7.2.stable.official.ed1daf0bf, Forward+, Windows 11
Renderer changed for export (yes/no; if yes, from what): no
Game-AI or systems element (from Assignment 9, or changed and why), in one sentence: the Assignment 9 steering behaviours (seek, hybrid separation and a bounded steering force, decided in one pass, then moved) drive every enemy type in real play, bosses and summons included.
Persisted data and save rules (one line): user://save.json version 1 (encounter clears and best gate HP, Endless best time, volume); version read first, a newer file never overwritten, the whole file validated before live state changes, warn and stay playable, temporary file then rename.
State claimed (source-ready or export-ready) and its evidence: export-ready on this machine: committed export_presets.cfg, inspected pack listing, release export with 4.7.2 templates, SHA-256, headless and windowed launches, Rui's play of the exported build (evidence/a10-final-export/NOTES.md; TEST-REPORT.md); Rui reports a friend ran the shared zip on their own computer.
Export target; templates installed (yes/no): Windows Desktop x64; yes
Export package filename and SHA-256 (if built): MimicKeep.exe d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562; MimicKeep.pck 3d859a7b9645a692fa063ec979e4bd4f66bb7aa3a1ee09664356355b3c551bf4; both in Mimic-Keep-Windows-d356dd0.zip (49.8 MB) 7f56ef004471bf52c0c784de0ba347c4ed37f48d47729dabc0a1f73d67a21acc (link: Rui)
Pitch ledger (delivered / changed / dropped counts): 5 delivered / 6 changed / 0 dropped (GDD.md Appendix C; the teaching levels stay proposed, F-38)
License for my contributions: MIT (LICENSE), third-party terms in SOURCES.md
Walkthrough film URL, filename, SHA-256: https://northeastern-my.sharepoint.com/:v:/g/personal/sun_r3_northeastern_edu/IQAVe_sVFc4wS4dVtp6u1gaMAZ1LvGnoyDdG1eNq68FXXlc?nav=eyJyZWZlcnJhbEluZm8iOnsicmVmZXJyYWxBcHAiOiJPbmVEcml2ZUZvckJ1c2luZXNzIiwicmVmZXJyYWxBcHBQbGF0Zm9ybSI6IldlYiIsInJlZmVycmFsTW9kZSI6InZpZXciLCJyZWZlcnJhbFZpZXciOiJNeUZpbGVzTGlua0NvcHkifX0&e=Yd1f0x, claude-liam-walker-mimic-keep-a10-walkthrough.mp4, 32a0c72dd1dd563f788b19955bd410f96ff9e211196a114d23bac6ca403791d8
GDD film URL, filename, SHA-256: https://northeastern-my.sharepoint.com/:v:/g/personal/sun_r3_northeastern_edu/IQAQxRj6rF_XT6ihWe_wlNS7Af8bDXGFoBYokZtpXGY2rUw?nav=eyJyZWZlcnJhbEluZm8iOnsicmVmZXJyYWxBcHAiOiJPbmVEcml2ZUZvckJ1c2luZXNzIiwicmVmZXJyYWxBcHBQbGF0Zm9ybSI6IldlYiIsInJlZmVycmFsTW9kZSI6InZpZXciLCJyZWZlcnJhbFZpZXciOiJNeUZpbGVzTGlua0NvcHkifX0&e=Bm7ENK, claude-liam-walker-mimic-keep-a10-gdd.mp4, 29941e8b3e636fb1782f0cec206a145b382fc3234c32e32c24e3d594ec5da168
Summary of my work: I designed and directed Mimic Keep, a castle-defence game where three arrow elements each beat a different enemy. After the instructor's Assignment 8 review I added four enemy types, two encounters that test whether the player picks the right element and the right target first, an Endless mode with cards and three bosses, persistence, a keyboard front door and a Windows export. I specified each change, playtested every build, judged the balance and the look, and delegated the code, tests and simulations to Claude Code, and in the early hours of 20 December (the night before the deadline day) the balance targets, and later that day the new art, to OpenAI Codex. What I am proudest of: after more than thirty rounds of tuning, the three card builds of Endless finally reached a fairly balanced version. I love roguelike games and used to think numeric design was simple, even though many designers get it wrong; it took many rounds, but I balanced the cards' strength in the end, though the game has few cards and some of them are not that well made. (Rui's words; the first part is a factual draft by Claude that he accepted, the rest his own, translated by Claude.)
Known limitations: README.md "Known limitations" (Assignment 10): two players (Rui; one new player, relayed, who cleared both encounters but used lightning, not ice, in Encounter 1); Endless balance from a simulated player (Multishot dependence 29 points, fire-only route no fourth-boss kill); Encounter 2 eased by 5 px only; exit-time audio message on the Dummy driver; A9 steering budget missed (about 11 µs per enemy at 41 dense, budget 10); export run on one other machine by Rui's report only (details not recorded); no screen reader tried; teaching levels not built.
```

---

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
