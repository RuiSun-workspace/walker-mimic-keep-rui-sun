# HANDOFF — A10 run 7 (presentation), 2026-12-17

Written by the run-7 build session (Claude, Opus 5.5).

**Task and scope**
- **Task:** CHANGE-BRIEF.md Revision 9.2, run 7, built to Revision 10, Rui's answers to the run-7 plan:
  - arrows that look different per element;
  - the element disk;
  - better hit effects, including the steam burst of Revision 10.3;
  - Fredoka as the game's font.
- **Plan:** `sessions/a10/session-7-plan.*`.
- **Not in this run:** cards, teaching levels, sound, the export preset, any game rule or number.
- **Not done by this session:**
  - nothing was committed;
  - the capture script was not run (Claude runs it with a window);
  - no Godot window was opened.
- **Previous handoff:** run 6's, `git show HEAD:HANDOFF.md`.

Godot was started only through `./scripts/run-all.sh`, `./scripts/run-one.sh` and `./scripts/import.sh`.

## Result in one line

**Clean.**
- 78 rows: 75 earlier rows plus `test_presentation` at 30, 60 and 144.
- `not as expected: 0`, and every row shows `errlines=0`.
- Summary file: `evidence/a10-run7/summary.txt`.
- The 75 earlier rows are byte-identical to `evidence/a10-rev9/summary.txt`: a `diff` with
  `test_presentation` filtered out printed nothing.

## Start-of-run check

`./scripts/run-all.sh <scratchpad>/pre-summary.txt` ran to the end **before any edit**.
- Result: 75 rows, `not as expected: 0`. A `diff` against `evidence/a10-rev9/summary.txt` printed nothing.
- Tracked logs changed: only the three `test_encounter_bots` `INFO wall clock` lines (67.0 → 65.7,
  26.7 → 26.8, 38.3 → 37.5 s).

## Files changed

| File | Change |
|---|---|
| new `godot/game/element_disk.gd` | `HUD/ElementDisk`. Read-only: `shown_element`, `angle`, `target_angle`, `is_turning()`, `rim_color()`, `accessibility_name` ("Arrow element: Fire/Lightning/Ice"). One 0.2 s TRANS_BACK Tween per change; a new press kills the running Tween and turns from the current angle. A restart (elapsed goes back) snaps to fire. It reads the archer only in `_process`: Main's `@onready archer` is null in this child's `_ready`. The static `draw_icon()` draws the three icons. |
| new `godot/game/arrow_look.gd` | the arrow's `Trail` (index 0, under the sprite) and `Head` (after the sprite). Read-only: `element`, `trail_length()` (the distance flown, capped at 88 px). Fixed flicker and zigzag tables, no rng. |
| new `godot/game/string_tint.gd` | `Archer/StringTint`, the only writer of `Rig/BowPivot/String.self_modulate`: white lerped 0.8 towards `ELEMENT_COLORS`. Static `tint_for(e)`. |
| new `godot/effects/hit_fx.gd`, `fire_hit.tscn`, `fizzle_hit.tscn`, `steam_hit.tscn` | FIRE (flash ring and 6 flame tongues, plus `Embers` with 10 particles; 0.55 s), FIZZLE (grey puffs and 3 dark sparks, no particles; 0.4 s), STEAM (white pop, two rings and 8 billowing clouds, plus `Wisps` with 8 particles; 0.65 s). Each frees itself after `life`, counted in `_process`. |
| new `godot/effects/hit_fx_spawner.gd` | `HitFxSpawner` in `scarecrow.tscn`, so all four types get it. `reacted` → STEAM, and the `struck(fire)` that follows in the same `hit()` adds nothing. `struck(fire)` → FIRE on straw or a shield, FIZZLE on iron or the slime. Places effects under `World/HitFx` (group `hitfx`). |
| `godot/effects/element_hit.gd` | redrawn. Ice (`spikes`): flash, ring, 6 spikes. Lightning: 3 flickering zigzags with glow, outline and core, plus a star flash. Conducting: branches and 3 crawling arcs. `life`, `bolt`, `conducted` and `Ring` are unchanged, so `test_element_effects` reads them as before. |
| `godot/effects/ice_hit.tscn` | `spikes = true`; Shards 14 → 16 |
| `godot/effects/lightning_hit.tscn` | Sparks 12 → 16 |
| `godot/game/scarecrow.gd` | **presentation only:** `signal reacted(position)`, emitted on the reaction line (`chill_time_left = 0.0`, O1), after the damage and before `hit_taken` / `struck`, whose order and arguments are unchanged. No damage or status line changed. |
| `godot/game/scarecrow.tscn` | `HitFxSpawner` node (after `ElementHitSpawner`); load_steps 16 → 17 |
| `godot/game/arrow.tscn`, `arrow.gd` | `Trail` / `Head` nodes; `arrow.gd` only its header comment |
| `godot/game/archer.tscn` | `StringTint` node (last child); load_steps 14 → 15. No clip, track or state-machine change. |
| `godot/game/main.tscn` | `HUD/Element` removed. `HUD/ElementDisk` at (1132, 10) to (1264, 160), with its `Key` Label ("Space", 15 px). `World/HitFx` added between `Effects` and `SteeringDebug` (still the last child). The Banner uses the heading font. |
| `godot/game/hud.gd` | `element_label` and its two uses removed; nothing else changed |
| new `godot/assets/fonts/fredoka_body.tres`, `fredoka_heading.tres` | FontVariation, `variation_opentype = {2003265652 ("wght"): 500 / 600}` |
| `godot/project.godot` | `[gui] theme/custom_font="res://assets/fonts/fredoka_body.tres"` |
| `godot/front/app.tscn`, `godot/game/run_menus.tscn` | `theme_override_fonts/font` = heading font on GameTitle, EnemyCard Heading, SettingsTitle, CardTitle |
| `godot/tests/test_element_input.gd` | the 5 label checks restated to read the disk (Revision 10.1); count 14 unchanged |
| new `godot/tests/test_presentation.gd` (30 checks) | below |
| `godot/tests/cost_effects.gd` | new case `R7`; the cases empty, off, A and B are unchanged |
| new `godot/tools/capture_run7.gd` | the capture script (not run) |
| `scripts/run-all.sh` | `test_presentation:30/60/144:300` |
| `README.md`, `godot/assets/fonts/ATTRIBUTION.md` | run-7 section; which resources use the font |
| from the import (to commit) | `godot/assets/fonts/Fredoka-Variable.ttf.import`; `.uid` for `element_disk`, `arrow_look`, `string_tint`, `hit_fx`, `hit_fx_spawner`, `test_presentation`, `capture_run7` |
| new `evidence/a10-run7/summary.txt`, `import.log` | — |

**Not touched** (`git diff --stat HEAD --` printed nothing):
- `godot/shaders/`, `scripts/run-test.sh`, `teach/`
- `effects/impact_burst.tscn`, `effects/impact_spawner.gd`
- `game/tuning.gd`, `game/archer.gd`, `game/save_store.gd`, `godot/previews/`
- The enemy subclass scripts and `crowd_steering.gd` / `steering.gd` were not edited either.

## Exact commands and real results

```bash
./scripts/run-all.sh <scratchpad>/pre-summary.txt      # before any edit: 75 rows, not as expected: 0, = rev9
./scripts/import.sh evidence/a10-run7/import.log       # once; 5 ERROR lines, explained below
./scripts/run-one.sh test_presentation.gd 60 300       # 1st: parse error (untyped `started`; TextServer.name_to_tag is not static)
                                                       # 2nd: parse error (weakref() returns Variant)
                                                       # 3rd: 27 passed, 3 failed (my disk _ready bug, and P9 tripped by a comment), see below
                                                       # 4th: 30 passed, 0 failed
./scripts/run-one.sh test_presentation.gd 30 300       # 30 passed, 0 failed
./scripts/run-one.sh test_presentation.gd 144 300      # 30 passed, 0 failed
./scripts/run-one.sh test_element_input.gd 60          # 14 passed, 0 failed
./scripts/run-one.sh test_element_effects.gd 60        # 27 passed, 0 failed
./scripts/run-one.sh test_impact_burst_state.gd 60     # 29 passed, 0 failed
./scripts/run-one.sh cost_effects.gd 60 300            # measurement, below
./scripts/run-all.sh evidence/a10-run7/summary.txt     # 78 rows, not as expected: 0
```

**Failures during the run and what changed:**
1. **`test_presentation`'s third run, 3 FAILs.**
   - **The bug:** `element_disk.gd` read `game.archer` in `_ready`, before Main's `@onready archer` exists.
     This gave a SCRIPT ERROR, a name that was never set, and the same error again in a title-started run.
   - **The fix:** the disk reads the archer only in `_process`, as `hud.gd` does, and shows fire until then.
   - **The other FAIL:** P9 found the word `draw_string` in a comment of mine. The comment was reworded;
     the check itself is unchanged.
2. No earlier suite failed at any point.

**Error lines:** a Grep of `logs/*.log` for `SCRIPT ERROR|SHADER ERROR|Failed loading resource|ERROR:`
after the final run-all found nothing.

The import log has 5 `ERROR:` lines (`evidence/a10-run7/import.log`):
- "No loader found for resource: res://assets/fonts/Fredoka-Variable.ttf"
- two `[ext_resource] referenced non-existent resource`
- "Failed loading resource: res://assets/fonts/fredoka_body.tres"
- "Error loading custom project font"

What they mean:
- The engine loads `gui/theme/custom_font` at startup (`theme_db.cpp:84`), before that first import has
  imported the newly added `.ttf`. The same log then imports `Fredoka-Variable.ttf` (line 42).
- Every later start is clean, including all 78 runs.
- **Consequence for the clean-clone reproduction:** the first `./scripts/import.sh` on a fresh clone (no
  `godot/.godot/`) will print these same 5 lines. A second import, or the first test run, is clean. This
  is unverified on a fresh clone. The gate should check it, and TEST-REPORT should explain it.

**Tracked logs changed in the final run** (`git diff -- logs/`), every line:
- `test_element_input` ×3: the 4 restated PASS lines, with new names (count unchanged).
- `test_encounter_bots` ×3: `INFO wall clock` only.
- `test_scarecrow_walk_readback`: the two printed Sprite2D instance ids. This is the known A9 kind of
  diff: `scarecrow.tscn` has one more node, so ids shift.
- `test_element_effects` did not change: the ice and lightning lifetimes are the same.

New logs: `test_presentation` ×3 and `cost_effects` @60.

## Each run-7 rule and the check that covers it (`test_presentation`, 30 checks, same at 30/60/144)

| Rule | Check |
|---|---|
| `HUD/Element` gone; disk starts on fire, rim colour, name; follows each press; R snaps to fire with no turn; key hint has a name | P1 ×5 |
| one press settles within 0.2 s + 2 frames at the exact resting angle; 5 presses on 5 frames: name right at once, settles 0.2 s after the last | P2 ×3 (measured: 0.1833 s and 0.2000 s at 60) |
| disk inside the view, overlapping no Status/Controls/Banner/SaveNotice, above the archer band | P3 (rect (1132, 10, 132, 150)) |
| every arrow has Trail (under the sprite) and Head (over it) with its element; trail 0–88 px, freed with the arrow | P4 (60 px at 4 ticks for each element) |
| string `self_modulate` follows the element, 3 colours; its `modulate` (the AnimationTree side) stays white | P5 ×2 |
| HitFx after Effects, SteeringDebug last; per hit: one A6 burst in Effects (unchanged), and FIRE / FIZZLE / STEAM in HitFx at the enemy; signal order `hit_taken, struck`, plus `reacted` first only on a reaction (straw, shield, iron chilled) | P6 ×10 |
| every effect frees itself (12 effects, 0.817 s); 120 paused frames: age frozen; after a loss (World disabled) age frozen; after R empty in 0.55 s | P6 ×4 |
| particles per effect within cap: fire 10, fizzle 0, steam 8, ice 24, lightning 36 with Ring | P6 |
| every Label/Button (51) uses Fredoka, 600 on the headings, 500 elsewhere | P7 |
| every judged text fits | P8 |
| no `draw_string` in the run-7 scripts or `hud.gd` | P9 |

**Fit, measured at 60** (FIT lines in the log). No text overflows, so **no font size was changed**
(Revision 10.5 allowed up to 2 px).

| Text | Needs | Has |
|---|---|---|
| HUD Status, Encounter 1 worst case | 667 px | 884 px |
| HUD Status, Endless | 613 px | 884 px |
| Banner | 640 px | 800 px |
| Controls | 657 px | 884 px |
| widest title button | 283 px | 380 px |

Two wrapped texts are printed but not judged, because they wrap by design:
- the slime's fact line (725 px on one line, in a 708 px autowrapped label, so it wraps to two lines);
- the stand-in card text.

## cost_effects.gd @60 (headless, dummy renderer: CPU side only, no GPU simulation or drawing)

| case | frame µs mean | sd | median | particles alloc | live effects |
|---|---|---|---|---|---|
| empty | 6.5 | 3.2 | 6.0 | 0 | – |
| off | 321.0 | 45.1 | 308.0 | 0 | – |
| A (A6 burst, 3 live) | 339.0 | 43.5 | 326.0 | 44–66 | 2–3 |
| B (A6 embers, 10 sets) | 373.9 | 47.9 | 362.0 | 260 | – |
| **R7** (run-7 effects, 3 live: fire / ice / lightning in turn) | **435.5** | 84.3 | 430.0 | 24–70 | 1–3 |

**Comparisons:**
- off → A: +17.9 µs
- off → B: +52.8 µs
- **off → R7: +114.5 µs** (noise 8.9 µs)
- A → R7: +96.5 µs

All are DIFFERENT, and R7 is +0.11 ms of a 16.7 ms frame.

**Why R7 is the dearest on the CPU:** the new effects draw in `_draw()` and call `queue_redraw()` every
frame. Ice and lightning now redraw for their whole life, not only during the bolt, and short lifetimes
mean more instancing.

**Caveat:** `TIME_PROCESS` and `TIME_PHYSICS` for R7 print the very same numbers as B (17.1760 / 3.6110),
and `off` prints 0. These monitors are not separating the cases here, so use the frame µs, not them.

## What the next run may rely on

- **Where effects go:**
  - `World/HitFx` (group `hitfx`) holds the run-7 fire, fizzle and steam effects.
  - `World/Effects` keeps the A6 bursts and embers and the ice and lightning effects.
  - The A6 tests count only `World/Effects`.
- **The reaction signal:** `Scarecrow.reacted(position)` is presentation-only. Sound (run 8 or later) can
  hook the reaction there.
- **The element disk:**
  - Its icons can be reused anywhere through `element_disk.gd`'s static `draw_icon(canvas_item, element,
    pos, scale, alpha)`.
  - Its readable state is `shown_element`, `rim_color()` and `accessibility_name`.
- **The font:**
  - Fredoka is the project default (500).
  - A new heading needs `theme_override_fonts/font = fredoka_heading.tres` and its node name added to
    `test_presentation.HEADINGS`. Otherwise P7 fails, which is intended.
- **Next run starts with:**
  ```bash
  ./scripts/run-all.sh   # expect 78 rows, "not as expected: 0", rows equal to evidence/a10-run7/summary.txt
  ```

## Unverified, for Rui and the gate

- **How anything looks.** Headless draws nothing. Every shape, colour, size and timing is unseen:
  - the arrow trails at 900 px/s against the meadow;
  - the disk and its turn;
  - the flames, fizzle, steam, spikes and bolts;
  - Fredoka's weights.

  Run `source scripts/scratch-env.sh && godot --path godot --script res://tools/capture_run7.gd`. It
  writes `evidence/a10-run7/captures/`:
  - `01`–`16` PNGs, plus zoom crops of the arrows and the disk;
  - steam captures: `15_steam_chilled_fire_f2/_f6`, `16_steam_chilled_shield_f2/_f6`;
  - `captures.txt`.

  The script was not run, so it may need fixes, for example its timings. It saves nothing to user://.
- **"Nothing hides an enemy for more than a fraction of a second":**
  - by design, the opaque parts are gone or have moved off the body within about 0.2–0.25 s (steam
    clouds billow out by 0.25 s and rise);
  - fire tongues fade by 0.45 s;
  - not measured in pixels.
- **The first-import font errors on a fresh clone** (above).
- **Font weight:** whether the `wght` axis actually renders differently at 500 and 600. P7 checks only
  the resource values.
- **My choices inside Revision 10:**
  - the result **Banner** counts as a "heading" (600);
  - the key hint under the disk reads "Space".

  Rui can change either.
- **`cost_effects` R7** is a new case of a measurement script, not a pass/fail check, and it is CPU only.

## Addendum, 2026-12-17 (Claude, run-7 gate): captures

`./scripts/import.sh` clean; `./scripts/run-all.sh evidence/a10-run7/summary-claude-rerun.txt` → 78 rows,
identical to the session's summary; real user:// folder unchanged before the session and after the gate
and captures (`evidence/a10-run7/real-save-folder-*.txt`). Claude ran
`source scripts/scratch-env.sh && godot --path godot --script res://tools/capture_run7.gd` with a window
(viewport images only) and looked at every image. Two bugs in the capture script itself, not the game,
were fixed and the captures rerun: (1) `05_arrow_ice.png` showed no arrow, because the target had died
during the lightning capture and the ice arrow was never fired; each arrow now gets a fresh target;
(2) `12_disk_mid_rotation.png` was taken 4 frames into the 0.2 s turn, when it was already 84 % done;
now 2 frames (still 97 % done at this window's frame rate, so the image shows the disk nearly settled).
The three arrows, the hit effects, the steam, the fizzle, the disk, the pause menu and the card screen
are in `evidence/a10-run7/captures/`; how they look in play is Rui's check.
