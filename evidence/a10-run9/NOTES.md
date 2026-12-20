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
