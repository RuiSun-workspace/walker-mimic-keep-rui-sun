I've read everything for this plan and changed nothing. Per your instructions I ran no tests. Today's baseline is `evidence/a10-rev16/summary.txt`: **81 rows, `not as expected: 0`**, no error lines. Before building I would run `./scripts/import.sh` and `./scripts/run-all.sh`, and stop if anything fails.

# Plan for run 8c (Revision 17, items 1–3)

## 1. Mouse target lock

**Input actions** (`godot/project.godot`): two new actions, `target_pick` (left mouse button) and `target_clear` (right mouse button). In A9, adding an action changed one log only by a printed instance id. If that happens again I'll explain the diff.

**Who reads the click:** `archer.gd`, in its existing `_unhandled_input`. The archer already owns targeting, and this keeps the lock to one writer.
- A new property, `marked_target: Scarecrow`, is written only by `archer.gd`.
- **Naming:** I'm not using `locked_target_choice()`, because `locked_target` already means the target a shot was drawn on (A7 §5.3). The new names are `marked_target` (property) and `aim_target()` (read-only: what the next draw will pick).
- **How it finds the enemy:**
  - The click position is converted to world coordinates with `get_canvas_transform().affine_inverse() * event.position`.
  - It searches the `"enemies"` group for enemies that are alive, not queued for deletion, and within `Tuning.MARK_PICK_RADIUS` = 28 px of the click (inclusive).
  - The nearest one wins; a tie goes to the lower `spawn_index`.
  - If none is found, the mark is cleared.
- **Uncertainty:** I'm fairly sure, but haven't checked, how headless mode sizes the window under `canvas_items` stretch. The first lock check will print both transforms and prove that a click on an enemy's screen position actually picks it.

**Each tick** (`archer.gd:61`): `var target := nearest_target()` becomes `aim_target()`.
- `aim_target()` returns the mark if it is alive, on screen and inside the 120° cone (the same test as `_target_held()`). Otherwise it returns `nearest_target()`.
- `nearest_target()` itself doesn't change. A mark outside the cone stays set and is used again once it enters the cone.
- A shot already being drawn keeps its target (Q1).

**The ring:** a new node, `World/TargetMark` (`game/target_mark.gd`, a Node2D added as World's last child, so CrowdSteering stays first).
- It reads `archer.marked_target`, draws a ring with `draw_arc`, and writes only its own `position` and `visible`.
- It uses `PROCESS_MODE_ALWAYS`, so it hides correctly after a run ends while World is disabled.

**Every way the lock clears:**
- right click;
- left click on empty ground;
- the marked enemy's `died` signal (the archer connects to it when marking; the lock clears in the same call, not a tick later);
- `Game.reset()`, which also covers Restart and Retry, through a new `archer.clear_mark()` (same pattern as `reset_element()`);
- `Game._end()`, through `clear_mark()`;
- quitting to the title, because the Game node is freed.

**Clicks while paused or after the run ends:** the archer doesn't process then, so `_unhandled_input` never runs (the same mechanism that already blocks Space). Mouse clicks on Buttons are consumed by the GUI before `_unhandled_input`, so they work as before. The controls visible during play (`ElementDisk`, `CardBar`, labels) all ignore the mouse.

**Archer tests that could notice:** `test_archer_*`, `test_pins_a7`, `test_wall_targeting`, `test_element_input`, `test_encounter_bots` and `test_steering_game`. None send mouse events, so the mark stays null and `aim_target()` returns `nearest_target()`'s result on the same tick. Their counts should be identical.

## 2. Brittle

- **Card data:** `Tuning.CARDS[&"brittle"]`, values `[0.2, 0.35, 0.5]`. `RunMods.brittle_bonus()` returns 0.0 without the card.
- **Where it applies:** a new `Scarecrow.damage_taken_factor()` = 1 + bonus × (2 if frozen, 1 if chilled, else 0). A frozen slime is never chilled (O3), so the double bonus is exact.
- **Every source is covered**, because there are only four places that write `hp`. All four go through one new `_lose_hp(amount)` that multiplies by the factor:

  | HP write | Covers |
  |---|---|
  | `hit()` `scarecrow.gd:178` | arrows and reactions, including Melt |
  | `conduct_hit()` :204 | Chain Lightning and Storm |
  | `overload_hit()` :215 (shield override calls super) | Overload |
  | burning tick :309 | Burning |

- **No card means exactly the old numbers:** multiplying by 1.0 is exact in IEEE 754, so every earlier value stays bit-identical. The tests check this with `==`.
- **Edge cases:**
  - Inside `hit()` the factor is taken from the enemy's state **before** the hit (Q2).
  - A standing shield still takes 0, because `physical_factor` is 0.
  - Shield chip is not boosted (Q3).

## 3. Frost Nova

- **Card data:** values (radius) `[70, 100, 130]` px. `RunMods.frost_nova_radius()` returns 0.0 without the card.
- **When it fires:** in `Scarecrow.hit()`, every ice arrow hit runs `_frost_nova()`. That includes a lethal hit, a hit on a frozen slime, and each Pierce or Multishot hit.
- **Who it reaches:** every other enemy that is alive, not queued for deletion, on screen, and within the radius measured centre to centre (inclusive). Each one gets a new public `frost_nova_hit()`.
- **What `frost_nova_hit()` does:** it is `_apply_element(&"ice")` with no damage and no chip. So each enemy type keeps its own ice rule unchanged:

  | Enemy | Effect |
  |---|---|
  | Straw | puts out a burn, then chills (Revision 1.2) |
  | Standing shield | puts out a burning shield, then chills; durability untouched |
  | Iron | chills |
  | Slime, not immune | freezes |
  | Slime, immune | chills (O4) |
  | Slime, frozen | nothing; the freeze keeps its remaining time (Revision 2.2) |

- **It never chains or repeats:** `frost_nova_hit()` doesn't call `hit()` or `_frost_nova()`, and fire and lightning arrows never trigger a nova.
- **Look:** a presentation-only signal, `frost_novaed(pos, radius)`, and a pale ring in `World/HitFx` (Q7).

## 4. Spawn count instead of HP growth

- **The count:** `Tuning.endless_spawn_count(t)` gives 1 before 150 s, then 2 + floor((t − 150)/90): 2 from 150 s, 3 from 240 s, 4 from 330 s, and so on.
- **The spawn event:** `_endless_tick` repeats the existing per-member draw n times: a type, then either an x (single enemy) or a pack (slime).
  - The timer advances once by the interval, × `PACK_TIMER_SCALE` if any member was a slime pack.
  - With n = 1 this is exactly today's code and today's sequence of `rng` calls, so everything before 150 s is unchanged.
- **Removed** (`endless_hp_factor` goes): `ENDLESS_HP_GROWTH_START`, `ENDLESS_HP_GROWTH`, `endless_hp_factor()`, and `main.gd:284-285`. The factor was 1.0 before 210 s, so nothing earlier changes.
- **Changed spec in `test_modes`:** the `endless_hp_factor` check is replaced by an `endless_spawn_count` check at 0, 149.98, 150, 239.98, 240 and 330 s.
- **New run check in `test_modes`:**
  - Setup: Endless, seed 3, gate damage off, archer disabled; the test kills each enemy with `hit()`; the run goes to 245 s.
  - The check: on each spawn tick, the non-slime count plus slimes ÷ 3 equals `endless_spawn_count(t)`, and the slime count is a multiple of 3.

## 5. Tests

- **New `tests/test_target_lock.gd`**, added to `run-all.sh` at 30, 60 and 144 fps. Clicks are real `InputEventMouseButton` events sent through `Input.parse_input_event`, and the fixture is printed. It checks:
  - a left click at 28 px picks the enemy, and at 29 px it doesn't;
  - the nearest of two enemies is picked;
  - the next draw aims at the mark even when another enemy is nearer;
  - outside the cone it falls back to nearest, and returns to the mark when it re-enters;
  - each way the lock clears: right click, empty left click, death, Restart, end of run;
  - clicks while paused or after the run ends change nothing;
  - the ring is visible exactly while there is a mark, and sits on it;
  - with no clicks, `aim_target()` equals `nearest_target()` on every tick;
  - Encounter 2 with a mark: arrows go to the marked iron.
- **`test_card_effects`:**
  - Brittle at levels 0–3: chilled straw, frozen slime (double), a chilled slime during freeze immunity (single bonus), chilled iron, chilled standing shield (0, chip still 5), Melt, Chain, Storm, Overload, and the state-before-the-hit rule. Level 0 is checked with `==`.
  - Frost Nova at levels 0–3: at the radius vs 1 px beyond, each enemy type, a burning straw and a burning shield put out, the frozen slime's time kept, no neighbour HP or durability lost, no recursion across a line of enemies, no nova from fire or lightning.
- **`test_cards` (changed spec):**
  - C9 pool 15 → 17, and icons drawn for every card;
  - C6 `available_cards().size()` 14 → 16;
  - C3 already computes its total from the table (47 takes, under its 60 limit);
  - C8 builds its card list from the table.
- **`front/card_icon.gd`:** a Brittle icon (cracked ice shard) and a Frost Nova icon (ring of shards), both added to `DRAWN`. `test_presentation`'s text-fit loop covers the new texts automatically.
- **`tools/balance_endless.gd`:** a new `&"ice"` pick list, plus an element policy `ice_build` in `tests/encounter_bot.gd` (Q9). The existing policies are untouched. The tool is not in `run-all`, and running it is your item-4 step, not this run.

## 6. What must not change

- every earlier count, except the changed specs listed above;
- the encounters (no cards, no new spawn rule) and the bot comparison;
- the Endless sequence before 150 s;
- `nearest_target()`;
- keyboard-only play;
- the save format;
- `godot/shaders/`, `teach/`, `scripts/run-test.sh`.

## 7. Commands after approval

- `./scripts/import.sh evidence/a10-run8c/import.log` (new scripts produce `.uid` files, which must be committed);
- then `./scripts/run-all.sh evidence/a10-run8c/summary.txt`, expecting 84 rows and `not as expected: 0`;
- a snapshot of the real save folder before and after.

## Questions for you (my recommendation in bold)

1. If a mark is set while a shot is being drawn, does that shot switch to it? **No, the next draw uses it (at most about 0.3 s later).**
2. Is Brittle judged on the state before the hit? **Yes: Melt on a chilled enemy gets the bonus; the ice hit that first chills or freezes it doesn't.**
3. Does Brittle increase shield chip? **No, chip is durability, not damage.**
4. Brittle on Burning can never happen, because Burning and Chilled never exist together (ice puts fire out, Wildfire skips chilled enemies). **Keep that rule; the code path still applies the factor.**
5. Does Frost Nova put out burning neighbours, like an ice hit? **Yes (keeps Revision 1.2). Note that this works against Overload, which needs a burning target.**
6. Does Frost Nova reach only on-screen enemies, measured centre to centre and inclusive, like Chain Lightning? **Yes.**
7. Frost Nova's look? **A pale ring that expands for 0.3 s; you judge it in play.**
8. In a multi-enemy spawn event, how are members chosen? **Each member draws its own type and x; the timer is × 3 if any member was a slime pack.**
9. How does the balance bot play an ice build? **Ice on any target that is neither chilled nor frozen; otherwise fire on straw and fallen shields, lightning on iron and slimes.**
10. Does the mouse lock work in every mode, including the encounters and `main.tscn` on its own? **Yes, it's a control, not a card.**