# Run 7 plan: arrow looks, element disk, hit effects, Fredoka (Revision 9.2)

**Nothing run, nothing edited.** This planning run is read-only, so I'm taking today's result from `evidence/a10-rev9/summary.txt`: 75 rows, `not as expected: 0`, every row `errlines=0`. The build run starts with `./scripts/run-all.sh <scratchpad>/pre-summary.txt` and stops if that differs from the rev9 summary. Godot is started only through `run-all.sh`, `run-one.sh` and `import.sh`, never `run-test.sh` or `godot` directly (CLAUDE.md run 5).

**Two things I found that shape the plan:**
- **The A6 burst test counts everything in `World/Effects`.** `test_impact_burst_state.gd:109` counts every live child, not just bursts, and line 233 pins `live == 3` at the third impact. A new fire effect placed there would break an A6 assertion. New effects that A6 must not count therefore go in a new sibling container, `World/HitFx`.
- **The disk replaces a label that a test reads.** `test_element_input.gd` reads `HUD/Element`: its text and colour in `_label_ok()`, used by 4 checks, plus 1 accessibility check. Replacing the label means restating those checks (Q1 below).

## 1. Arrows

**What stays the same:**
- `arrow.gd` keeps its logic (only one outdated comment changes): flight, hit radius, the `Sprite` node, and its modulate. A fire arrow stays (1, 1, 1, 1); lightning and ice keep their `ELEMENT_COLORS` tint.
- So `test_element_input`'s modulate checks hold, as do `test_archer_edges`, `test_pins_a7` and `test_archer_state_machine`, which count and position `World/Arrows` children but never look inside them.

**What's new:** one child `Look` (Node2D, `game/arrow_look.gd`) in `arrow.tscn`. It reads the parent's `element` once in `_ready`, writes no game state, and draws in code. No new image files; the glow reuses `effects/textures/soft_dot.png` with additive blend.

| | Head (drawn over the tip) | Trail (last 6 physics positions, about 90 px at 900 px/s) | Glow |
|---|---|---|---|
| Fire | flame teardrop, yellow core inside orange, 14 px | tapered ribbon 6 → 0 px, yellow → orange → dark red, width flickers on a fixed pattern | orange additive dot, 28 px |
| Lightning | small bolt chevron, white-yellow, dark outline | zigzag polyline, ±5 px offsets that switch every 2 ticks on a fixed table (no rng), white core plus a yellow edge | yellow dot, 24 px |
| Ice | diamond crystal, white edge, cyan fill | two thin straight parallel lines plus 3 small diamond flakes spaced along them | pale blue dot, 22 px |

- **Contrast with the background:**
  - The meadow is `#6da34d`. Lightning yellow is close to it in brightness, so the lightning head and trail get a dark outline.
  - Ice blue also gets a white core and a dark navy outline.
  - Fire orange already stands out against the green.
- **Silhouettes differ, not just colours:** a ribbon, a zigzag, and twin lines with flakes.
- **Lifetime:** the trail is drawn by a `top_level` child that the arrow owns, so it disappears with the arrow, and the arrow count is unchanged.

## 2. Element disk

**Node:** `HUD/ElementDisk`, a `Control` with `game/element_disk.gd`.
- It draws in `_draw()`, with no `draw_string`.
- It has one child `Label` ("Space") as the key hint.
- It reads only `game.archer.current_element` and `game.elapsed`, the latter to snap back to fire on a reset with no spin.

**Placement and size:**
- Top right, box 132 × 150 at (1132, 12); disk radius 54, centre about (1198, 78).
- Checked against the other HUD rects:
  - Status and Controls end at x 900.
  - The Banner is at x 240–1040, y 250–370.
  - The SaveNotice is at y 640–670.
  - The archer's band is y ≥ 540.
  - Menus are full-screen overlays drawn on top.
- The one thing it covers is enemies entering the right lane for about 1 s; the backing is drawn at 85 % opacity.

**How it's drawn:**
- A dark slate disk with a 3 px outline in the current element's colour, and a notch at the top.
- Three icon slots at radius 32, 120° apart. The current icon sits at the top at ×1.35; the other two are ×0.8 and dimmed.
- The icons:
  - fire is two teardrops;
  - lightning is a bolt polygon with an outline;
  - ice is a six-armed snowflake made of `draw_line` calls.

**Rotation:**
- On each change the disk adds −120° per step to a target angle. It kills any running Tween and starts a new one from the current angle: 0.2 s, `TRANS_BACK`/`EASE_OUT`.
- Fast presses: the shown element updates at once, and the picture is never more than 0.2 s behind the last press. After it settles, the angle is reduced mod TAU.

**Accessibility:** `accessibility_name = "Arrow element: Fire"`, and likewise for Lightning and Ice, updated on each change.

**Title screen:** the disk never appears there. The HUD lives in Main, and Main does not exist at the title (`app.game == null`), so there is nothing to hide.

**What replaces `HUD/Element`:** the label node is removed, and its code in `hud.gd` goes (`element_label` and the accessibility line). The reader is `test_element_input`; see Q1.

**Bow string:** a presenter node `Archer/StringTint` writes only `Rig/BowPivot/String.self_modulate`. The AnimationTree keys that node's position and scale, never its modulate. The A7 tests read texture size, position and track paths, not modulate, so `archer.gd` and `archer.tscn`'s rig are untouched (see Q4).

## 3. Hit effects

**Fire:** a new `effects/fire_hit.tscn` in **`World/HitFx`**, a new Node2D in `main.tscn` placed after `Effects` and before `SteeringDebug`. `test_steering_game:418` needs `SteeringDebug` to stay the last child of World.
- It contains:
  - a drawn flash ring, 6 → 28 px over 0.14 s;
  - `Flames`, 12 particles, rising and growing, yellow → red, 0.5 s;
  - `Sparks`, 8 falling embers, 0.35 s.
- It lasts 0.6 s, which is less than the A6 burst's 0.8 s and less than the A6 tests' 72-frame reset limit.
- On iron or slime: a grey fizzle instead (6 smoke particles and a dull flash); see Q2.
- The A6 burst (`impact_burst.tscn`, `impact_spawner.gd`) is not edited.

**Ice:** upgraded in place in `ice_hit.tscn` (same path, same node count in Effects):
- six drawn ice spikes that grow 0 → 22 px in 0.08 s, then fade by 0.5 s;
- a white flash ring;
- Shards 14 → 18 particles, Frost 8;
- 0.6 s in all.

**Lightning:** upgraded in place in `lightning_hit.tscn`:
- the bolt flickers through 3 fixed zigzag tables, 0.04 s each;
- a glow polyline under the core;
- a 4-point star flash at the impact;
- Sparks 12 → 16.

**Conducting hit:** in addition, branches plus 3 small arcs crawling around the enemy for 0.3 s, the `Ring` node (20 particles) emitting, and a bigger flash. The `Ring` and `conducted` names stay, because `element_hit.gd` and the tests use them.

**Pause and freeing:** every effect frees itself after `life`, counted in `_process`. Effects sit under World, so they freeze while paused and after game over, like the A6 effects.

**Particle cap per hit, counting only new parts:** fire 20, ice 26, lightning 16, conducting lightning 36. The A6 burst stays as it is.

## 4. Fredoka font

- **Font resource:** a hand-written `godot/assets/fonts/fredoka_ui.tres` FontVariation, `base_font` = `Fredoka-Variable.ttf`, weight axis `wght` = 500.
  - I'm **not sure** how the 4.7.2 `.tres` text stores the axis key. I'll write the integer tag 2003265652 (`name_to_tag("wght")`), and the new test checks it against `TextServer.name_to_tag("wght")`.
- **Applied everywhere** by one line in `project.godot`: `gui/theme/custom_font="res://assets/fonts/fredoka_ui.tres"`.
  - I believe Labels and Buttons resolve this through the default theme in a headless `--script` run, but I haven't checked. The test verifies it; if it fails, the fallback is a project Theme `.tres` set in `gui/theme/custom`.
- **Sizes:** existing `theme_override_font_sizes` stay: title 64, headings 40/34, buttons 22, HUD 22/16, records and cards 18–20.
- **Weight:** 500 everywhere (Q5 asks about 600 for headings).
- **Fit:** no earlier test reads fonts or text width. The only font-related check is T9 in `test_front_door`, which searches a list of files for `draw_string`; that list is unchanged. The new test measures every fixed-box Label and Button.
  - The widest HUD Status line is in Encounter 1, and the title buttons are 380 px wide, so those are the ones most likely not to fit.
  - The test prints any overflow; Q5 asks what to do about it.
- **Import:** `Fredoka-Variable.ttf.import` is created by `./scripts/import.sh` and must be committed.

## 5. Captures and the headless test

**Capture script:** `godot/tools/capture_run7.gd`, which Claude runs with a window:
```bash
source scripts/scratch-env.sh && godot --path godot --script res://tools/capture_run7.gd
```
- It saves viewport images only (`root.get_texture().get_image()` after `frame_post_draw`) and never calls `use_save_file`.
- Fixture: archer at x 640, target at (640, 150).
- Output in `evidence/a10-run7/captures/`:

| File | What it shows |
|---|---|
| `01_title.png` | title screen |
| `02_enemy_card_encounter2.png` | enemy card |
| `03_arrow_fire.png`, `04_arrow_lightning.png`, `05_arrow_ice.png` | each arrow in flight, plus a `_zoom4x` crop of each |
| `06_hit_fire_f2.png`, `06_hit_fire_f6.png` | fire hit 2 and 6 frames after impact |
| `07_hit_ice_f2/_f6.png`, `08_hit_lightning_f2/_f6.png` | same for ice and lightning |
| `09_hit_conduct_iron_f2/_f6.png` | conducting hit on iron |
| `10_hit_fire_on_iron_f4.png` | the fizzle |
| `11_disk_fire.png`, `11_disk_lightning.png`, `11_disk_ice.png` | disk on each element |
| `12_disk_mid_rotation.png` | disk mid-turn, plus a zoom crop |
| `13_pause_menu.png` | pause menu |
| `14_card_screen.png` | Endless after 10 kills by `hit()` |
| `captures.txt` | frame and state for each image |

**Headless test:** `godot/tests/test_presentation.gd`, run at 30, 60 and 144. It reads only public nodes and properties:

| Group | What it checks |
|---|---|
| P1 | disk's shown element and `accessibility_name` follow 3 Space presses; R snaps it back to fire |
| P2 | one press settles within 0.2 s plus 2 frames; 5 presses on consecutive frames settle on the right angle mod TAU with no Tween left running |
| P3 | disk rect inside the viewport and not overlapping Status, Controls, Banner, SaveNotice or the archer band |
| P4 | each arrow's `Look.element` equals the arrow's element; the trail is capped at 6 points and freed with the arrow |
| P5 | bow string `self_modulate` follows the element |
| P6 | fire hit: one A6 burst in Effects (unchanged) plus one fire effect in HitFx; each new effect frees itself; 120 paused ticks and a game over free nothing; the particle total for each scene is within its cap |
| P7 | every Label and Button in `app.tscn`, the Main HUD and `run_menus.tscn` resolves to Fredoka at weight 500 |
| P8 | text fits its box (widths printed) |
| P9 | no `draw_string` in the new scripts |

## 6. What must not change, and which logs may

**Not touched:**
- `godot/shaders/`, `scripts/run-test.sh`, `teach/`
- `impact_burst.tscn`, `impact_spawner.gd`
- `scarecrow.gd` and the enemy scripts, `archer.gd`, `arrow.gd` logic
- `tuning.gd` numbers, rules, `save_store.gd`, previews

**Expected log changes:**
- `test_element_input`: 5 checks restated if Q1 is approved; count stays 14.
- `test_element_effects`: the INFO line with "freed after N frames" changes because lifetimes change. Counts and the 27 checks stay, since the fire effect is not in Effects.
- `test_scarecrow_walk_readback`: possibly the printed instance id, the known A9 case.
- `test_front_door`'s INFO lines, possibly, if the HUD changes what they print.
- New rows: 3 (`test_presentation` at 30/60/144), so 75 → **78**.

**Commands for the build run:**
```bash
./scripts/run-all.sh <scratchpad>/pre-summary.txt   # expect rows equal to the rev9 summary
./scripts/import.sh evidence/a10-run7/import.log
./scripts/run-one.sh test_presentation.gd {30,60,144} 300
./scripts/run-one.sh test_element_input.gd 60
./scripts/run-one.sh test_element_effects.gd 60
./scripts/run-one.sh test_impact_burst_state.gd 60
./scripts/run-all.sh evidence/a10-run7/summary.txt   # expect 78 rows, not as expected: 0
./scripts/run-test.sh cost_effects.gd 60 300   # measurement; CLAUDE.md gives this script directly; through run-one.sh if you prefer
```

## 7. Questions for you, Rui

1. **Q1, `HUD/Element`:** remove the label and restate `test_element_input`'s 5 label checks to read the disk? The rule stays the same: it follows each press, shows the colour, and has a readable name. The accessibility check would expect "Arrow element: Fire" instead of "Current arrow element". I recommend yes. The alternative is to keep the label as a small caption under the disk, which needs no test change.
2. **Q2, fire on iron or slime:** show a grey fizzle instead of flames, since fire never ignites them (in the spirit of Revision 2.4)? I recommend yes.
3. **Q3, a steam effect for fire on a chilled enemy (+15):** this would make the Encounter 2 trap visible. It needs a presentation-only change to `scarecrow.gd`'s `struck` signal, because a reaction is not signalled today. Now or later? I recommend later, to keep this run off the rule files.
4. **Q4, bow string writer:** may `Archer/StringTint` be the one writer of `String.self_modulate`, given that the AnimationTree owns "rig parts" but never keys modulate? I recommend yes.
5. **Q5, font weight and fit:** weight 500 everywhere, or 600 for the title and headings? If the Fredoka HUD Status line does not fit its 884 px box, may the run drop it from 22 to 20 px, or only report it?
6. **Q6, disk position:** top right OK? The alternative is bottom right on the wall, but the archer passes under it there at x > 1130.
7. **Q7, `World/HitFx`:** is the new container acceptable? Ice and lightning stay in `World/Effects` because their tests read it there; fire goes to HitFx because A6's `live == 3` counts all of Effects.

How it looks is still for you and Claude to judge from the captures; headless runs draw nothing.