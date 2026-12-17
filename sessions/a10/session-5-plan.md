I've read everything the task touches. This planning run only reads, so nothing was edited or run. Here is the plan for run 5.

# Run 5 plan: Save (CHANGE-BRIEF.md §7)

## 0. Starting point and what I would run

- **Today's result:** `evidence/a10-e1-retune/summary-after.txt`, 65 rows, `not as expected: 0`, every row `errlines=0`. I did not rerun it.
- **Stale snapshot:** `evidence/a10-run5/real-save-folder-before.txt` is already out of date. It was taken at 16:55:31. The no-override probe at 16:55:57 then rewrote `logs/godot.log` and deleted `godot2026-12-17T16.48.27.log`, which the listing still shows. It has to be retaken just before the build session starts.
- **Opening command for the build session:** today's `run-all.sh` does not set APPDATA, so it would write to the real folder. The first run therefore prefixes the override:
  ```bash
  APPDATA="$(cd ../scratch-home && pwd -W)" ./scripts/run-all.sh <scratchpad>/pre-summary.txt
  ```
  Expected result: rows identical to `summary-after.txt`. The import (needed for the new `.uid` files and the `class_name`) gets the same prefix.

## 1. Who owns the save data, and how the path is injected

**New `godot/game/save_store.gd`** (`class_name SaveStore extends RefCounted`). It is the only code that reads or writes the save data and the save file.
- Constants: `DEFAULT_PATH := "user://save.json"`, `VERSION := 1`, `SLOTS := ["level_1", "level_2", "encounter_1", "encounter_2"]`.
- `_init(path)` stores `ProjectSettings.globalize_path(path)`.
- `load_file() -> LoadStatus`, where `LoadStatus` is `{ MISSING, OK, CORRUPT, NEWER }`.
- `record_run(slot: String, won: bool, gate_hp: float, elapsed: float) -> bool` returns true when a new record was made.
- `set_master_volume(v: float)`.
- Read-only getters: `cleared(slot)`, `best_gate_hp(slot)`, `endless_best_time()`, `master_volume()`, `saving_enabled()`, `last_load_status()`, `last_write_ok()`, `warning_text()`, `warning_count()`.

**Main** (`main.gd`) owns the store and reports finished runs to it:
- `use_save_file(path: String)` is the only writer of `_save`. It creates the store and calls `load_file()`. Tests use it to inject a path.
- `save_store` is a read-only getter, so tests can read the store.
- `save_slot()` maps the mode to a slot name: ENCOUNTER_1 → `"encounter_1"`, ENCOUNTER_2 → `"encounter_2"`, ENDLESS → `"endless"`, PROTOTYPE → `""` (never recorded). The store knows only strings, not `Game.Mode`.
- `_end(result)` gets one line before `_set_state`: `if _save: _save.record_run(save_slot(), result == State.WON, gate_hp, elapsed)`. In Endless that `elapsed` is the value `state_changed(LOST)` reports, as HANDOFF says.
- `_ready()`: `if get_tree().get_script() == null: use_save_file(SaveStore.DEFAULT_PATH)`.

**How test mode is detected.** `--script res://tests/x.gd` makes the SceneTree an instance of the test script. A normal launch has a plain SceneTree, because `project.godot` sets no `main_loop_type`.
- I'm sure `Object.get_script()` exists in 4.7.2. The rule that "main loop has a script" means "started with `--script`" is my reading of how `--script` works, so a test checks it.
- In a test session with no injected path the store does not exist at all: nothing is read or written.
- The play previews (`play_encounter_1.tscn` and the others) are not `--script` runs, so they **do** save to the real `user://save.json`. That is how Rui plays the modes until run 6 brings the title screen.
- I'm not using `OS.is_debug_build()` or `OS.has_feature("editor")`, because both are also true when Rui plays from the editor.

## 2. JSON schema, version 1

```json
{
  "version": 1,
  "records": {
    "level_1":     {"cleared": false, "best_gate_hp": 0.0},
    "level_2":     {"cleared": false, "best_gate_hp": 0.0},
    "encounter_1": {"cleared": false, "best_gate_hp": 0.0},
    "encounter_2": {"cleared": false, "best_gate_hp": 0.0}
  },
  "endless":  {"best_time": 0.0},
  "settings": {"master_volume": 1.0}
}
```

**Validation:**
- `version` is a number equal to 1.
- Each slot: `cleared` is a bool; `best_gate_hp` is a finite number in [0, 100].
- `best_time` is a finite number ≥ 0; `master_volume` is a finite number in [0, 1].
- Numbers are accepted as either `TYPE_INT` or `TYPE_FLOAT`. I'm not sure which type Godot's JSON parser returns for `1`.
- **Level slots:** they are checked against the fixed `SLOTS` list, not against `Game.Mode`. They must be present and well-formed even though no level mode exists yet. Nothing writes them until the levels exist.
- **Writing:** `JSON.stringify(data, "\t", false, true)`. The fourth argument is `full_precision`. I believe it exists in 4.7.2 but am not certain. If it doesn't, the round-trip check fails loudly and I will report it rather than work around it.

**What counts as a new record (anything else writes nothing):**
- **Encounter or level slot:** the run is WON, and either the slot is not yet cleared or `gate_hp > best_gate_hp`. A loss never writes.
- **Endless:** `elapsed > best_time` at LOST. An equal time is not a record.
- **Prototype:** never recorded.
- **Volume:** `set_master_volume(v)` writes only when the value actually changes. It does not touch AudioServer; using the volume is run 6's job.

## 3. Each §7 case as code steps

**`load_file()`**, in this order:
1. If `FileAccess.file_exists(path)` is false → **MISSING**: defaults, no warning, nothing created.
2. Read the text, then `var j := JSON.new(); j.parse(text)`. I use the instance `parse()` because, as far as I know, it does not print an error. If parsing fails → **CORRUPT**.
3. If the root is not a Dictionary → CORRUPT.
4. **Version is read before any other field.** No `version` key, or a value that isn't a number → CORRUPT. A value above 1 → **NEWER**, and nothing else in the file is looked at. Any other value except 1 (0, 1.5, -1) → CORRUPT.
5. `_validate_v1(root)` checks every field and builds a fresh Dictionary. Any failure → CORRUPT.
6. Only now does live state change: `_data = parsed`, in one assignment. Status OK.

**What each outcome does:**
- **CORRUPT:** defaults, warn once, rename `save.json` → `save.json.bad`. Saving stays on.
- **NEWER:** defaults, warn once, `_saving_enabled = false` for the rest of the session.

**`_write()`:**
1. First line: `if not _saving_enabled: return false`. This is why a newer file is never written.
2. `FileAccess.open(tmp, WRITE)`. If it returns null → unwritable.
3. `store_string`, then `close()`. Check `get_error()`.
4. `DirAccess.rename_absolute(tmp, path)`. If that fails → unwritable, and the temporary file is removed.

**Unwritable:** warn once and keep the new values in memory. Later saves try again without warning again.

**How "warn once" reaches the player:**
- One `push_warning()` line in the log. It starts with `WARNING:`, so `run-all.sh`'s errlines count does not see it.
- A new `HUD/SaveNotice` Label in `main.tscn`, near the bottom of the screen. `hud.gd` shows `game.save_store.warning_text()` for 10 s.
- The game keeps running in every case; nothing pauses or blocks.

**Unwritable cases in a test on Windows:**
- **Path inside a missing folder** (`<testdir>/no_such_dir/save.json`). I'm sure this works: Godot does not create parent folders when opening a file.
- **`save.json.tmp` is a directory**, so the open fails. I'm fairly sure.
- **`save.json` is a non-empty directory**, so the rename fails. I'm fairly sure.

I'm not relying on read-only attributes.

**Error lines:** some of these failures may make Godot print its own `ERROR:` lines. If they do, the row's `errlines` will be above 0. I will list and explain each one; they do not make the row fail.

## 4. Rename over an existing `save.json` on Windows

I'm not sure what `DirAccess.rename_absolute` does when the target exists on Windows. I believe Godot's Windows code removes the target first and then renames, which works but is not atomic. I can't confirm that from here.

**Proof (test F7):** write file A, load it, make a record with value B. Then check that `save.json` now parses as B, `save.json.tmp` is gone, and `last_write_ok()` is true. A second check makes `save.json.tmp` a directory: the write must fail and `save.json` must keep its exact earlier bytes. That shows the live file is never opened for writing directly.

**If the rename does not overwrite:** remove `save.json`, then rename. I will say in HANDOFF that this leaves a short window where `save.json` is missing.

## 5. Test isolation, two layers

**(a) Injected path.** Test session with no path → no store. The tests write only to `res://../../scratch-home/save-tests/<test>/`, resolved with `globalize_path` and `simplify_path`. That is a sibling of the repo, never `user://`. Each test deletes only the files it created there.

**(b) Backstop.** `run-all.sh` gets, near the top:
```bash
mkdir -p ../scratch-home
export APPDATA="$(cd ../scratch-home && pwd -W)"
```
- It is printed to stdout only, so the summary rows stay byte-identical.
- `run-test.sh` is unchanged; it inherits the variable.
- Single reruns outside `run-all` use the same prefix, as does the import.

**Real-folder comparison (done by Claude at the gate):**
- New read-only `scripts/snapshot-user-folder.sh <out>`. It lists the relative path, size and mtime and takes the SHA-256 of every file under the real `%APPDATA%\Godot\app_userdata\Mimic Keep`, in the same form as the existing before-file. It never starts Godot.
- Order: snapshot before the build session → build session → full `run-all` → snapshot after → `diff`, which must be empty.
- This covers the session's import and every one of its runs, not just `run-all`. The result goes into HANDOFF.
- Rui must not open the editor or the game between the two snapshots.

**Check that a normal session does save (also Claude at the gate):**
```bash
APPDATA=<scratch> godot --headless --fixed-fps 60 --path godot res://previews/play_endless.tscn --quit-after 12000
```
Then check that `scratch-home/.../save.json` exists with an Endless time. If the gate hasn't fallen by then, I report that instead.

## 6. New tests

**`test_save_file.gd` at 60.** It runs the store directly and is not frame-counted.

| # | Assertion | §7 rule |
|---|---|---|
| F1 | Round trip: records and volume reload exactly, status OK, `"version": 1` is in the file | format, contents |
| F2 | Missing: defaults, 0 warnings, loading creates no file; the first record creates `save.json` | Missing |
| F3 | Corrupt, one case per kind (below). Each: status CORRUPT, 1 warning, defaults, `.bad` bytes equal the original, `save.json` gone, the next record writes a valid file | Corrupt; saving works afterwards |
| F3b | Corrupt only in the last field (`master_volume: 2`) with a large `encounter_1` record earlier in the file: after loading, `encounter_1` is still the default | whole file checked before live state changes |
| F4 | `{"version": 2, "records": "garbage"}` → NEWER, not CORRUPT (no `.bad`). Then `record_run` and `set_master_volume`: file bytes and mtime unchanged, no `.tmp`, still 1 warning | version read first; newer never written; saving disabled for the session |
| F5 | Valid v1 fields with no `version` → CORRUPT | version required |
| F6 | Unwritable, one check per case (missing folder, `.tmp` is a directory, `save.json` is a directory). Each: three records → 1 warning, values kept in memory, no crash | Unwritable |
| F7 | §4 above: overwrite works, no `.tmp` left, live file untouched when the `.tmp` step fails | tmp then rename |
| F8 | Encounter win 50 → write; 40 → no write (bytes unchanged); 60 → write; a loss → no write. Endless 30 → write; 20 and 30 → no write; 31 → write. Prototype → no write | only a new record is saved |
| F9 | Volume 0.25 → write; 0.25 again → no write | saved when the volume changes |
| F10 | Level slots: defaults present; a file with a valid `level_1` record loads; a bad `level_2` makes the file corrupt | slots for levels that don't exist yet |

Corrupt kinds in F3:
- text that isn't JSON
- an empty file
- an array as the root
- `"version": "1"`
- version 0 and version 1.5
- a missing slot
- a missing `master_volume`
- `"cleared": "yes"`
- `best_gate_hp` of 101 and of -1
- `best_time` of -1 and of `1e999` (corrupt whether the parser rejects it or turns it into infinity)
- `master_volume` of 1.5

**`test_save_game.gd` at 30, 60 and 144.** It plays through `main.tscn`.
- **Fixture (printed):** archer disabled.
- **G1:** in a test session, `game.save_store == null`. After an Encounter 1 win and an Endless loss, there is no `save.json` or `.tmp` in `user://`. The test prints `OS.get_user_data_dir()`, so the log shows the scratch folder.
- **G2:** with an injected path and gate damage off, Encounter 1 is won → slot cleared and `best_gate_hp` equal to `gate_hp` at `state_changed(WON)`.
- **G3:** Endless with the seed set after `start_mode`, until LOST. The saved `best_time` equals `game.elapsed` at `state_changed(LOST)` exactly. A restart with the same seed gives the same time, so the file bytes stay unchanged: no new record.
- **G4:** an Encounter 2 loss writes nothing.

**Count:** 65 → 69 rows. The `test_save_game` rows get a 600 s timeout.

The template says "60 for frame-counted tests". CLAUDE.md and brief §4 say 30, 60 and 144, so I follow the brief.

## 7. Files, and what must not change

**Changed or added:**
- `godot/game/save_store.gd` (new)
- `godot/game/main.gd` (`use_save_file`, `save_store`, `save_slot`, one line in `_end`, `_ready`)
- `godot/game/main.tscn` (the `SaveNotice` Label)
- `godot/game/hud.gd` (shows the notice)
- `godot/tests/test_save_file.gd`, `godot/tests/test_save_game.gd`
- `scripts/run-all.sh` (APPDATA line and 4 new rows)
- `scripts/snapshot-user-folder.sh` (new)
- README save section, `HANDOFF.md`, `evidence/a10-run5/summary.txt`
- the `.uid` files for the new scripts

**Not touched:** `godot/shaders/`, `run-test.sh`, `teach/`, the enemy, archer, arrow and steering scripts, `tuning.gd`, the `Mode` enum (no level modes yet), menus, settings and audio.

**Earlier logs:**
- Test sessions never create a store, so no earlier test reads or writes a save and none prints anything new.
- The new Label may move the Sprite2D instance id that `test_scarecrow_walk_readback` prints, as happened in A9. That is the only expected log change, and I will explain it if it happens.
- **Proof:** `grep -vE 'test_save_' summary | diff - evidence/a10-e1-retune/summary-after.txt` is empty, plus `git diff --stat -- logs/`.

## 8. Questions for Rui before I build

My recommendation is given for each.

1. **Best gate HP:** store the exact float (recommended), or round it to an integer like the HUD does?
2. **Unknown extra keys in a v1 file:** treat the file as corrupt (recommended, since every field is checked), or ignore them?
3. **Fields that contradict each other**, such as `cleared: false` with a best above 0: corrupt (recommended), or check type and range only?
4. **`save.json.bad` already exists:** replace it (recommended, so only one `.bad` is kept), or keep both?
5. **The rename to `.bad` fails:** turn saving off for the session so the unread file is never overwritten (recommended)? The brief says "saving works afterwards", which assumes the rename worked.
6. **The file exists but can't be read** (locked, or no permission), which §7 doesn't list: handle it like NEWER — warn, use defaults, no saving (recommended)?
7. **Leftover `save.json.tmp`** with no `save.json` (a crash between removing and renaming): don't recover it, and document that (recommended)?
8. **Warning text:** shown on the HUD for 10 s in my wording (for example, "The save file was damaged and has been kept as save.json.bad. Starting fresh."), until run 6 moves it to the title screen?
9. **The brief's "one test asserts the real folder is unchanged":** inside Godot under the backstop, `user://` is the scratch folder, so the test can't see the real one. Is G1 plus the outside snapshot diff from §5 acceptable for that rule?
10. **Previews:** confirm that they save to the real `user://save.json` when you play them.

**Godot 4.7.2 details I'm not sure of**, each covered by a test that would fail visibly: the `full_precision` argument to `JSON.stringify`, whether `rename_absolute` overwrites on Windows, which number type JSON returns, and whether failed `FileAccess`/`DirAccess` calls print `ERROR:` lines.