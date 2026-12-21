# Final export, game source d356dd0 (2026-12-20)

Run by Claude on Windows 11, Godot 4.7.2.stable.official.ed1daf0bf, Forward+ (Vulkan 1.4.303, RTX 3070 Laptop GPU),
export templates 4.7.2.stable installed (`%APPDATA%\Godot\export_templates\4.7.2.stable`).

| Step | Command (from the repository root) | Result |
|---|---|---|
| Pack | `godot --headless --path godot --export-pack "Windows Desktop" ../build/final-pack/game.zip` (and `game.pck`) | exit 0; 306 files, 12.9 MB; nothing from tests/, tools/, previews/, audit/, no credentials, .blend, .mp4 or .log ([pack-listing.txt](pack-listing.txt)) |
| Release | `godot --headless --path godot --export-release "Windows Desktop" ../build/final-windows/MimicKeep.exe` (real APPDATA, for the templates) | exit 0; [windows-sha256.txt](windows-sha256.txt) |
| Headless launch | `build/final-windows/MimicKeep.exe --headless --quit-after 300` (scratch APPDATA) | exit 0, no ERROR line |
| Windowed launch | `build/final-windows/MimicKeep.exe --audio-driver Dummy --position -4000,-4000 --quit-after 180` (scratch APPDATA), 4 runs | exit 0 every time; 2 of 4 runs print at exit "4 ObjectDB instances were leaked" and "ERROR: 2 resources still in use at exit": `--verbose` names the music loop's Ogg playback (`keep_loop.ogg`) still held by the Dummy mixer at quit. One run with the real audio driver printed no ERROR. Timing-dependent shutdown message, not seen during play. |

Not shown by these: that the build runs on another machine, and a person playing the exported build (Rui's check).
Later, 2026-12-20: Rui played the exported build, and reported that a friend ran the shared zip on their own Windows
computer and cleared both encounters (that machine's details were not recorded; TEST-REPORT "A10 new-player tryout").
Keep `MimicKeep.exe` and `MimicKeep.pck` together; the package to share is `build/Mimic-Keep-Windows-d356dd0.zip` (both files in a `MimicKeep/` folder, 49.8 MB, SHA-256 in [windows-sha256.txt](windows-sha256.txt)). The build folder is ignored by git.
