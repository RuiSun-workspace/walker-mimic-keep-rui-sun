Nearly done reading; writing up the plan now.

# Run 8 plan: cards and teaching levels (Revision 13)

This is a planning run, so I changed no files and ran nothing. As you instructed, today's result is `evidence/a10-look/summary.txt`: 78 rows, `not as expected: 0`, every row `errlines=0`.

After you approve, I would run:
1. `./scripts/import.sh evidence/a10-run8/import.log`. New scripts create `.uid` files, which must be committed (§10.3).
2. `./scripts/run-one.sh` on each changed or new suite at 60, then 30 and 144.
3. `./scripts/run-all.sh evidence/a10-run8/summary.txt`, which should then give 84 rows.

**The level save slots already exist.** `SaveStore.SLOTS` = `["level_1", "level_2", "encounter_1", "encounter_2"]` (`godot/game/save_store.gd:31`), and `test_save_file` F10 already loads a `level_1` record. The save format does not change.

## 1. Card numbers, and how each effect reaches its rule

**`tuning.gd`:** every `CARD_STANDIN_*` constant is replaced by:
- `CARD_THRESHOLDS := [10, 25, 45, 70, 100]` and `CARD_GAP_STEP := 5`
- `BLAZE_BURN_DURATION := 6.0`, `FROST_DURATION := 4.5`, `HIGH_VOLTAGE_FACTOR := 1.5`
- `CHAIN_RANGE := 160.0`, `QUICK_SHOT_INTERVAL := 0.5`, `SHARP_ARROW_DAMAGE := 13.0`
- `MEND := 20.0`, `MEND_2 := 40.0`, `THICK_GATE := 0.75`
- `CARD_POOL`: id → name, text, tier, requires

`CARD_OFFER_SIZE` and `CARD_INPUT_GUARD` stay as they are.

**Where the per-run modifiers live:** a new `game/run_mods.gd` (`class_name RunMods extends RefCounted`). It has six fields, and each default is the Tuning constant itself, so the values are exactly today's:

| Field | Default | After the card |
|---|---|---|
| `burn_duration` | `BURN_DURATION` (4.0) | Blaze: 6.0 |
| `chill_duration` | `CHILL_DURATION` (3.0) | Frost: 4.5 |
| `freeze_duration` | `FREEZE_DURATION` (3.0) | Frost: 4.5 |
| `conduction_factor` | 1.0 | High Voltage: 1.5 |
| `chain_lightning` | false | Chain Lightning: true |
| `fire_interval` | `FIRE_INTERVAL` (0.6) | Quick Shot: 0.5 |
| `arrow_damage` | `ARROW_DAMAGE` (10.0) | Sharp Arrows: 13.0 |

- `main.gd` owns one instance, `mods`. It is the only writer: `take_card()` sets fields and `reset()` puts the defaults back, mutating the same object in place.
- `main.gd` hands the reference to the archer once in `_ready()`, as it does with `arrows_parent`, and to each enemy at spawn, as it does with `spawn_index`. They only read it.
- Enemies already on the field share the reference, so a card taken mid-run applies to their next hit.
- **Clearing:** a restart clears the modifiers through `reset()`. Return to title frees Main, and the modifiers go with it.
- An enemy or archer with `mods == null` (any test that instances a scene directly) uses the Tuning constant. No card means `x * 1.0` or the constant itself, so a run without cards is bit-for-bit today's run.

**How each card reaches its rule** (all files under `godot/game/`):

| Card | Code change |
|---|---|
| Blaze | `scarecrow.gd` `ignite()`: `burn_time_left = _mods_burn()`. `SHIELD_BURN_TO_BREAK` is untouched. |
| Frost | `chill()` uses `chill_duration`. In `water_slime.gd`, `freeze_time_left` uses `freeze_duration`. `FREEZE_IMMUNITY` is untouched. |
| High Voltage | `iron.gd` and `water_slime.gd` `conduction_bonus()`: `IRON_CONDUCTION * factor` (20 → 30) and `SLIME_CONDUCTION * factor` (10 → 15). |
| Quick Shot | `archer.gd:42`: `fire_cooldown = mods.fire_interval`. With `DRAW_LEAD` 0.3 the cadence is 12 + 18 = 30 ticks, against 36 today. |
| Sharp Arrows | `archer.gd` `_fire_at` sets `arrow.damage = mods.arrow_damage`, next to `arrow.element`. `arrow.gd` gains `var damage := Tuning.ARROW_DAMAGE` and calls `s.hit(damage, element)`. Iron's 0.2 factor still applies inside `hit()` (13 → 2.6). The reaction stays +15, and a standing shield still takes 0. |
| Mend, Mend II, Thick Gate | Unchanged code paths (`gate_hp`, `gate_damage_factor` on `main.gd`). Only the constant names change. |

Breather is removed, along with its `spawn_timer` write.

## 2. Chain Lightning

- **Trigger:** inside `Scarecrow.hit()`, when `element == &"lightning"`, `bonus > 0` (a conducting hit, so iron or a slime) and `mods.chain_lightning`.
- **Finding the target:** it runs after the hit enemy's own damage and before `_check_death()`, so the chain still happens on a lethal hit. It looks through the group `"enemies"` for the nearest other enemy whose `enemy_type()` is `&"iron"` or `&"slime"`, that is not dead or queued for deletion, and whose `global_position.distance_to(self.global_position) <= CHAIN_RANGE`. A tie goes to the lower `spawn_index`.
- **What it deals:** the hit enemy calls a new public method on the target, `chain_hit()`. The target deals itself `conduction_bonus(&"lightning")`: iron 20 (30 with High Voltage), slime 10 (15).
  - No physical damage, no armour factor, no element effect.
  - It does not refresh or end a freeze, and it does not jump again (`chain_hit` never chains).
  - HP is still written only by the enemy's own script, through a public method.
- **What it shows:** the target emits a new signal, `chained(position)`. `ElementHitSpawner` places the existing `lightning_hit.tscn` with `conducted = true` under `World/Effects`. It does not emit `hit_taken`, so there is no A6 straw burst or impact.

## 3. The draw

- **Separate RNG:** `main.gd` gets `var card_rng := RandomNumberGenerator.new()`, randomized in `_ready()` and not reseeded by `reset()`. A test sets `game.card_rng.seed` after `start_mode()`, as it already does with `rng.seed`.
- **Picking the cards:** a static `Game.draw_cards(available, rng, k)` does a partial Fisher–Yates over `available_cards()` (pool order). It returns `min(3, n)` distinct cards, and an empty list when nothing is left, in which case there is no offer and no pause (today's rule).
- **Thresholds:** a static `Game.card_threshold(i)` gives 10, 25, 45, 70, 100, then 135, 175, 220, 270 and on. `next_card_kills` steps through it.
- **Proving the spawn sequence is unchanged:**
  - (a) `game.rng.state` is equal before and after every offer and every take.
  - (b) Endless with `rng.seed` fixed, spawning on, and kills made by `hit()` calls at fixed ticks. The list of `(spawn order, enemy_type, x, elapsed)` up to 60 s is identical across three runs: menus off (no cards), and card seeds 1 and 2 with a card taken at each offer.

## 4. Icons and text

`front/card_icon.gd` draws one icon per card from shapes only (no image files, no text):

| Card | Icon |
|---|---|
| Blaze | a large flame from `FlameShape.draw` with two small ones |
| Frost | a six-armed snowflake |
| High Voltage | a bolt |
| Chain Lightning | two small blobs joined by a zigzag |
| Quick Shot | an arrow with speed lines |
| Sharp Arrows | a big arrowhead with a glint |
| Mend, Mend II, Thick Gate | the existing cross, double cross and wall |

The hourglass is removed. The `(stand-in)` labels disappear. On screen the cards read:

| Name | One line |
|---|---|
| Blaze | Burning lasts 6 s instead of 4 |
| Frost | Chill and freeze last 4.5 s instead of 3 |
| High Voltage | Lightning conducts 50 % more: iron +30, slime +15 |
| Chain Lightning | Conducted lightning jumps once to the nearest iron or slime within 160 px |
| Quick Shot | An arrow every 0.5 s instead of 0.6 |
| Sharp Arrows | Arrows deal 13 instead of 10 |
| Mend | Gate +20 HP |
| Mend II | Gate +40 HP |
| Thick Gate | The gate takes 25 % less damage |

Each card's `accessibility_name` is "Name: text" and its icon's is "Name icon", the pattern in `run_menus.gd:116`.

## 5. Teaching levels, numbers for your approval

- **Modes:** `Mode.LEVEL_1` and `Mode.LEVEL_2` are appended after `ENDLESS`, so existing enum values do not change.
- **Saving:** `save_slot()` returns `"level_1"` / `"level_2"`.
- **Spawning:** both levels use the encounters' timed scheduler, which gains single `&"shield"` and `&"iron"` events. Each has a fixed seed, has `has_time_limit()` true, and offers no cards, because `cards_enabled()` stays ENDLESS-only.

| | Level 1 "straw and shields" | Level 2 "iron and slimes" | For comparison: Enc 1 / Enc 2 |
|---|---|---|---|
| Seed | 3 | 4 | 1 / 2 |
| Straw | every 6 s from 1 s (15) | — | 18 / 0 |
| Wooden shield | one at a time at 15, 35, 55, 75 s (4) | — | 0 / 8 |
| Iron | — | one at a time at 1, 31, 61 s (3) | 0 / 4 |
| Slime packs of 3 | — | 16, 46, 76 s (9 slimes) | 12 / 3 |
| Length, cards | 90 s, none | 90 s, none | 90 s, none |

**Title screen:**
- The Level 1 and Level 2 buttons are enabled and focusable, with `accessibility_name` "Level 1: straw and shields" and "Level 2: iron and slimes".
- New `Level1Record` and `Level2Record` labels use the existing "Cleared, best gate N / 100" and "Not cleared yet" text.
- Focus order becomes Level 1, Level 2, Encounter 1, Encounter 2, Endless, Settings, Quit (wraps). The title opens on Level 1 (see question Q5).

**Enemy fact card:** `enemy_card_screen.gd` lists `[scarecrow, shield]` for Level 1 and `[iron, slime]` for Level 2, using the Revision 7.2 lines unchanged.

## 6. Tests

All frame-counted suites run at 30, 60 and 144.

**`test_cards.gd` is rewritten (a changed spec, not a loosened check).** Its 23 stand-in checks assert:
- the pool order `[mend, breather, thick_gate]`;
- the `(stand-in)` names;
- Breather adding +5 s to the spawn timer;
- offers every 10 kills.

Revision 13 replaces all four. The flow checks are kept unchanged:
- the 0.5 s input guard;
- Space and Enter take a card without switching the element;
- A/D and ←/→ move along the card row and wrap;
- fewer than three cards are shown when fewer are left;
- nothing is offered once the pool is empty;
- a Restart clears the card state;
- no cards in the encounters, plus a new check that the two levels never offer cards.

The rest is restated:
- the threshold sequence;
- a seeded draw whose expected offer comes from `Game.draw_cards` with the same seed, plus the check that the three cards are distinct, available and not taken;
- a check that the names carry no "(stand-in)".

**New `test_card_effects.gd`.** It reads only §4 state: `hp`, `burn_time_left`, `chill_time_left`, `freeze_time_left`, `is_*()`, `enemy_type()`, the archer's `fired` signal, and Main's `gate_hp`, `kills`, `cards_taken`, `card_offer`, `next_card_kills` and `gate_damage_factor`. Cards are taken through `take_card()` on a real offer.
- **Blaze:** a fire hit gives `burn_time_left == 6.0`. A shield still falls after 5 s of burning (300 ticks).
- **Frost:**
  - chill is 4.5 on straw, shield and iron;
  - the slime's freeze is 4.5;
  - immunity is still 2 s after the thaw.
- **High Voltage:** a lightning hit takes iron by 2 + 30 and a slime by 10 + 15.
- **Chain Lightning:**
  - A second iron at 159 px takes exactly its conduction bonus. At 161 px it takes nothing.
  - Straw at 50 px is never chained.
  - With three conductors close together, only one other takes damage.
  - With High Voltage as well, the second enemy takes 30 (iron) or 15 (slime).
  - Without the card, no chaining.
  - Lethal primary still chains.
  - One `lightning_hit` with `conducted` is added for the chained enemy.
- **Quick Shot:** with one target in the cone, 30 ticks between `fired` signals, against 36 before.
- **Sharp Arrows:** a real arrow takes 13 from straw, 2.6 from iron, 0 from a standing shield, and 13 + 15 on a chilled straw scarecrow.
- **Mend, Mend II, Thick Gate:** as in today's C1–C3, with Mend II locked until Mend is taken.
- **Tiers:** over 200 card seeds, the first draw never contains Chain Lightning or Mend II. All seven tier-1 cards appear.
- **Threshold sequence** for `card_threshold(0..8)`: `[10, 25, 45, 70, 100, 135, 175, 220, 270]`, typed from the brief.
- **Separate RNG:** proofs (a) and (b) from §3.
- **Restart and return to title:** after restart (and in the new Main after a return to title), every value above is back to its default: 4.0, 3.0, 36 ticks, 22 on iron, no chain.

**New `test_levels.gd`:**
- `encounter_schedule(LEVEL_1/2)` equals the table above, typed from the brief.
- Spawned types are only {scarecrow, shield} or only {iron, slime}.
- The same seed gives the same first 31 s twice.
- A 90 s survival is a WON state and records its slot; no cards are offered at 12 or more kills.
- **Title path by real key events:** Space on Level 1 opens the enemy card listing scarecrow and shield, Space starts `LEVEL_1`, and the same for Level 2.
- Records and `accessibility_name`s are printed as A11Y lines.

**Earlier suites whose results or logs change, all explained by Revision 13:**
- **`test_cards`:** check count changes from 23.
- **`test_front_door`:** T1 is restated (levels enabled, focus starts on Level 1, the new Down/Up orders). T2 presses Down twice to reach Encounter 1, or `title.open()` takes a focus argument. A11Y lines gain the two record labels.
- **`test_presentation`:** P8's card fixture text "Stand-in: …" is replaced by the longest real card name and text from `CARD_POOL`, so the real text is fit-checked. The "N Labels and Buttons read" INFO count changes.
- **`godot/tools/capture_run7.gd:193`:** it reads `CARD_STANDIN_EVERY` and would no longer parse, so it moves to `card_threshold(0)`.
- Every other suite should be bit-for-bit unchanged apart from the known wall-clock lines.

**`run-all.sh`:** add `test_card_effects` and `test_levels` at 30, 60 and 144 (timeout 600) to the `game` list, making 84 rows.

**Must not change:**
- enemy rules and numbers, the encounters and the Endless ramp;
- the save format;
- `godot/shaders/` and `teach/`;
- `scripts/run-test.sh`;
- the Mode values 0–3.

## 7. Questions before I build

1. **Chain Lightning range:** is the 160 px measured from the struck enemy's centre, inclusive? May it reach an enemy above the top of the screen (y < 0), or only on-screen ones?
2. **Chain Lightning on a lethal hit:** does it still chain if the first hit kills that enemy? I propose yes.
3. **Displays after Blaze and Frost:** `burning_tint.gd`, `burning_embers_driver.gd` and `status_view.gd` divide by `BURN_DURATION`, `CHILL_DURATION` and `FREEZE_DURATION`. After Blaze or Frost the ratio stays at 1 for the first 2 s or 1.5 s. Should they divide by the run's duration instead? That is identical without cards, so the A6 pins are unchanged. Or leave them as they are?
4. **Teaching-level design:** do you approve the tables in §5, including the seeds 3 and 4 and the button names? For "easier than the encounters", I propose printing the bot's right and naive policies on seeds 1–5 for information. The only pass/fail check would be that the right policy never loses the gate. Is that enough, or do you want a stricter check?
5. **Title focus:** should the title open on Level 1 (my recommendation for new players), or stay on Encounter 1 so fewer `test_front_door` checks change?
6. **HUD:** §2.7 asks for "kills until the next card" on the HUD. It is not in Revision 13; add it now, or leave it for later?

When this plan is implemented, HANDOFF.md gets the real output.