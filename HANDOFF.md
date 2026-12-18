# HANDOFF — A10 Revision 12 (shield burn look; Blender wall, gate and Mimi), 2026-12-18

Written by Claude (Opus 5.5) in the interactive Claude Code session, not a `claude -p` run: each step
needed a look at a Blender render or a window capture (CHANGE-BRIEF.md Revision 12). Previous handoff
(run 7b): `git show eca215e:HANDOFF.md`.

**Task:** Rui accepted run 7b, then asked before run 8 for (1) a shield-only burning look, different from
the straw burning, and (2) a better wall and chest. Rui's answers: "盾面烧焦 + 边缘火苗", "Blender 建模再渲染成图",
Mimi "城墙后的院子里". **Not in this step:** any rule, number, signal, timer or save field; cards, teaching
levels, sound, export.

## Result in one line

**Clean.** `./scripts/run-all.sh evidence/a10-look/summary.txt` → 78 rows, `not as expected: 0`, every row
`errlines=0`; the first 70 characters of every row are identical to `evidence/a10-run7b/summary.txt`. The
real user:// folder is unchanged across the run-all (`evidence/a10-look/real-save-folder-before.txt` /
`-after.txt`, `cmp` equal). Import logs `evidence/a10-look/import-1.log`, `import-2.log`: no ERROR line.

## Files changed

- `godot/game/enemy_body.gd`: the shield chars from the rim inward with the accumulated burning (read from
  `shield_burn_left`), glowing front and cracks and rim flames (`FlameShape`) while burning; char kept and a
  1 s smoke wisp after ice (`shield_extinguished`). The straw body is never tinted.
- `godot/effects/shield_embers_driver.gd`: shield embers at 35 % rate (`EMBER_RATIO`), smoke full;
  `is_emitting()` unchanged.
- `tools/blender/build_keep_art.py` (new): builds and renders the wall, the gate (3 states) and Mimi in
  Blender 5.1.2, headless; command at the top of the file. Saves `blender/keep_art.blend`.
- `godot/assets/sprites/keep/` (new): `keep_wall.png`, `keep_gate_1.png`, `keep_gate_2.png`,
  `mimi_keep_0.png`, `mimi_keep_1.png`, `gate_crop.txt`, `ATTRIBUTION.md`, `.import` files.
- `godot/game/keep_view.gd` (new) and `godot/game/main.tscn`: a `Keep` node (Wall, Gate, Mimi sprites)
  replaces the code-drawn wall and the old `mimi.png` sprite; gate damage below 66 % and 33 % HP; Mimi
  blinks and trembles below 33 %. `godot/game/background.gd` draws the meadow only.
- `godot/tools/capture_look_before.gd`, `capture_shield_burn.gd`, `capture_keep.gd` (new, window
  captures; outputs in `evidence/a10-look/before/`, `shield/`, `keep/`).
- `CHANGE-BRIEF.md` Revision 12, `SOURCES.md` (Blender renders table), `.gitignore` (`*.blend1`),
  `prompts/a10/rui-playtest-notes.md` (Rui's words).

## Commands and real results

```
./scripts/import.sh evidence/a10-look/import-1.log      # clean
./scripts/run-one.sh test_element_effects.gd 60 300     # 27 passed, 0 failed
./scripts/run-one.sh test_presentation.gd 60 300        # 30 passed, 0 failed
./scripts/run-all.sh evidence/a10-look/summary.txt      # 78 rows, not as expected: 0
F:/7270/blender-5.1.2-windows-x64/blender.exe -b --factory-startup --python tools/blender/build_keep_art.py -- --out godot/assets/sprites/keep --blend blender/keep_art.blend
source scripts/scratch-env.sh && godot --path godot --script res://tools/capture_keep.gd
```

Log diffs against run 7b, all explained: encounter_bots ×3 wall clock only; front_door ×3 and save_game ×3
"real folder at start: 94 → 95 files" (Rui played between the two runs, so the real folder holds one more
Godot log file; the unchanged-from-start-to-end check passes); impact_burst_config wall clock.

## What the next step may rely on

- No rule or test-visible value changed; every test file is untouched.
- The Blender script is deterministic (fixed hashes, no randomness); re-running it rewrites the same art
  up to Cycles denoising noise.

## Unverified

- Rui has not played this build yet (shield look, wall, gate damage steps, Mimi blink and tremble).
- Mimi covers the lower half of the gate, so the first damage step shows only in the doors' upper part.
- The shield's quench smoke is faint in the capture (taken 0.43 s after the ice hit, with the ice
  effects still on).
- `blender/keep_art.blend` was saved from the script; it has not been opened in the Blender UI.
