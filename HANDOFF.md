# HANDOFF — A10 run 6 (Front door and card screen), 2026-12-17

Written by the run-6 build session (Claude, Opus 5.5).
- **Task:** CHANGE-BRIEF.md §12 run 6, the menus of §2.7, the enemy card of §2.5 and the card flow of
  §2.6, built to Revision 7 (Rui's answers to the run-6 plan).
- **Plan:** `sessions/a10/session-6-plan.*`.
- **Not in this run:** the real card pool and thresholds (stand-ins only), Level 1/2 content, the HUD
  disk/ring/bar, the font, sound, the export preset.
- Nothing was committed. Run 5's handoff: `git show HEAD:HANDOFF.md`.

Godot was started only through `./scripts/run-all.sh`, `./scripts/run-one.sh` and `./scripts/import.sh`.

## Result in one line

**Clean: 75 rows (69 earlier + 6 new), `not as expected: 0`, every row `errlines=0`** (`evidence/a10-run6/summary.txt`),
after the Revision 8 fix (section "Revision 8" below).

The first full run of this session was **not clean** (`not as expected: 2`, kept as
`evidence/a10-run6/summary-failing.txt` plus the two failing logs
`evidence/a10-run6/godot_test_front_door_{30,60}fps-failing.log`). `test_front_door` failed "the save
file reloads the Endless best exactly (Revision 6.1)" at 30 and at 60: a defect in run 5's save file that
the new test exposed. I stopped and reported instead of loosening the check. Rui chose option 1, recorded
as CHANGE-BRIEF.md Revision 8.

## Revision 8: the failure, the decision, the fix

**Failure.**
- **What failed:** the Endless best in memory was `game.elapsed` (for example `1.71666666666666550`).
  The file text held its exact full-precision decimal, `1.7166666666666655`.
- **Why:** Godot 4.7.2's JSON parser reads that text back as the neighbouring double,
  `1.71666666666666570`.
- **Rates:** at 30 the same happened with `1.7499999999999987`. The 144 value, `1.6999999999999988`,
  happens to round-trip.
- **Why run 5 missed it:** its values (`61.28333333333333`, `23.1333333333333`) happen to round-trip.

**Decision (Rui, Revision 8.1).** After every successful write, the store keeps the values as the file
reads them back.

**Fix.** `godot/game/save_store.gd`, `_write()`: after `_write_tmp_then_rename()` succeeds, the new
`_adopt_written()` runs.
- It re-reads `save.json` from disk, parses it and runs the same `_validate_v1()` as `load_file()`.
- If that passes, the parsed values become `_data`.
- If the file cannot be read back or fails the check (not expected), memory stays as it was.
- Unchanged: version-first reading, whole-file validation, tmp then rename, every §7 case.

**Measured consequence (for Rui):**
- The file holds the exact decimal of a recorded value **right after that record's write**.
- At the store's next write (any field, for example the volume), the value is written again from memory,
  which now holds the read-back double. The text moves one step, for example `…655` → `…657`. From then
  on it is stable: `…657` reads back as itself.
- Memory and the file are equal at every moment, and that is what the tests check.
- A possible consequence, not seen here: if a text ever reads back *lower* than the measured value, an
  equal-time Endless run would count as a new record once. Both measured cases read back higher.

**Tests changed:**
- **`test_save_file` F11** (new, 6 checks, total 38 → 44). Two values, built as sums of 103 and 105 steps
  of 1/60 s, which is how the game builds `elapsed`. For each:
  - a regression pin that the value does not round-trip through Godot's JSON (and that its text is the
    measured `1.7166666666666655` / `1.7499999999999987`);
  - right after each record the file text is exactly `JSON.stringify(value, "", false, true)`, for
    `best_time` and for `best_gate_hp`;
  - the store equals the reloaded file, exactly.
- **Why the values are built as sums:** a GDScript literal cannot be used. My first F11 run wrote
  `1.7166666666666655` as a literal, and the script parser turned it into `…657` too, so the two pin
  checks failed. Also, my first version read the file only after both records, so it saw the moved
  `best_time` text. Both corrected; each text is now read right after its own write.
- **`test_save_game` G3:** "the saved time is `game.elapsed` at `state_changed(LOST)`" now reads: the
  file holds `JSON.stringify(game.elapsed, "", false, true)`, and the store equals the reloaded file. Both
  numbers are printed. Count unchanged (12).
- **`test_front_door` T6.** Rui's note assumed T6 already checked memory == reload; it compared with
  `game.elapsed`. Three checks (count unchanged, 58) are restated the same way as G3:
  - "the Endless loss saved its time": the file holds its full-precision decimal, the store equals the
    reloaded file;
  - "the title shows the session's best": the label is the clock of the store's best, and that equals
    the clock of the best run;
  - "the store equals the reloaded file exactly, and the file holds a run's full-precision decimal".

  No expected value was loosened beyond what Revision 8.1 and 8.2 restate.

## Start-of-run check

- `./scripts/run-all.sh <scratchpad>/pre-summary.txt` ran to the end **before any edit**: 69 rows,
  `not as expected: 0`; `diff` against `evidence/a10-run5/summary.txt` printed nothing.
- Tracked logs changed by that run:
  - `test_encounter_bots`: the `INFO wall clock` line.
  - `test_save_game` ×3: the line `INFO user:// save files before:`. It now shows a `user://save.json` in
    the **scratch** folder (`../scratch-home/Godot/app_userdata/Mimic Keep/save.json`, Endless best
    36.68 s, written before this session; most likely by the gate's headless normal-launch check from
    run 5's handoff). G1 compares before with after, so it still passes. Nothing outside the scratch
    folder is involved.

## Files changed

| File | Change |
|---|---|
| new `godot/front/app.tscn`, `app.gd` | **the new `run/main_scene`**. Owns the session's one `SaveStore` (`use_save_file(path)`, created in a normal launch only, as in Main). Starts a run with: instantiate `main.tscn`, `menus_enabled = true`, `use_save_store()`, `add_child`, connect `title_requested` / `settings_requested`, `start_mode(m)`. On `title_requested` it frees Main and shows the title. Read-only: `save_store`, `game` (null at the title), `screen()` (`title` / `enemy_card` / `game` / `settings`). |
| new `godot/front/title_screen.gd` | title, records, save warning (`store.warning_text()`), Level 1/2 disabled with `FOCUS_NONE` |
| new `godot/front/enemy_card_screen.gd`, `enemy_icon.gd` | enemy card; Revision 7.2's lines word for word; icons reuse `scarecrow_walk.png` and `enemy_body.gd` |
| new `godot/front/settings_panel.gd` | master volume; **the only writer of the Master bus** (volume and mute); every step that changes the value is saved via `set_master_volume()` |
| new `godot/front/menu_util.gd` | focus chains that wrap and never leave a screen, `focus_later()` (deferred grab, only if still shown), `close()`, `name_it()` |
| new `godot/front/card_icon.gd` | stand-in card icons drawn in `_draw()` (shapes, no text) |
| new `godot/game/run_menus.tscn`, `run_menus.gd` | pause menu, end buttons, card screen; `screen()` (`pause` / `end` / `cards` / `""`), `card_guard_left` |
| `godot/game/main.gd` | additions below; existing lines unchanged except `_ready`'s store guard and one factor in `_on_attacking_gate` |
| `godot/game/hud.gd` | `set_paused()` + `paused_changed` (still the **only** writer of `get_tree().paused`); Esc/P ignored while a card offer is open; no "Paused" banner over the cards; in a title-started run the HUD notice counts only warnings made during the run |
| `godot/game/tuning.gd` | `CARD_STANDIN_*`, `CARD_OFFER_SIZE`, `CARD_INPUT_GUARD`, `CARD_STANDIN_POOL`, all marked stand-ins |
| `godot/game/enemy_body.gd` | one condition: with no Scarecrow parent (the card icon) the shield is drawn. In game, `_enemy` is never null, so nothing in play changes. |
| `godot/project.godot` | `run/main_scene="res://front/app.tscn"` only |
| new `godot/tests/test_front_door.gd` (58 checks), `test_cards.gd` (23 checks) | 30/60/144 |
| `godot/game/save_store.gd` (Revision 8) | `_adopt_written()` after each successful write; nothing else changed |
| `godot/tests/test_save_file.gd`, `test_save_game.gd` (Revision 8) | F11 added (38 → 44); G3 restated (12) |
| `scripts/run-all.sh` | 6 rows: `test_front_door` and `test_cards` at 30/60/144 (timeout 600) |
| `README.md`, `godot/assets/sprites/ATTRIBUTION.md` | title, menus, routing, tests; the stand-in card icons (no new image) |
| `.uid` files from the import (to commit) | `godot/front/*.gd.uid` (7), `godot/game/run_menus.gd.uid`, `godot/tests/test_front_door.gd.uid`, `godot/tests/test_cards.gd.uid` |
| new `evidence/a10-run6/summary.txt`, `import.log` | the import log has no `ERROR`, `WARNING` or `Failed` line |

**Additions to `main.gd`:**
- `menus_enabled` (false by default)
- the signals `title_requested`, `settings_requested(return_focus)` and `card_offered`
- `use_save_store()`, `quit_to_title()` (disables World and Main, then emits) and `request_settings()`
- `cards_enabled()` (Endless and menus on), `available_cards()`, `take_card()`
- the card state, all public and written only by Main: `card_offer`, `cards_taken`, `next_card_kills`,
  `gate_damage_factor`
- `reset()` clears the card state
- `_ready` loads `run_menus.tscn` only when `menus_enabled`, at runtime, so `main.tscn` alone never loads
  it.

**Not touched** (`git diff --stat HEAD --` printed nothing for these):
- `godot/shaders/`, `scripts/run-test.sh`, `teach/`
- `main.tscn`, `godot/previews/`
- `save_store.gd` was untouched until the Revision 8 fix.
- `scarecrow.gd`, `archer.gd`, `arrow.gd`, `crowd_steering.gd`, `steering.gd`

## How input is routed (one key press does one thing)

- **Main alone has no menus.** `main.tscn` on its own and the previews build none of the new screens
  (Revision 7.1; `test_cards` C0 checks this). So no earlier test sees a focused button.
- **Focus is set when a screen opens and stays inside it.** Every screen grabs focus on open, deferred.
  Focus neighbours are explicit and wrap, so ↑/↓ (←/→ on the card row) never leave the screen.
- **Hiding a screen drops focus.** During play nothing is focused, so Space reaches the archer
  (`element_next`).
- **Measured in this run: a focused Button does not mark Space/Enter handled.** In 4.7.2 it acts on
  `ui_accept` but lets the event go on. The first `test_front_door` run showed it: Enter on the end
  screen's Title button also reached Main's `restart` and restarted the run first.
  - First fix tried: accepting the event in the button's `gui_input` signal. That does not work, because
    Godot emits the signal *before* the control's own handling and skips that handling once the event is
    accepted.
  - Fix kept: `run_menus.gd._unhandled_input` marks `ui_accept` handled while one of its screens is open.
    It runs after the GUI pass and before HUD, the archer and Main, since it is Main's last child and
    `_unhandled_input` goes in reverse tree order.
  - R still restarts on the end screen.
- **The archer gets no input in a menu.** It is under World, so it receives nothing while the tree is
  paused (pause menu, cards, Settings over a pause) or after a run ends (World disabled).
- **Card screen:** for `CARD_INPUT_GUARD` (0.5 s) after it opens, its `_input` swallows every key. A/D
  and ←/→ are handled once in `_input`. P/Esc do nothing while an offer is open.
- **Settings:** its `_input` takes Esc and P, so they close the panel and never resume the run.

## Exact commands and real results

```bash
./scripts/run-all.sh <scratchpad>/pre-summary.txt   # before any edit: 69 rows, not as expected: 0, = run-5 summary
./scripts/import.sh evidence/a10-run6/import.log    # once; no ERROR/WARNING/Failed
./scripts/run-one.sh test_cards.gd 60 600           # 23 passed, 0 failed (first run)
./scripts/run-one.sh test_front_door.gd 60 600      # see "During the run"
./scripts/run-one.sh test_front_door.gd {30,60,144} 600 ; ./scripts/run-one.sh test_cards.gd {30,60,144} 600
./scripts/run-all.sh evidence/a10-run6/summary.txt   # first full run: not as expected 2 -> summary-failing.txt
# Revision 8 (same session; the tree was unchanged since that full run, so it is this part's start state):
cp evidence/a10-run6/summary.txt evidence/a10-run6/summary-failing.txt   # plus the two failing front_door logs
./scripts/run-one.sh test_save_file.gd 60          # 42/2 (literal parsed to ...657), 42/2 (text read too late), then 44 passed, 0 failed
./scripts/run-one.sh test_save_game.gd 60 600      # 12 passed, 0 failed
./scripts/run-all.sh evidence/a10-run6/summary.txt # not as expected 2: test_front_door T6 still compared with game.elapsed (3 checks at 30/60)
./scripts/run-one.sh test_front_door.gd {30,60,144} 600   # after T6 restated: 58 passed, 0 failed at each rate
./scripts/run-all.sh evidence/a10-run6/summary.txt # final: 75 rows, not as expected: 0
```

**Final `run-all.sh evidence/a10-run6/summary.txt`:** 75 rows, `not as expected: 0`, every row
`errlines=0`.
- The 68 earlier rows other than `test_save_file` are byte-identical to `evidence/a10-run5/summary.txt`
  (a `diff` with `test_save_file`, `test_front_door` and `test_cards` filtered out printed nothing).
- `test_save_file` is 38 → 44: Revision 8 added F11.
- New rows: `test_front_door` 58/0 at 30, 60 and 144; `test_cards` 23/0 at 30, 60 and 144.
- **Error lines:** a Grep of `logs/` for `SCRIPT ERROR|SHADER ERROR|Failed loading resource|ERROR:` found
  nothing. Expected `WARNING: Save: …` lines only (T8 and the save tests load damaged files on purpose).
- **Tracked logs changed in the final run** (`git diff --stat -- logs/` against HEAD), every line:
  - `test_encounter_bots` @30 and @144: `INFO wall clock` (64.7 → 64.8 s, 24.3 → 24.4 s). Known.
  - `test_save_file` @60:
    - 34 backtrace lines of expected warnings move one line, for example `test_save_file.gd:199` →
      `:200` and `save_store.gd:271` → `:272`. One call line was added to `_run()`, and one line to
      `_write()`.
    - `RESULT 38 passed` → 13 new F11 lines (6 PASS, 6 INFO) and `RESULT 44 passed`.
  - `test_save_game` ×3:
    - The G3 PASS line is replaced by the new INFO line (`game.elapsed … 23.13333333333330100, written as
      "best_time": 23.1333333333333; store …, reloaded file …`) and the restated PASS line.
    - Backtrace lines `main.gd:81` → `:102` (`main.gd` grew) and `test_save_game.gd:252/241` → `:260/249`
      (G3 grew).
  - **`test_save_game`'s `INFO user:// save files before:` line no longer differs from HEAD.** Earlier in
    this session it listed a scratch `save.json`; Claude has since deleted that leftover file (Revision
    8.3), so the line is back to `save.json=absent` as committed. It changed twice in this session and
    ends where it started.
  - No other tracked log changed. `test_scarecrow_walk_readback`'s printed instance id did not move.

### During the run (failures and changes to the new tests)

1. **First `test_front_door` run: a parse error.** I had written `var esc_paused := …` with an untyped
   value. Fixed to `var esc_paused: bool`.
2. **Second run: 6 failures.**
   - T6 Retry expected `elapsed == 0.0` two drawn frames after the press. Two frames hold 0–4 physics
     ticks depending on the rate, so this was my wrong expected value: the brief names no frame. It is now
     "a new run: elapsed < 0.1 s and < the first run's time".
   - The other 5 came from the Enter routing bug above, a real bug in my code: after it, the test never
     left the run. Fixed in `run_menus.gd`. After the fix those checks pass.
3. **The Revision 6.1 check.** Separated from the title check so each says one thing; neither was
   loosened. Measured:

| rate | Endless best in memory | written in save.json | reloads as | exact? |
|---|---|---|---|---|
| 30 | 1.74999999999999870 | 1.7499999999999987 | 1.74999999999999890 | no |
| 60 | 1.71666666666666550 | 1.7166666666666655 | 1.71666666666666570 | no |
| 144 | 1.69999999999999880 | 1.6999999999999988 | 1.69999999999999880 | yes |

   The written text is the correct 17-digit form of the value in memory. Godot 4.7.2's JSON parse returns
   the neighbouring double. Run 5's `test_save_file` F1 and G3 used values that happen to round-trip, so
   it passes. The times differ by rate because the fixture spawns the 12 scarecrows two drawn frames
   after Retry. No check depends on that time.

   After Revision 8 (final run): at 30 and 60, the store holds the read-back double, the same as the
   reloaded file (`1.74999999999999890`, `1.71666666666666570`). At 144 it holds `1.69999999999999880`.

### Each run-6 rule and the check that covers it

| Rule | Checks |
|---|---|
| focus on open, every screen | T1 title, T2 enemy card, T3 pause, T4 Settings, T6 end, C1 cards |
| every control has an accessibility_name | T1, T2, T6 (×2 cards), T3, T4, T6 end, C1; every control printed as `A11Y …` |
| focus order, printed as `FOCUS …` | title (Down ×5, Up ×2), enemy card, pause, Settings, end, card row (D, →, →, A, ←, ←, ↑, ↓) |
| Level 1/2 shown, disabled, skipped | T1 |
| keyboard path title → encounter → pause → resume → quit to title → endless → lose → end → retry / title | T2–T6 |
| Space confirms a menu or card and never switches the element (§10.5 #1) | T2 (Start), T3 (Resume), T6 (Retry), C1 (a card), then Space in play switches (T2, C1) |
| Enter on a menu does not also restart | T6 (Enter on Title reaches the title) |
| Esc: back on the enemy card and Settings; nothing on the title and end screen; resumes from pause | T1, T2, T4, T6, T3 |
| pause freezes the run, including statuses (§10.5 #3) | T3: elapsed, position, HP, chill time unchanged for 120 ticks; the chill runs again after resuming |
| quit to title mid-fight clears everything; an abandoned run saves nothing | T5 (Main, enemies, arrows, effects freed; group empty; no write) |
| Restart from pause saves nothing | T4 |
| volume saved on each changing step, Master bus follows, no write without a change | T4 (two writes, −0.915150 dB), T7, T8 (a loaded file's volume applied) |
| title shows records and the save warning | T1 (empty), T6 (Endless best), T8 (cleared 62 / 100, 1:23, the damaged-file warning) |
| no `draw_string` in menu/HUD scripts | T9 |
| card offer every 10 kills, game paused and frozen, three cards | C1 |
| 0.5 s guard: Space ×5, D, Enter, P, Esc inside it do nothing; Space after it takes one card | C1 |
| each card once; Mend unlocks Mend II; fewer than 3 left shows fewer; none left offers nothing | C2–C5 |
| stand-in effects exact (Mend +20, Mend II +40 capped, Thick gate 3.75/s, Breather +5 s) | C1–C4 |
| restart clears the card state; no cards in either encounter; no menus in main.tscn alone | C6, C7, C0 |
| real folder unchanged (Revision 6.9) | `test_front_door`, first and last check (91 files) |

## The decision that was open (settled)

The first full run's 2 NO rows asked how Revision 6.1 ("best gate HP is stored as the exact float")
should hold with Godot's JSON parser. The options were:
1. after each write, keep what the file reads back;
2. write numbers nudged until they parse back exactly;
3. revise 6.1 to a tolerance.

Rui chose **1** (CHANGE-BRIEF.md Revision 8). It is implemented and tested as described in "Revision 8"
above.

## What the next run may rely on

- **Save store (Revision 8):** after every successful write, `SaveStore`'s getters return what
  `save.json` reads back, so they can differ from the recorded value by one double step. Compare a run's
  value with the store through the file text (`JSON.stringify(v, "", false, true)`), never with `==`.

- **Entry points:** `front/app.tscn` is the game. App API: `use_save_file(path)` (the only store writer),
  `save_store`, `game`, `screen()`, `start_run(mode)`. Title-started runs have
  `Main.menus_enabled == true`.
- **Level 1 / Level 2 (run 7):**
  - Enable the two buttons in `title_screen.gd`: remove the `disabled` / `FOCUS_NONE` loop and add them to
    the chain.
  - Add their modes to `enemy_card_screen.gd` (`ENEMIES`, `HEADINGS`) and to `Main.save_slot()`.
- **Real cards (T1/T2):**
  - Replace `CARD_STANDIN_*` and `CARD_STANDIN_POOL` in `tuning.gd` and the `match` in `Main.take_card()`.
  - Replace the icons in `card_icon.gd`.
  - The flow, guard and tests carry over; `test_cards` C1–C5 name the stand-in effects and change with
    the pool.
- **For the audit's NOT TESTED line ("return to the title in the middle of a fight"):**
  - Instance `front/app.tscn`, start a run with `app.start_run(mode)` or the keys, and keep references
    to the enemies, arrows and `World/Effects` children.
  - Then quit: `app.game.quit_to_title()` (or P, ↓×3, Enter).
  - Check `is_instance_valid` a frame later, and `app.game == null`. T5 does this.

## Unverified / for Rui and the gate

- **How every screen looks.** Headless draws nothing: layout, the readability of the record labels, and
  the drawn icons need a human look. Launch with `godot --path godot` *after* the outside save-folder
  snapshot, because a normal launch reads and writes the real `user://save.json`.
- **The HUMAN CHECK "quit, relaunch, confirm":** play a mode to a record, quit, relaunch; the title
  should show it. Not done (no window).
- **Mouse:** not designed for and not tested. Buttons are clickable by default.
- **The real Quit button:** it calls `get_tree().quit()`. No test presses it, because it would end the
  test.
- **Audio:** the bus volume is checked by reading back `AudioServer.get_bus_volume_db(0)` under the
  headless dummy driver. There is no sound yet to hear.
- **The outside snapshot (Revision 6.9):** Claude compares `evidence/a10-run6/real-save-folder-before-build.txt`
  with a snapshot after the gate. I took no snapshot. In-test listings: 91 files, unchanged in every
  `test_front_door` and `test_save_game` run.

## Next run starts with

```bash
./scripts/run-all.sh   # expect 75 rows, "not as expected: 0", rows equal to evidence/a10-run6/summary.txt
```

## Addendum, 2026-12-17 (Claude): brief Revision 9

`Tuning.ENC1_SCARECROW_EVERY` 6.0 → 5.0 after Rui's playtest, and `test_modes.gd`'s expected Encounter 1
table to match (18 scarecrows; 13 spawns in the first 31 s). `./scripts/run-all.sh
evidence/a10-rev9/summary.txt` → 75 rows, `not as expected: 0`; changed logs: `test_modes` and
`test_encounter_bots` (new table, new bot numbers), `test_front_door` and `test_save_game` (the real
folder's file count printed, 91 → 94, because Rui played the game; still unchanged within each run).
The next run starts with `./scripts/run-all.sh` and expects rows equal to `evidence/a10-rev9/summary.txt`.
