# Mimic Keep (walker-mimic-keep-rui-sun)

Defend Mimi, the treasure-chest mimic, from the castle wall. The archer slides along the wall
and fires on their own; fire arrows set Straw Scarecrows burning before they reach the gate.

This repository is the game for CSYE 7270 from Assignment 5 on. It follows the Assignment 4
game design document (*Mimic Keep GDD v0.1*). It replaces walker-lamplight-rui-sun, the game of
Assignments 2–3: this is the course's one allowed change of game, recorded in FRICTIONAL.md.

## Assignment 10 — final build (tag `a10`)

**State claimed: export-ready on this machine (Windows Desktop x64).** The evidence: the committed
`godot/export_presets.cfg` (one preset, "Windows Desktop"; it excludes `tests/*, tools/*, previews/*, audit/*` and
holds no credentials), the inspected pack listing (306 files, nothing that should not ship), a release export built
with the 4.7.2 templates and launched headless and windowed, its SHA-256, and Rui's own play of the exported build
([evidence/a10-final-export/NOTES.md](evidence/a10-final-export/NOTES.md)). Rui reports that a friend ran the shared zip on
their own Windows computer and cleared both encounters; that machine's details were not recorded.

- **Game source:** commit `d356dd0`, frozen for the export and the films; later commits change documents only.
- **Engine and renderer:** Godot 4.7.2.stable.official.ed1daf0bf, **Forward+** on Windows 11 (no renderer switch;
  the target is a desktop export).
- **Modes:** Endless (the main mode: element cards from XP and boss kills, a boss every 2:30), Encounter 1 "the fast
  enemy" and Encounter 2 "who first" (90 s each). The two teaching levels were never built and are hidden.
- **Game-AI element (Assignment 9):** CrowdSteering (seek, hybrid separation and a bounded steering force, decided in
  one pass, then moved) drives every enemy in real play, bosses and summons included; F3 shows its debug view. The
  audit of a case the A9 tests missed: [evidence/a10-audit/](evidence/a10-audit/).
- **Persistence:** `user://save.json` (version 1): each encounter's clear and best gate HP, the Endless best time and
  the volume, under rules written before the code (CHANGE-BRIEF.md §7; "Save file" below).
- **Pitch ledger** (every Assignment 8 "will exist" item; GDD.md Appendix C): **5 delivered, 6 changed, 0 dropped**.
  Delivered: ice and lightning, the upgrade cards, the title and end screens, Endless, the fixed damage-table tests.
  Changed (each with its FRICTIONAL / brief entry): the two reactions, the extra enemy types, the extended balance
  simulation, the tuning log, the downloadable Windows export, and the A8 "out of scope" save system (built after all).
- **Design and records:** [GDD.md](GDD.md) (status labels; the pitch ledger is Appendix C) ·
  [TEST-REPORT.md](TEST-REPORT.md) · [PERFORMANCE.md](PERFORMANCE.md) · [TUNING.md](TUNING.md) ·
  [FRICTIONAL.md](FRICTIONAL.md) · [SOURCES.md](SOURCES.md) (every tool and asset, the AI disclosure) ·
  [CHANGE-BRIEF.md](CHANGE-BRIEF.md) (the brief and Revisions 1-33) · [HANDOFF.md](HANDOFF.md) · [LICENSE](LICENSE).
- **Films** (Brutalist, walker modifier; both show game source `d356dd0`; AI narration; every capture labelled — the walkthrough is
  Rui's own hand play except one scripted F3 steering view, the GDD film uses scripted-input captures):
  - godot-walkthrough, *Mimic Keep: The Finished Game* (3:33, 4K): `claude-liam-walker-mimic-keep-a10-walkthrough.mp4`,
    SHA-256 `32a0c72dd1dd563f788b19955bd410f96ff9e211196a114d23bac6ca403791d8` — link: https://northeastern-my.sharepoint.com/:v:/g/personal/sun_r3_northeastern_edu/IQAQxRj6rF_XT6ihWe_wlNS7Af8bDXGFoBYokZtpXGY2rUw?nav=eyJyZWZlcnJhbEluZm8iOnsicmVmZXJyYWxBcHAiOiJPbmVEcml2ZUZvckJ1c2luZXNzIiwicmVmZXJyYWxBcHBQbGF0Zm9ybSI6IldlYiIsInJlZmVycmFsTW9kZSI6InZpZXciLCJyZWZlcnJhbFZpZXciOiJNeUZpbGVzTGlua0NvcHkifX0&e=Bm7ENK.
    Source: `youtube/claude-liam-walker-mimic-keep-a10-walkthrough/`.
  - godot-gdd, *Mimic Keep: Why It Is Specified That Way* (4:54, 4K): `claude-liam-walker-mimic-keep-a10-gdd.mp4`,
    SHA-256 `29941e8b3e636fb1782f0cec206a145b382fc3234c32e32c24e3d594ec5da168` — link: https://northeastern-my.sharepoint.com/:v:/g/personal/sun_r3_northeastern_edu/IQAVe_sVFc4wS4dVtp6u1gaMAZ1LvGnoyDdG1eNq68FXXlc?nav=eyJyZWZlcnJhbEluZm8iOnsicmVmZXJyYWxBcHAiOiJPbmVEcml2ZUZvckJ1c2luZXNzIiwicmVmZXJyYWxBcHBQbGF0Zm9ybSI6IldlYiIsInJlZmVycmFsTW9kZSI6InZpZXciLCJyZWZlcnJhbFZpZXciOiJNeUZpbGVzTGlua0NvcHkifX0&e=Yd1f0x.
    Source: `youtube/claude-liam-walker-mimic-keep-a10-gdd/`.
  - The MP4s live on Northeastern OneDrive, not in this repository.

### Style guide

GDScript follows the official Godot **GDScript style guide** (Godot 4 documentation,
https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_styleguide.html) for indentation (tabs),
naming (snake_case variables and functions, PascalCase class names, CONSTANT_CASE constants) and the order of members.
Two measured deviations: about 3,340 of the 28,971 GDScript lines are longer than the guide's 100-character
recommendation (most are long doc comments and test-pin tables), and 23 files, mostly the Revision 30-31 interface and
art scripts written by Codex, leave out the space after commas.

### Run (final build)

```bash
./scripts/import.sh            # from a fresh clone: imports godot/, teach/solution and teach/starter
godot --path godot             # or open godot/project.godot in Godot 4.7.2 and press F5
```

The exported game is `MimicKeep.exe` with `MimicKeep.pck` beside it (not committed; built by the export command in
TEST-REPORT.md). The first import of a fresh clone may print font errors once; the second import is clean.

### Controls (final build)

| Key | Action |
|---|---|
| Up / Down, Enter / Space, Esc | title and menus (focus is set when each screen opens) |
| A / D, Left / Right | move the archer along the wall |
| (none) | the archer fires on their own at the nearest enemy in the 120° upward cone, leading a moving target |
| Left click | mark an enemy: the archer shoots it while it is in the cone |
| Right click | clear the mark |
| Space | switch the arrow element: fire → lightning → ice |
| A / D or Left / Right, then Enter / Space | choose one of three cards (Endless) |
| Esc / P | pause menu (Resume, Restart, Settings, Quit to title); Page Up / Page Down scroll the card list |
| R / Enter | play again after a win or a loss |
| F3 | the steering debug view (Assignment 9) |

### Tests (final build)

```bash
./scripts/run-all.sh ../checks.log        # every check: 99 rows
./scripts/run-one.sh test_cards.gd 60 600 # one suite at one frame rate (timeout in s)
```

`scripts/run-all.sh` lists every suite with its frame rates and timeout. **Time mode:** every game test runs
headless at a pinned `--fixed-fps` (frame-counted): 30, 60 and 144 for the suites whose rules depend on time, 60 for
the rest; `test_sfx` also opts into real playback on the Dummy audio driver. There are no wall-clock tests. The last
twelve rows are Assignment 9's teaching package: each check must pass on `teach/solution` and fail on an assertion on
`teach/starter` (its smoke check passes on both). All wrappers point `user://` at `../scratch-home`, so no test touches
the player's real save. The Endless balance measurement is a tool, not a test:

```bash
source scripts/scratch-env.sh
godot --headless --fixed-fps 60 --path godot --script res://tools/balance_r31.gd -- "$(cygpath -w "$PWD/evidence/a10-rev31/seeds.txt")" fire 10001 10080
python tools/analysis/r31_summary.py evidence/a10-rev31/sim
```

## Starting point

A new, empty Godot 4.7.2 project. No starter code was copied: the walker-jumpman platformer code
does not fit a fixed-screen defense game. The test idiom (headless `SceneTree` scripts, real key
events, pinned frame rate) follows the earlier walker projects.

## Engine and renderer

- Godot **4.7.2** stable (`4.7.2.stable.official.ed1daf0bf`)
- Renderer: **Forward+**, Godot's default. The editor leaves `rendering/renderer/rendering_method`
  out of `godot/project.godot` because it equals the default; `config/features` lists "Forward Plus".
- Viewport 1280×720, stretch mode `canvas_items`; the default 2D texture filter is nearest (the Revision 31 art turns on
  linear filtering with mipmaps for its own sprites)

## Run (details, preview scenes)

Open `godot/project.godot` in Godot 4.7.2 and press F5, or:

```bash
godot --path godot
```

Since Assignment 10 run 6 this opens the **title screen** (`res://front/app.tscn`), with keyboard navigation.
Up / Down choose, Enter / Space confirm, Esc goes back. The two unfinished levels are hidden. Each mode first shows an enemy card (each enemy's icon and one line of
facts), then starts. In a run started from the title:
- Esc / P opens the pause menu (Resume, Restart, Settings, Quit to title).
- The end of a run shows Retry and Title; R still restarts.
- Endless awards cards at increasing XP thresholds and from bosses. Use A/D or Left/Right to highlight, then Space/Enter after the short input guard.
- Settings has the master volume (saved).

The title shows each encounter's record, the Endless best time and any save-file warning.
`game/main.tscn` on its own, the previews below and every earlier test have none of these menus
(Revision 7.1).

The 3D showcase scene (Shield Goblin's wooden shield, used for the material work) is
`res://showcase/shield_room.tscn`; open it and press F6.

The Assignment 7 preview scenes (fixtures, not the game) show one clip at a time:

```bash
godot --path godot res://previews/shoot_preview.tscn   # the archer's shot, one target, repeated
godot --path godot res://previews/walk_preview.tscn    # one walking scarecrow, camera on its origin
# frame strips as captured (windowed Movie Maker, 30 fps):
godot --path godot res://previews/shoot_preview.tscn --write-movie "$PWD/captures/shoot/rN/frame.png" --fixed-fps 30 --quit-after 90
```

For the historical A10 run 2 enemy fixture, launch
the enemy playground. It is the real game with a mixed spawn table (straw twice as often; a slime
spawn is a pack of three); `game/main.tscn` on its own still plays the straw-only wave:

```bash
godot --path godot res://previews/enemy_playground.tscn
```

Historical A10 run 4 mode shortcuts follow. Each is the
real game started in one mode; R / Enter restarts the same mode (an encounter replays its fixed seed):

```bash
godot --path godot res://previews/play_encounter_1.tscn   # "the fast enemy": scarecrows + slime packs at 10/30/50/70 s, survive 90 s
godot --path godot res://previews/play_encounter_2.tscn   # "who first": shield, iron, shield at 1/26/51/76 s + a slime pack at 45 s
godot --path godot res://previews/play_endless.tscn       # Endless: all four types, ramping, until the gate falls
```

## Controls (the Assignment 5-7 prototype)

| Key | Action |
|---|---|
| A / D, Left / Right | move the archer along the wall |
| (none) | the archer fires on their own at the nearest scarecrow in a 120° upward cone |
| Space | switch the arrow element: fire → lightning → ice → fire (each run starts on fire) |
| Esc / P | pause / resume |
| R / Enter | play again after a win or a loss |

There is no vsync debug key: Assignment 6 priced the effects with the Visual Profiler's GPU time
and made no FPS comparison (TEST-REPORT.md A6.7).

## The prototype's rules

*Historical (Assignment 5 and A10 run 2). The final numbers are in GDD.md and `godot/game/tuning.gd`; for example the
wooden shield now has 40 durability that every arrow chips and fire burns (Revision 15.1).*

One wave of Straw Scarecrows for 90 s. Every number lives in `godot/game/tuning.gd`, marked as
from the GDD or chosen for this prototype.

- A fire arrow deals 10 damage and sets the scarecrow **Burning**: 4 damage per second for 4 s of
  game time (GDD 6.3). Another fire hit refreshes the burn to a full 4 s; damage does not stack.
  Burning follows `Engine.time_scale` and stops while the game is paused.
- Every arrow deals 10 damage, whatever its element; an arrow takes the element selected when it is released.
- An ice arrow puts out a burning scarecrow and **Chills** it: half speed for 3 s (another ice hit refreshes it).
- A fire arrow on a chilled scarecrow deals 10 + 15 reaction damage, ends the chill and does not set it Burning.
- A scarecrow at the wall takes 5 HP per second from the gate. The gate has 100 HP (GDD 6.2).
- New enemies (A10 run 2; looks are stand-ins, numbers to be tuned after play):
  - **Wooden-shield scarecrow** (40 HP, 40 px/s, 5 gate dps): while its shield stands, arrows deal 0. Fire
    sets the shield burning; after 5 s of burning it falls and the enemy is an ordinary scarecrow (45 px/s).
    Ice puts a burning shield out but keeps the burning already done. Fire on a chilled shield deals 0,
    ends the chill and lights nothing.
  - **Iron** (120 HP, 20 px/s, 10 gate dps): armour cuts arrows to 2 and the fire-on-chilled reaction to
    3; lightning adds 20. Never burns; ice chills it.
  - **Water slime** (50 HP, 130 px/s, 8 gate dps, packs of three): lightning adds 10; fire never burns it.
    Ice freezes it for 3 s (it stops at once and deals no gate damage); ice on a frozen slime does not
    extend the freeze; for 2 s after it thaws, ice only chills it.
- Survive 90 s to win; lose when the gate reaches 0.

## Tests (the earlier assignments' suites, one by one)

```bash
godot --headless --path godot --import
./scripts/run-test.sh test_rules.gd 60
./scripts/run-test.sh test_input.gd 60
./scripts/run-test.sh test_burning_tint.gd 30    # also 60 and 144
./scripts/run-test.sh test_materials.gd 60
./scripts/run-test.sh normal_map_check.gd 60
./scripts/run-test.sh test_wall_targeting.gd 30   # also 60 and 144
./scripts/run-test.sh test_impact_burst_config.gd 60
./scripts/run-test.sh test_impact_burst_state.gd 60
./scripts/run-test.sh test_burning_embers_config.gd 60
./scripts/run-test.sh test_burning_embers_state.gd 60
./scripts/run-test.sh cost_effects.gd 60 300      # headless CPU price, not a pass/fail test
./scripts/run-test.sh test_pins_a7.gd 60          # Assignment 7: behaviour pins
./scripts/run-test.sh test_scarecrow_sheet.gd 60
./scripts/run-test.sh test_scarecrow_walk_readback.gd 60
./scripts/run-test.sh test_archer_parts.gd 60
./scripts/run-test.sh test_archer_shot_readback.gd 60
./scripts/run-test.sh test_archer_state_machine.gd 60
./scripts/run-test.sh test_archer_edges.gd 60
```

`scripts/run-test.sh` runs one test headless at a pinned frame rate, writes `logs/<test>_<fps>fps.log`
and exits 1 on `SHADER ERROR`, `SCRIPT ERROR` or `Failed loading resource`; run it from the repository root.
`test_rules.gd` (23 checks) covers spawning, targeting, the burn's duration, damage, refresh,
time scale and pause, gate damage, losing and winning. `test_input.gd` (14 checks) drives the
real keys through `Input.parse_input_event`. The suites of Assignments 5–7 and their counts are in
TEST-REPORT.md (Assignment 7: A7.1 and A7.6). Every test prints one PASS/FAIL line per check and exits 1 on any failure.

**Since Assignment 10 run 5, start Godot only through the wrappers** (`./scripts/run-all.sh`,
`./scripts/run-one.sh <test.gd> <fps> [timeout]`, `./scripts/import.sh [log]`). They source
`scripts/scratch-env.sh`, which points `APPDATA`, and so `user://`, at `../scratch-home`; a plain
`godot` run on Windows writes into the player's real `%APPDATA%\Godot\app_userdata\Mimic Keep`.

## Save file (Assignment 10 run 5)

The game saves to `user://save.json` (Windows: `%APPDATA%\Godot\app_userdata\Mimic Keep\save.json`),
JSON with `"version": 1`: for Level 1, Level 2 (slots ready before the levels exist), Encounter 1 and
Encounter 2, whether it was cleared and the best gate HP left; the best Endless survival time; the master
volume. `godot/game/save_store.gd` owns it; `main.gd` reports each finished run. It is written only for a
new record (a better win, a longer Endless time) or a volume change, through `save.json.tmp` and a rename.
A damaged file is kept as `save.json.bad` and the game starts fresh; a file from a newer version is never
overwritten (no saving that session); a failed write keeps the results in memory. Each warning shows once
at the bottom of the screen for 10 s. Rules: CHANGE-BRIEF.md §7 and Revision 6.
A test session (`--script`) saves nothing unless the test injects a path (`Main.use_save_file()`);
`test_save_file` (60) and `test_save_game` (30/60/144) check every rule, and `test_save_game` also checks
that the player's real folder is unchanged.

## Menus (Assignment 10 run 6)

**Files.**
- `godot/front/app.tscn` / `app.gd`: the main scene. It owns the session's one save store and starts
  `game/main.tscn` with `menus_enabled = true`.
- `title_screen.gd`, `enemy_card_screen.gd`, `settings_panel.gd`: the title, the enemy card and
  Settings, the last being the only writer of the Master bus volume.
- `game/run_menus.tscn` / `run_menus.gd`: the pause menu, the end buttons and the card screen. Main adds
  them only when `menus_enabled`.

**Routing.**
- `hud.gd` stays the only writer of `get_tree().paused`.
- In Godot 4.7.2 a focused Button acts on Space/Enter without marking the event handled. So while one of
  the run's menus is open, `run_menus.gd` stops those keys after the button has acted. They never also
  switch the element or restart the run.

**Tests** (each at 30, 60 and 144): `test_front_door` (keyboard path through every screen; every
control's accessibility name and every focus order is printed; the real save folder is unchanged) and
`test_cards` (the card flow, the 0.5 s input guard, the stand-in effects, no cards in the encounters).

## Presentation (Assignment 10 run 7)

Revision 9.2 and Revision 10 of CHANGE-BRIEF.md. All of it is drawn in code (no new image files);
nothing here changes a rule or a number.
- **Element disk** (`game/element_disk.gd`, `HUD/ElementDisk`, top right): the three element icons on a
  round disk, the current one at the top. It turns 120° per Space press (0.2 s), and it replaces the
  run-1 "Arrow: FIRE" label. Its accessibility name is "Arrow element: Fire/Lightning/Ice".
- **Arrows** (`game/arrow_look.gd`, the arrow's `Trail` and `Head` children):
  - fire: a flickering flame ribbon and a flame head;
  - lightning: a zigzag trail and a bolt head;
  - ice: twin frost lines with flakes, and a crystal head.
  The arrow sprite and its tint are unchanged.
- **Bow string** (`game/string_tint.gd`, `Archer/StringTint`): tinted with the current element.
- **Hit effects.** The Assignment 6 straw burst is unchanged.
  - New, in `World/HitFx` (`effects/hit_fx.gd`, placed by `effects/hit_fx_spawner.gd`):
    - fire flames on straw and the shield;
    - a grey fizzle on iron and the slime;
    - a steam burst when fire hits a chilled enemy (the +15 reaction; `Scarecrow.reacted`, presentation only).
  - Redrawn in place, still in `World/Effects` (`effects/element_hit.gd`):
    - ice: a flash and six ice spikes;
    - lightning: a flickering bolt and a star flash;
    - conducting lightning: bigger, with branches and arcs crawling round the enemy.
- **Font:** Fredoka (SIL OFL 1.1, `godot/assets/fonts/`, Rui's choice; Rui's reason still to come).
  - It is the project's default font (`gui/theme/custom_font` = `fredoka_body.tres`, weight 500).
  - The title, the screen headings and the result banner use `fredoka_heading.tres` (weight 600).
- **Tests:** `test_presentation` at 30, 60 and 144.
- **Captures:** `godot/tools/capture_run7.gd` saves viewport images to `evidence/a10-run7/captures/`.
  It must run with a window.

## Assets

One downloaded texture set: Poly Haven's **Wood Planks** (1K PNG, CC0) in
`godot/assets/textures/wood_planks/`, for the shield material. Its credits, md5s and the role of
each file are in `ATTRIBUTION.md` next to it. The material uses the OpenGL normal map
(`_nor_gl`); `_nor_dx` is kept only to calibrate `godot/tests/normal_map_check.gd`.
Until Assignment 10 nothing was AI-generated. Assignment 10 added a MusicGen music loop and, at Revision 31, art
modelled and rendered in Blender by OpenAI Codex under Rui's direction (`art-source/r31-ui/`); both are credited in
SOURCES.md. The earlier sprites are written by code in this repository; their credits are in
`godot/assets/sprites/ATTRIBUTION.md`:

```bash
godot --headless --path godot --script res://tools/make_sprites.gd      # sprites, walk sheet, archer rig parts
godot --headless --path godot --script res://tools/make_shield_mesh.gd  # shield mesh
godot --headless --path godot --script res://tools/make_scorch_mask.gd  # shield scorch mask
godot --path godot --script res://tools/capture_prototype.gd            # evidence frames (not headless)
godot --path godot --script res://tools/capture_burn_values.gd         # burn_mix 0/0.5/0.65/1/2 captures (not headless)
godot --path godot --script res://tools/capture_in_play.gd             # scripted ignite/kill frames (not headless)
godot --path godot --script res://tools/capture_shield_room.gd -- sweep  # interface sweep, 21 frames (not headless)
godot --path godot --script res://tools/capture_shield_room.gd -- shot <name>  # one shield-room frame
powershell -ExecutionPolicy Bypass -File godot/tools/os_screenshot.ps1 -Godot <Godot .exe>  # OS screenshot of the burn frame
godot --headless --path godot --script res://tools/compare_os_screenshot.gd  # in-engine vs OS screenshot
```

## What Assignment 5 added

Two hand-written shaders (every line by Rui) and everything around them (by Claude Code and three
agent sessions, reviewed and checked by Rui). Details: CHANGE-BRIEF.md, MATERIALS.md, TEST-REPORT.md.

- **Burning tint** — `godot/shaders/burning_tint.gdshader` (canvas_item). While a scarecrow is Burning,
  its sprite is mixed toward (255, 192, 32) by `burn_mix`, 0.65 at the hit and 0 after 4 s of game time.
  The driver `godot/game/burning_tint.gd` sets it every frame from `burn_time_left` on each scarecrow's
  own material; `godot/tests/test_burning_tint.gd` checks it at 30, 60 and 144 fps.
- **Wooden shield** — `godot/shaders/shield_wood.gdshader` (spatial): Poly Haven albedo with
  `source_color`, roughness, an OpenGL normal map with `hint_normal`, and a code-generated scorch mask;
  seven uniforms in two groups. Two materials, `godot/showcase/shield_new.tres` and `shield_burned.tres`,
  on two shields in `res://showcase/shield_room.tscn`. Audited by `godot/tests/test_materials.gd`
  and `normal_map_check.gd`.
- **Hint experiment** — `godot/shaders/hint_experiment.gdshader` in `res://showcase/hint_experiment.tscn`:
  one grey strip read with and without `source_color` (64/128/192 vs 137/188/225).
- **The language** — `godot/shaders/standard_generated.gdshader` (an unedited StandardMaterial3D
  conversion) and LANGUAGE-NOTES.md.
- Evidence (in-engine captures, logs, mutations) in `evidence/`; the agent prompts in `prompts/` and their
  transcripts in `sessions/`; the record of who did what in FRICTIONAL.md and SOURCES.md.

## What Assignment 7 added

Two animation clips, specified by Rui in CHANGE-BRIEF.md (revisions 1–4) and built, wired and tested by
agent sessions that Claude Code reviewed. Rui's look-first verdicts and the one tuning change are in
TUNING.md; tests, mutations and Rui's human checks are in TEST-REPORT.md (A7.1–A7.6); who did what is in
FRICTIONAL.md and SOURCES.md.

- **Scarecrow walk — the loop.** Route: Sprite2D with an AnimationPlayer frame track.
  `godot/assets/sprites/scarecrow_walk.png` (4×1 sheet of 64×80 cells, written by
  `godot/tools/make_sprites.gd`) is sliced with `hframes = 4` on `Scarecrow/Sprite`
  (`godot/game/scarecrow.tscn`). The `walk` clip keys `Sprite:frame` 0–3 at 8 fps (discrete, LOOP_LINEAR,
  0.5 s); `hold` keys frame 0 while the scarecrow stands at the wall. `godot/game/scarecrow_walk_presenter.gd` reads `at_wall` and picks
  the clip; it never writes the frame.
- **Archer shot — the committing action.** Route: a keyed cutout rig. `Archer/Rig` with `Body` and
  `BowPivot/Bow`, `BowPivot/String` (`godot/game/archer.tscn`; parts `archer_{body,bow,string}.png`). The
  `idle` and `shoot` clips are keyed at 30 fps on the phase table: startup frames 0–7, active frame 8
  (`release_window` true), recovery 9–14. Full draw −16° after tuning r1.
- **One authority each.** `Archer/AnimationTree` (state machine Start → idle → shoot → idle, callback
  PHYSICS) is the only thing that plays the archer's AnimationPlayer. `Scarecrow/AnimationPlayer` (IDLE) is the
  only writer of the sprite's frame.
- **Gameplay change named by the brief.** The arrow now leaves on the active frame: the archer starts the draw
  0.3 s before the cooldown ends, so the 0.6 s cadence is kept and only the first shot is later. A target that
  leaves the cone during startup cancels the draw with no arrow. Pins re-run and re-pinned (TEST-REPORT A7.2).
- **Tests.** Behaviour pins, the sheet check, two read-backs, the state-machine structure test, the edge tests
  (every phase boundary × every interrupt) and four mutations (TEST-REPORT A7.1–A7.4).
- **Previews** (`godot/previews/shoot_preview.*`, `walk_preview.*`): fixtures used for the frame strips in
  `captures/shoot/` and `captures/walk/`, captured by Rui in windowed Movie Maker.

## What Assignment 6 added

Two GPU particle effects (GPUParticles2D), specified by Rui in CHANGE-BRIEF.md and built, wired and
tested by agent sessions that Claude Code reviewed. Tuning verdicts are Rui's, from the running game
(TUNING.md); tests and prices are in TEST-REPORT.md; who did what is in FRICTIONAL.md and SOURCES.md.

- **Effect A, Arrow Impact Burst** (`godot/effects/impact_burst.tscn`): an additive flash and falling
  straw, one-shot. Every accepted `Scarecrow.hit()` emits the new `hit_taken(position)` signal (the
  brief's one gameplay-script exception); `godot/effects/impact_spawner.gd` instances a new burst under
  the new `World/Effects` node (retrigger rule: overlap, up to three bursts alive). Revision r1 lowered
  the flash's colour-ramp alpha.
- **Effect B, Burning Embers** (`godot/effects/burning_embers.tscn`): additive embers and faint smoke
  with turbulence on every scarecrow. `godot/effects/burning_embers_driver.gd` sets
  `amount_ratio = clamp(burn_time_left / 4, 0, 1)` every frame (a feedback loop; `amount` never
  changes) and moves a dying scarecrow's emitters to `World/Effects` for their 1.2 s tail. Revision r1
  made new embers fade in so they separate from the hit flash.
- **Previews** (`godot/previews/`): fixture scenes over the real background with a fixed seed and the
  burning tint, used for the frame strips in `captures/`.
- **Process shader**: `godot/shaders/particles_generated.gdshader`, generated by Rui from Effect A's
  material (unused by the game); line references in TEST-REPORT.md A6.7.
- **Tests**: two configuration tests, two state tests driven by real arrows and keys, and a headless
  cost script. Particle textures are generated by `godot/tools/make_particle_textures.gd`
  (`godot/effects/textures/ATTRIBUTION.md`).
- The wall-targeting fix from `gameplay-fixes` was merged before the A6 baseline (`48886bb`).

## Film

**Assignment 7:** *Mimic Keep: A Clip Is a List of Keys.* — Brutalist godot-gamedev explainer (walker), 4K, 5:27.

- File: `claude-liam-walker-mimic-keep-a7-gamedev.mp4`
- SHA-256: `dae506e8e44ebf96a470f4fb343937968c22612b58bad28278d9601a3471454b`
- **[▶ Watch the film](https://northeastern-my.sharepoint.com/:v:/g/personal/sun_r3_northeastern_edu/IQCRlKXVZwhAT4P2wRN0P9_HAXr9IitGGxW46S-2RUpmeU8?nav=eyJyZWZlcnJhbEluZm8iOnsicmVmZXJyYWxBcHAiOiJPbmVEcml2ZUZvckJ1c2luZXNzIiwicmVmZXJyYWxBcHBQbGF0Zm9ybSI6IldlYiIsInJlZmVycmFsTW9kZSI6InZpZXciLCJyZWZlcnJhbFZpZXciOiJNeUZpbGVzTGlua0NvcHkifX0&e=x0H2f1)** — Northeastern OneDrive (the MP4 is not in this repository)
- Game source shown: commit `62d7f72`. Beat sheet, script, capture driver and evidence ledger:
  `youtube/claude-liam-walker-mimic-keep-a7-gamedev/`.

**Assignment 6:** *Mimic Keep: The Strip Cannot See the Hit.* — Brutalist godot-gamedev explainer (walker), 4K, 4:45.

- File: `claude-liam-walker-mimic-keep-a6-gamedev.mp4`
- SHA-256: `388222786f85f8aa6113a4cd187f5b441b3d755cbfce02315720b5bc1262c81f`
- **[▶ Watch the film](https://northeastern-my.sharepoint.com/:v:/g/personal/sun_r3_northeastern_edu/IQAJ0UjoQFYBSJ3DWpWLl6KNAVwJJhedRseP5MhIfsFeqXw?nav=eyJyZWZlcnJhbEluZm8iOnsicmVmZXJyYWxBcHAiOiJPbmVEcml2ZUZvckJ1c2luZXNzIiwicmVmZXJyYWxBcHBQbGF0Zm9ybSI6IldlYiIsInJlZmVycmFsTW9kZSI6InZpZXciLCJyZWZlcnJhbFZpZXciOiJNeUZpbGVzTGlua0NvcHkifX0&e=hiUXoZ)** — Northeastern OneDrive (the MP4 is not in this repository)
- Game source shown: commit `3b99ea6`. Beat sheet, script, capture driver and evidence ledger:
  `youtube/claude-liam-walker-mimic-keep-a6-gamedev/`.

**Assignment 5:** *Mimic Keep: The Test Cannot See the Fire* — Brutalist godot-gamedev explainer (walker), 4K, 6:13.

- File: `claude-liam-walker-mimic-keep-a5-gamedev.mp4`
- SHA-256: `10a99c22d53e31b330393846d9a1ecddd5d1f360e6f78dcf417baa45601d0ec3`
- **[▶ Watch the film](https://northeastern-my.sharepoint.com/:v:/g/personal/sun_r3_northeastern_edu/IQDZY7AdKwcTRaacSlGB4bqyAfG3lmOAaQuQDUvm744kg4A?e=hkY4ve)**
  — Northeastern OneDrive, viewable by anyone signed in with a Northeastern account (the MP4 is not
  in this repository)
- Game source shown: commit `879324b`. Beat sheet, script, captures' driver and evidence ledger:
  `youtube/claude-liam-walker-mimic-keep-a5-gamedev/`.

## Assignment 9 — steering behaviours, taught (tag `a9`)

**What it added.**
- The scarecrows now steer: seek straight down, hybrid separation, and a limited steering force, decided
  in one pass and then moved (`godot/game/steering.gd`, `crowd_steering.gd`).
- Pack spawns from 30 s.
- A debug view on **F3**: cyan = velocity, orange = separation push, white circle = 56 px radius, grey
  = at the wall.
- Rule tests R1–R11 (`test_steering_rules`, `_scenarios`, `_game`), pins (`test_pins_a9`) and a cost
  script (`cost_steering.gd`).
- The teaching package in `teach/`: `TUTORIAL.md` (Rui), `starter/` and `solution/` (standalone Godot
  projects), four exercise checks plus a challenge, `DEBUGGING.md`, `REPORT.md`, `LICENSE.md` (MIT code,
  CC BY 4.0 text).

**Run the teaching projects** (repository root, Git Bash, `godot` on the PATH):
```bash
godot --headless --path teach/starter --import      # once per fresh clone
GODOT_PROJECT=teach/starter  ./scripts/run-test.sh check_ex1_seek.gd 60   # fails on purpose until exercise 1 is done
GODOT_PROJECT=teach/solution ./scripts/run-test.sh check_ex1_seek.gd 60   # passes
```
Checks: `check_ex1_seek`, `check_ex2_separation`, `check_ex3_steer`, `check_ex4_order`,
`check_challenge_wall`. In the editor, open `teach/starter/project.godot`, run a scene, and press F3.

**Results** (TEST-REPORT.md §A9):
- All 21 earlier runs keep their counts.
- R1–R11 pass.
- The price is 7.00–7.79 µs per scarecrow per frame at 41 scarecrows, against a 10 µs budget.
- Every exercise check passes on the solution and fails on the starter on an assertion.
- One real tryout (exercise 1) and Rui's fresh-clone walkthrough are recorded.

**Film.**
- File: `claude-liam-walker-mimic-keep-a9-gamedev.mp4`, 3840×2160, 214.9 s, 23,095,610 bytes.
- SHA-256 `5de0e0842b33391d067d0515f20333c1e36fb864335feb546e7eadaf4f9eecac`.
- Link (course media storage, Northeastern OneDrive; the MP4 is not in git): [▶ Watch the film](https://northeastern-my.sharepoint.com/:v:/g/personal/sun_r3_northeastern_edu/IQDpIeyzQyhzQ5fJI72RL-QNAbeaOzZPmyQwYp9gj4XZ2oo?nav=eyJyZWZlcnJhbEluZm8iOnsicmVmZXJyYWxBcHAiOiJPbmVEcml2ZUZvckJ1c2luZXNzIiwicmVmZXJyYWxBcHBQbGF0Zm9ybSI6IldlYiIsInJlZmVycmFsTW9kZSI6InZpZXciLCJyZWZlcnJhbFZpZXciOiJNeUZpbGVzTGlua0NvcHkifX0&e=Wznxlz)
- It shows game source `a71661a`. The beat sheet, build scripts, fact-check and gate reports are in
  `youtube/claude-liam-walker-mimic-keep-a9-gamedev/`.
- The captures use scripted key input and are labelled as such.

**Known limitations (A9).**
- An exactly mirror-symmetric crowd funnels two walkers to 22 px above the wall. This is a tested known
  limit.
- Pack difficulty was judged by Rui alone.
- The tryout had one participant, on exercise 1 only, so the predicted learner mistakes are still
  unobserved.
- The cost figures are CPU only.

## Known limitations

Assignment 10 (final build):

- Two players: Rui, and one new player (a friend of Rui's, words relayed by Rui; TEST-REPORT "A10 new-player
  tryout"). The friend changed tactics in both encounters, said why, and cleared both. In Encounter 2 they found the
  designed order (fire on the shields, then lightning on the iron). In Encounter 1 they used lightning on the slimes,
  not the ice freeze the encounter was built around: nothing forces the freeze. One participant; gate HP not reported.
- Endless balance comes from a simulated player (StrongBot, every 12 ticks), not from people. In that simulation the
  Multishot-first route beats Multishot-last by 29 points on second-boss kills (above the 20-point aim), and the
  fire-only route never killed a fourth boss (0/80); fire with lightning early did (21/48). Left as measured.
- Encounter 2's iron moved back only 5 px (y 285): any farther and the wrong movement stops costing gate HP, which
  would remove the who-first situation the encounters exist to show.
- Windowed launches with the Dummy audio driver print an exit-time "resources still in use" error in about half the
  runs (the music's Ogg playback still held at quit); not seen with the real audio driver or during play.
- The A9 steering budget is missed in the final build: 10.87-11.16 µs per enemy per frame at 41 dense enemies against
  the 10 µs budget (7.0-7.8 at `a9`); see PERFORMANCE.md.
- The export ran only on this machine. No screen reader was tried.
- The two teaching levels were never built (hidden on the title screen).
- The Revision 31 art was modelled and rendered by OpenAI Codex (Blender) under Rui's direction; earlier art was
  drawn by code (Claude Code) or rendered by Claude's Blender script (Revision 12).

Assignment 7:

- A startup cancel (the target leaving the cone mid-draw) has not been seen by a human, in play or in a
  fixture: in 0.3 s the archer can walk only a target near the wall out of the cone, and the cancel comes
  before the bow's lean is visible. It is established by `test_archer_edges.gd` and the probes in
  `evidence/a7-probes/` (TEST-REPORT A7.6).
- The three phases are clearly distinct in play (Rui), but only partly in the r1 preview: a 0.5 s clip in a
  0.6 s cadence leaves little rest between shots (TUNING.md).
- The rotated walk cells (1 and 3) have jagged eyes from nearest-neighbour rotation; accepted by Rui.
- Arrows fly straight at where the target was at release and do not lead, so a far target near the cone's
  edge can be missed. This predates A7.
- The active frame (1/30 s) cannot be paused on by hand; it is covered by the edge tests.
- One playtester (Rui). The film's interrupt take uses scripted key events, labelled as such.

Assignment 6:

- The smoke layer of Effect B is barely visible (Rui's playtest); the embers carry the Burning state.
- Additive particles over the burning-tinted scarecrow clip to full yellow, so both tuning rounds
  changed the fixture strips less than predicted (TUNING.md).
- A hidden GPU emitter pauses its simulation in Godot 4.7.2, unlike the brief's prediction (B6).
- The effects' GPU time was below the Visual Profiler's displayed precision; no per-effect
  isolation at the exact peak, and no FPS comparison.
- The chapter's Example 09 cost script was not available; `cost_effects.gd` is the agent's own.

Assignment 5 (kept for the record; the wall fix has since been merged):

- Two gameplay faults found in Rui's playtest are still in this revision, because Assignment 5 may
  not change game rules: long sideways shots aim at where a scarecrow was and can miss, and a
  scarecrow attacking the wall stands level with the archer, outside the fire cone, so it cannot be
  shot. The wall fix is on branch `gameplay-fixes` (commit `dbb4806`), to be merged after `a5`.
- The tint was checked by Rui in play and in captures; nobody else has playtested it.
- One enemy type and one wave. No gold, XP, level-ups, Mimi's moods or shop, other elements, or
  bosses from the GDD.
- Placeholder art: flat code-drawn sprites, not final art.
- Balance: the spawn rate was eased after Rui's first playtest (see FRICTIONAL.md);
  `godot --headless --path godot --script res://tools/balance_sim.gd --fixed-fps 60 -- 3.0 1.5`
  compares tunings with two stand-in players.
- Level-ups, upgrade cards and other GDD systems are planned for after Assignment 5, so that
  Assignment 5 changes only presentation, not game rules.
