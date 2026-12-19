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

## A10 run 6: menu icons drawn at runtime, no PNG

No image file was added. The level-up cards are **stand-ins** (CHANGE-BRIEF.md Revision 7.3), and so are
their icons: shapes drawn each frame by `godot/front/card_icon.gd` (`_draw()`, flat colours plus a dark
outline; no text, nothing downloaded, traced or model-generated). Rui designs the real cards and icons
(§13 T2).

| Card (on screen) | Stand-in icon | Drawn by |
|---|---|---|
| Mend (stand-in) | **stand-in**: a green cross | `card_icon.gd`, `mend` |
| Mend II (stand-in) | **stand-in**: two green crosses | `card_icon.gd`, `mend_2` |
| Breather (stand-in) | **stand-in**: an hourglass | `card_icon.gd`, `breather` |
| Thick gate (stand-in) | **stand-in**: a brick wall | `card_icon.gd`, `thick_gate` |

## A10 run 8: the card pool's icons, drawn at runtime, no PNG

The run-6 stand-ins above were replaced by the Revision 14 pool (CHANGE-BRIEF.md Revision 14.3, 14.5).
Every icon is drawn by `godot/front/card_icon.gd` (`_draw()`, flat colours plus the dark outline, the
shared `FlameShape` for flames; no text, nothing downloaded, traced or model-generated). Author: Rui Sun
(directing) and Claude Code (code), 2026-12-18. Rui judges the looks in play.

| Card | Icon |
|---|---|
| Pierce | an arrow through two discs |
| Multishot | three arrows in a fan |
| Homing | an arrow on a dashed curve towards a target ring |
| Quick Shot | an arrow with speed lines |
| Sharp Arrows | a large steel arrowhead with a glint |
| Blaze | a large flame |
| Wildfire | two straw bundles, the flame passing from one to the other |
| Frost | a snowflake |
| High Voltage | a bolt in a ring |
| Chain Lightning | three plates joined by zigzag current |
| Storm | a cloud with three bolts |
| Melt | a snowflake and a flame |
| Overload | a flame and a bolt |
| Repairer | a hammer over a brick |
| Thick Gate | a brick wall with an iron plate |

The enemy card's icons (`godot/front/enemy_icon.gd`) reuse existing looks, with no new art: frame 0 of
`scarecrow_walk.png`, plus `enemy_body.gd`'s stand-in drawing for the shield, iron and the slime.

- **Author:** Rui Sun (directing) and Claude Code (code). **Date:** 2026-12-17.
