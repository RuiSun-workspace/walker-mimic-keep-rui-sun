# HANDOFF — A10 run 5 (Save), 2026-12-17

Written by the run-5 build session (Claude, Opus 5.5). Task: CHANGE-BRIEF.md §12 run 5, the save rules of
§7 with Revision 6 (Rui's answers to the plan's Q1–Q10, plus the in-test check of the real folder).
Plan: `sessions/a10/session-5-plan.*`. Not in this run: menus, the Settings screen, the volume control,
the title screen, Level 1/2. Nothing was committed. Run 4's handoff: `git show HEAD:HANDOFF.md`.

Godot was started only through `./scripts/run-all.sh`, `./scripts/run-one.sh` and `./scripts/import.sh`
(scratch user:// at `../scratch-home`); never `run-test.sh` or `godot` directly.

## Start-of-run check, and one mistake in it (read this)

1. I started `./scripts/run-all.sh <scratchpad>/pre-summary.txt` in the background, then **edited
   `godot/game/main.gd` and created `godot/game/save_store.gd` while it was still running** (21 rows in).
   The later rows could have run my unimported code, so that run does not count. I stopped it (TaskStop),
   copied my two files to the scratchpad, restored `main.gd` with `git show HEAD:godot/game/main.gd >
   godot/game/main.gd`, removed `save_store.gd`, and confirmed with `git status` that the `godot/` tree
   matched HEAD.
2. Then I reran the whole check on the unchanged tree:
   `./scripts/run-all.sh <scratchpad>/pre-summary.txt`. Result: 65 rows, `not as expected: 0`; `diff`
   against `evidence/a10-e1-retune/summary-after.txt` printed nothing. Tracked logs that changed: only
   `test_encounter_bots` at 30 and 60, in the line `INFO wall clock`.
3. The stopped run may have left a Godot process running briefly. I could not check this (`tasklist` needs
   approval in this session). It ran under the scratch APPDATA either way.

## Files changed

| File | Change |
|---|---|
| new `godot/game/save_store.gd` | `class_name SaveStore` (RefCounted): **the only code that reads or writes the save data and the save file.** Contents are listed below. |
| `godot/game/main.gd` | `_save` (written only by `use_save_file(path)`), read-only `save_store` property, `save_slot()` (ENCOUNTER_1/2 → `"encounter_1"`/`"encounter_2"`, ENDLESS → `"endless"`, PROTOTYPE → `""`). `_ready()`: `if get_tree().get_script() == null: use_save_file(SaveStore.DEFAULT_PATH)`. `_end()`: one guarded line, `_save.record_run(save_slot(), result == State.WON, gate_hp, elapsed)`, before `_set_state`. Nothing else changed. |
| `godot/game/main.tscn` | new `HUD/SaveNotice` Label at the bottom of the screen (y 640–670), empty by default |
| `godot/game/hud.gd` | shows each new save warning in `SaveNotice` for 10 s (`NOTICE_TIME`); reads `game.save_store` only; sets `accessibility_name` "Save file notice" if the property exists |
| new `godot/tests/test_save_file.gd` (38 checks, 60), new `godot/tests/test_save_game.gd` (12 checks, 30/60/144) | described below |
| `scripts/run-all.sh` | 4 rows added: `test_save_file:60`, `test_save_game:{30,60,144}:600`. The scratch-env lines from Claude are unchanged. |
| `README.md` | the wrapper rule after the Tests block, and a "Save file" section |
| new `evidence/a10-run5/summary.txt`, `evidence/a10-run5/import.log` | |
| `.uid` files from the one import (to commit) | `godot/game/save_store.gd.uid`, `godot/tests/test_save_file.gd.uid`, `godot/tests/test_save_game.gd.uid`. The import log has no `ERROR`, `WARNING` or `Failed` line. |

**What `save_store.gd` holds:**
- the path (globalized)
- `load_file()` → `LoadStatus` { NOT_LOADED, MISSING, OK, CORRUPT, NEWER, UNREADABLE }
- `record_run(slot, won, gate_hp, elapsed) -> bool`
- `set_master_volume(v) -> bool`
- getters: `cleared`, `best_gate_hp`, `endless_best_time`, `master_volume`, `saving_enabled`, `last_load_status`, `warnings`, `warning_count`, `warning_text`, `last_write_ok`, `write_count`, `rename_fallbacks`, `path`, `tmp_path`, `bad_path`
- static `defaults()`
- the warning texts as constants

**Not touched** (`git diff --stat HEAD -- godot/shaders/ scripts/run-test.sh teach/ godot/game/scarecrow.gd
godot/game/archer.gd godot/game/arrow.gd godot/game/crowd_steering.gd godot/game/steering.gd
godot/game/tuning.gd` printed nothing): Rui's shaders, `run-test.sh`, `teach/`, every enemy script, the
archer, arrows, steering and `tuning.gd`. The `Mode` enum is unchanged; there is no level mode yet.

## The save file as built

```json
{"version": 1,
 "records": {"level_1": {"cleared": false, "best_gate_hp": 0.0}, "level_2": {...},
             "encounter_1": {...}, "encounter_2": {...}},
 "endless": {"best_time": 0.0},
 "settings": {"master_volume": 1.0}}
```

**Load, in order:**
1. Missing → defaults, no warning, no file created.
2. The file exists but can't be opened → UNREADABLE: warn, defaults, saving off (Revision 6.6).
3. Not JSON, or the root isn't an object → CORRUPT.
4. **The version, before any other field:**
   - missing, not a number, not finite, or not a whole number → CORRUPT
   - above 1 → NEWER: warn, defaults, saving off for the session, the file never written
   - below 1 → CORRUPT
5. Every field is checked into a fresh Dictionary:
   - exact keys at every level; an extra key is corrupt (Revision 6.2)
   - `cleared` is a bool and `best_gate_hp` a finite number in [0, 100]
   - `cleared == (best_gate_hp > 0)`, because a won run always ends with gate HP above 0 (Revision 6.3)
   - `best_time` is finite and ≥ 0; `master_volume` is in [0, 1]
6. Only after every field passes does the data replace the live data, in one assignment.

**Corrupt:** warn, defaults, rename to `save.json.bad`, replacing an older `.bad` (Revision 6.4). If that rename fails, saving is off for the session (Revision 6.5).

**New record:**
- encounter or level slot: a win that clears the slot for the first time, or with more gate HP than the best
- Endless: `elapsed` at LOST longer than the best; an equal time is not a record
- prototype and unknown slots: never
- volume: only when the value changes

**Write:** `save.json.tmp`, then `DirAccess.rename_absolute` over `save.json`. A failure warns once per store and keeps the values in memory; later saves try again. A leftover `.tmp` file is overwritten by the next save (Revision 6.7).

**Warnings:** one `push_warning("Save: …")` line in the log (it prints `WARNING:`, not `ERROR:`) and the HUD notice for 10 s (Revision 6.8).

## Measured 4.7.2 behaviour (questions the plan left open)

From `logs/godot_test_save_file_60fps.log`:

| Question | Measured | Choice |
|---|---|---|
| JSON number types | `1` and `1.5` both parse as `float` | the store accepts int or float wherever a number is expected; the version check is `v == floor(v)` and `v == 1` |
| `JSON.stringify(x, "\t", false, true)` (full_precision) | exists; `61.28333333333333` is written in full and reloads `==` exactly (F1); Endless 23.1333 s reloads exactly (G3) | used for every write |
| `DirAccess.rename_absolute` over an existing `save.json` on Windows | replaces it: `rename_fallbacks 0` in F7 | the remove-then-rename fallback stays in the code, counted by `rename_fallbacks()`, never used here |
| `ERROR:` lines from failed file calls | none: `FileAccess.open` returning null, a failed rename and a failed remove printed nothing | – |
| `1e999` in JSON | parses to `inf` with `WARNING: Exponent too high` (ustring.cpp), not an `ERROR:` | rejected by the `is_finite` check, so the file is corrupt (F3) |
| `FileAccess.file_exists(<a folder>)` | false | a `save.json` that is a folder loads as MISSING; saving to it then fails as unwritable (F6c) |
| `get_tree().get_script()` in a `--script` session | the test script (non-null), so `save_store == null` (G1). A normal launch would have a plain SceneTree; that is not checked headless here (see Unverified). | – |

## Exact commands and real results

```bash
./scripts/import.sh evidence/a10-run5/import.log
./scripts/run-one.sh test_save_file.gd 60          # 38 passed, 0 failed (first run; then the %g fix, below)
./scripts/run-one.sh test_save_game.gd 60 600      # 12 passed, 0 failed
./scripts/run-all.sh evidence/a10-run5/summary.txt
```

**One test fix during the run:** my first `test_save_file` run printed two `ERROR: String formatting error:
unsupported format character` lines. They came from `%.17g` in the test's own print strings; GDScript's
`%` has no `g`. Those strings now use `%.14f` (two in `test_save_file`, one in `test_save_game`). No
check or expected value changed.

**`run-all.sh evidence/a10-run5/summary.txt`:** 69 rows, `not as expected: 0`, every row `errlines=0`.
- The 65 earlier rows and the last line are byte-identical to the Revision 5 result:
  `grep -v test_save_ evidence/a10-run5/summary.txt | diff - evidence/a10-e1-retune/summary-after.txt`
  printed nothing.
- New rows:

```
yes  godot     test_save_file                 @60   exit=0 pass=38 fail=0 errlines=0 | RESULT test_save_file: 38 passed, 0 failed
yes  godot     test_save_game                 @30   exit=0 pass=12 fail=0 errlines=0 | RESULT test_save_game: 12 passed, 0 failed
yes  godot     test_save_game                 @60   exit=0 pass=12 fail=0 errlines=0 | RESULT test_save_game: 12 passed, 0 failed
yes  godot     test_save_game                 @144  exit=0 pass=12 fail=0 errlines=0 | RESULT test_save_game: 12 passed, 0 failed
```

- **Error lines:** a Grep of `logs/` for `SCRIPT ERROR|SHADER ERROR|Failed loading resource|ERROR:` found
  nothing. The new logs have `WARNING: Save: …` lines, which are the expected warnings, plus one
  `WARNING: Exponent too high` from the `1e999` cases.
- **Tracked logs:** `git diff --stat -- logs/` lists only `test_encounter_bots` at 30 and 60, and each
  changed only in `INFO wall clock`. The new HUD Label did not move `test_scarecrow_walk_readback`'s
  printed instance id. The four new logs are new files.
- **Across rates:** the `test_save_game` logs are identical at 30/60/144 except for one printed number in
  G5, the elapsed time when the notice check runs (11.03 / 11.02 / 11.00 s). The test waits two drawn
  frames, then 660 physics ticks; at different rates two frames hold different numbers of ticks. The
  check is "> 10.5 s and the notice is gone", so this does not affect the result.

### Each §7 rule and the check that covers it

| Rule | Checks |
|---|---|
| format, version 1, round trip | F1 (two checks) |
| missing: defaults, no warning, created on the first save | F2 (two) |
| corrupt (18 kinds), each: warned once, defaults, kept byte for byte as `.bad`, saving works afterwards | F3 ×18. Kinds: not JSON; empty; an array; version "1", 0, 1.5 and true; a missing slot; a missing volume; cleared "yes"; best 101 and −1; best_time −1 and 1e999; volume 1.5; an extra key; cleared false with best 50; cleared true with best 0 |
| an older `.bad` is replaced (Revision 6.4) | F3 old_bad |
| the whole file is checked before live state changes | F3b: only the last field is bad, and nothing from the file is loaded |
| newer version: warned once, defaults, never written, saving off for the session | F4 ×3 (the bytes and mtime stay the same after three would-be records, and no `.tmp` appears) |
| version required | F5 |
| unwritable: warned once, the game keeps going, results in memory | F6a (missing folder), F6b (`.tmp` is a folder; `save.json` stays byte for byte), F6c (`save.json` is a folder) |
| tmp then rename | F7 (replaces an existing file; a leftover `.tmp` is gone afterwards) |
| saved only for a new record | F8, 12 steps (each one prints whether it wrote) |
| saved when the volume changes | F9 |
| slots for levels that don't exist yet | F10 ×3 |
| a test session saves nothing unless it injects a path | G1 ×2 (`save_store == null`; `user://save.json`, `.tmp` and `.bad` unchanged after an Encounter 2 win and an Endless loss) |
| an encounter result from the game | G2 ×2 (the injected file loads; the win saves `gate_hp` at `state_changed(WON)`) |
| Endless best time from `game.elapsed` at LOST | G3 ×2 (saved exactly; the same run again writes nothing) |
| a loss saves nothing | G4 ×2 |
| warn once on the HUD, the game stays playable | G5 ×2 |
| **the player's real folder is unchanged** (Revision 6.9) | `test_save_game`, first and last check |

**How the real-folder check works:** `test_save_game` reads `REAL_APPDATA` from `scripts/scratch-env.sh`. It fails if `REAL_APPDATA` is empty. It checks that `user://` is not inside the real folder. Then it lists `<REAL_APPDATA>/Godot/app_userdata/Mimic Keep` read-only (relative path, size, SHA-256) at its start and end, and asserts the two listings are equal.

**Result:** 91 files, unchanged, in each of the three runs.

## What the next run may rely on

- **Save owner and API:**
  - `Game.save_store` (read-only; null in a test session unless the test calls `use_save_file(path)`).
  - `Game.use_save_file(path)` is the only writer.
  - `Game.save_slot()`.
  - SaveStore's API as listed above.
- **For run 6:**
  - The Settings screen calls `game.save_store.set_master_volume(v)` and reads `master_volume()`.
  - The title screen can read `cleared(slot)`, `best_gate_hp(slot)` and `endless_best_time()`.
  - The title screen can show `warning_text()` instead of the HUD notice.
- **Level 1 and Level 2** need only a `save_slot()` mapping to `"level_1"` / `"level_2"`; their slots already exist and are validated.
- **Test files** write under `../scratch-home/save-tests/<test>/` and remove only what they created there.

## Unverified / for Rui and the gate

- **The outside snapshot (Revision 6.9):** Claude compares
  `evidence/a10-run5/real-save-folder-before-build.txt` with a snapshot taken after the gate's full
  `run-all`. I did not take snapshots.
- **That a normal launch saves:** no window was opened. Two ways to check:
  - Rui plays `godot --path godot res://previews/play_endless.tscn` until the gate falls; the real `%APPDATA%\Godot\app_userdata\Mimic Keep\save.json` should then hold the time.
  - Claude runs the headless check from the plan through the scratch APPDATA. The wrappers only run `res://tests/` scripts, so this session could not.

  Because the real preview saves, play it only after the outside snapshot is taken.
- **How the notice looks:** text at the bottom of the screen, 1248 px wide, wrapping. Headless draws nothing.
- **Not built:** UNREADABLE (a locked file) and a failed rename to `.bad` (Revision 6.5) are in the code but no test produces them. I know of no reliable way on Windows to make a file unreadable or un-renamable from inside Godot without process control.
- **Not atomic if the fallback is ever used:** the remove-then-rename fallback can lose the last save if the game crashes between the two steps. It was never needed on this machine.

## Next run starts with

```bash
./scripts/run-all.sh        # expect 69 rows, "not as expected: 0", rows equal to evidence/a10-run5/summary.txt
```
