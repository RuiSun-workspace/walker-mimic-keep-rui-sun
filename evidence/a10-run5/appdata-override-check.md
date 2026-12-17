# Does APPDATA move Godot's user:// on this machine? (Claude, 2026-12-17, before run 5)

Windows 11 Home 10.0.26300, Godot 4.7.2.stable.official.ed1daf0bf (portable console exe through the
bash `godot` shim), Git Bash.

1. Real folder: `%APPDATA%\Godot\app_userdata\Mimic Keep\` (C:\Users\18500\AppData\Roaming\...). Its
   listing and SHA-256 before run 5 are in `real-save-folder-before.txt`. It has no save file; it holds
   old capture text files, a shader cache and `logs/`.
2. `APPDATA="$(cd ../scratch-home && pwd -W)" godot --headless --path godot --quit` (16:55:4x):
   `../scratch-home/Godot/app_userdata/Mimic Keep/logs/godot.log` was created, and the real
   `logs/godot.log` kept its 16:51:00 modification time. **The override works.** The value must be a
   Windows path (`pwd -W` gives `C:/Users/.../scratch-home`).
3. `godot --headless --path godot --quit` with no override (16:55:57): the real `logs/godot.log` was
   rewritten (73 bytes, new time) and Godot's log rotation **deleted** an older rotated log
   (`godot2026-12-17T16.48.27.log` was gone afterwards).

**Finding:** before any save code exists, every test run that does not override APPDATA already writes
to the player's real user:// folder (Godot's own file logging, `logs/`) and rotates older logs away.
This is the Module 15 failure in a milder form. Every run in `run-all.sh` should get the override, and
the "real save folder unchanged" check has to compare the whole folder, logs included, not only
`save.json`.
