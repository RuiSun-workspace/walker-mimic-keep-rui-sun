Revision 17's plan for items 1–3 is accepted as written. Below is item 6 (the three bosses), extended in the same form. I read item 7 too, which is why the order of work puts items 1–3 first. Nothing has been edited or run.

I read the files item 6 touches: `scarecrow.gd`, `iron.gd`, `water_slime.gd`, the four enemy `.tscn` files, `enemy_body.gd`, `status_view.gd`, `crowd_steering.gd`, `arrow.gd`, `main.gd` and `tests/encounter_bot.gd`.

# Plan extension: item 6, three bosses

## 1. Boss scheduling in Endless (`main.gd`)

**Who spawns:** Main still does all spawning. A boss asks for its summons through a signal, and Main places them.

**New state, written only by Main:**
- `bosses_spawned`: an int.
- `last_boss`: a StringName.
- `pending_boss_offers`: an int (used in section 3).
- `boss_rng`: a separate `RandomNumberGenerator`. It is randomized once in `_ready()` and never reseeded by `reset()`, exactly like `card_rng`; a test sets its seed after `start_mode`. The spawn `rng` and `card_rng` are never called for a boss, so the Endless spawn sequence and the card draws stay identical.

**Timing:**
- In `_physics_process`, Endless only and only while `spawning_enabled`.
- The condition is `elapsed >= BOSS_EVERY * (bosses_spawned + 1) - EVENT_EPSILON`, with `BOSS_EVERY` = 120. That's the same timed-event pattern the encounters use, so it fires on the same physics tick at 30, 60 and 144 fps.
- `elapsed` doesn't advance while a card offer is open, so a boss never arrives during one.

**The draw:** a static `Game.draw_boss(r, last)`.
- The first boss is drawn uniformly from `[straw_giant, iron_colossus, slime_mother]`.
- After that it is drawn uniformly from the two that differ from `last`, so the same boss never comes twice in a row.
- Then x is drawn with `boss_rng` in [140, 1140], and the boss enters at y = −60.

**The HP rule:** Main sets `hp_scale = Tuning.boss_hp_scale(n)` = 1.6^(n−1) once, before `add_child`, the same way it sets `spawn_index` and `mods`.
- The boss's own `max_hp()` returns base × `hp_scale`.
- Its `_ready()` sets `hp = max_hp()`, so HP is still written only by the enemy's own script.
- n counts every boss in the run, whatever its kind.

**If a boss is still alive at the next 120 s:** the next boss enters anyway, and the HP bars stack (Q1).

**Clearing:**

| Event | What clears |
|---|---|
| `reset()` (restart, Retry) | `bosses_spawned`, `last_boss` and `pending_boss_offers` go to zero; the bosses are freed with the other enemies |
| End of run | the World is disabled, so boss timers and summons stop; no new boss arrives because `state != PLAYING` |
| Quit to title | the Game node is freed |

**Removal of `endless_hp_factor`** (item 3) also removes the place where Main wrote `hp`. After this change, Main never writes `hp`.

## 2. The three boss scripts and scenes

**New hooks in `Scarecrow`.** Each default returns exactly today's value or constant, so no existing enemy changes:

| Hook | Default | Used by |
|---|---|---|
| `is_boss()` / `boss_name()` | `false` / `""` | boss bar, tests |
| `hit_radius()` | `Tuning.ARROW_HIT_RADIUS` | `arrow.gd:50`, instead of the constant |
| `pick_radius()` | `Tuning.MARK_PICK_RADIUS` (28) | mouse lock |
| `burn_dps()` | `Tuning.BURN_DPS` | burning tick |
| `summon_every()` / `summon_blocked()` | `0.0` / `false` | summon timer |
| `freeze_time()` / `freeze_immunity_time()` (on `WaterSlime`) | `mods.freeze_duration()` / `Tuning.FREEZE_IMMUNITY` | slime freeze; `StatusView` divides by the second, so a slime's display values stay the same |

**Shared summon logic in the base script** (GDScript has no mixins):
- A `summon_left` timer ticks only when `summon_every() > 0`. A normal enemy never enters that branch.
- While `summon_blocked()` is true, the timer pauses rather than resets (Q3).
- When the timer runs out, the boss emits `summon_requested(type, count)`. Main connects to it only for bosses.

**New read-only properties, set once by Main before `add_child`:** `hp_scale` and `summoned`. Tests use `summoned` to tell a summoned minion apart from a normal spawn.

**The three bosses** (base numbers are first numbers):

| | **Straw Giant** | **Iron Colossus** | **Slime Mother** |
|---|---|---|---|
| Script extends | `Scarecrow` | `Iron` | `WaterSlime` |
| `enemy_type()` | `&"straw_giant"` | `&"iron_colossus"` | `&"slime_mother"` |
| Base HP | 600 | 900 | 500 |
| Speed | 15 px/s, "very slow" (Q6) | 10, "slowest" | 70, "fairly fast" |
| Gate damage | 25 /s | 40 /s | 30 /s; 0 while frozen (inherited) |
| Physical factor | 1 | **0.1** | 1 |
| Fire | ignites (straw rule); `burn_dps()` = 3 × `BURN_DPS` = 12 | no effect (inherited); physical ×0.1 still applies | physical only, never lit (inherited) |
| Ice | puts its fire out, then chills (inherited) | chills | freezes for **1.5 s**, then **4 s** immunity; chilled during immunity (O4, inherited) |
| Lightning | the High Voltage shock only (inherited) | conducts 40 × HV factor, **× 2 while chilled** (Q8) | conducts 20 × HV factor |
| Other damage | — | — | `damage_taken_factor()` × 2 while frozen |
| Summons | 3 straw every 8 s | 1 iron every 12 s | a pack of 3 slimes every 10 s |
| `summon_blocked()` when | burning | chilled | frozen |

**Where summoned minions appear:** Main places them deterministically around the boss, with no rng call. Every x is clamped to [60, 1220] and every y is kept below `SCARECROW_STOP_Y`.

| Boss | Summoned minions placed at |
|---|---|
| Straw Giant | (x − 80, y), (x + 80, y), (x, y − 90) |
| Iron Colossus | one at x ± 90, alternating sides, starting on the left |
| Slime Mother | the `PACK_SIZE` / `PACK_GAP` pack shape centred on x, at y − 90 |

- Summoned minions go through `spawn_scarecrow()`, so they get the next `spawn_index`, the run's `mods`, and a kill counter.
- The first summon comes `summon_every()` seconds after the boss enters.
- A boss at the wall still summons (Q2).

**Scenes:** `game/straw_giant.tscn`, `game/iron_colossus.tscn` and `game/slime_mother.tscn` each inherit their minion's scene and swap the script (the pattern `iron.tscn` already uses).
- **2.2× body:** the scene sets scale 2.2 on the visual nodes only: `Sprite` for the giant, `Body` for the colossus and the mother, and `StatusView`, so the chill crust and ice chunk scale with the body. Particle and hit effects keep their size.
- **Bottom alignment:** the visual nodes are raised 48 px, so the 2.2× body's bottom stays where a normal enemy's is. Otherwise a giant at y 530 would stand over the archer's walkway (Q7).
- **Crown:** a new `Crown` node uses `enemy_body.gd` with a new `look = &"crown"` branch: a gold three-point crown with the dark outline, following the same frame bob.

**Steering radius:** `steer_radius()` = 56 × 2.2 ≈ 123 px. The brake zone comes from each boss's own `base_speed()`, through the existing per-enemy path, and `crowd_steering.gd` doesn't change. **Known limitation:** the A9 edge margin of 28 px is measured at the boss's centre, so a boss pushed to the edge can show about 40 px of body off-screen.

## 3. Boss HP bar and the extra card offer

**HP bar:** a new `HUD/BossBar` (`game/boss_bar.gd`), a Control at top centre with mouse filter set to ignore.
- One row per live boss, oldest first: a `Label` with the name, and a drawn bar filled to `hp / max_hp()`.
- The `accessibility_name` reads "Boss: Straw Giant, 420 of 600 HP".
- It reads enemies through `is_boss()` and writes only itself. It is hidden when no boss is alive.

**Extra card offer:**
- On a boss's `died` signal, Main adds 1 to `pending_boss_offers`, if `cards_enabled()`.
- The offer check becomes: `card_offer.is_empty()` and (`kills >= next_card_kills` or `pending_boss_offers > 0`).
- A threshold offer goes first; a boss offer comes on a later tick.
- A boss offer runs `_offer_cards(bonus = true)`. That uses up one pending offer and **does not touch `offers_made` or `next_card_kills`**, so the thresholds don't change.
- The offer uses the same `card_offered` signal and the same screen, with Mimi's fly-in and the guard. The experience bar keeps its real progress and is not filled (Q9).
- The boss kill also counts as one normal kill.

## 4. How the cards and the mouse lock reach bosses

They all go through the existing hooks, because each boss inherits its minion type's class:

| Card / feature | How it reaches the bosses |
|---|---|
| Brittle | `damage_taken_factor()` (the 8c plan). For the mother while frozen: (1 + 2b) × 2 (Q5). |
| Frost Nova | `frost_nova_hit()` → `_apply_element(&"ice")`: puts the giant's fire out and chills it; chills the colossus; freezes the mother (1.5 s, through `freeze_time()`), or chills her during immunity. |
| Chain Lightning, Storm | `conduction_bonus()` and `conduct_hit()`. The colossus gives 40 / 80 and the mother 20, so chains jump to them. The giant only takes the High Voltage shock. |
| Overload | `overload_factor()` is inherited: the colossus takes 0.5, the others 1. |
| Melt | through `hit()` on a chilled boss: the giant takes it in full; the colossus takes (10 + melt) × 0.1, and the hit ends the chill. |
| Wildfire | `can_catch_wildfire()` is inherited: the giant catches fire and spreads it, then burns at its ×3 rate. |
| Frost | the slime's freeze length scaled to the mother: 1.5 × frost / 3, giving 2 / 2.5 / 3 s (Q4). Chill durations stay the same as for minions. |
| Mouse lock | `pick_radius()` = 62 px on bosses. `aim_target()` is unchanged; `hit_radius()` = 57 px, so arrows connect with the large body. |

## 5. Tests

**New `tests/test_bosses.gd`, run at 30, 60 and 144 fps** (87 rows in all). Every fixture is printed.

| | What it checks |
|---|---|
| **B1 schedule** | Pure: `draw_boss` over 200 seeded draws never repeats; all three kinds appear; `boss_hp_scale(1..4)` = 1, 1.6, 2.56, 4.096. Live run (Endless, `boss_rng` seed 5, gate damage off, archer disabled, minions killed with `hit()`, the first boss left alive) to 245 s: a boss enters at 120 s and at 240 s (±1 tick); the kinds match the seeded draw; the second has 1.6 × base HP; both are alive at once; no boss before 120 s; `rng.state` matches a run with bosses off. |
| **B2 each boss alone** | spawned through a new public `game.spawn_boss(kind)`: HP, top speed reached, gate damage at the wall, and its row of the damage table for all three elements. |
| **B3 weaknesses** | Giant: burning takes 12 HP/s, and no summon while burning. Colossus: 1 per arrow, fire does nothing, lightning 40, chilled 80, no summon while chilled. Mother: frozen for 1.5 s then 4 s immune, double damage while frozen, no gate damage while frozen, no summon while frozen. |
| **B4 summons** | Count, type and positions at 8, 12 and 10 s (counted over a window, never on a first frame); `summoned` is true; the summon timer pauses while blocked. |
| **B5 HP bar** | hidden without a boss; name, fill and accessibility name follow damage; two rows when two bosses are alive; hidden after Restart. |
| **B6 extra offer** | menus on, Endless: a boss kill offers cards at once; `offers_made` and `next_card_kills` don't change; a threshold due on the same tick comes first. |
| **B7 cards on bosses** | Brittle, Frost Nova, Chain, Storm, Overload, Melt and Wildfire, one check each. |
| **B8 lock and bot** | a real mouse click picks a boss within 62 px; `encounter_bot.gd` steps 600 ticks with all three bosses present without a `SCRIPT ERROR`. That's the "balance tool keeps working" smoke test, since the tool itself is outside `run-all`. |

**Existing checks that change:**
- `test_modes`' new spawn-count run (from the 8c plan) now excludes enemies where `is_boss()` or `summoned` is true.
- I expect no other count to change: `arrow.gd`'s hit radius and the slime's immunity display read hooks that return the same constants, and every other Endless check ends before 120 s.
- `encounter_bot.gd`: boss branches are added to `e2_right` and to the new `ice_build` policy (Q10). The encounters have no bosses, so `test_encounter_bots` doesn't change.

## 6. Order of work inside run 8c

**Phase A, items 1–3, complete on their own:**
1. Spawn count, and removal of the HP growth.
2. Brittle and Frost Nova, with icons and tests.
3. Mouse lock, ring and `test_target_lock`.
4. `./scripts/run-all.sh evidence/a10-run8c/summary-a.txt` (expect 84 rows, `not as expected: 0`), then write a HANDOFF section for Phase A.

**This is the stopping point if time runs out.**

**Phase B, item 6:**
5. Base hooks (with exact defaults), then `run-all` as a check that nothing has moved.
6. Boss scripts and scenes, with the crown.
7. Main: scheduling, summons, the extra offer.
8. Boss HP bar.
9. Bot branches.
10. `test_bosses`.
11. Final import and `run-all` (87 rows) into `summary.txt`, the real save-folder snapshot, and the full HANDOFF.

If Phase B isn't clean by the end, I'll keep its unfinished files out of the scene graph: no scene is registered in `ENEMY_SCENES` and `BOSS_EVERY` isn't wired, so Phase A's state stays green. I'll report exactly what is missing.

## 7. Questions for you (my recommendation in bold)

1. If a boss is still alive at the next 120 s, does the next one wait? **No, it enters anyway, and the bars stack.**
2. Does a boss standing at the wall still summon? **Yes.**
3. While summoning is blocked, does its timer pause or reset? **It pauses.**
4. Frost on the Mother's 1.5 s freeze? **Scale it like the slime's: 2 / 2.5 / 3 s. Her 4 s immunity stays.**
5. Brittle and her frozen ×2: do they multiply? **Yes, (1 + 2b) × 2.**
6. First speeds? **Giant 15, Colossus 10, Mother 70 px/s.**
7. 2.2× body: raise the visuals 48 px so the bottom matches a normal enemy, and scale hit and pick radii (57 / 62 px)? **Yes.**
8. Does the Colossus's chilled doubling apply after High Voltage, and to Chain and Storm too? **Yes, it's 40 × HV × 2 everywhere.**
9. During a boss-kill offer, does the experience bar show its real progress (not full), with the same Mimi flow? **Yes.**
10. Add boss branches to the bot's `e2_right` and `ice_build` (Giant fire, Colossus ice then lightning, Mother ice then lightning)? **Yes; there are no bosses in the encounters, so they don't change.**
11. Do boss kills and summoned minions count as normal kills toward the thresholds? **Yes.**