# HANDOFF — A10 freeze, export and documents (game source `d356dd0`), 2026-12-20

- **Frozen game source:** `d356dd0`. Every later commit changes documents and evidence only; check with
  `git diff --stat d356dd0 HEAD -- godot/ scripts/ teach/` (it must list nothing).
- **Export:** `22d4497`, `evidence/a10-final-export/NOTES.md` (release build with templates, SHA-256, launches).
- **Clean clone of `d356dd0`:** `evidence/a10-final-clone/` (import, `git status --short`, main-scene run, run-all).
- **Documents updated with facts:** README (final-build section, controls, tests, limitations), TEST-REPORT (A10
  table), SOURCES (tools, assets, labour), SUBMISSION (fields), FRICTIONAL (A10 entries), GDD (status labels, ledger),
  PERFORMANCE (final measurement).
- **Rui's to do:** his own words in TEST-REPORT (full session, exported build, play against the AI, the new art over
  the A5/A6 layers), FRICTIONAL (experience, the five capacities), SOURCES (stage reached), SUBMISSION (summary, films,
  zip); the two films; the tag `a10` on the final commit, the push, the source ZIP, Canvas.
- **To rerun everything:** `./scripts/import.sh`, then `./scripts/run-all.sh ../checks.log` (99 rows).
- **New-player tryout** (documents only, 2026-12-20): a friend of Rui's ran the shared zip on their own computer and
  cleared both encounters; Encounter 2 in the designed order, Encounter 1 with lightning instead of the ice freeze.
  TEST-REPORT "A10 new-player tryout".

---

# HANDOFF — A10 Revision 33 (Rui: a piercing arrow drops its element look), 2026-12-20

- `game/arrow.gd` (`element_spent`, `_spend_element()`) and `game/arrow_look.gd` (`shows_element()`): after a Pierce
  arrow's first hit it is drawn as the plain sprite. Presentation only.
- Tests: `test_main_extra` +2 checks (22). Captures in `evidence/a10-rev33/captures/` (held frames, scripted).
- Real results: import clean; run-all 99 rows, 0 not as expected, no ERROR lines; real save folder unchanged.
- Next: freeze (Rui: "然后就准备导出吧"), final export, clean clone of the final commit, documents.

---

# HANDOFF — A10 Revision 32 (Rui's playtest of R31 + UI), 2026-12-20

- `game/keep_view.gd`: the gate crack overlays are never shown (Mimi stands in front of the gate); Mimi's worried face
  below a third of gate HP is the gate signal.
- `game/tuning.gd`: `ENC2_IRON_Y` 285 (was 290), the farthest back that keeps the who-first check on every seed
  (sweep in `evidence/a10-enc2-iron/`).
- Real results: import clean; run-all 99 rows, 0 not as expected, no ERROR lines. Real save folder: only Rui's own
  play changed it (15:41-15:45), before the run.
- Unverified: Rui has not replayed Encounter 2 at 285.

---

# HANDOFF — A10 Revision 31 UI (Codex's art package, merged by Claude), 2026-12-20

- Applied `Mimic-Keep-UI-for-Claude.zip` by its manifest: all 63 local files equalled its baseline, so all were replaced
  and now equal its "after" hashes. Sources in `art-source/r31-ui/`; stills, checks, manifest in `evidence/a10-r31-ui/`.
- Real results: import clean; run-all 99 rows, 0 not as expected, per-row counts identical to Revision 31, no ERROR
  lines; real save folder unchanged.
- Unverified: nobody has played this build; the earlier visual layers (burning tint shader, particles, archer animation)
  have not been looked at on the new sprites by a person. The 14 s preview video is outside the repository.

---

# HANDOFF — A10 Revision 31 (Codex-written instruction, Rui's order; built and run by Claude), 2026-12-20

Rui handed over `prompts/a10/revision-31-for-claude.md` ("按照这个指令对游戏进行修改"). Sections 1-7 are implemented; section 8's
checks and the Endless re-measurement were run by Claude. Baseline: `b06feab` (R26-R30, committed unchanged).

## Files

- Game: `game/tuning.gd`, `game/run_mods.gd`, `game/archer.gd`, `game/arrow.gd`, `game/scarecrow.gd`,
  `game/shield_scarecrow.gd`, `game/main.gd`, `game/hud.gd`, `game/run_menus.gd`, `game/boss_bar.gd`,
  `game/card_fx_view.gd`, `game/sfx.gd` (comment), `front/enemy_card_screen.gd`. Deleted: `game/volley.gd`.
- Tests: rewritten pins in `test_card_effects`, `test_cards`, `test_modes`, `test_bosses`, `test_homing` (old values in
  comments; first failures in `evidence/a10-rev31/first-failures/`). Deleted `test_blessing.gd` (its subject is gone);
  new `test_main_extra.gd` (M, X, L, A, O, B, G; 20 checks) in `scripts/run-all.sh` at 30, 60 and 144.
- Tools: `tools/balance_r31.gd` (the brief's re-measurement, adapted from Codex's `evidence/a10-rev30/endless_probe.gd`),
  `tools/analysis/r31_summary.py`; seeds in `evidence/a10-rev31/seeds.txt`.

## How to rerun

```bash
./scripts/import.sh
./scripts/run-all.sh ../checks.log
source scripts/scratch-env.sh
S=$(cygpath -w "$PWD/evidence/a10-rev31/seeds.txt")
godot --headless --fixed-fps 60 --path godot --script res://tools/balance_r31.gd -- "$S" fire 10001 10080
python tools/analysis/r31_summary.py evidence/a10-rev31/sim
```

## Real results (Claude, 2026-12-20)

- Import: clean. Run-all: 99 rows, 0 not as expected; no SCRIPT / SHADER ERROR, "Failed loading resource" or other
  ERROR line in any log. Real save folder unchanged (`evidence/a10-rev31/real-save-folder-{before,after}.txt`).
- Endless, 240 starts (`evidence/a10-rev31/summary-main.txt`): median 6:47.5; B1 kill 237/240; B2 seen 234/240; B2
  kill/seen 164/234; B3 seen 100/240; B4 seen 33/240; B4 kill 15/240. Identical to the instruction's E-set reference.
- Encounters unchanged: right 0 / wrong 100 on 5 seeds each; Encounter 2 right elements + wrong movement 56.23 average.

## What the next task may rely on

- No Blessing, no Volley: `Arrow.is_main`, `elec_scale`, `area_damage`, `area_radius` are set at release and never change.
- `Main.spawn_owed` is the only Endless spawn state besides `spawn_timer` (first group) and `rng`.
- Boss HP has no time factor; ordinary HP is set once at spawn.

## Unverified

- Nobody has played R31. Readability of the new card texts on the 320 px cards was not looked at (test_presentation's
  fit checks pass).
- Comparisons (report only, `evidence/a10-rev31/summary-compare.txt`): Multishot first 44/59 vs last 25/55 second-boss
  kills after meeting it (gap 29.12 points); fire with lightning early 21/48 fourth-boss kills vs 0/48. Both equal the
  instruction's figures. Per-extra-arrow jump hits were not recorded (only each run's total chain hits).
- The 27 first hits across the three modes were not run as one probe (see brief Revision 31.12).

---

# A10 R30 · current working build

Claude Code completed combat edits through R29 after Claude's R25 sound work. Codex exercised each iteration, accepted R29 for UI work and implemented R30. The main design and measurement references are GDD.md, TEST-REPORT.md and evidence/a10-rev30. R30 resolves the pending automated checks below, including card text fit. The export is local. Rui retains the decisions on listening, human acceptance, reflection, films, freeze, tag and submission. No publish or tag operation was performed.

---

# HANDOFF — A10 Revision 29 (Codex-directed under Rui's delegation; edits by Claude), 2026-12-20

Revision 28 was accepted by Codex at 99/99. Claude edited files only and ran nothing; none of this is verified yet.

- Behaviour: at Blessing 3 only, the once-per-release Blessing pulse adds 15 / 30 / 45 by the Blaze level taken at
  release, for any element. The pulse stays flat with iron at half. Nothing changes below Blessing 3 or for direct hits.
- `game/tuning.gd`: new `BLAZE_PULSE` [15, 30, 45]; the Blaze card text gains "after 3 boss kills, a release's first hit
  deals +15 / +30 / +45 within 3.25 m".
- `game/volley.gd`: `blaze_level` (a new last `_init` parameter, default 0; `from_mods` reads it) and the Blaze part in `pulse_amount()`.
- `tests/test_blessing.gd`, new `_blaze_pulse()` checks:
  - the exact constant;
  - lightning totals 40 / 55 / 70 (iron 20 / 27.5 / 35);
  - no pulse at Blessing 1 or 2;
  - fire 127 and ice 73 with their element parts;
  - flat under Brittle (20, not 28);
  - the release snapshot (25 / 40 / 70);
  - a direct hit is unchanged.
- `tests/test_cards.gd` C10: the Blaze line names its +value and 3.25 m.
- Outstanding (Codex): all rows. Only the `test_blessing` and `test_cards` counts should change.

---

# HANDOFF — A10 Revision 28 (Codex-directed under Rui's delegation; edits by Claude), 2026-12-20

Revision 27 was accepted by Codex at 99/99. Claude edited files only and ran nothing, so none of this is verified yet.

## Behaviour changes

- After the first boss kill, only the arrow that claims a volley can start Chain Lightning. Its other arrows keep half
  shock or conduction, reactions, statuses, Overload and Frost Nova. A volley whose claimant hit a standing shield
  starts no chain. Plain hits and arrows without a volley are unchanged.
- Storm strikes every 7.0 s (was 6), and every 5.5 s with both at Lv 3 (was 4).
- The Blessing's no-Multishot extra is 9 (was 8).
- The Blessing pulse:
  - Wildfire part: 13 / 26 / 39 at Blessing 1; 19 / 38 / 57 from Blessing 2 (new).
  - New: an ice release with Frost Nova (level taken at release) adds 6 / 12 / 18.
  - The +25 from Blessing 3 is kept.
  - The pulse is now flat: Brittle no longer raises it (it did in Revisions 26–27). Iron still takes half; the
    exclusions, radius, deaths and no-recursion rules are unchanged.
- Card texts for Storm, Wildfire and Frost Nova follow these numbers, in metres.

## Files

- Game:
  - `tuning.gd`: Storm values, `STORM_FAST_PERIOD`, `BLESSING_MS_EXTRA`, `WILDFIRE_PULSE_B2`, `FROST_NOVA_PULSE`, card texts.
  - `volley.gd`: `frost_nova_level` and `pulse_amount()`.
  - `scarecrow.gd`: `hit(..., chain_ok = true)`; `pulse_hit()` is now flat.
  - `shield_scarecrow.gd`: the same signature.
  - `arrow.gd`: the other arrows pass `chain_ok = false`.
  - `run_mods.gd` and `main.gd`: comments only.
- Tests:
  - `test_blessing`:
    - Changed pins, old values in comments: D (33 / 65 / 107, Brittle + 31), P claimant 33, Blessing 3 with Wildfire 1 = 44, Wildfire 3 = 82, the Brittle pulse check (13 flat, was 18.2).
    - New checks: the exact extra values, Wildfire at Blessing 2, Frost Nova 6 / 12 / 18, 43 at Blessing 3, no element part for another element, the Frost Nova pulse flat under Brittle, and section C (chain gating with no volley, two volleys in turn and a shield claimant, chain kills with unchanged card XP, Frost Nova captured at release).
  - `test_card_effects` S: exact pins 7.0 / 5.5 and 420 / 330 ticks; labels now print one decimal.
  - `test_cards` C10: the Storm "Every 7 s" / "(5.5 s with both at Lv 3)", Wildfire "(19 after 2 boss kills)" and Frost Nova "deals 6 within 3.25 m" lines.

## Outstanding (Codex)

- Run all 99 rows. Only the counts of `test_blessing`, `test_card_effects` and `test_cards` should change.
- The Wildfire and Frost Nova card lines are long. `test_presentation` reports their fit as information only.

---

# HANDOFF — A10 Revision 27 (Codex-directed under Rui's delegation; edits by Claude), 2026-12-20

Codex reran the Revision 26 follow-up: 96/96 rows as expected, no ERROR lines, real save unchanged. Revision 27 is
Codex's decision. Claude edited files only and ran nothing, so none of it is verified yet.

## Edits

- `game/tuning.gd`:
  - Slow windows: [420, 590) ×1.12 is new, and [590, 650) is ×1.40 (was 1.1).
  - `BOSS_ORDINAL_MULT[3]` is 0.60 (was 0.75).
  - `BLESSING_MAGIC[2]` is 96 (was 92).
  - New `HOMING_SIDE_CONE_DEG` 25 and `HOMING_SIDE_TURN_DEG` 150.
  - Homing card text: "Arrows home in; without a mark, side arrows each seek a different enemy".
- `game/archer.gd`: `_fire_dir` lists the release's arrows, then `homing_plan(shots)` gives each one
  [mode, target, turn, fallback]:
  - one arrow, a mark shot, or at most one eligible enemy: every arrow does exactly the old Homing (`centre` / `focus`);
  - otherwise the first arrow is `centre` and each side arrow, greedily in fan order, gets `side` (an unused eligible
    enemy within 25°: smallest angle, then nearest, then spawn_index) or `straight`.
  - Eligible means live, not queued, inside the viewport, and at smaller y than the release point. No rng.
- `game/arrow.gd`:
  - `set_homing(target, turn_deg, fallback, mode)`; the defaults are the old behaviour.
  - New read-only fields `homing_mode`, `homing_turn_deg` and `homing_fallback`.
  - Without a fallback, a target that dies or falls behind is dropped and the arrow flies straight.
- `game/main.gd`: the `_boss_tick` comment now says 150, 300, 450 s.
- Changed pins (old values in the comments):
  - `test_modes`: interval scale, with new points at 419.9, 420 and 589.9 s and 1.4 at 590 and 649.9 s.
  - `test_bosses`: B1 multiplier with 0.60.
  - `test_blessing`: the D label (106) and the P Blessing 3 claimant (118).
  - `test_cards`: C10 now checks the Homing text.
- New suite `tests/test_homing.gd` (H0–H9), added to `scripts/run-all.sh` at 30, 60 and 144. That makes 99 rows if it passes.

## Outstanding (Codex)

- Import (new .uid for `test_homing.gd`), then all rows.
- Most likely to need a measured fix: H1/H2 (5 arrows converge and all hit) and H3 (all five chilled). Both depend on
  real flight geometry with walking irons.
- The single-arrow Homing checks in `test_card_effects` A3 should be unchanged: a lone arrow is planned as `centre`
  with the old fallback.

---

# HANDOFF — A10 Revision 26 follow-up (Codex review of f79da8f + Revision 26; edits by Claude), 2026-12-20

Codex ran the full 96 rows. Only the three `test_blessing` rows failed, plus the known audio ERROR lines at exit. The
failures were post-free reads of arrow fields at lines 278, 342 and 367. Codex's gameplay pilot: B1 70/72, B2 50/70,
B3 22/72, B4 5/72 (1 kill). Late-game tuning and Homing are deferred. Claude edited files only and ran nothing; none
of the items below is verified yet.

## Edits

- `tests/test_blessing.gd`: `_record()` / `_fact()` keep an arrow's `physical_scale` and `claimed_volley` in a test
  dictionary. The values are taken at creation and again on `tree_exiting`. The three checks now read through them,
  with the same predicates. I found no other post-free read: the R volleys are read right after release, and freed
  enemies go through `_gone()`.
- New `game/audio_output.gd` (`AudioOutput`, static, no autoload): `plays()` is false when the display is headless,
  unless `force_real_playback(true)` was called.
  - `game/sfx.gd` and `front/app_audio.gd` call `.play()` only when `plays()` is true. Routing, streams and `played`
    are unchanged.
  - Both scripts stop their players and set `stream = null` in `_exit_tree()`.
  - No change to assets, the bus or the volume.
- `game/sfx.gd`: the single `_struck_this_hit` flag is replaced by a per-enemy `_pending` list. `struck` removes its
  own enemy's latest entry, and `_process` flushes the rest as clank, splash or thud.
- `tests/test_sfx.gd`:
  - Opts into real playback before building any scene.
  - Uses a fresh InputEventKey per press and per release (S7, S11).
  - New S4b: on one frame, a direct lightning hit plus a Pierce pass-through gives lightning_hit and clank, and no thud.
  - New S10 check: at least one SFX voice is playing.
  - Waits ≥250 ms and ≥10 frames after freeing its scenes, then quits.
  - Every earlier assertion is kept, `music.playing` included.

## Outstanding checks (Codex)

- Import (new class `AudioOutput`, a new .uid), then all 96 rows.
- Expected `test_sfx` count: +2 checks.
- Check that the exit ERROR / leaked-resource lines are gone from every log. That includes `test_sfx`, which still
  plays for real and relies on its drain.
- A graphical launch still plays music and effects.

---

# HANDOFF — A10 Revision 26 (Endless balance; design: Codex under Rui's delegation; code: Claude), 2026-12-20

Codex's design, approved by Codex for Rui, plus Codex's correction: a release's other arrows take 0.5 of the whole
arrow, Pierce included. It is not in CHANGE-BRIEF.md; Rui or Codex records Revision 26 there. Claude edited files only.
It ran no command, import, test or git. Every result below is still to be produced by Codex.

## Files changed

- Game:
  - `tuning.gd`: Endless HP for ordinary enemies and summons, `boss_hp_multiplier` with the ordinal values [1, 1.04, 0.70, 0.75], the new interval points, the 315-345 s ramp and the 590-650 s window, event counts, threshold 5 = 40 as an override, `PIERCE_FALLOFF` (the +6 is gone), the Blessing constants and the card texts for Pierce, Multishot and Wildfire.
  - `main.gd`, `run_mods.gd` (`blessing`), `archer.gd`, `arrow.gd`, `scarecrow.gd` (`hit()` gains optional `elec_scale` and `magic`, plus a new `pulse_hit()`) and `shield_scarecrow.gd` (the same `hit()` signature; a standing shield blocks the magic).
  - `card_fx_view.gd` (`add_pulse`, `pulses_started`) and `sfx.gd` (a no-op `add_pulse` only).
  - New: `game/volley.gd`.
- Tests:
  - Changed specs (old → new, written in each test's comments):
    - `test_card_effects`: A1, A6, P1-P4 (Pierce 10 / 9 / 8 / 7; a shield chips 4.5 when passed through).
    - `test_cards`: C9 thresholds (42 → 40), R23 (315 s now 1.3), C10 extended to the new texts.
    - `test_modes`: interval, spawn count, HP check split into ordinary and boss.
    - `test_bosses`: B1 live (×1.04), B5 (800 → 832).
  - New checks:
    - `test_modes`: event-count windows, mob HP curve, interval scale.
    - `test_bosses`: B1 multiplier, strictly rising boss factor.
    - `test_cards`: C9 for thresholds 4, 9 and 10.
    - New suite `test_blessing.gd`: releases and snapshots, magic, other arrows, Pierce, shield, dead skip, pulse, rng, reset.
- `scripts/run-all.sh`: `test_blessing` at 30, 60 and 144 (300 s). That makes 96 rows if it passes.

## To run (Codex)

`./scripts/import.sh` (registers `Volley`; new .uid files for `volley.gd` and `test_blessing.gd`), then
`./scripts/run-all.sh`. Counts change in `test_cards`, `test_modes` and `test_bosses` (new checks), plus three new rows.
The encounter suites should be unchanged: the Blessing is Endless-only and cards are Endless-only.

## Unverified / risks

- Nothing here has been run. A parse error or a wrong pin is possible.
- The B5 name is built with the bar's own format, because 500 × (1.6 × 1.04) may not be exactly 832.0. If it lands just above 832, the bar would read "833 of 832". That would be a display artifact for a boss at time factor 1, which only tests spawn.
- `test_blessing` R uses the real archer, the multishot fan and an iron at (640, 300). Every other `test_blessing` check uses arrows the test makes.
- In P, separation from the boss could move the walking iron slightly. The check allows 1e-6 on HP, not on position.
- Arrows now skip dead or queued enemies everywhere. That is neutral wherever enemies leave the group on death.
- Audio shutdown is not touched (a separate pass).

---

# HANDOFF — A10 Revision 25 (sound; Claude, main session), 2026-12-20

Rui's order before sleeping: sound first. CHANGE-BRIEF.md Revision 25.

## Files changed

- New: `tools/audio/make_sfx.py`, `tools/audio/musicgen_generate.py` and `tools/audio/audio_tools.py` (copied from
  Assignment 2), `tools/audio/music_jobs.json`, `godot/assets/audio/sfx/*.wav` (23),
  `godot/assets/audio/music/keep_loop.ogg` (+ .import with loop=true), `godot/game/sfx.gd`, `godot/front/app_audio.gd`,
  `godot/tests/test_sfx.gd`, `evidence/a10-sound/` (listen.html, logs, reports).
- Changed: `godot/game/main.tscn` (Main/Sfx), `godot/front/app.gd` (App/Audio), `scripts/run-all.sh` (test_sfx at
  30, 60 and 144), `SOURCES.md` (Sound).

## Commands and real results

- `python tools/audio/make_sfx.py` → 23 files; run twice, same SHA-256 for every file.
- MusicGen: `F:/7270/a2-gen/venv/Scripts/python.exe tools/audio/musicgen_generate.py --jobs tools/audio/music_jobs.json`
  (HF_HOME=F:/7270/a2-gen/hf-cache, offline) → 3 clips in `F:/7270/a10-sound/gen-raw/`; loops cut with
  `audio_tools.py loop --bars 8`.
- `./scripts/run-all.sh evidence/a10-sound/summary.txt` → 93 rows, `not as expected: 0`; real save folder unchanged.

## Unverified

Nobody has listened. Rui judges every sound and the music candidate by ear (`evidence/a10-sound/listen.html`).

---

# HANDOFF — A10 Revision 24 (Claude, in the main session), 2026-12-20

Rui's P0/P1 list plus his spoken requests (CHANGE-BRIEF.md Revision 24): slow window from 270 s, 320 px cards, a
scrolling pause list, auto-aim back with lead (`Archer.auto_target()`, `Archer.lead_point()`), Homing after Multishot
2, Pierce +6 on the second enemy, ignition once per burn after Wildfire, straw ignition 14/24/26, Brittle Lv 2+
shatter, and every player-facing length in metres (40 px = 1 m).

## Files changed

- Game: `archer.gd`, `arrow.gd`, `scarecrow.gd`, `shield_scarecrow.gd`, `run_mods.gd`, `tuning.gd`,
  `card_fx_view.gd`, `run_menus.gd`, `run_menus.tscn`, `main.tscn`.
- Tests: `test_target_lock`, `test_archer_state_machine`, `test_archer_edges`, `test_pins_a7` (restored to their
  pre-run-8d auto-aim versions, then lead-aware where needed), `test_pins_a9`, `test_rules`, `test_card_effects`,
  `test_cards`; new `test_auto_aim.gd`; removed `test_straight_shots.gd` (spec withdrawn). `scripts/run-all.sh` runs
  test_auto_aim instead.
- Tools: `tools/capture_rev24.gd` (new).

## Commands and real results

- `./scripts/import.sh evidence/a10-rev24/import.log` → no ERROR or WARNING lines.
- `./scripts/run-all.sh evidence/a10-rev24/summary.txt` → 90 rows, `not as expected: 0`.
- Balance: `evidence/a10-rev24/balance-all.txt` (lightning 370.9 s, fire 299.0, ice 329.1, random 312.8, every card
  642.7); fire items apart: `evidence/a10-rev24/balance-fire-06*-07*.txt`.
- Real save folder: before = after.

## Unverified

Not played by a human. Rui asked for another tuning round after he plays.

---

# HANDOFF — A10 Revision 23 (Claude, in the main session), 2026-12-20

Rui's tuning plan (`evidence/a10-rev23/tuning-plan-from-rui.md`; CHANGE-BRIEF.md Revision 23): the spawn slow-down
windows, the 6th threshold 50, Wildfire 0.5 s / 130-170-210 px, Frost Nova 110-150-190 px, the Storm slot, and the UI
items (boss warning, pause card list, "Now:" on upgrades, end summary, "+2 XP", hidden level rows).

## Files changed

- Game: `tuning.gd`, `main.gd`, `hud.gd`, `card_fx_view.gd`, `run_menus.gd`, `front/title_screen.gd`.
- Tests: `test_cards` (C9, C3 prediction, new R22/R23 checks), `test_card_effects` (W timing), `test_front_door` (T1).
- Tools: `tools/capture_rev23.gd` (new).

## Commands and real results

- `./scripts/import.sh evidence/a10-rev23/import.log` → no ERROR or WARNING lines.
- `./scripts/run-all.sh evidence/a10-rev23/summary.txt` → 90 rows, `not as expected: 0`.
- Balance: `evidence/a10-rev23/balance.txt` (lightning 321.6 s, fire 296.9, ice 295.5, random 261.5, every card 642.5).
- Real save folder: before = after (`evidence/a10-rev23/`).

## Unverified

Not played by a human. The plan's growth-pace targets (e.g. 6 cards by 2:30) were not measured card by card.

---

# HANDOFF — A10 Revision 22 (Claude, in the main session), 2026-12-20

Rui's four changes after playing Revision 21 (CHANGE-BRIEF.md Revision 22): first-ignition damage, the output-card
guarantee for the first 3 offers, a slower spawn while the first boss lives, and 2 card XP for iron and shield kills.
Encounter 2's iron height becomes 290 so its who-first check holds again.

## Files changed

- `godot/game/tuning.gd` (Blaze "ignite" + text; IGNITE_DAMAGE, FIRST_OFFERS_WITH_OUTPUT, OUTPUT_CARDS,
  FIRST_BOSS_INTERVAL_SCALE, ENEMY_XP; ENC2_IRON_Y 290), `godot/game/run_mods.gd` (`ignite_damage()`),
  `godot/game/scarecrow.gd` (`hit()`: ignition damage), `godot/game/main.gd` (`card_xp`, `guarantee_output()`,
  `first_boss_alive()`, the x1.5 interval), `godot/game/card_bar.gd` (shows `card_xp`).
- Tests (changed specs or fixtures): `test_elements`, `test_enemy_table`, `test_card_effects`, `test_bosses`,
  `test_pins_a7`, `test_pins_a9`, `test_element_input`, `test_burning_embers_state`.

## Commands and real results

- `./scripts/import.sh evidence/a10-rev22/import.log` → no ERROR or WARNING lines.
- `./scripts/run-all.sh evidence/a10-rev22/summary.txt` → 90 rows, `not as expected: 0`.
- Balance: `evidence/a10-rev22/balance-first.txt` (lightning 310.3 s, fire 292.4, ice 303.0, random 226.0, every card 619.4).
- Real save folder: before = after (`evidence/a10-rev22/`).

## Unverified

Not played by a human yet. The output guarantee and card XP have no test of their own beyond the existing card
checks (which kill straw only); a direct check is still to be written.

---

# HANDOFF — A10 Revision 21 (Claude, in the main session), 2026-12-19

Written by Claude (Opus 5.5) after the external Endless review of `3109791` (CHANGE-BRIEF.md Revision 21). Revisions
20 (`3109791`) and 21 were made in the main session rather than by a separate `claude -p` run; the run-8d handoff
follows below unchanged.

## Files changed (Revision 21)

- `godot/game/tuning.gd`: Storm requires High Voltage 2 + Chain Lightning 2, value 6 s, text; `STORM_FAST_PERIOD`;
  `ENC2_IRON_Y`, `ENC2_IRON_WARN`; `ENDLESS_ALT_FROM/TO`, `endless_event_count(t, n)`.
- `godot/game/run_mods.gd`: `storm_period()` 6 s, 4 s with both at 3.
- `godot/game/main.gd`: `pending_irons`, `_spawn_pending_irons()`; Encounter 2 group spawns shields now, the iron 1.5 s
  later at y 260; `_endless_tick` uses `endless_event_count(elapsed, spawn_events)`.
- `godot/game/main.tscn`: the two-line controls hint, BossBar moved to y 92.
- `godot/game/hud.gd`: "Kills".
- `godot/game/target_mark.gd`: `in_reach()`, a dashed ring and a walk arrow out of reach.
- `godot/game/boss_bar.gd`: per-row notes, `notes()`, `note_for()`, the Mother's split line.
- `godot/game/card_fx_view.gd`: Encounter 2's iron warning.
- `godot/front/title_screen.gd`: the Endless button gold and larger.
- Tests (changed specs): `test_modes`, `test_cards`, `test_card_effects`, `test_presentation`. New check:
  `test_encounter_bots` (Encounter 2 who-first with the right elements).
- Tools: `godot/tools/capture_rev21.gd` (new), `godot/tools/balance_endless.gd` (StrongBot, allcards; Revision 20).

## Commands and real results

- `./scripts/import.sh evidence/a10-rev21/import.log` → no ERROR or WARNING lines.
- `./scripts/run-all.sh evidence/a10-rev21/summary.txt` → 90 rows, `not as expected: 0`, errlines 0 on every row.
- `source scripts/scratch-env.sh && godot --headless --fixed-fps 60 --path godot --script res://tools/balance_endless.gd -- 900 7`
  → `evidence/a10-rev21/balance.txt` (medians: lightning 285.8 s, fire 240.0, ice 266.5, random 178.8, every card 612.0).
- Real save folder: `evidence/a10-rev21/real-save-folder-before.txt` = `...-after.txt` (95 files).

## The next task may rely on

Every rule and number in CHANGE-BRIEF.md up to Revision 21; the 90-row run-all; the captures in `evidence/a10-rev21/captures/`.

## Unverified

Nothing here was played by a human. The notes, the dashed ring and the iron warning were seen only in scripted
captures. Whether a new player reads them is untested.

---

# HANDOFF — A10 run 8d (CHANGE-BRIEF.md Revision 19), 2026-12-19

Written by Claude (Opus 5.5), build session for run 8d. Plan `sessions/a10/session-8d-plan.md`, approved in Revision
19.13 (Q1-Q17); the encounter-bot decision is Revision 19.14. Previous handoff (run 8c): `git show c9da582:HANDOFF.md`.
Nothing was committed.

## Before any edit

`./scripts/run-all.sh evidence/a10-run8d/baseline.txt` → 87 rows, `not as expected: 0`; identical to
`evidence/a10-rev18/summary.txt` (`git diff --no-index --stat` printed nothing).

## The stop and the restart (Revision 19.14)

With the Phase A game code, `test_encounter_bots` @60 failed Encounter 2 seed 4 (right loss 50.08 > 0.5 x 100). The
run stopped and reported; log kept in `evidence/a10-run8d/first-failures/godot_test_encounter_bots_60fps.log`. Rui's
decision (Revision 19.14): every bot policy marks its current move target with the game's own mouse mark. With that,
both claims hold on every seed: E1 right 0 / wrong 100, E2 right 0 / wrong 100 (seeds 1-5, at 30, 60 and 144).

## Phase A — items 1-8

### Files changed

- `godot/game/archer.gd`: straight shots (19.1, Q1-Q3). `aim_kind` (&"mark" / &"up" / &"", written only here);
  a draw takes the mark if `aim_target()` returns it, else draws straight up if `enemy_on_screen()`; `aim_target()`
  returns null without a shootable mark (was `nearest_target()`); `_draw_held()`: a mark draw is cancelled when its
  mark dies or leaves the cone, a straight draw when no live enemy is on screen; `locked_target` only on mark draws;
  `_fire_at(pos)` → `_fire_dir(dir)` (Multishot centred on the shot direction); new read-only `enemy_on_screen()`,
  `column_target()`, `RELEASE_OFFSET`. `nearest_target()` unchanged (helper only).
- `godot/game/arrow.gd`: Pierce — first enemy `hit()`, later ones `pierce_hit()` (19.2); Homing — the mark for a mark
  shot, otherwise / afterwards the nearest live enemy ahead (smaller y), re-chosen when it dies or falls behind (Q4).
- `godot/game/scarecrow.gd`: `pierce_hit()`; `conduct_hit(factor := 1.0)`; `_chain()` multiplies by `CHAIN_DECAY`
  per jump (Q6); `burn_dps()` = `mods.burn_dps()`; freeze state, signals and countdown moved here from
  `water_slime.gd` (`freeze_time_left`, `freeze_immune_left`, `frozen_started`, `thawed`, `_tick_freeze()`); frozen
  → speed cap 0 and gate damage 0 for any enemy; `_chill_or_freeze()` (Frost Lv 3, 19.5, Q8); base
  `freeze_duration()` 1.5 s and `freeze_immunity_time()` 3 s.
- `godot/game/water_slime.gd` (rewritten without the moved state; own durations and ice rule kept),
  `godot/game/iron.gd`, `godot/game/shield_scarecrow.gd` (ice via `_chill_or_freeze()`; shield `pierce_hit()` chips,
  Q5), `godot/game/straw_giant.gd` (`burn_dps()` = `mods.burn_dps()` x 3).
- `godot/game/run_mods.gd`: `burn_duration()` always 4 s; new `burn_dps()`, `frost_freezes()`.
- `godot/game/tuning.gd`: Revision 19.2-19.8 card values and texts; `FROST_FREEZE_DURATION` 1.5,
  `FROST_FREEZE_IMMUNITY` 3.0, `CHAIN_DECAY` 0.7.
- `godot/tests/encounter_bot.gd`: `shot_for()` (element for `aim_target()`, else `column_target()`, else the move
  target, Q17); `_mark()` (Revision 19.14: real left click on the move target when it changes, right click when none).
- `godot/tests/test_encounter_bots.gd`: one FIXTURE line describing the marking.
- Test rewrites (below), new suite `godot/tests/test_straight_shots.gd` (9 checks), `scripts/run-all.sh` entry
  (`test_straight_shots` at 30/60/144, 300 s).

### Changed specs (old → new; first failures in `evidence/a10-run8d/first-failures/phase-a-first-failures.txt`)

| Test | Old | New |
|---|---|---|
| `test_rules` | enemy at (40, 560), outside the cone: 0 shots | enemy at (40, −100), above the screen: 0 shots; + new: at (40, 560) every arrow is (0, −900) (23 → 24 checks) |
| `test_wall_targeting` ×6 | `nearest_target() == s` iff within 60 px | `s` marked by a left click; `aim_target() == s` iff within 60 px |
| `test_wall_targeting` | auto-fired arrow hits the enemy at +60 | same, with that enemy marked |
| `test_archer_state_machine` | first-draw rule "first tick a target is in the cone" | "first tick an enemy is on screen, or the tick after a cancel" |
| ″ (cancel) | target unmarked, cancelled when it leaves the cone; "no new draw while it is outside the cone" | target marked at the setup (a mark draw); "no draw on the cancel tick, no mark draw while outside, the next draw is straight" |
| ″ (walk) | "no arrow is fired" | straight arrows are fired and none hits it (HP 40) |
| ″ (restart) | loss placed by spawning a target; "no arrow yet / no late arrow" over the whole scenario | N wall scarecrows added at the first draw so the loss falls 8-10 ticks into the next draw (printed: 6 added, LOST f 68 in the draw from f 59); arrows counted since that draw / after the loss. 107 → 114 checks: the per-shot checks run once per shot, and the cancel scenario now has more shots |
| `test_archer_edges` cone | unmarked; next draw "locks the walker" | wall scarecrow marked in baseline and scenario; the next draw is straight (`aim_kind` "up", no lock) |
| ″ gameend ×12 | first new-run draw `lock == walker2` | `aim_kind == up` on the same tick |
| ″ death scan | 12 of 12 boundaries reachable | 9 of 12; ACTIVE−1, ACTIVE+0, RECOVERY−1 use the nearest reachable run (the test's own fallback, listed under NOT AT THE EXACT TICK). A 2.5 px scan from 430 to −20 found the same 9; scan left at 5 px / −220. 325 → 321 checks (the fallback runs land in branches with fewer checks) |
| `test_pins_a7` (b) | B_near (600, 350), B_far (690, 250), "nearest first" | both at x 640; the first shot takes the lower one; pins unchanged (19, gaps 36 ×7) |
| ″ (c) | C1 at (640, 450) leaves/re-enters the cone; pins 19 / 26 / 55 / 62 / 18 | C1 enters from (640, −30): no shot while above the screen; entry 40, first shot 58, delay 18, second 94; the first arrow (from x 794) misses |
| ″ (e) | "never enters the cone, no shot" | straight shots, none aimed at it, HP 40 |
| ″ (f) | LOST at f 103 | f 107 (the new (c) target never reaches the wall, so (f) starts with gate 97.5, not 93.67) |
| ″ globals | "no shot without a target in the cone", "every shot takes the nearest" | "no shot while no enemy is on screen", "every shot is (0, −900)" |
| `test_impact_burst_state` | N at (680, 530); "exactly one arrow fired", "outside the fire cone"; R at dx −40/−50/−60 | N at (640, 530), placed 4 ticks after the first release; "exactly one hit", "outside the archer's column"; three R at dx 0 |
| `test_burning_embers_state` sc2/sc7/sc8/sc9/sc10, labels | arrow counts; `nearest_target()` labels; T at +40 | the archer stops under S2 for its hit; counts are hits; labels are the test's own column rule; T at dx 0 |
| `test_burning_tint` (6 failing + 3 count checks) | steer through the cone; count arrows | target marked, D held until the target is within 45° of straight up (dx ≤ dy), wait for one aimed arrow, right-click, A back; count hits |
| `test_target_lock` L3 | name: "shoots the nearest" | "shoots straight up: A, straight above, is hit" |
| ″ L4, L8 | `aim_target() == nearest_target()` | `aim_target()` null; every arrow (0, −1) |
| `test_pins_a9` (f) | 18 events from 30 s, tick 5401, WON, gate 100, 36 kills | first 17 events (unchanged), tick 5314, LOST, gate 0, 31 kills (chase bot + straight shots) |
| `test_card_effects` B1 | burns 8/12/16 s | burns 4 s at 6/8/10 per s (12/16/20 in 2 s) |
| ″ L ×3 | 20 per jump, 2/3/5 jumps within 160/220/280 | 20 × 0.7^k, 2/3/4 jumps within 160/200/240 (layouts 160 / 200 / 240 px apart) |
| ″ L (three single checks, HV + chain) | 20, 20, 20, 8 | 14, 14, 14, 5.6 |
| ″ S | "the straw has died of two shocks" (20 each) | 8 left after two shocks of 16, dies of the third |
| ″ BR | chain 20 × (1 + b) | 20 × 0.7 × (1 + b) |
| ″ A3 (name) | "homes on the live enemy nearest to it (Revision 14.6)" | "picks the nearest live enemy ahead (Revision 19.1)" |
| `test_bosses` B7 | Colossus chain 40 / 80 | 28 / 56 |

New checks: `test_card_effects` +16 (A2 centre on up ×3 and on a mark ×1; A3 an enemy behind is dropped; P1-P4
Pierce element on the first enemy only; B1 Giant 3 × Blaze; F3 ×6 Frost Lv 3: freeze 1.5 s / boss only chilled /
display, no refresh, no gate damage, 3 s immunity, velocity 0 at once, Brittle frozen bonus) → 117; `test_cards` C10
(every card line names its level's value) → 47; `test_straight_shots` S1-S8 (9 checks). The first C10 run failed on
the test's own formatting (`String.num(2.0)` is "2.0" in Godot 4.7.2); the helper was fixed, the card text was right.

### Commands and real results

```
./scripts/run-one.sh test_encounter_bots.gd 60 600     # before 19.14: 21/1 (stop); after: 22 passed, 0 failed
./scripts/run-one.sh <each suite>.gd 60 ...            # first failures, then the rewrites, until each passed
./scripts/run-all.sh evidence/a10-run8d/summary-a.txt  # 90 rows, not as expected: 0, every errlines=0
```
`summary-a.txt` against the baseline: `test_rules` 23→24, `test_archer_state_machine` 107→114, `test_archer_edges`
325→321, `test_card_effects` 101→117, `test_cards` 46→47, three new `test_straight_shots` rows (9 each).

### Log lines that changed (logs/, against the committed run-8c/Rev 18 logs)

- Every rewritten suite's log: the rewritten checks, new checks and their FIXTURE/INFO/MEASURED lines; per-tick lines
  of the A7 suites (`lock=` empty for straight draws, more shots).
- `test_encounter_bots_*`: every RUN line, the totals, the new FIXTURE line, wall clock.
- `test_steering_game_60fps`: runs A/B/D now LOST at tick 5314 (31 kills), C at 5007; R9 17 events; R10 run C 5 packs
  measured, 1 skipped; R11 state LOST. Every check still passes (they compare runs with each other).
- `test_modes_*`: only the information-only chase-bot INFO line (survival times change with straight shots).
- `test_front_door_*`: T4 "INFO before quitting ... elapsed 2.200 s" (was 1.300: the first arrow comes later); at 144
  the T6 Endless loss time 1.7000 → 1.6833 s in four INFO/PASS lines (the check is that file and store agree).
- `test_presentation_*`: the card fixture's longest line is now Frost Lv 3's text (451 px in the 240 px box; the FIT
  lines are "not judged", as before).
- `test_bosses_*`: B8 INFO boss HP, B6 INFO offer (card_rng unseeded there), B7 chain and Storm lines (High Voltage
  Lv 3 is now x2).
- `test_cards_*`: C10, the Frost Nova A11Y line (its text now says 90 px), RESULT.

### Other ERROR lines

None in `summary-a.txt` (errlines=0 on every row). The first-failure run of `test_burning_embers_state` had two SCRIPT
ERROR lines from the old test touching a dead S1; the rewritten test has none.

## Phase B — item 9 and items 10/12

### Files changed

- `godot/game/tuning.gd`: `MOTHER_FREEZE` 0.8 (replaces `MOTHER_FREEZE_SCALE`), `MOTHER_IMMUNITY` 5.0; the skill
  numbers of Revision 19.9 (`GIANT_STOMP_*`, `HASTE_FACTOR` 1.5, `HASTE_TIME` 3, `GIANT_ENRAGE_*`,
  `COLOSSUS_BULWARK_*`, `COLOSSUS_CHARGE_*`, `MOTHER_LEAP_*`, `MOTHER_SPLIT_*`); `ENDLESS_HP_GROWTH_START` 120,
  `ENDLESS_HP_GROWTH_PER_MIN` 1.25, `endless_hp_factor(t)` = 1.25^(max(0, t − 120) / 60) (item 12); `ENDLESS_COUNT_START`
  270.
- `godot/game/scarecrow.gd`: Hasted (`haste_time_left`, public `haste(t)`, `is_hasted()`, countdown), `top_speed()`
  (base × 1.5 while hasted), `speed_cap()` from `top_speed()`; `max_hp()` × `hp_scale` (also `iron.gd`,
  `water_slime.gd`; the shield uses the straw value; shield durability is not scaled, Q14).
- `godot/game/crowd_steering.gd`: truncation and brake zone use `max(top_speed(), |velocity|)` (exactly `base_speed()`
  for every enemy not slowing from a haste), so a haste's end slows through the force limit (Revision 1.3). The first
  version used `top_speed()` alone: B9 measured a 22.5 px/s drop in one tick when the haste ended, and was fixed.
- `godot/game/straw_giant.gd`: Stomp (`stomp_left`, `stomp_windup_left`, `skill_state()`, signal `stomped`), Enrage
  (`enraged`, `is_enraged()`, latched in `_check_death()` strictly below 50 %, speed × 2); both paused while burning.
- `godot/game/iron_colossus.gd`: Bulwark (`is_bulwark_up()`, `damage_taken_factor()` × 0.25) and Charge (wind-up,
  then 80 px over 0.4 s in its own script, wall-capped); cooldowns and the wind-up pause while chilled.
- `godot/game/slime_mother.gd`: freeze 0.8 s at every Frost level, immunity 5 s; Leap (150 px over 0.25 s, away from
  `archer` x, clamped to [140, 1140]; paused while frozen; signal `leaped`); Split once at ≤ 50 % while alive
  (`split_done`, signal `split_requested`).
- `godot/game/main.gd`: `_spawn()` multiplies `hp_scale` by `endless_hp_factor(elapsed)` in Endless; hands the
  Mother `archer` and connects `split_requested` → `_on_split_requested()` (two slimes at x ∓ 70 via
  `summon_position()`, `summoned` true).
- `godot/game/boss_skill_cue.gd` (new) + a `SkillCue` node in `straw_giant.tscn`, `iron_colossus.tscn`,
  `slime_mother.tscn`: presentation only (stomp ring, red enrage tint, charge glow and streaks, bulwark arc, leap
  streaks and splash); `cue_state()` for tests.
- `godot/game/status_view.gd`: `display_state()` gains `"hasted"`; three streaks drawn.
- Tests: `test_bosses` (rewrites + B9-B14), `test_modes` (rewrites + factor check).

### Changed specs (old → new; first failures in `evidence/a10-run8d/first-failures/phase-b-first-failures.txt`)

| Test | Old | New |
|---|---|---|
| `test_bosses` B1 | bosses at 150 / 300 s enter with base / base × 1.6 | base × `endless_hp_factor(150)` (× 1.1180) / base × 1.6 × `endless_hp_factor(300)` (× 1.9531) |
| ″ B2 | Mother frozen 1.5 s | 0.8 s |
| ″ B3 | freeze 1.5 s, no gate damage read 9.0-10.4 s; immunity 4 s; summon at 13.5 s | freeze 0.8 s, window 9.0-9.75 s; immunity 5 s; summon at 12.8 s (its 8 s Leap moved it to x 790 first, printed) |
| ″ B7 | Frost Nova freezes the Mother 1.5 s; Frost Lv 1 → 2 s, immunity 4 s | 0.8 s; Frost Lv 1 → still 0.8 s, immunity 5 s |
| `test_modes` | `endless_spawn_count` 1 at 329.98, 2 at 330 / 449.98, 3 at 450, 4 at 570 | 1 at 269.98, 2 at 270 / 389.98, 3 at 390, 4 at 510 |
| ″ | "every enemy entered with its full max_hp(), also after 210 s (no HP growth)" | every enemy, bosses and summons included, enters with hp == max_hp() == base × factor (× 1.6^(n−1) for the n-th boss); factors above 1 seen (579 enemies, largest 3.5624) |

New checks: `test_modes` +1 (`endless_hp_factor` at 0, 120, 150, 180, 360 s) → 30; `test_bosses` +11 → 52: B9 Stomp
timing and targets, haste 67.5 through the force limit for 3 s and back, paused while burning (14 s); B10 Enrage (not
at exactly 50 %, below it, speed 30, cue); B11 Bulwark (12 s, 3 s, 10.25 / 41) and paused while chilled (15 s); B12
Charge (wind-up 15 s, 1 s, 80.000 px beyond the walk in 24 ticks, the one at the wall stays at 530); B13 Leap (8 s,
400 → 250, 1000 → 1140, cues) and paused while frozen (8.8 s); B14 Split (once at 50 %, x ∓ 70, never again; none on a
lethal hit; also while frozen).

### Commands and real results

```
./scripts/run-one.sh test_bosses.gd 60 600     # first: 34/7 (changed specs); then parse error (a duplicate variable
                                               # name in the new B14); then 51/1 (B9 haste-end snap, fixed in
                                               # crowd_steering.gd); then 52 passed, 0 failed
./scripts/run-one.sh test_modes.gd 60 600      # first: 28/1; after the rewrite 30 passed, 0 failed
./scripts/import.sh evidence/a10-run8d/import.log   # no ERROR / WARNING lines
./scripts/run-all.sh evidence/a10-run8d/summary.txt # 90 rows, not as expected: 0, every errlines=0
```
`summary.txt` against `summary-a.txt`: only `test_modes` 29→30 and `test_bosses` 41→52 (each at 30/60/144).

### Log lines that changed in Phase B (against the Phase A run)

- `test_bosses_*`: the rewritten B1/B2/B3/B7 lines, the new B9-B14 PASS and INFO lines, B3's new INFO line (the
  Mother at x 790 after her 8 s Leap), B1's expected-HP INFO line, RESULT.
- `test_modes_*`: the spawn-count and HP checks, the new factor check, the Endless count INFO line (more 3-member
  events now that count 2 starts at 270 s) and the HP-growth INFO line. That fixture leaves `boss_rng` unseeded, so
  its boss kinds (and whether a Slime Mother survives a 1000 hit long enough to split: "summoned" 0 or 2, 577 or 579
  enemies checked) differ between runs; the checks hold either way. The information-only chase-bot line is as in
  Phase A.
- No other log changed in Phase B: in particular the A9 steering suites (`test_pins_a9`, `test_steering_rules`,
  `test_steering_scenarios`, `test_enemy_steering`, `test_chill_steering`) are byte-identical to Phase A, so the
  steering change (`max(top_speed(), |velocity|)`) changed nothing for an enemy that is not hasted.

### New .uid files (commit them with their scripts)

- `godot/game/boss_skill_cue.gd.uid`, `godot/tests/test_straight_shots.gd.uid` (new scripts of this run).
- `godot/tools/capture_run8c.gd.uid`: created by this run's import for a Revision 18 tool script that had none.

## What the next run may rely on

- `./scripts/run-all.sh` → 90 rows, `not as expected: 0` (`evidence/a10-run8d/summary.txt`).
- Both encounter claims hold on every seed at 30/60/144 with the marking bots (Revision 19.14).
- Without cards, without a mark and outside Endless, every enemy rule is the run-8c one except the aim (Revision 19.1)
  and the Mother's freeze; in Endless every number up to 120 s is unchanged, the spawn count changes from 270 s.
- Item 12's strong bot policy and the tuning of item 10/12 are not done (Claude's next step, `tools/balance_endless.gd`).

## Not verified / open

- How straight shots, Pierce, Frost Lv 3 and the boss skills feel to a person; nothing here was looked at on screen
  (headless draws nothing): the SkillCue shapes, the red enrage tint and the haste streaks are drawn but unseen.
- The boss skills were checked one boss at a time at the wall or walking alone; skills with many enemies around
  (a Stomp over a big wave, a Leap into a crowd, a Charge through other enemies) were not measured.
- The Slime Mother's Leap writes her x directly; while it runs, CrowdSteering keeps steering her velocity as usual.
- The real save folder is outside this session's allowed folders; `test_save_game`'s own before/after check of it
  passed at 30, 60 and 144.
- `audit/audit_enemies_in_play.gd` (Rui's audit, not in run-all) reads `locked_target` at each release; with straight
  shots it is null, so its "shots on frozen slimes" figure will read 0. Not changed (outside agent runs).
- `tools/balance_endless.gd` was not run (Claude's tuning step after this run); it still prints `locked_target`.
