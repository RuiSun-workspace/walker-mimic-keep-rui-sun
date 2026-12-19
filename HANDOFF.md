# HANDOFF — A10 run 8 (level-up cards with levels, Revision 14 incl. item 7), 2026-12-18

Written by Claude (Opus 5.5), the run-8 build session (`sessions/a10/session-8-build.jsonl`). Previous
handoff (Revision 12, interactive): `git show dd8df01:HANDOFF.md`.

**Task:** CHANGE-BRIEF.md Revision 14 (items 1-7) with Revision 13.1's thresholds: 15 cards with levels
(14 + Storm), a seeded card RNG separate from the spawn RNG, drawn icons, the HUD's "Next card in N",
replacing the run-6 stand-ins of Revision 7.3. Item 7 (Overload: a standing shield in the burst is blown
off and its body takes 0; iron takes 50 %) is applied and tested. **Not in this run:** teaching levels
(deferred, Revision 14), enemy rules and numbers without cards, encounters, the Endless spawn ramp, save
format, sound, export, art.

## Result in one line

**Clean.** Baseline before any edit: `./scripts/run-all.sh evidence/a10-run8/baseline-summary.txt` → 78
rows, `not as expected: 0`, byte-identical to `evidence/a10-look/summary.txt`. After the change:
`./scripts/run-all.sh evidence/a10-run8/summary.txt` → **81 rows, `not as expected: 0`, every row
`errlines=0`**; no log has `SCRIPT ERROR`, `SHADER ERROR`, `Failed loading resource` or any `ERROR:` line.
Imports `evidence/a10-run8/import-1.log`, `import-2.log`: no error line.

## Files changed

Game:
- `godot/game/tuning.gd`: every `CARD_STANDIN_*` constant removed; `CARD_THRESHOLDS`, `CARD_GAP_STEP`,
  `card_threshold(i)`, one `CARDS` table (name, max, requires, values per level, `range` where needed,
  text per level), `HV_SHOCK`, `WILDFIRE_CHECK`, `HOMING_TURN_DEG`, `MULTISHOT_GAP`, `MULTISHOT_FAN_DEG`,
  `OVERLOAD_IRON_FACTOR`.
- `godot/game/run_mods.gd` (new, `class_name RunMods`): the run's card levels and one getter per rule; at
  level 0 each getter returns the Tuning constant itself (or exactly 1.0 / 0).
- `godot/game/main.gd`: owns `mods` (only writer of `mods.levels`), `card_rng` (randomized once, never
  reseeded by `reset()`), `offers_made`, `storm_left`; `available_cards()` (below max, requirement met),
  static `draw_cards()` (partial Fisher-Yates), `take_card()` raises a level, `card_level()`,
  `card_levels`; Repairer and Storm in `_tick_cards()`; hands `mods` to the archer and every enemy;
  `reset()` clears it all. New signal `storm_discharged` (presentation).
- `godot/game/scarecrow.gd`: `mods`; Melt via `mods.melt_damage()`; Overload (`_overload()`,
  `overload_hit()`), Chain Lightning (`_chain()`, `conduct_hit()`), Wildfire (`_tick_wildfire()`,
  `spread_left`), High Voltage shock in `conduction_bonus()`, durations from `mods`
  (`burn_duration()`, `chill_duration()`, `freeze_duration()` for the displays); signals `chained`,
  `overloaded` (presentation).
- `godot/game/shield_scarecrow.gd`: a standing shield blocks the shock and cannot catch Wildfire;
  `overload_hit()` blows a standing shield off (`_shield_falls()`, now shared with the 5 s burn).
- `godot/game/iron.gd`, `water_slime.gd`: conduction × `mods.conduction_factor()`; iron's Overload factor
  0.5; neither catches Wildfire; the slime's freeze uses `mods.freeze_duration()`.
- `godot/game/arrow.gd`: `damage`, `pierce` (distinct enemies, one per tick), Homing (`set_homing()`, 270°/s,
  re-targets the live enemy nearest the dead target, stops after the first hit), `hit_count()`.
- `godot/game/archer.gd`: `mods`; Quick Shot interval; Multishot (`_release()` per arrow); **a Quick Shot
  fix, see "Measured differences" 1**.
- `godot/game/run_menus.gd`: card name "Name  Lv n", the level's line, accessibility names
  "Name, level n: line"; static `card_title()`, `card_text()`.
- `godot/game/hud.gd`: Endless with cards appends "     Next card in N" (only when `cards_enabled()`).
- `godot/game/card_fx_view.gd` (new) + `godot/game/main.tscn` (`World/CardFx`, before `SteeringDebug`,
  which stays last): the Repairer worker at x 700 on the wall walk, the Storm screen flash.
- Displays divide by the run's duration (Revision 14.4): `burning_tint.gd`,
  `effects/burning_embers_driver.gd`, `status_view.gd`.
- `godot/effects/hit_fx.gd` (`Kind.OVERLOAD`, appended: FIZZLE 0 and STEAM 1 unchanged),
  `hit_fx_spawner.gd` (Overload burst in `World/HitFx`), `element_hit_spawner.gd` (Chain/Storm hits show
  the conducting lightning effect in `World/Effects`).
- `godot/front/card_icon.gd`: 15 drawn icons, `DRAWN` list; stand-in icons removed.
- `godot/assets/sprites/ATTRIBUTION.md`: the run-8 icon table.
- `godot/tools/capture_run7.gd`: `CARD_STANDIN_EVERY` → `Tuning.card_threshold(0)` (would not parse otherwise).

Tests and scripts:
- `godot/tests/test_cards.gd`: **rewritten to the new spec** (see below).
- `godot/tests/test_card_effects.gd` (new): every card at every level, item 7, no card = today.
- `godot/tests/test_presentation.gd`: P8's card fixture now uses the widest real name and longest real
  line from `Tuning.CARDS` (was the run-6 "Thick gate II" / "Stand-in: ..." text); one new Endless status
  line with "Next card in 99" is fit-checked. No check removed.
- `godot/tests/cost_cards.gd` (new, measurement only).
- `scripts/run-all.sh`: `test_card_effects` at 30/60/144 (timeout 600).
- New `.uid` files (commit them): `game/run_mods.gd.uid`, `game/card_fx_view.gd.uid`,
  `tests/test_card_effects.gd.uid`, `tests/cost_cards.gd.uid`.

## Run-6 card checks replaced by Revision 14 (changed spec, not loosened)

In `test_cards.gd`: the stand-in pool order `[mend, breather, thick_gate]`; the "(stand-in)" names; Mend
+20 and Mend II +40 after Mend; Breather +5 s; Thick gate 0.75 with a 3.75/s gate check; "an offer every 10
kills" (`next_card_kills == 20`); `cards_taken.size() == 4` at the end. Now: the seeded draw of the
available cards; "Name  Lv 1" and level 1's line; next card at 25; Thick Gate 0.85/0.75/0.65 with the
gate-loss check moved to `test_card_effects` G1 (all three levels); levels up to each maximum (41 takes).
Kept unchanged: the 0.5 s guard (Space x5, D, Enter, P, Esc), Space takes a card without switching the
element, A/D and Left/Right move and wrap, the run frozen while open, P/Esc ignored there, two cards shown
and the row wraps, one card shown, no offer when none is left, Restart clears the card state, no cards in
either encounter. Added: thresholds (typed from the brief), `draw_cards` determinism, Storm's requirement,
`rng.state` unchanged across every offer and take, the Endless spawn list identical with no cards and two
card seeds, every card has an icon. Counts: 23 → 36.

## Commands and real results

```
./scripts/run-all.sh evidence/a10-run8/baseline-summary.txt   # before any edit: 78 rows, not as expected: 0
./scripts/import.sh evidence/a10-run8/import-1.log            # clean
./scripts/run-one.sh test_card_effects.gd 30 600              # 78 passed, 0 failed (also 60, 144)
./scripts/run-one.sh test_cards.gd 30 600                     # 36 passed, 0 failed (also 60, 144)
./scripts/run-one.sh test_presentation.gd 60 300              # 30 passed, 0 failed
./scripts/run-all.sh evidence/a10-run8/summary.txt            # 81 rows, not as expected: 0
./scripts/import.sh evidence/a10-run8/import-2.log            # clean; created the two new tests' .uid
./scripts/run-one.sh cost_cards.gd 60 300                     # measurement, below
```

Cost (`logs/godot_cost_cards_60fps.log`, headless, 40 enemies topped up every frame, archer shooting,
Space every 2 s, 600 measured frames):

```
case  frame us: mean   median      p95      max | TIME_PHYSICS ms mean | peak arrows effects hitfx enemies | kills
none          1649.9   1653.0   1891.0    11292 |              69.3473 |           1       4     1      40 | 1
max           3059.6   2817.0   4556.0    10809 |               7.0869 |          15     649     6      40 | 4575
compare none -> max: frame mean +1409.6 us (x1.85), p95 +2665.0 us; budget at 60 fps is 16667 us per frame
```
Every card at max costs about 1.4 ms more CPU per frame on average (p95 4.6 ms, well inside 16.7 ms). The
peak of **649 nodes in World/Effects** (Storm puts a lightning effect on every on-screen enemy, plus
detached burning-ember tails) is not priced here: headless draws nothing, so GPU cost is a human check.
`TIME_PHYSICS_PROCESS` reads 69 ms for "none" and 7 ms for "max", which cannot be the cost (cost_effects.gd
already noted this monitor does not separate cases); use the frame times. "max" kills include the 4510
fodder kills used to take the 41 levels.

## Log diffs (`git diff --stat -- logs/`), every line explained

- `test_cards` ×3: rewritten suite (above).
- `test_presentation` ×3: the new card fixture (INFO line and the six Card FIT lines: Name 204 px of 240,
  Text 432 px autowrapped, not judged) and one new Status FIT line (787 of 884 px).
- `test_encounter_bots` ×3: `INFO wall clock` only.
- `test_save_game` ×3: the warning backtrace line `use_save_file (res://game/main.gd:102)` → `:115`; lines
  were added above it in main.gd. Same warning, same test.
- `test_scarecrow_walk_readback` @60: a printed `Sprite2D` instance id (object ids shift with the extra
  `CardFx` node and `RunMods` objects), as in A9 step D.
- New: `test_card_effects` ×3, `cost_cards` @60.

## Measured differences and choices Rui should see

1. **Quick Shot Lv 2 and Lv 3 had no effect at first** (measured: 32 ticks at every level). The A7 `shoot`
   clip lasts 0.5 s and the archer only starts a draw from idle, so ~0.53 s was the floor. Fix in
   `archer.gd`: one tick before the next draw is due, a clip still in its follow-through is returned to
   idle with `_playback.start(&"idle")` (the same call `cancel_shot()` uses). At 0.6 s the clip has always
   ended by then, so without the card nothing changes (all A7 suites identical). Result: release every
   36 / 32 / 28 / 23 ticks = 0.600 / 0.533 / 0.467 / 0.383 s for none / Lv 1 / Lv 2 / Lv 3 (whole ticks,
   rounded up; 0.45 s lands on 28 because 0.45 − 9/60 is a hair above 0.3 in floats). The follow-through
   is cut short at Lv 2-3: a look to check in play.
2. **"15 cards plus Storm" (Revision 14.5):** item 3 lists 12 cards plus Storm, item 5 adds 2, so the pool
   built is 14 + Storm = 15 entries, 41 levels in all. Nothing was invented to reach 16.
3. Chain Lightning's range for the 2nd and 3rd jump is measured from the enemy struck last (Revision 14.4
   says "from the struck enemy's centre").
4. Overload on a **burning standing shield** that is itself struck: item 7 blows that shield off, so item
   5's "a burning shield keeps burning" cannot be seen; tested as "it bursts and its shield falls, body 0".
5. Homing stops steering after the arrow's first hit (with Pierce it then flies straight).
6. Chain and Storm hits show the conducting lightning effect but no Assignment 6 straw burst (they are not
   arrow hits; `hit_taken` is not emitted).
7. Storm's look is a 0.15 s pale full-screen flash plus a lightning effect on each enemy; Overload's is an
   orange ring opening to its radius; the Repairer is a small worker swinging a hammer at x 700. Drawn in
   code, not seen by anyone yet.

## What the next run may rely on

- Without cards every rule and value is today's: `RunMods` at level 0 returns the Tuning constants; all 78
  earlier rows pass with their earlier counts.
- `Game.draw_cards()`, `Tuning.card_threshold()`, `Game.card_level()`, `game.card_levels`,
  `game.available_cards()`, `RunMenus.card_title()/card_text()` are public and tested.
- The card draw never touches `rng` (tested: `rng.state` and a 60 s Endless spawn list).

## Unverified

- Nobody has seen or played the cards, icons, Overload burst, Storm flash or Repairer worker (headless
  draws nothing). No window capture was made in this run.
- GPU/draw cost with every card at max (649 effect nodes at peak).
- The outside-Godot snapshot of the real user:// folder after the run: `evidence/a10-run8/real-save-folder-before.txt`
  exists, but this session was not allowed to run the hashing pipeline for the "after" file. Inside
  Godot, `test_save_game` and `test_front_door` asserted the real folder unchanged at 30/60/144 (passed).
- `godot/shaders/`, `scripts/run-test.sh` and `teach/` unchanged (`git diff --stat HEAD` prints nothing for
  them); `scripts/check-session.sh` itself was not run (it needs the session file).
