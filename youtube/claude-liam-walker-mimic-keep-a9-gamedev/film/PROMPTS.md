# PROMPTS — Mimic Keep A9 film

No generative model made any picture, sound or clip. There is no paid service, API key or network call.

- **Voice:** local Kokoro v1.0 (`am_onyx`) via the toolkit's `generate_audio_kokoro.py`; input = the narration in
  `youtube/claude-liam-walker-mimic-keep-a9-gamedev/beat_sheet.json` only.
- **Narration text:** drafted by Claude (Claude Code, Opus 5.5) on 2026-12-12 from the repository's records;
  Rui gave Claude full authority over the film ("影片相关内容不要给我批准了，给你全部权限").
- **Captures:** the real game and previews in Godot Movie Maker, driven by scripted key events
  (`godot/tools/capture_a9_film.gd`), labelled SCRIPTED-INPUT CAPTURE.
- **Pictures:** drawn with Pillow by `youtube/claude-liam-walker-mimic-keep-a9-gamedev/build/make_stills.py`; real text is read from the repository.
