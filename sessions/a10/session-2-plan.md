# Run 2 plan: Enemies (CHANGE-BRIEF §12 run 2), for approval

I only read files in this run. Nothing was edited, Godot was not run, and HANDOFF.md was not rewritten.

## 0. Today's state

- I used `evidence/a10-run2/pre-summary-claude.txt` as today's test result, as you asked. It has 50 rows and `not as expected: 0`, with `errlines=0` on every row.
- `diff evidence/a10-run1/summary.txt evidence/a10-run2/pre-summary-claude.txt` printed nothing, so it is byte-identical to the run-1 summary.
- In the build run I would start with `./scripts/run-all.sh evidence/a10-run2/pre-summary.txt`, then diff that file against the run-1 summary and check `git diff --stat -- logs/`.

## 1. How the new types are built

**Subclasses of `Scarecrow`.** Each new type gets one script and one scene:

| Type | Script | Scene | `enemy_type()` |
|---|---|---|---|
| Wooden-shield scarecrow | `game/shield_scarecrow.gd` | `game/shield_scarecrow.tscn` | `&"shield"` |
| Iron | `game/iron.gd` | `game/iron.tscn` | `&"iron"` |
| Water slime | `game/water_slime.gd` | `game/water_slime.tscn` | `&"slime"` |

- Each scene **inherits** `scarecrow.tscn`. That way the A7 walk/hold clips, the burn tint, the impact spawner and the embers stay the resources they are today; nothing is built in code.
- Every existing `as Scarecrow` cast keeps working: archer, arrow, CrowdSteering, debug view and tests.

**`scarecrow.gd` is refactored without changing what the straw scarecrow does.** `hit()` becomes:

```
reaction = fire and is_chilled()
hp -= (damage + (15 if reaction else 0)) * physical_factor() + conduction_bonus(element)
if reaction: chill ends (O1), no element effect   else: _apply_element(element)
hit_taken.emit(pos); struck.emit(pos, element, conduction_bonus > 0); _check_death()
```

- For straw, `conduction_bonus` is `0.0` and `physical_factor` is `1.0`. The arithmetic is the same as today: 25 × 1.0, and x + 0.0 is exactly x.
- `_apply_element` in the base class does what run 1 does: fire calls `ignite()`; ice calls `extinguish()` then `chill()`.
- `struck` is a new signal, used only by presentation. `hit_taken` is not changed.
- New overridable hooks: `max_hp()`, `base_speed()`, `speed_cap()`, `physical_factor()`, `conduction_bonus()`, `gate_dps()`, `steer_radius()`.
- A new `_init()` sets `hp = max_hp()` and `velocity = Vector2(0, base_speed())`. For straw these are today's two initial values, set once before the enemy enters the tree.

**Where each element rule lives:**

| Type | Rules (each in its own script) |
|---|---|
| Straw | Base class, unchanged. |
| Shield | While standing: `physical_factor` 0, so the reaction is also 0 (O2). Fire ignites the **shield**, never the body. Ice puts out a burning shield (the burn time already used is kept), then chills. A fire arrow on a chilled shield deals 0, ends the chill and lights nothing (O2). The shield falls after 5 s of accumulated burning. After that every hook returns the straw values (40 HP, 45 px/s, can burn). |
| Iron | `physical_factor` 0.2: 10 → 2, and the reaction 15 → 3 (Revision 1.1). Conduction +20, not reduced by the armour. Fire never ignites. Ice chills. |
| Slime | Fire deals 10 and never ignites. Lightning +10 conduction. Ice: not frozen and not immune → freeze for 3 s (this clears any chill, O3); during the 2 s immunity → chill (O4). A frozen slime is not chilled. After it thaws, it is immune to freezing for 2 s. |

**Read-only properties tests will read.** Each one exists on the base class, so every type can be asked the same questions (default false or 0):

- `enemy_type()`, `hp`, `max_hp()`
- `is_burning()` / `burn_time_left`, `is_chilled()` / `chill_time_left`
- `is_frozen()` / `freeze_time_left`, `is_freeze_immune()` / `freeze_immune_left`
- `is_shield_standing()`, `is_shield_burning()`, `shield_burn_left`
- `base_speed()`, `speed_cap()`, `steer_radius()`, `gate_dps()`

None of the names start with `_`. Only the enemy's own script writes them.

**New `tuning.gd` constants:**

| Group | Values |
|---|---|
| Shield | speed 40, burn-to-break 5.0 s, gate 5 /s |
| Iron | HP 120, speed 20, gate 10 /s, armour 0.2, conduction 20 |
| Slime | HP 50, speed 130, gate 8 /s, conduction 10 |
| Freeze | duration 3.0 s, immunity 2.0 s |
| Steering | per-type radius 56 for every type in this run; `static func brake_zone(speed)` |

## 2. How each new enemy looks (all stand-ins)

A new generator, `tools/make_enemy_sprites.gd`, draws the sprites in code, in the style of `make_sprites.gd`. `make_sprites.gd` and its PNGs are not touched.

| Type | Stand-in | Why it reads in a crowd |
|---|---|---|
| Straw | unchanged | yellow-tan, thin |
| Shield | the straw walk sheet plus a separate `ShieldSprite`: a big round brown plank disk with a dark iron rim, covering the torso. It is hidden when the shield falls, so the enemy then looks exactly like straw. | a brown disk in front |
| Iron (**stand-in, T4 open**) | `iron_walk.png`, 4 × 64×80 frames: a squat, blocky dark-steel figure with rivets and two glowing eyes, at most 56 px wide | darkest colour, boxy shape |
| Slime | `slime_walk.png`, 4 squash-and-stretch frames: a low, wide, translucent teal-blue blob with eyes, about 44 px wide | low silhouette, only blue body |

- New PNGs need **one `godot --headless --path godot --import`** to be loadable, or the logs get `Failed loading resource`. CLAUDE.md lists this command. It would also create the `.uid` files run 1 left out (§10.3).
- The new PNGs get rows in ATTRIBUTION.md and SOURCES.md.

## 3. How you can play against them before modes exist

- **A preview scene, not a command-line flag:** `previews/enemy_playground.tscn`. It instances `game/main.tscn` and sets one new main property, `spawn_table`, to `[scarecrow, scarecrow, shield, iron, slime]`. Each spawn event picks one entry with main's `rng`, and a `slime` entry spawns a pack of three.
- `spawn_table` is empty by default, so `main.tscn` with no mode runs today's code path, with the same `rng` calls in the same order. `spawn_scarecrow(at, type := &"scarecrow")` keeps its old signature.
- Launch it with `godot --path godot res://previews/enemy_playground.tscn`. That is for you; I don't open windows.
- `previews/` is already excluded from the export (§8). In run 4, `spawn_table` is either replaced by the mode's spawn tables, or kept as a dev tool. That is your choice then.

## 4. Steering per type (§3)

- **Speed cap:** `speed_cap()` = `base_speed()` × 0.5 if chilled, × 0 if frozen.
  - Seek and combine use the cap; `steer()` truncates at `base_speed()`.
  - So a chill ramps down through the 2 px/s-per-tick limit, as in run 1.
  - The ramp takes longer for a fast enemy: about 1.1 s from 130 to 65 for a slime.
- **Brake zone per enemy:** `Tuning.brake_zone(top)` = 28 + top²/120. The results are 31.3 (iron), 41.3 (shield), 44.875 (straw) and 168.8 px (slime).
  - A test asserts `brake_zone(45) == STEER_BRAKE_ZONE` exactly, so straw and the A9 tests see no change.
  - It uses the *top* speed, which is safe during a chill ramp.
- **Frozen:** CrowdSteering does not decide a velocity for a frozen enemy (it skips it like a wall-stander), but the enemy stays in the snapshot as a neighbour. The slime's own script doesn't advance its position while frozen. How the velocity itself gets to 0 is **Q1**.
- **Radius:** a new pure function, `Steering.separation_radii()`, uses a per-pair radius of (rᵢ + rⱼ)/2.
  - The existing `separation()` is kept as it is.
  - Every radius is 56 in this run, and a test asserts the new function gives bit-identical pushes to `separation()` on the A9 crowds.
  - When iron's final look is decided, only its number changes.
- **A lone slime** walks at exactly (0, 130) every tick with x unchanged, including when it spawns at x 60, inside its own brake zone.
  - It stops at y 530 by the existing clamp, as every enemy does today.
  - The test states the arrival as a bound computed from the rules, not a named frame: it reaches the wall within 570/130 s ± 1 tick.
  - A slime pack spawned at the left and at the right edge: every tick x stays in [28, 1252], |Δv| ≤ 2 + ε, and |v| ≤ cap + ε. Inside its zone the outward velocity is 0 (the same measure as A9's `_r8_brake`).

## 5. Gate damage, death, burning and embers per type

- **Gate damage:** `gate_dps()` returns 5 (straw), 5 (shield; still marked as Claude's assumption), 10 (iron) and 8 (slime). A frozen slime at the wall is **Q5**.
- **Death:** `_check_death` is unchanged for every type.
- **Burning:** iron and the slime never emit `burning_started`, so their inherited embers never start.
- **Shield fire:** a second embers instance in `shield_scarecrow.tscn`, `ShieldEmbers`, reuses `burning_embers.tscn` unchanged. It has its own small driver, `effects/shield_embers_driver.gd`, which reads `is_shield_burning()`. When ice puts the shield out, it turns emission off on the same frame (your prediction §10.5 #2).
- No A6 file changes.

## 6. Presentation (your 2026-12-17 playtest note)

**a. Hit effects.**
- New `effects/ice_hit.tscn`: pale shards and a frost puff.
- New `effects/lightning_hit.tscn`: a short zigzag bolt with yellow sparks. When the hit conducts, it plays a larger variant with a branched bolt and a spark ring.
- They come from a new `ElementHitSpawner` node in `scarecrow.tscn`, listening to `struck`, and are placed under `World/Effects`.
- Fire adds nothing. The A6 straw burst still plays on every `hit_taken`, as today, so `test_impact_burst_*` see the same bursts.

**b. Status display.** A new `game/status_view.gd` node, `StatusView`, in `scarecrow.tscn`. It draws with `_draw()`, contains no text, and writes only its own drawing and `ShieldSprite.visible`.

| Status | What it draws |
|---|---|
| Chilled | a blue ring under the feet whose arc shrinks as the time runs out |
| Frozen | a translucent ice block over the slime, with an arc for the 3 s |
| Freeze-immune | a dashed pale ring, with an arc for the 2 s |
| Shield | a bar above the head showing how much of the 5 s is used: orange while burning, grey while out |

- **No shader parameter is set.** `burning_tint.gd` stays the only writer of `burn_mix`, and `burn_color` stays unset (`test_burning_tint` pins this), so no A5 value is affected.

## 7. Run 1's loose ends

| Loose end | Plan |
|---|---|
| Brake zone per type | §4 above. |
| F3 debug push drawn 2× for a chilled enemy | `steering_debug.gd` scales the push by `s.speed_cap()`, the same value `combine` used, and draws each enemy's own radius. Unchilled straw draws exactly as before. |
| `burning_ended` before `died`, untested | New checks: ice kills a burning straw scarecrow, and a burn tick kills one. Each asserts the signal order `burning_ended` → `died` once each, and that the embers end detached under Effects with emission off. |

## 8. Earlier logs that could change, and how I'll show the counts are the same

- **Expected:** `test_scarecrow_walk_readback` will show only the printed `Sprite2D#id` lines changing. Adding the new nodes to `scarecrow.tscn` shifts object ids, the same effect A9 step D recorded.
- **Not expected:** any other change.
- **Proof:**
  1. Run `run-all.sh`.
  2. Take the summary minus the new rows and diff it against today's 50 rows; it must print nothing.
  3. Run `git diff --stat -- logs/`, and quote the diff of every changed log in HANDOFF.

## 9. New tests

All three are frame-counted and run at 30, 60 and 144 fps; all are added to `run-all.sh`. They read only the properties in §1.

**`test_enemy_table.gd`.** Each cell starts from a fresh enemy, with all its hits applied between two physics ticks.

| Enemy | Pinned cells (HP after the hits, statuses) |
|---|---|
| Shield (standing, 40 HP) | fire → 40, shield burning, 5 s left, body not burning · lightning → 40 · ice → 40, chilled 3 s · ice→fire → 40, not chilled, shield not lit (O2 trap) · fire→ice → 40, shield out, 5 s kept, chilled 3 s · fire→fire → shield time not reset |
| Shield (fallen) | the run-1 straw cells, all 9 |
| Iron (120 HP) | fire 118 · lightning 98 · ice 118, chilled · ice→fire 113, chill over (2 + 2 + 3 = 7) · ice→lightning 96, chilled · lightning×2 76 · never burning |
| Slime (50 HP) | fire 40, no burn · lightning 30 · ice 40, frozen, not chilled · ice→fire 30, still frozen (O3) · ice→lightning 20, frozen |

Timing checks (± 1 tick):
- Freeze lasts 3 s, then 2 s of immunity. An ice hit during immunity chills (O4); after immunity, ice freezes again.
- The shield falls after 5 s of accumulated burning. Fire 2 s, ice, wait 1 s, fire again: the shield falls 3 s after the second fire, and `shield_burn_left` holds at 3 while the shield is out.
- When the shield falls, `speed_cap` becomes 45 and HP stays 40.
- Freeze, immunity and shield timers stop while the tree is paused (§10.5 #3), and `reset()` clears them.
- The `burning_ended` → `died` order from §7.

**`test_enemy_steering.gd`.**
- A lone enemy of each type walks at exactly (0, base speed).
- Chilled iron, shield and slime settle at half their cap, from a computed settle time.
- A frozen slime in a pack moves 0 px while frozen and its velocity follows Q1; the others pass it.
- The slime-pack edge runs from §4.
- `brake_zone(45)` identity, and the radius-function identity.
- Every tick: |v| ≤ cap and |Δv| ≤ 2 + ε (with the frozen exception only if you choose that in Q1).

**`test_element_effects.gd`.**
- One `IceHit` per ice hit and one `LightningHit` per lightning hit; the conducted variant only on iron and the slime; none of the new ones for fire.
- Each effect frees itself.
- Still one straw burst per `hit_taken`.
- `ShieldEmbers` and the shield's burning state stop together on the extinguish frame.
- The debug push scale equals `speed_cap()`.

**Must not change:** `test_elements`, `test_element_input`, `test_chill_steering` and every A5–A9 suite keep their counts. `godot/shaders/`, `teach/`, `run-test.sh` and the A7 clips are not touched.

## 10. Questions: I need your decision on these

1. **Freezing vs Revision 1.3.** §2.3 says freezing "stops it" and §3 says a frozen enemy is "not moved by steering". Revision 1.3 says velocity never changes by more than 2 px/s per tick, "with no exception". At 130 px/s, ramping down through the force limit would slide a slime about 70 px over about 1.1 s. The options:
   - (a) **My recommendation:** CrowdSteering writes velocity 0 at once on freezing (an exception for freezing only, recorded as a Revision), then ramps back up at the force limit after the thaw (about 1.1 s to full speed).
   - (b) The slime stands still but its velocity keeps its old value, so velocity reads wrong.
   - (c) Ramp down through the force limit and let it slide.
2. **Ice on an already-frozen slime:** does it refresh the freeze to 3 s, or do nothing? I recommend refresh, like the chill.
3. **Fire on a slime chilled during its immunity (O4):** I read the rules as +15 reaction that ends the chill. Please confirm.
4. **A frozen slime as a neighbour:** should it push others in full 2-D, or only sideways like a wall-stander? I recommend sideways only, so walkers above it don't stall.
5. **A frozen slime at the wall:** does it stop damaging the gate while frozen? I recommend yes. A chill at the wall would not change gate damage.
6. **The shield:** when it falls, the body is not burning. A fire hit on an already-burning shield changes nothing. `is_burning()` means the body's Burning only, and the shield fire is the separate `is_shield_burning()`. Please confirm all three.
7. **The A6 straw-chip burst on fire hits on iron and the slime:** keep it, since the brief says fire's hit stays "exactly as today"? Or should those types get no chips?
8. **The brief's "type":** I propose it as a method, `enemy_type()`, returning `&"scarecrow" | &"shield" | &"iron" | &"slime"`. Is that OK?
9. **The import step:** may the build run run `godot --headless --path godot --import` once? The new PNGs need it, and it also creates run 1's missing `.uid` files.
10. **For your balance notes:** the force limit makes a chill take about 1.1 s to fully slow a slime, versus 0.2 s for straw.