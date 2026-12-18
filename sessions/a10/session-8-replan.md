# Run 8 plan, revised for Revision 14: card levels

This is still a planning run: no files were changed and nothing was run. Revision 13 §1 (the thresholds) stands. The teaching levels and their tests are dropped from this run. Because the levels are deferred, the title, its focus order and `test_front_door` T1 stay exactly as they are.

## 1. Card levels and the draw

**One table in `tuning.gd`.** It replaces every `CARD_STANDIN_*` constant. `CARD_OFFER_SIZE` and `CARD_INPUT_GUARD` stay.

```gdscript
const CARD_THRESHOLDS: Array[int] = [10, 25, 45, 70, 100]   # then each gap +CARD_GAP_STEP
const CARD_GAP_STEP := 5
const CARDS := {   # id -> name, max level, requirement {id: level}, value per level, text per level
  &"pierce":   {"name": "Pierce", "max": 3, "requires": {}, "values": [1, 2, 3], "text": [...]},
  ...
  &"storm":    {"name": "Storm", "max": 1, "requires": {&"high_voltage": 3, &"chain_lightning": 3}, "values": [6.0], ...},
}
```

The values per level are the Revision 14 table:

| Card | Value | Lv 1 | Lv 2 | Lv 3 |
|---|---|---|---|---|
| Pierce | extra enemies | 1 | 2 | 3 |
| Multishot | arrows | 2 | 3 | 5 |
| Homing | — (one level) | 1 | | |
| Quick Shot | interval, s | 0.52 | 0.45 | 0.38 |
| Sharp Arrows | physical damage | 12 | 14 | 16 |
| Blaze | burn, s | 5 | 6 | 7 |
| Wildfire | spread radius, px | 50 | 70 | 90 |
| Frost | chill and freeze, s | 3.5 | 4 | 4.5 |
| High Voltage | shock / conduction factor | shock 5 | ×1.5 | ×2.0 |
| Chain Lightning | jumps / range, px | 1 / 120 | 2 / 160 | 3 / 200 |
| Storm | period, s | 6 | | |
| Repairer | repair, HP/s | 1 | 1.5 | 2 |
| Thick Gate | damage factor | 0.85 | 0.75 | 0.65 |

Other constants: `WILDFIRE_CHECK := 1.0` and `HV_SHOCK := 5.0`.

**Where each card's level lives:**
- `main.gd` owns `card_levels: Dictionary` (id → int). It is written only by `take_card()` and `reset()`.
- A new `game/run_mods.gd` (`RunMods`, RefCounted) is the read side. Main hands it to the archer in `_ready()` and to each enemy at spawn, as it already does with `arrows_parent` and `spawn_index`.
- `RunMods` has getters such as `burn_duration()`, `chill_duration()`, `arrow_damage()` and `fire_interval()`. At level 0 each getter returns the existing Tuning constant itself (`Tuning.BURN_DURATION`, …), and factors are exactly 1.0.
- Code that runs without a Main (a `mods == null` enemy, or an archer outside Main) uses the constants.
- **Result: a run without cards (every encounter, every existing test) does exactly what it does today.**

**Taking a card.** `take_card(id)` checks that the card is on offer and raises `card_levels[id]` by 1. Thick Gate sets `gate_damage_factor`. Everything else is read through `RunMods`. A restart (`reset()`) clears `card_levels`, `gate_damage_factor`, the storm and wildfire timers, and the repairer. A return to title frees Main.

**The draw:**
- `available_cards()` lists cards with level below their max whose `requires` levels are met, in table order. That is how Storm appears only after High Voltage Lv 3 and Chain Lightning Lv 3.
- A static `Game.draw_cards(avail, rng, k)` does a partial Fisher–Yates and returns min(3, n) distinct cards. With none available there is no offer and no pause.
- `card_rng` is a separate `RandomNumberGenerator`. It is randomized in `_ready()` and not reseeded by `reset()`. A test sets `game.card_rng.seed` after `start_mode()`.
- A static `Game.card_threshold(i)` gives 10, 25, 45, 70, 100, 135, 175, 220, 270, …

## 2. Each card's rule, where it lives, and its display

- **Pierce** (`arrow.gd`):
  - The arrow keeps an `_hit_ids` set. After a hit it keeps flying with the same velocity.
  - It may hit up to 1 + N distinct enemies, never one already in its set, and at most one per tick.
  - Each hit is a full `hit(damage, element)`.
  - Display: the existing arrow, unchanged.
- **Multishot** (`archer.gd _fire_at`):
  - The volley is fired around the aim direction; the angles are question Q1.
  - Every arrow has full damage, the release-time element, and the same Pierce and Homing.
  - `fired` is emitted once per arrow.
- **Homing** (`arrow.gd`):
  - The archer passes its `locked_target` to the arrow. Each tick the velocity turns toward the target by at most `HOMING_TURN` (proposed 270°/s) and keeps its speed of 900.
  - If the target is dead or invalid, or after the arrow's first hit, the arrow flies straight.
  - There is no retargeting (question Q2).
- **Quick Shot** (`archer.gd:42`): `fire_cooldown = mods.fire_interval()`.
  - With `DRAW_LEAD` 0.3 and an 18-tick draw, the cadence is ceil((interval − 0.3) × 60) + 18 ticks: 32 / 27 / 23 ticks.
  - 0.52 s does not land on a tick, so it plays as 0.533 s. I report this rather than change the number.
- **Sharp Arrows:** the archer sets `arrow.damage = mods.arrow_damage()` at release, as it does with `element`. `arrow.gd` calls `hit(damage, element)`. Iron's 0.2 factor still applies inside `hit()` (16 → 3.2), a standing shield still takes 0, and the reaction stays +15.
- **Blaze, Frost** (`scarecrow.gd ignite()`, `chill()`; `water_slime.gd` freeze):
  - Durations come from `RunMods`. Freeze immunity (2 s) and `SHIELD_BURN_TO_BREAK` (5 s) are untouched.
  - Displays (Revision 14.4): `burning_tint.gd`, `burning_embers_driver.gd` and `status_view.gd` divide by the enemy's current duration getter instead of the constant. Without cards that is the same constant.
- **Wildfire** (`scarecrow.gd`, the enemy's own timer):
  - While an enemy is burning (`is_burning()`, which is the body's Burning; a standing shield's fire is a different state), a `_spread_left` countdown fires every 1.0 s from ignition.
  - At each check it calls `ignite()` on every other enemy that is a straw scarecrow, burning-capable, not burning, and within the radius (centre to centre, inclusive).
  - A standing shield never catches. HP and status still change only through the target's public `ignite()`.
  - Newly lit scarecrows spread in turn. Whether a fallen-shield scarecrow counts, and what happens to chilled ones, are questions Q4 and Q5.
  - Display: the existing burning look on the newly lit scarecrow.
- **High Voltage:**
  - Lv 1: `conduction_bonus(&"lightning")` on straw returns `HV_SHOCK` (5).
  - Lv 2 and Lv 3: iron and slime conduction × 1.5 / × 2.0 (iron 30 / 40, slime 15 / 20).
  - Display: `struck(…, conducted = bonus > 0)`, so a shocked scarecrow shows the conducting lightning look.
  - What the shock does at Lv 2 and Lv 3, and on a shield, is question Q3.
- **Chain Lightning** (`scarecrow.gd hit()`):
  - On an arrow's conducting lightning hit, start from the struck enemy. Up to N times, jump to the nearest on-screen enemy (0 ≤ x ≤ 1280, 0 ≤ y ≤ 720) within range that is not dead and not already in this chain, measured from the last struck centre (inclusive). Ties go to the lower `spawn_index`.
  - The targets are iron and slimes, plus scarecrows when High Voltage ≥ 1.
  - The target's public `chain_hit()` deals its own `conduction_bonus(&"lightning")`. There is no physical damage, element effect or further chain.
  - A lethal first hit still chains (Revision 14.4).
  - Display: a new signal `chained(position)` puts the existing `lightning_hit.tscn` (`conducted = true`) in `World/Effects`. It does not emit `hit_taken`, so there is no A6 straw burst.
- **Storm** (`main.gd` timer, physics time):
  - Every 6 s from when it is taken, Main calls the public `storm_hit()` on every on-screen live enemy.
  - Each enemy deals itself `conduction_bonus(&"lightning")`. At High Voltage Lv 3 that is iron 40, slime 20 and the shock on straw (question Q3).
  - It does not chain and does not apply element effects.
  - Display: `chained` on each enemy (the same conducting lightning effect), plus a 0.15 s pale screen flash in `World/HitFx` (presentation only, question Q6).
- **Repairer** (`main.gd`, still the only writer of `gate_hp`):
  - Each PLAYING tick: `gate_hp = minf(gate_hp + rate * delta, GATE_HP)`. It does not run while paused or after the run ends.
  - Display: a new `game/repairer_view.gd` Node2D on the wall walk beside the gate (proposed x 700, y 590). It draws a small worker with a hammer swing, is visible only when the level is above 0, and reads the level only.
- **Thick Gate:** `gate_damage_factor` 0.85 / 0.75 / 0.65, on the existing path at `main.gd:394`.
- **HUD** (Revision 14.4): the Endless status line gains "Next card in N" (kills).

## 3. Icons and text

`front/card_icon.gd` has one `_draw` branch per id, drawn shapes only, no text:

| Card | Icon |
|---|---|
| Pierce | an arrow through two discs |
| Multishot | three arrows in a fan |
| Homing | an arrow on a curved dashed path to a target ring |
| Quick Shot | an arrow with speed lines |
| Sharp Arrows | a large arrowhead with a glint |
| Blaze | `FlameShape.draw`, large |
| Wildfire | three small flames in a row |
| Frost | a six-armed snowflake |
| High Voltage | a bolt in a ring |
| Chain Lightning | three blobs joined by a zigzag |
| Storm | a cloud with three bolts |
| Repairer | a hammer over a brick |
| Thick Gate | the existing wall, with a plate |

- **Name line:** "Pierce  Lv 2", showing the level the card would become.
- **Text line:** what that level does, for example "Arrows pass through 2 enemies".
- **`accessibility_name`:** "Pierce, level 2: Arrows pass through 2 enemies". The icon's is "Pierce icon".
- **Text width:** `test_presentation` P8 fit-checks the longest real name and text.

## 4. Performance

- **Multishot Lv 3 × Quick Shot Lv 3** is about 13 arrows/s, so roughly 10 alive at once. Each arrow checks every enemy each tick (O(arrows × enemies)).
- **Storm** strikes every enemy at once and adds one effect node per enemy.
- **New measurement script `tests/cost_cards.gd`:** modelled on `cost_effects.gd`, which I will read first. It is not added to `run-all.sh`.
  - Run as `./scripts/run-one.sh cost_cards.gd 60 300`.
  - Endless field held at 60 enemies, every card at max (Storm included), 1200 ticks.
  - Prints physics frame time (`Time.get_ticks_usec`) mean, p95 and max, with cards and without, plus the peak counts of arrows, `World/Effects` and `World/HitFx` nodes.
- **Not measured:** headless draws nothing, so GPU and draw cost is a human check in play.

## 5. Tests

Every new or changed suite below runs at 30, 60 and 144 through `run-one.sh` / `run-all.sh`.

**`test_cards.gd`, rewritten (a changed spec, not a loosened check).** Its stand-in checks change because Revision 14 replaced them:
- the pool order `[mend, breather, thick_gate]`;
- the `(stand-in)` names;
- Mend +20 and Mend II +40;
- Breather +5 s;
- the threshold every 10 kills;
- `cards_taken`.

It keeps unchanged:
- the 0.5 s input guard (Space ×5, D, Enter, P, Esc take nothing);
- Space taking a card without switching the element (§10.5 #1);
- A/D and ←/→ moving along the card row and wrapping;
- the run frozen while the card screen is open;
- fewer than three cards shown when fewer are left;
- no offer and no pause when nothing is left;
- a pause-menu Restart clearing the card state;
- no cards in Encounter 1 or 2.

It adds:
- `card_threshold(0..8)` = `[10, 25, 45, 70, 100, 135, 175, 220, 270]`, typed from the brief, and `next_card_kills` following it in play;
- a seeded offer equal to `draw_cards` with the same seed, three distinct cards that are all available;
- taking a held card raises its level, a card at max is never offered, and the "Lv n" text matches;
- over 300 card seeds, Storm is never offered until High Voltage Lv 3 and Chain Lightning Lv 3, then it is offered;
- `rng.state` is unchanged across every offer and take;
- an Endless spawn list `(order, type, x, elapsed)` up to 60 s that is identical with menus off, card seed 1 and card seed 2.

**New `test_card_effects.gd`.** It reads only §4 state (`hp`, the time-left variables, `is_*()`, `enemy_type()`, `position`, Main's `gate_hp`, `card_levels`, `kills`, and the archer's `fired` signal). Each level is set through real offers and `take_card()`.
- **Each level's number:**
  - burn 5 / 6 / 7;
  - chill and freeze 3.5 / 4 / 4.5, with immunity still 2;
  - the shield still falls at 5 s;
  - straw damage 12 / 14 / 16, and 3.2 on iron at Lv 3;
  - cadence 32 / 27 / 23 ticks;
  - gate loss at the wall × 0.85 / 0.75 / 0.65;
  - repair +1 / 1.5 / 2 HP per 60 ticks, capped at 100.
- **Pierce:** a column of 4 scarecrows takes 1 + N hits, never the same enemy twice.
- **Multishot:** 2 / 3 / 5 arrows per release at the agreed angles, each with full damage and the release-time element.
- **Homing:** an arrow released at a moving target hits a target that a straight arrow misses. If the target dies, the arrow flies straight.
- **Wildfire:**
  - spreads at exactly 50 px but not at 51 (and so on for 70 and 90);
  - spreads only at 1 s steps;
  - never to iron, slimes or a standing shield.
- **High Voltage:** shock +5 on straw, iron 2 + 30 / 2 + 40.
- **Chain Lightning:**
  - 1 / 2 / 3 jumps;
  - the range edge at 120, 160 and 200 inclusive;
  - no enemy twice in one chain;
  - off-screen enemies skipped;
  - a lethal first hit still chains;
  - one conducting effect per jump.
- **Storm:** on-screen enemies take their bonus every 360 ticks and off-screen ones take nothing.
- **Restart:** every value is back to its default after a restart.
- **Without cards:** the numbers are the damage table's (the existing suites pin these too).

**`test_presentation`:** P8's card fixture text is replaced by the longest real card text, and its Endless status fixture gains "Next card in 999". Its INFO label count may change.

**`run-all.sh`:** add `test_card_effects:30:600`, `:60:600` and `:144:600`, making 81 rows.

**Earlier logs that could change:**
- `test_cards`: counts change, explained above.
- `test_presentation`: P8 widths and the INFO count.
- `test_front_door`: its Endless end-screen section could reach 10 kills, and the offer it would then see is now random. I will check whether it does.
- `godot/tools/capture_run7.gd:193` reads `CARD_STANDIN_EVERY` and moves to `card_threshold(0)`.
- Everything else should be identical apart from the known wall-clock lines, because cards are off in every other suite.

**Commands after approval:**
```
./scripts/import.sh evidence/a10-run8/import.log
./scripts/run-one.sh test_card_effects.gd 60 600
./scripts/run-one.sh test_cards.gd 60 600
./scripts/run-all.sh evidence/a10-run8/summary.txt
./scripts/run-one.sh cost_cards.gd 60 300
```
I will save the real user:// folder listing before and after, then rewrite HANDOFF.md.

## 6. Questions before I build

1. **Multishot angles.** Lv 1 is "2 arrows" and only Lv 2 and Lv 3 say "in a fan". Should Lv 1 be two parallel arrows 10 px apart, or ±5°? For Lv 2 I propose 0° and ±8°; for Lv 3, 0°, ±8° and ±16°.
2. **Homing.** Is a 270°/s turn rate acceptable? When the target dies, should the arrow fly straight (my proposal) or turn to the nearest enemy? In a Multishot volley, do all arrows home on the one locked target?
3. **High Voltage shock.**
   - Which scarecrows: straw only, or also a shield scarecrow whose shield has fallen?
   - Does a standing shield block the shock (it blocks physical damage)?
   - Is the shock multiplied at Lv 2 and Lv 3 (5 → 7.5 → 10), or does it stay 5?
   - Does a shocked scarecrow start a chain? Revision 14.3 says "may jump to scarecrows" but not "may start from one".
4. **Wildfire targets.** Does a shield scarecrow whose shield has fallen count as "straw" for spreading and catching?
5. **Wildfire and chill.** Should it skip a chilled scarecrow (Burning and Chilled never coexist, Revision 1.2), or use the reaction (+15, chill ends)? I propose skip.
6. **Storm.** Does it trigger Chain Lightning? I propose no. Is a pale screen flash all right as its look? Does the 6 s timer start when the card is taken?
7. **Pierce and Chain Lightning.** Does each conducting hit by a piercing arrow start its own chain? I propose yes.
8. **Repairer position.** Is the drawn worker at about x 700 on the wall walk acceptable, or should it go somewhere else near the gate?