# BUILD-PROMPT — how both A10 films were built (Claude Code, 2026-12-20)

1. Capture copy: `git archive d356dd0 godot | tar -x -C F:/7270/capture-build-a10`; import with `APPDATA=F:/7270/a10-captures/appdata`
   (capture-only user data); `project.godot` there sets `editor/movie_writer/mjpeg_quality=0.95` (capture copy only).
2. Captures: copy `build/capture_a10_film.gd` to the copy's `res://tools/`, then for each take
   `Godot_v4.7.2-stable_win64_console.exe --path godot --fixed-fps 30 --write-movie F:/7270/a10-captures/avi-<take>/take.avi --script res://tools/capture_a10_film.gd -- <take>`
   (takes: front, enc2, endless, crowd, then relaunch after front; fail was recorded as PNG). Notes in `capture/`.
3. Reels: `F:/7270/film-env/Scripts/python.exe <film>/build/build_reel.py`; narration with
   `python3 runtime/scripts/generate_audio_kokoro.py <reel>` (local Kokoro am_onyx); `build_reel.py` again; `make_stills.py`;
   `cut_clips.py <film>`; outro: `runtime/scripts/remotion_scenes.py <reel> --only <B13|B14> --force` (PowerShell).
2b. Hand play (Rui, 2026-12-20 evening): the capture copy also gets `res://tools/realtime_pace.gd` as an autoload `RealtimePace`
   (capture copy only; text in `capture/hand/realtime_pace.gd.txt`, diff in `capture/hand/project-godot-capture-copy.diff`), which
   holds each frame to 1/30 s of wall time so Movie Maker's fixed-step recording plays at normal speed for a human. Rui played
   `capture/hand/record_hand.ps1` (take1.avi, 20648 frames) and `record_relaunch.ps1` (take2.avi, 270 frames) with capture-only
   user data `F:/7270/a10-captures/appdata-hand`; his real save was not touched. Frames were located with contact sheets.
4. Compile: `./art final <reel> --height 2160 --fps 30 --out <reel>/exports/landscape` (toolkit F:/7270/brutalist.art @ 29ba0e8).
