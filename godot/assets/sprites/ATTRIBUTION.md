# Sprite credits

Every PNG in this folder is written by code. None is downloaded, traced or model-generated, so no
third-party licence applies.

| File | Written by | Clip |
|---|---|---|
| `scarecrow_walk.png` (4×1 sheet, 64×80 cells) | `godot/tools/make_sprites.gd` | Scarecrow `walk` / `hold` (A7 sprite clip) |
| `archer_body.png`, `archer_bow.png`, `archer_string.png` | `godot/tools/make_sprites.gd` | Archer `idle` / `shoot` cutout rig (A7 rig clip) |
| `scarecrow.png`, `archer.png`, `arrow.png`, `mimi.png` | `godot/tools/make_sprites.gd` | earlier assignments |

- **Author:** Rui Sun (directing) and Claude Code (code).
- **Date checked:** 2026-11-19.
- **Source:** the generator script above. Re-running it rewrites these files. Each PNG's `.import` file
  is committed next to it.
- **Full record:** `SOURCES.md`, table "Art and meshes written by code". The brief's sheet record is in
  `CHANGE-BRIEF.md` §2.

## A10 run 2: enemy stand-ins drawn at runtime, no PNG

The three new enemy types have **no sprite file yet**. Their looks are **stand-ins**, drawn in code each
frame by `godot/game/enemy_body.gd` (`_draw()`, flat colours plus a dark outline, the style of
`make_sprites.gd`); nothing is downloaded, traced or model-generated. Rui decides the final looks,
iron's in particular (CHANGE-BRIEF.md §13 T4).

| Enemy | Stand-in look | Drawn by |
|---|---|---|
| Wooden-shield scarecrow | **stand-in**: `scarecrow_walk.png` plus a round plank shield with an iron rim, drawn while the shield stands | `enemy_body.gd`, look `shield` |
| Iron | **stand-in**: a squat, boxy dark-steel figure with rivets and red eyes | `enemy_body.gd`, look `iron` |
| Water slime | **stand-in**: a low, wide, translucent teal-blue blob that squashes | `enemy_body.gd`, look `slime` |

- **Author:** Rui Sun (directing) and Claude Code (code). **Date:** 2026-12-17.
