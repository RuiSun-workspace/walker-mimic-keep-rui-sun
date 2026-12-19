# Run 8b plan: CHANGE-BRIEF Revision 15, items 1 and 2

This was a read-only planning session. I edited nothing and started no Godot process.

**Today's result:** I used `evidence/a10-run8/summary-claude-rerun.txt` as instructed: 81 rows, `not as expected: 0`. The rows this task touches are `test_enemy_table` 115, `test_element_effects` 27, `test_encounter_bots` 22, `test_front_door` 58, `test_cards` 36, `test_presentation` 30 and `test_card_effects` 78, each at 30/60/144 with `errlines=0`.

**What I read:** CLAUDE.md, the brief including Revision 15, HANDOFF.md (run 8), the summary above, and the scripts and tests this task touches. I did not read README.md or GDD.md in full, because this task doesn't touch them.

---

## Item 1: shield durability

### Where durability lives

`godot/game/tuning.gd`:
- Remove `SHIELD_BURN_TO_BREAK`.
- Add `SHIELD_DURABILITY := 40.0`, `SHIELD_CHIP_FACTOR := 0.5` and `SHIELD_BURN_DPS := 8.0`, each commented "Revision 15.1".

`godot/game/shield_scarecrow.gd`:
- `shield_burn_left` becomes **`shield_durability`**, starting at 40. Only this script writes it (Q5).
- `is_shield_standing()` is `shield_durability > 0`.

### Every path that touches a standing shield

| Path | Change |
|---|---|
| **Arrow hit** (fire, ice, lightning; Melt; every Multishot, Pierce and Homing arrow, since each one calls `hit(damage, element)`) | `ShieldScarecrow` overrides `hit()`. It notes whether the shield stands, calls `super` (the body still takes 0 through `physical_factor`, and fire, ice and Melt follow today's shield rules), then chips `SHIELD_CHIP_FACTOR × damage` (5, or 6/7/8 with Sharp Arrows) if the shield still stands. At 0 or below it calls `_shield_falls()`. |
| **Burning tick** (`_tick_statuses`) | `shield_durability -= SHIELD_BURN_DPS × delta`, falling at or below `BURN_END_EPSILON`. 40 / 8 = 5 s, so burning alone is still 300 ticks. Blaze doesn't touch it. |
| **Ice quench** | Unchanged. The burning stops, the durability already lost stays lost, the enemy is chilled, and the ice arrow chips 5 like any arrow. |
| **Chain jump, Storm, High Voltage shock** | Unchanged. `conduction_bonus()` is 0 while the shield stands, so `conduct_hit()` returns early. These don't go through `hit()`, so they never chip. |
| **Overload** | Unchanged. `overload_hit()` blows the shield off (durability 0) and the body takes 0. If the struck shield's own lightning arrow triggers the burst, the shield has already fallen, so no chip follows. |
| **Wildfire** | Unchanged (`can_catch_wildfire()` is "not standing"). |
| **The arrow that breaks the shield** | Its element is spent on the shield: the body takes 0 and isn't lit. Ice's chill stays, because the chill belongs to the enemy, as today (Q2). |
| **Bar over its head** (`status_view.gd:60`) and **char look** (`enemy_body.gd:165-167`) | Both become `1 - shield_durability / SHIELD_DURABILITY`. `display_state()` keeps its keys. `shield_embers_driver.gd` is unchanged (it reads `is_shield_burning()`). |
| **`tools/capture_shield_burn.gd`** | Sets `shield_durability` instead (40 × 0.6, 0.2, 0.4). It isn't run by `run-all.sh`. |

### Existing rows that change (a changed spec, rewritten, not loosened)

Each shield cell in `test_enemy_table` also has a "never burning and chilled at once" companion check, which stays unchanged.

**`test_enemy_table.gd`**
- `_snap` / `_base`: the `shield_left` key reads `shield_durability`. A standing base is 40 (was 5 s); a fallen one is 0.

| Check | Old | New |
|---|---|---|
| shield [fire] | shield_left 5 | durability **35** |
| shield [lightning] | 5 | **35** |
| shield [ice] | 5 | **35** |
| shield [ice, fire] (O2 trap) | 5 | **30** |
| shield [ice, lightning] | 5 | **30** |
| shield [ice, ice] | 5 | **30** |
| shield [fire, fire] | 5 | **30** |
| shield [fire, lightning] | 5 | **30** |
| shield [fire, ice] | 5 | **30** |
| "shield fell after one fire hit + 5 s" (×9, label only) | 5 s | 4.375 s; the condition (fallen base) is unchanged |
| one fire hit: shield falls after… | 300 ticks ±1 | (40−5)/8 = 4.375 s, **263** ticks ±1 |
| ice after 2 s of burning | 3 s left ±1 tick | durability **14** (35 − 16 − 5) ± 8 × tick |
| 1 s later, progress kept | == left (3 s) | == left (14) |
| fire on the chilled, put-out shield (Melt, not relit) | left unchanged | **9** (the Melt arrow chips 5) |
| next fire hit: falls after… | 180 ticks, "2 + 3 = 5 s" | chips to 4, falls after **30** ticks ±1 |
| when the shield falls | `shield_burn_left` 0 | `shield_durability` 0 |
| paused timers | reads `shield_burn_left` | reads `shield_durability`; same rule |

New checks in the same file:
- Burning alone: −8 over 60 ticks (±1 tick).
- 7 lightning arrows leave the shield standing at 5; the 8th breaks it (hp 40, speed 45, not burning).
- A fire arrow as the breaking arrow: body not lit, shield not burning.

**`test_element_effects.gd`**

| Check | Old | New |
|---|---|---|
| `_status_view` "1.5 s later … shield 0.3 used" | 0.3 | **0.425** (chip 5 + 12 burnt = 17/40) |
| "the put-out shield keeps its used part" | 0.3 | **0.55** (+ the ice chip, 22/40) |
| `_shield_flames` "progress unchanged" | `shield_burn_left` | `shield_durability`; same rule |

**`test_card_effects.gd`**
- **B1 Blaze, rewritten:** the shield used to stand at 299 ticks and be down at 301. Now it is down **263 ±1** ticks after one fire hit, with Blaze Lv 3 the same as without it.
- These checks don't change, but each gets a durability check added:
  - A5 Sharp Arrows: the standing shield is at **34 / 33 / 32**.
  - V High Voltage: **35** (the arrow chips, the shock doesn't).
  - L Chain: **40**.
  - S Storm: **40**.
  - M Melt: **30**.
- New: one Multishot Lv 1 volley and one Pierce arrow at standing shields, where every arrow chips.
- W, O and the V fallen-shield check still pass with their timing and keep their expected values.

**`test_cards.gd:478`:** comment only ("its 5 s shield burn"). The code still works; it is just faster.

### Encounter 2

1. Implement item 1 first.
2. Run `./scripts/run-one.sh test_encounter_bots.gd 60`, then 30 and 144 as in `run-all.sh`.
3. The existing pass rule applies to each of seeds 1–5: right loss ≤ 0.5 × wrong loss, and wrong loss ≥ 30. The checks stay unchanged.
4. **If any seed fails, the run stops there.** It leaves the uncommitted edits in place, keeps the failing logs under `evidence/a10-run8b/`, changes no number and starts no item-2 work.

My hand estimate, which is not a measurement: the wrong policy now breaks each shield in about 8 arrows instead of never. It then still feeds iron 7 per ice-and-fire pair while the iron deals 10/s at the wall, so the claim probably holds. Only the rerun decides.

---

## Item 2: experience bar and Mimi

### The bar: new `HUD/CardBar` in `main.tscn`, script `game/card_bar.gd` (new)

- It is a `Control` in the HUD, which runs while paused. It spans the full width at y 708–720 and draws its fill.
- A `Label` badge at its left shows `game.cards_taken.size()`.
- It reads only:
  - `game.kills` and `game.next_card_kills`;
  - `game.offers_made`, with `Tuning.card_threshold(offers_made - 1)`, or 0, as the previous threshold;
  - `game.card_offer`;
  - `game.cards_enabled()`.
- k = kills − previous threshold, n = next − previous. While an offer is open, the bar shows full (n of n) until a card is taken (Q6).
- Its `accessibility_name` is `"Next card: k of n kills"`, updated every frame.
- It is visible only when `cards_enabled()`: hidden in both encounters, in `main.tscn` alone and in the previews.
- **"Next card in N" goes away:** `hud.gd:59-61` is removed.

### Mimi: `game/keep_view.gd`, still the only writer of Mimi's sprite

- `process_mode = ALWAYS`.
- If the tree is paused and there is no offer, it returns early, so the pause menu freezes Mimi exactly as now.
- While `game.card_offer` is not empty: the texture is `mimi_keep_open.png`, offset 18 px up, with no blink. The tremble below 33 % gate HP continues.
- When the offer clears (card taken, restart, quit), Mimi goes back to the normal frames. There is no other state to keep, so "closed after" follows by construction.
- New read-only queries: `is_mimi_open()` and `mouth_position()` (one constant, about (640, 690), to be judged in a capture).

### The 0.6 s fly-in: `game/run_menus.gd`

- New `Tuning.CARD_FLY_TIME := 0.6`.
- `_on_card_offered()` sets `card_fly_left = 0.6` and leaves `card_guard_left = 0`.
- `_process` already runs while paused. It counts the fly time down. When the fly time reaches 0, it sets `card_guard_left = CARD_INPUT_GUARD`, so **the guard starts after the fly-in**.
- The animation: each card `Button` gets `pivot_offset` = the mouth position − the button's global position, and its `scale` eases out from 0.15 to 1. Scaling about that pivot moves the card from the mouth to its slot as it grows, without fighting the container's layout. No Tween, so it is deterministic and readable.
- `_input` and `_on_card_pressed` treat the fly time like the guard: every key is swallowed and no card is taken.
- New read-only `card_input_blocked()`.

### Flow checks that change timing

`test_front_door` has none; it never opens a level-up card. The changes are:

- **`test_cards` C1, HUD check:** "status ends with `Next card in 1`" becomes "the bar's accessibility name is `Next card: 9 of 10 kills` and the status line has no `Next card`".
- **`test_cards` C1, guard check:** "within the 0.5 s guard (guard_at > 0, t < 0.5)" splits in two, both with the same keys (Space ×5, D, Enter, P, Esc) and the same expectations:
  1. During the fly-in (fly time > 0, guard still 0).
  2. During the 0.5 s guard that starts when the fly ends (guard == 0.5 at that moment).
- **Wait helpers** in `test_cards._wait_guard()`, `test_card_effects.gd:140`, `cost_cards.gd:59` and `tools/capture_run7.gd:197` now wait out the fly-in too. This is harness timing only; no expected value changes.
- **`test_presentation.gd:551`:** the fit fixture with "…Next card in 99" is replaced by the Endless line the HUD can now show, plus a fit check for the badge Label.
- **New checks in `test_cards`:**
  - the bar's fill and name follow kills at 0, 9 and 10;
  - while the offer is open: Mimi open, bar full, card scale < 1 during the fly and exactly 1 at its end;
  - after the take: Mimi closed, bar `0 of 15`, badge "1";
  - C8 encounters: bar hidden and Mimi never open;
  - Restart clears all of it.

Expected `run-all.sh` row count: still 81, because no new suite is added; the counts inside suites rise.

## What must not change

- Every rule and number outside the shield, including Revision 2.3, 14.5 (Melt: shield blocks, no ignite, ends the chill) and 14.7 (Overload blows the shield off).
- The Endless ramp, card numbers and thresholds, the card RNG, the encounter tables, the save format.
- `godot/shaders/`, `teach/`, `scripts/run-test.sh`, `audit/`.
- The A6 burst counts and `ShieldEmbers.is_emitting()`.
- One writer per property: durability is written only by `shield_scarecrow.gd`; Mimi's sprite only by `keep_view.gd`; the bar writes nothing of the game.

## Commands the build run would use

```
./scripts/run-all.sh evidence/a10-run8b/baseline-summary.txt   # before any edit: expect 81 rows, 0
./scripts/import.sh evidence/a10-run8b/import-1.log            # also creates mimi_keep_open.png.import, card_bar.gd.uid (commit both)
./scripts/run-one.sh test_enemy_table.gd 30|60|144
./scripts/run-one.sh test_element_effects.gd 30|60|144
./scripts/run-one.sh test_card_effects.gd 30|60|144 600
./scripts/run-one.sh test_encounter_bots.gd 60  (then 30, 144)  # gate: stop here if any seed fails
./scripts/run-one.sh test_cards.gd 30|60|144 600
./scripts/run-one.sh test_presentation.gd 60 300
./scripts/run-all.sh evidence/a10-run8b/summary.txt            # 81 rows, not as expected: 0
./scripts/import.sh evidence/a10-run8b/import-2.log
```

Any other log difference is listed and explained in HANDOFF.md. Expected: a printed Sprite2D instance id in `test_scarecrow_walk_readback`, because `main.tscn` gains a node; and backtrace line numbers in `test_save_game`. A window capture of the fly-in and the bar is a human check.

## Questions for Rui (my recommendation after each)

1. **Enemy fact line (yours, Revision 7.2):** "Its shield stops arrows until the shield burns away." is now false, and `test_front_door.gd:20` pins it. → Recommend you give a new line, for example "Its shield takes the arrows until arrows or fire break it." I won't change it without your words; until then the old line stays.
2. **The arrow that breaks the shield:** → its element is spent on the shield (body 0, not lit); an ice arrow's chill stays on the enemy.
3. **Run order:** → item 1 and the bot rerun first, and stop before item 2 if any seed fails (the brief's "stops and reports" read literally).
4. **The bar covers Mimi's bottom 12 px** (Mimi shows from y 650; the bar is at 708–720). → Accept it. The open lid lifts Mimi 18 px, so the mouth stays clear.
5. **Test-contract name:** §4's "shield burn time left" becomes `shield_durability`. → Rename it; keeping the old name for a durability value would mislead.
6. **While the cards are open:** → the bar stays full until a card is taken; Mimi doesn't blink while open but still trembles if the gate is low.