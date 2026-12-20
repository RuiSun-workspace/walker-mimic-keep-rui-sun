# A10 run 9 rehearsal — export (Claude, 2026-12-20, game source 4c8550e)

A rehearsal while Rui played Revision 24; the release export is redone on the final game revision.

- Preset: `godot/export_presets.cfg`, "Windows Desktop", Forward+ (no renderer change, CHANGE-BRIEF.md §8). It excludes
  `tests/*, tools/*, previews/*, audit/*` (§8 named tests, tools and previews; `audit/` holds the A10 audit
  scripts, also not game content). No credentials file exists or is committed. `build/` is git-ignored.
- `--export-pack "Windows Desktop" ../build/pack/game.zip` (scratch APPDATA) → exit 0. `pack-listing.txt`: 206 files,
  4,954,045 bytes; no tests/, tools/, previews/, audit/ or credentials.
- `--export-release` with APPDATA pointed at the scratch folder failed: Godot looked for the templates under
  `scratch-home/Godot/export_templates/4.7.2.stable/` (`export-release-first-attempt-scratch-appdata.log`). The
  templates live in the real `%APPDATA%\Godot\export_templates\4.7.2.stable`, so the release export runs with the
  real APPDATA (an export writes nothing to the game's app_userdata folder).
- `--export-release "Windows Desktop" ../build/windows/MimicKeep.exe` → exit 0, no ERROR or WARNING lines.
  `MimicKeep.exe` 109,268,480 bytes, `MimicKeep.pck` 4,972,336 bytes; SHA-256 in `sha256.txt`.
- Smoke launch of the exported build (scratch APPDATA, `--headless --quit-after 300`) → exit 0, no ERROR lines
  (`exported-smoke.log`). Not yet played by a human in a window.

## Clean-clone rehearsal (Claude, 2026-12-20, clone of `d9e683f` into `../a10-check-rehearsal`)

- `git clone` → `./scripts/import.sh` (then the game project only) → 7 ERROR lines in `clone-import.log`, all about the
  Fredoka font: on the first import of a fresh clone, the project settings load the custom font
  (`fredoka_body.tres`) before `Fredoka-Variable.ttf` has been imported. A second import printed 0 ERROR/WARNING
  lines. The tests are unaffected. `git status --short` after the import: empty (no generated file left untracked).
- First run-all in the clone: 78 game rows passed, but the 12 teach/ rows failed with "Could not find base class
  "Scenario"" (`clone-summary.txt`): the teaching projects had not been imported, and their class cache lives in the
  git-ignored `.godot/` folders. README.md documented importing `teach/starter` only, not `teach/solution`.
- Fix: `scripts/import.sh` now imports `godot/`, `teach/solution` and `teach/starter`. Rerun in the clone after
  importing both: run-all 90 rows, `not as expected: 0` (`clone-summary-after-teach-import.txt`).
- To redo on the final tag: clone, `./scripts/import.sh` twice (the second import is clean), `git status --short`,
  `./scripts/run-all.sh`.
