# Assignment 10 — tools, assets and who did what (final build, game source `d356dd0`)

## Tools

| Tool | Version | Used for |
|---|---|---|
| Godot Engine | 4.7.2.stable.official.ed1daf0bf (Forward+) | the game, every test, the export (Windows Desktop x64 templates 4.7.2.stable) |
| Claude Code (Anthropic) | Claude Opus 5.5 (`claude-opus-5-5`), desktop app and `claude -p` agent runs | the brief's questionnaires and drafts, the agent runs 1-8d, Revisions 9-25 and 31-33 (code, tests, tools), the gates (imports, run-all, real-save snapshots), the simulations, the documents' factual parts |
| OpenAI Codex / ChatGPT (OpenAI) | as used by Rui in the early hours of 20 December 2026 (the night of 19-20 December) and that day | while Rui slept and with his delegation: the design and acceptance of Revisions 26-29 (edits by a Claude session), Revision 30 (interface and the R30 export rehearsal), the Revision 31 instruction (`prompts/a10/revision-31-for-claude.md`), the Revision 31 art package (Blender models, renders, HUD and card drawing; `art-source/r31-ui/`), and external Endless reviews (`evidence/a10-rev21/`, `Mimic-Keep-R31-Review` notes) |
| Blender | 5.1.2 | Revision 12 keep art (Claude's `tools/blender/build_keep_art.py`); Revision 31 art (Codex's scenes and builders in `art-source/r31-ui/`) |
| MusicGen medium (Meta, `facebook/musicgen-medium`, weights CC BY-NC 4.0) | through the Assignment 2 script | the music loop `godot/assets/audio/music/keep_loop.ogg` (non-commercial course use) |
| Python | 3.14 (system, numpy, Pillow) and 3.11 (the MusicGen venv) | the 23 synthesised sound effects (`tools/audio/make_sfx.py`), MusicGen, the seed list and the analysis scripts (`tools/analysis/`), capture contact sheets |
| ffmpeg | 9.0.1 essentials | trimming and encoding the music loop |
| Git / GitHub | — | version control; nothing was pushed during A10 before the final tag |

## Assets added in Assignment 10

- **Sound:** 23 effects synthesised from code (Revision 25); one MusicGen music loop. Rui's listening verdicts:
  `evidence/a10-sound/listen.html`. Rui: "声音、音效和背景音乐整体都可以用，没有非常难听的。我在你添加音效之后就已经听了所有的音效，确认是都可以的。" (translation: the sound effects and the music are usable overall, none unpleasant; he listened to every effect after they were added and confirmed all of them.)
- **Art:** Revision 12 keep art (Claude, Blender script); Revision 31 archer, enemies, bosses, wall and gate, Mimi,
  element dial, meadow, HUD trim and card frames (OpenAI Codex under Rui's direction; no external models, textures,
  image-generation services or extra fonts, per Codex's statement in `godot/art/README.md`).
- **Fonts:** Fredoka (SIL OFL 1.1), chosen by Rui (Revision 10).
- Earlier assets (Poly Haven Wood Planks CC0, code-drawn sprites) are listed below.

## Who did what (labour separation)

- **Rui Sun:** the game and its design since Assignment 4; every design decision in the brief and its revisions
  (recorded in his words in `prompts/a10/rui-playtest-notes.md` and the questionnaires); every playtest; the delegation
  to ChatGPT/Codex in the early hours of 20 December (the night of 19-20 December); the choice to adopt Codex's Revision 31 instruction and art; the films;
  the tag and the submission.
- **Claude Code:** see the table; it wrote no human verdict and no FRICTIONAL experience.
- **OpenAI Codex / ChatGPT:** see the table.
- **Playtesters:** Rui only (no other player).
- **The five Supervisory Capacities** (Rui's choices and words; FRICTIONAL.md has them in full):
  PA — the six-minute simulation against his seventeen-minute run (Revision 19.12 `1295b8f`, Revision 20 `3109791`),
  and the pierce arrow that still looked elemental (`d356dd0`); PF — the A8 comment turned into four enemies, three
  elements and two encounters with a testable right-versus-wrong standard (`f54e58a`, Revision 4); TO — runs 1-8 planned,
  approved, built, gated, with a HANDOFF each (`439a670` … `b326c63`), and the hand-over to ChatGPT/Codex in the early hours of 20 December with the
  balance targets (`b06feab`, `d2bf1f9`); IJ — Encounter 2 must reward only the right element and order (Revisions 21, 22,
  32); EI — every Endless change re-checked against the two encounters.

### LABOR SEPARATION DISCLOSURE (the syllabus's format; Rui read and approved it, 2026-12-20)

```
Stage reached: Export. The full Walker cycle, Game brief -> Build -> Playtest ->
Inspect -> Revise -> Export: a Windows release of game source d356dd0 was built
with the 4.7.2 templates, launched, and played by Rui.

AI did:
- Claude Code (Anthropic, Claude Opus 5.5): turned Rui's specifications into
  the brief's text, revisions and questionnaires; ran agent runs 1-8d and built
  Revisions 9-25 and 31-33 (GDScript, scenes, tests, tools); ran every gate
  (import, all checks, real-save snapshots), the balance simulations, the
  export and the clean-clone check; wrote the factual parts of the documents.
- OpenAI Codex / ChatGPT: under Rui's delegation in the early hours of
  20 December (the night of 19-20 December), designed and accepted Revisions
  26-29 and built Revision 30 (interface); later that day wrote the Revision 31
  balance instruction, and modelled and rendered the Revision 31 art in Blender
  and drew the new HUD and card frames.
- MusicGen: the music loop. Sound effects: synthesised by code Claude wrote.
- Estimated share of code: of about 32,300 lines (GDScript, shaders, teach/),
  about 100 lines (0.3 %) were typed by Rui (three shaders); about 430 lines
  (1.3 %) were generated by Godot from Rui's editor actions; the rest, about
  98 %, was written by AI agents, almost all by Claude Code; Codex wrote the
  Revision 30 interface scripts and the Revision 31 art and HUD scripts.

Human did (Rui Sun):
- Intent and design: the game (A4 GDD) and every design decision in the brief
  and its 33 revisions: the four enemies against three elements after the A8
  review, the two encounters and their pass standard, the save rules, the card
  pool, the bosses and their skills, the tuning targets.
- Playtesting: every build, from run 1 to the exported build; his words drive
  each tuning round (prompts/a10/rui-playtest-notes.md).
- Inspection and acceptance: approved or changed every agent plan; rejected
  numbers that played wrong (e.g. the six-minute simulation against his
  seventeen-minute run); listened to every sound; checked the A5 shader and
  A6 particles on the new art; chose Fredoka; decided to adopt Codex's
  instruction and art.
- Direct contributions: the three shaders typed by hand (A5); the films.
- Tag, push and submission.

Supervisory capacity exercised: all five (PA, PF, TO, IJ, EI).

Specific instance:
- PA: the simulation said a run lasted six minutes, but with Multishot and
  Pierce before they were weakened, and before ordinary enemies gained HP,
  Rui could not die in seventeen minutes. He judged that the numbers and the
  test script's card policy were wrong, ended the run, and had a stronger
  test player and an all-cards test added (1295b8f, 3109791).
- PF: after the A8 review called the game too simple, Rui defined four enemies
  against three elements and two encounters with a testable standard for the
  gap between right and wrong play, before any agent run (f54e58a, Revision 4).
- TO: runs 1-8 each planned by Claude, approved by Rui, built, gated and
  committed, with a HANDOFF; then the hand-over of command, in the early hours
  of 20 December, with the balance targets, to ChatGPT/Codex directing Claude
  (b06feab, d2bf1f9).
- IJ: when Endless tuning let the wrong play clear Encounter 2 at full HP,
  Rui moved where the iron appears so that only the right element and the
  right order clear it (Revisions 21, 22, 32).
- EI: after every Endless change, the two encounters were re-verified
  (test_encounter_bots in every full run since Revision 4).
```

---

# A10 supplement for revisions 26–30, 20 December 2026

Rui Sun supplied the game, identified excessive difficulty and dependency on Multishot, rejected stronger hits behind a pierced target, specified later boss goals, asked about Homing and delegated iterative changes and tests. Claude completed the separate sound pass first. Codex (OpenAI) directed the balance experiments, selected values, operated Godot and the local Claude Code CLI, reviewed results, implemented the UI, wrote the test harness and assembled this evidence. Claude Code (Anthropic) planned, implemented and revised gameplay and its regression tests under that direction. Review [instructions](prompts/a10/revisions-26-29.md) and [handoff](HANDOFF.md). The title scene uses original procedural shapes by Codex based on the project's existing Mimi design, with the Fredoka font. No additional external assets. Godot 4.7.2, Git for Windows, PowerShell and Python were used for local verification and packaging.

The current stage is an automated local build rehearsal. No human play or listening verdict, screen-reader evaluation, film, five-capacity reflection or course submission is claimed for this pass. Rui's personal account must be based on his own experience.

---

# SOURCES — Mimic Keep

## Design

- *Mimic Keep GDD v0.1* (Assignment 4, Rui Sun, 2026-10-19). The game's rules and numbers marked
  "GDD" in `godot/game/tuning.gd` come from it.

## Written by Rui, by hand

| Files | Notes |
|---|---|
| `godot/shaders/burning_tint.gdshader`, `shield_wood.gdshader`, `hint_experiment.gdshader` | Every line typed by Rui in the Godot shader editor (commits 6a2c298, 416e5f5 + 822d27a, f76bb03). No agent session changed `godot/shaders/` (`scripts/check-session.sh`). |
| `godot/shaders/standard_generated.gdshader` | Generated by Godot from a StandardMaterial3D that Rui converted in the editor; unedited (a7e7bee). |
| `CHANGE-BRIEF.md` (original, 0f80b58), `LANGUAGE-NOTES.md`, `my-observations.txt` | Rui's own text. Claude converted the brief to Markdown and applied review fixes Rui approved (f593212); later changes are dated revisions. |
| The three shader mutations and the two edit tests | Made by Rui by hand; Claude ran the tests and captures. |

## Written by agent sessions (`claude -p`, Claude Opus 5.5)

| Files | Session | Commit |
|---|---|---|
| `CLAUDE.md` (draft; reviewed and corrected separately) | session 1, `prompts/prompt-1.txt`, `sessions/session-1.jsonl` | 0d0eb9c, review 57c3005 |
| `godot/game/burning_tint.gd`, the ShaderMaterial in `godot/game/scarecrow.tscn`, `godot/tests/test_burning_tint.gd` | session 2, `prompts/prompt-2.txt` + `prompt-2b.txt`, `sessions/session-2-*.jsonl` | 69489d8 |
| `godot/tests/test_materials.gd`, `godot/MATERIALS.md` (audit; corrections committed separately) | session 3, `prompts/prompt-3.txt`, `sessions/session-3-audit.jsonl` | d6dc475, review 18818b0 |

These rows override the general "Code" table below for the files they name.

## Claude's suggestions that Rui adopted (typed by Rui)

- `shield_wood.gdshader`: Claude's review found `texture_scale` and `roughness_scale` ranges that did
  not match CHANGE-BRIEF §8; Rui retyped them ("我改着色器"). The material audit (session 3) found
  `normal_strength` at 0–1 instead of 0–2; Rui corrected it (822d27a). See FRICTIONAL.md, 2026-10-28.
- The shader-edit test: Rui used the multiplier Claude suggested, `* vec3(0.3, 0.3, 1.0)` on line 68,
  and removed it again.
- `LANGUAGE-NOTES.md`: Claude checked line references and pointed out factual problems without writing
  answers; for question 3 Rui chose Claude's option A (state that only `COLOR` and `UV` are read).

## Code

| Files | Written by | When |
|---|---|---|
| `godot/game/*`, `godot/showcase/*`, `godot/tests/test_rules.gd`, `godot/tests/test_input.gd`, `godot/tools/*` | Claude Code (Claude Opus 5.5), in an interactive session directed by Rui | 2026-10-25 |
| `godot/tools/make_scorch_mask.gd`, `godot/tools/make_hint_greys.gd`, `godot/tools/capture_burn_values.gd`, `godot/tests/normal_map_check.gd` (except `curl_ratio()` and its three helpers, copied unchanged from the CSYE 7270 Assignment 5 text) | Claude Code (Claude Opus 5.5), in an interactive session directed by Rui | 2026-10-28 |
| `godot/tools/capture_in_play.gd`, `godot/tools/capture_shield_room.gd`, `godot/tools/os_screenshot.ps1`, `godot/tools/compare_os_screenshot.gd`; hold mode in `godot/tools/capture_burn_values.gd` | Claude Code (Claude Opus 5.5), in an interactive session directed by Rui | 2026-10-29 |

## Downloaded textures

| Asset | Source | Licence | Credits file |
|---|---|---|---|
| `godot/assets/textures/wood_planks/wood_planks_{diff,rough,nor_gl,nor_dx}_1k.png` | Poly Haven, Wood Planks by Amal Kumar, https://polyhaven.com/a/wood_planks, downloaded 2026-10-28 | CC0 1.0 (checked 2026-10-28) | `godot/assets/textures/wood_planks/ATTRIBUTION.md` |

## Art and meshes written by code

No purchased assets. Until Assignment 10 nothing here was AI-generated; Assignment 10 added the MusicGen music loop
and the Revision 31 Blender art by OpenAI Codex (both credited at the top of this file). The images and meshes below
are written by code in this repository:

| Asset | Made by |
|---|---|
| `godot/assets/sprites/{scarecrow,archer,arrow,mimi}.png` | `godot/tools/make_sprites.gd` (flat colours, 1-px outline) |
| `godot/assets/sprites/scarecrow_walk.png` | `godot/tools/make_sprites.gd` (4×1 walk sheet of 64×80 cells; the scarecrow's flat colours, hopped and leaned 5° about the pole foot, 1-px outline) |
| `godot/assets/sprites/archer_{body,bow,string}.png` | `godot/tools/make_sprites.gd` (the archer's cutout-rig parts: body, bow stave and bowstring drawn with `archer.png`'s rectangles and flat colours, each with its own 1-px outline) |
| `godot/showcase/shield_mesh.tres` | `godot/tools/make_shield_mesh.gd` (heater shield, planar UVs, tangents) |
| `godot/assets/textures/shield_scorch_mask.png` | `godot/tools/make_scorch_mask.gd` (seeded FastNoiseLite FBM plus an edge ramp; 512×512 grayscale data) |
| meadow, wall and gate | drawn at runtime by `godot/game/background.gd` |

## Blender renders (Assignment 10, CHANGE-BRIEF.md Revision 12)

| Files | Made by | Notes |
|---|---|---|
| `godot/assets/sprites/keep/keep_wall.png`, `keep_gate_1.png`, `keep_gate_2.png`, `mimi_keep_0.png`, `mimi_keep_1.png` | `tools/blender/build_keep_art.py`, run headless in Blender 5.1.2 (portable, `F:/7270/blender-5.1.2-windows-x64`), Cycles CPU, Freestyle outline | Every mesh, material and light is built by the script from boxes, prisms, spheres and cones; nothing downloaded, traced or model-generated. Re-running the script rewrites the PNGs; the scene is saved as `blender/keep_art.blend`. Rui chose Blender and the courtyard place for Mimi; Claude Code wrote the script and checked the renders. |

## Sound (Assignment 10, CHANGE-BRIEF.md Revision 25)

| Files | Made by | Licence and notes |
|---|---|---|
| `godot/assets/audio/sfx/*.wav` (23 effects) | `tools/audio/make_sfx.py` (written by Claude): sine/square/saw oscillators, seeded noise, one-pole filters and envelopes; byte-for-byte reproducible | No third-party material; covered by LICENSE. Drafted from written descriptions: Claude cannot hear audio. Rui judges them by ear (`evidence/a10-sound/listen.html`). |
| `godot/assets/audio/music/keep_loop.ogg` | MusicGen medium (Meta, `facebook/musicgen-medium`, Hugging Face revision `d3bd7b00761b78ad7a8a05145ee31e7832e9916c`), run locally with `tools/audio/musicgen_generate.py` (the Assignment 2 script). Prompt and seed in `tools/audio/music_jobs.json`; per-clip log `evidence/a10-sound/gen-log.jsonl`. The loop was cut to 8 bars with `tools/audio/audio_tools.py loop` (log `evidence/a10-sound/edit-log.jsonl`). Candidate b1 of 3 is provisional; Rui picks by ear. | Generated audio. The model weights are CC BY-NC 4.0; the output is used here non-commercially, for coursework only. Raw clips and the other candidates are on F: (`F:/7270/a10-sound/`), not in git. |

## Engine and fonts

- Godot Engine 4.7.2, MIT licence. The HUD uses Godot's built-in default font.

## Film

`claude-liam-walker-mimic-keep-a5-gamedev.mp4` (README "Film"), built by Claude Code on 2026-10-29 with
the course-provided Brutalist toolkit (`brutalist.art` at 29ba0e8, skill `godot-gamedev`, walker mode):
Remotion scenes, narration by Kokoro v1.0 voice `am_onyx` (local, no paid service), the stock
@NikBearBrown jingle `bear-brown-6.mp3`. Engine footage is Godot Movie Maker output of commit 879324b;
stills are this repository's own `evidence/`. One local, disclosed change to the toolkit (an optional
label on `GodotDesignBoard.tsx`). Plan approved and final cut watched by Rui. Records:
`youtube/claude-liam-walker-mimic-keep-a5-gamedev/` (SOURCES.md, CAPTURE.md, BUILD-PROMPT.md there).

`claude-liam-walker-mimic-keep-a7-gamedev.mp4` (Assignment 7), built by Claude Code on 2026-11-22 the same
way: Kokoro v1.0 `am_onyx`, Remotion, the stock jingle `bear-brown-1`, the same local toolkit patch. Engine
footage is Godot Movie Maker output of an isolated copy of commit `62d7f72`, driven by
`capture/capture_a7_film.gd` (scarecrows placed by `Game.spawn_scarecrow()`, real key events, labelled);
stills are this repository's own fixture strips and logs. Shot list approved and final cut watched by Rui.
Records: `youtube/claude-liam-walker-mimic-keep-a7-gamedev/` (CAPTURE.md, BUILD-PROMPT.md, FACTCHECK.md).

## Assignment 6 — particle effects

| Files | Who | Record |
|---|---|---|
| `CHANGE-BRIEF.md` (raw `b1d2e08`), every TUNING.md observation and verdict, the editor checks (visibility rects), the playtests | Rui | Claude converted the brief to Markdown and applied review fixes Rui approved (`0d731e9`); later changes are dated revisions, written by Claude from Rui's verdicts |
| `CLAUDE.md` draft | session 1 (`prompts/a6/prompt-1.txt`) | `a74efc8`, review `bb9abc0` |
| `godot/effects/impact_burst.tscn`, `godot/tests/test_impact_burst_config.gd`, `godot/previews/impact_burst_preview.*`, `godot/tools/make_particle_textures.gd` | session 2 (`prompt-2.txt`) | `2f5a871`; preview fixed seed `f872239` and tint `c154122` by Claude, approved by Rui |
| `godot/effects/impact_spawner.gd`, `hit_taken` in `scarecrow.gd`, `World/Effects` in `main.tscn`, `godot/tests/test_impact_burst_state.gd` | session 3 (`prompt-3.txt` plan, `prompt-3b.txt` approval) | `7296a1d` |
| Effect A revision r1 (Flash ramp alpha) | interactive session 4 (`prompt-4-r1.txt`), approved and kept by Rui | `a88d821`, brief `765b0b4` |
| `godot/effects/burning_embers.tscn`, `godot/tests/test_burning_embers_config.gd`, `godot/previews/burning_embers_preview.*`, `smoke_dot.png` | session 5 (`prompt-5.txt`) | `df6937c` |
| `godot/effects/burning_embers_driver.gd`, the `BurningEmbers` instance in `scarecrow.tscn`, `godot/tests/test_burning_embers_state.gd` | session 6 (`prompt-6.txt` plan, `prompt-6b.txt` approval) | `e3fd90f` |
| `godot/tests/cost_effects.gd` | session 7 (`prompt-7.txt`) | `6ed0e75` |
| `scripts/run-test.sh` | the assignment's wrapper, verbatim | `ddaaa53` |
| Particle textures | code, see `godot/effects/textures/ATTRIBUTION.md` | — |

Claude (main session) reviewed every agent result, reran the tests, made the mutations, read the
strips, and wrote TEST-REPORT.md, FRICTIONAL.md and the prompts' approval texts. Frame strips under
`captures/` are fixture captures that Rui ran in windowed Movie Maker.

## Assignment 7 — animation

| Files | Who | Record |
|---|---|---|
| `CHANGE-BRIEF.md` (`0734c5c`, revisions 1–4), every TUNING.md first look and verdict, the human checks in TEST-REPORT A7.6, the frame-strip and pin-replay captures | Rui | Rui answered a Chinese questionnaire (`prompts/a7/brief-questions-zh.md`); Claude translated the answers into the English brief and Rui filled every `TODO(Rui)`. Revisions 2–4 were drafted by Claude and approved by Rui |
| `CLAUDE.md` draft | session 1 (`prompts/a7/prompt-1.txt`, verbatim from the assignment) | `266593f`, review `524aa7e` |
| `godot/tests/test_pins_a7.gd` | session 2 (`prompt-2.txt`) | `d6d8596`; re-pin session 6b (`prompt-6b.txt`) `7eb30c5` |
| `godot/assets/sprites/scarecrow_walk.png`, its part of `godot/tools/make_sprites.gd`, `godot/tests/test_scarecrow_sheet.gd` | session 3a (`prompt-3a.txt`) | `8597ff5` |
| `walk` / `hold` clips and `hframes` in `godot/game/scarecrow.tscn`, `godot/tests/test_scarecrow_walk_readback.gd` | session 3b (`prompt-3b.txt`) | `1cfa8d8` |
| `archer_{body,bow,string}.png`, their part of `make_sprites.gd`, `godot/tests/test_archer_parts.gd` | session 4a (`prompt-4a.txt`) | `f7076ff` |
| The cutout rig and the `idle` / `shoot` clips in `godot/game/archer.tscn`, `godot/tests/test_archer_shot_readback.gd` | session 4b (`prompt-4b.txt`) | `ef6e427` |
| The AnimationTree, the draw/release/cancel code in `godot/game/archer.gd`, one line in `main.gd`, `godot/game/scarecrow_walk_presenter.gd`, `godot/tests/test_archer_state_machine.gd` | session 5 (`prompt-5.txt` plan, `prompt-5b.txt` approval) | `7d326bb`; the test's Start→idle check corrected by Claude, `8ca7982` |
| `godot/tests/test_archer_edges.gd` | session 6a (`prompt-6a.txt`) | `d34dccc` (transcript excerpt: `sessions/a7/session-6a.EXCERPT-NOTE.md`) |
| `godot/tests/test_burning_tint.gd` steering helper | Claude, CHANGE-BRIEF revision 3, approved by Rui | `520f72d` |
| `godot/previews/shoot_preview.*` | session 7a (`prompt-7a.txt`) | `c8f1b85` |
| Tuning r1 (bow full draw −8° → −16°) and its read-back pin | proposed by session 7b (read-only), applied by session 7c (`prompt-7c.txt`); asked for and kept by Rui | `f245477`, `0726ae3` |
| `godot/previews/walk_preview.*` | session 8a (`prompt-8a.txt`) | `fb1c943` |
| `scripts/run-test.sh` | the Assignment 7 wrapper, verbatim | `1f3fad7` |
| `godot/tools/contact_sheet.gd`, the probes in `evidence/a7-probes/`, the mutations in `evidence/a7-mutations/` | Claude | see FRICTIONAL.md |

Every agent session ran `claude -p` with Claude Opus 5.5; prompts are in `prompts/a7/` and transcripts in
`sessions/a7/`. Claude (main session) drafted the prompts for Rui's approval, committed each agent result
unedited, reviewed it, reran the tests, made the mutations and wrote TEST-REPORT.md and FRICTIONAL.md.
No agent session changed `godot/shaders/`. The sprite sheet and rig parts are written by code; no third-party
licence applies (`godot/assets/sprites/ATTRIBUTION.md`).

## Assignment 9 — steering behaviours, taught

**Written by Rui.**
- The learner, the five learning objectives, the four exercise designs, the six predicted learner
  challenges and Q4 (CHANGE-BRIEF.md §2, §3, §5, §6, §8). The answers were in Chinese, in
  `prompts/a9/brief-questions-zh.md`; Claude translated them.
- `teach/TUTORIAL.md`: first draft `e194317`, revised after Claude's review (below).
- The in-play human checks: `evidence/a9-human/checklist-zh.md`, `ed38852`.

**Claude's review changes that Rui adopted.**
- **Exercise design.** Round 2 of the questionnaire, adopted with "按建议改". The wording is Claude's,
  and the brief marks each change *(review change)* (`e54a6a8`).
- **Tutorial review round 1** (`prompts/a9/tutorial-review-1-zh.md`, `7061285`). Rui wrote the new
  English text; Claude supplied the points, not the sentences. Rui adopted:
  - items 1–4: the duplicate title, objectives 2/3 aligned with the brief, the exact exercise 3
    failure line, "the other agents";
  - items 5–10: the separation sum can exceed 1, the exercise 3 wording, the excluded arrival tick,
    the per-agent decision flowchart, the vector diagram, and how to find the `godot` executable.

  Rui did not adopt items 12–14 (reference page numbers, the strength formula, "run them together").
  Item 11 waits for the fresh-clone walkthrough.
- **After the fresh-clone walkthrough** (`063d258`), Rui changed the tutorial in Rui's own words: running
  `godot` inside Git Bash, the import being required once, and the physical F3 key.
- **After tryout A** (`evidence/a9-human/tryout-A-returned.md`):
  - Rui added a short reading path for Exercise 1 and a first-run checklist. The idea came from the
    participant.
  - Claude's review round 2 found a code block with no closing fence and a reference to a
    "Requirements" part that did not exist. Rui fixed both.
  - Claude changed the INFO line of `check_ex1_seek.gd` to point at the cause, with Rui's OK (`924530e`).

**Written by agent sessions** (`claude -p`, Claude Opus 5.5; prompts in `prompts/a9/`, transcripts in
`sessions/a9/`). Every result was committed unedited and then reviewed.

| Work | Session | Commit |
|---|---|---|
| CLAUDE.md draft | session-1 | `3747eea` (review `28c51eb`) |
| `godot/tests/test_pins_a9.gd` | session-2a | `11d0076`, re-pin `a8ce57f` |
| Steering in the game: `steering.gd`, `crowd_steering.gd`, `test_steering_rules.gd` | session-2c, -2d | `7a03c7e`, `0d69c23` |
| Gate switch, S2/S3 previews, `test_steering_scenarios.gd` | session-2e, -2f | `e2af44c`, `e6ef4d4` |
| Pack spawner, `test_steering_game.gd` | session-2g | `1eb7e2a` |
| `steering_debug.gd`, the F3 action, R11 | session-2h | `585ada6` |
| `godot/tests/cost_steering.gd` | session-2i | `a71661a` |
| `teach/solution/`, `teach/starter/` | session-3a | `2e33a2c` |
| The exercise checks in `teach/*/tests/` | session-3b | `0fa0be3` |

**Written by Claude (main session).**
- The prompts, the brief's specification sections, and the probes and diagnoses in
  `evidence/a9-probes/`, `evidence/a9-teach-partials/` and `evidence/a9-cost/claude-rerun*.log`.
- The tutorial outline (`prompts/a9/tutorial-outline-zh.md`) and `teach/DEBUGGING.md` (draft
  `3966446`).
- `teach/LICENSE.md`, FRICTIONAL.md, and the brief's revisions. Rui decided each revision.

**Cited works.** C. W. Reynolds, "Flocks, Herds, and Schools: A Distributed Behavioral Model", SIGGRAPH
1987; C. W. Reynolds, "Steering Behaviors For Autonomous Characters", GDC 1999. No commercial game's AI
is described in the tutorial.

**Assets and licence.** `teach/` has no third-party assets: everything is drawn with Godot `draw_*`
calls. Code is under MIT and text under CC BY 4.0 (`teach/LICENSE.md`).

# A10 Revision 31 UI art (20 December 2026)

OpenAI Codex, directed by Rui Sun, modelled and rendered the archer, the ordinary enemies, the three bosses, the wall and gate, Mimi and the element dial in Blender 5.1.2, baked the meadow background, and drew the new HUD, card frames and title in Godot. No external models, textures, image-generation services or extra fonts were used (Codex's statement in `godot/art/README.md` and `godot/assets/sprites/keep/ATTRIBUTION.md`). The editable `.blend` scenes and builders are in `art-source/r31-ui/`. Claude Code merged the package and ran the checks. Revision 12's keep art (Claude's `tools/blender/build_keep_art.py`) stays in the project but is no longer what the game shows.
