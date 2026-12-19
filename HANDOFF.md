# HANDOFF — A10 run 8b (Revision 15: shield durability, experience bar, Mimi spits the cards), 2026-12-18

Written by Claude (Opus 5.5), the run-8b build session (`sessions/a10/session-8b-build.jsonl`), from the
approved plan (`sessions/a10/session-8b-plan.jsonl`) and CHANGE-BRIEF.md Revision 15 items 1, 2 and 4.
Previous handoff (run 8): `git show c7f3961:HANDOFF.md`.

**Task:** Revision 15.1 (shield durability 40, every arrow chips 0.5 x its damage, burning 8/s), Revision 15.2
(experience bar at the bottom, Mimi's open lid, the cards' 0.6 s fly-in, the 0.5 s guard after it), Revision
15.4 (the new shield fact line, `shield_durability` as the contract name, the plan's answers). **Not in this
run:** any other enemy rule or number, the Endless ramp, card numbers or thresholds, teaching levels, sound,
export, other art.

## Result in one line

**Clean.** Baseline before any edit: `./scripts/run-all.sh evidence/a10-run8b/baseline-summary.txt` → 81 rows,
`not as expected: 0`, identical to `evidence/a10-run8/summary-claude-rerun.txt` (`git diff --no-index` empty).
After the change: `./scripts/run-all.sh evidence/a10-run8b/summary.txt` → **81 rows, `not as expected: 0`,
every row `errlines=0`**; no log has `SCRIPT ERROR`, `SHADER ERROR`, `Failed loading resource` or any `ERROR:`
line. Imports `evidence/a10-run8b/import-1.log` and `import-2.log`: no error line.

The **Encounter 2 gate held** (item 1 was finished and the bots rerun before any item-2 edit): on each of seeds
1–5, at 60, 30 and 144 fps, the right policy lost 8.33 / 1.33 / 10.83 / 18.75 / 16.50 HP and the wrong policy
lost the gate (100) at 44.0–45.6 s. `test_encounter_bots` 22 passed, 0 failed at each rate. No number changed.

## Files changed

Game:
- `godot/game/tuning.gd`: `SHIELD_BURN_TO_BREAK` removed; `SHIELD_DURABILITY` 40, `SHIELD_CHIP_FACTOR` 0.5,
  `SHIELD_BURN_DPS` 8 (Revision 15.1); `CARD_FLY_TIME` 0.6, `CARD_FLY_START_SCALE` 0.15 (Revision 15.2).
- `godot/game/shield_scarecrow.gd`: `shield_burn_left` → `shield_durability` (only this script writes it).
  `hit()` override: runs the base hit, then chips 0.5 x damage if the shield stood before and still stands (an
  Overload from the same hit may have blown it off). The burning tick removes 8/s. The arrow that breaks it
  spends its element on the shield (`_shield_falls()` clears the shield's burning; an ice chill stays).
  Chain/Storm/shock go through `conduct_hit()`, which a standing shield blocks, so they never chip.
- `godot/game/status_view.gd`, `godot/game/enemy_body.gd`: the bar over the head and the char read
  `1 - shield_durability / SHIELD_DURABILITY`. `display_state()` keys unchanged.
- `godot/front/enemy_card_screen.gd`: shield fact line "Arrows chip its shield; fire burns it faster." (Rui,
  Revision 15.4).
- `godot/game/card_bar.gd` (new) + `godot/game/main.tscn` (`HUD/CardBar`, y 708–720, full width, with a
  `Badge` Label): fills with kills from the last threshold to the next; full while an offer is open; its
  `accessibility_name` "Next card: k of n kills", the badge's "Cards taken: N"; visible only when
  `game.cards_enabled()`. Reads only; processes while paused.
- `godot/game/hud.gd`: the run-8 "Next card in N" status text removed.
- `godot/game/keep_view.gd`: processes while paused, but returns at once when the tree is paused with no
  offer, so the pause menu freezes Mimi as before. While an offer is open: `mimi_keep_open.png` with offset
  (0, -18), no blink, tremble kept. New read-only `is_mimi_open()` and `mouth_position()` (640, 690).
- `godot/game/run_menus.gd`: `card_fly_left`, `card_input_blocked()`, `cards_row`. An offer starts the 0.6 s
  fly-in (guard 0). `$Cards/Row` scales from 0.15 to 1 about the mouth point, using an ease-out (cubic).
  `$Cards/Row` is a plain Control's child, so no container resets its scale. When the fly-in ends the
  0.5 s guard starts. Keys are swallowed and cards can't be taken during both.

Tools (not run by `run-all.sh`): `godot/tools/capture_shield_burn.gd` sets `shield_durability` (it would not
parse with the removed constant); `godot/tools/capture_run7.gd` waits on `card_input_blocked()` instead of 40
frames.

Tests:
- `test_enemy_table.gd`, `test_element_effects.gd`, `test_card_effects.gd`: shield rows rewritten to Revision
  15.1 (table below) plus new checks.
- `test_cards.gd`: flow rewritten for the fly-in, the bar and Mimi (below). `test_front_door.gd`: the fact-line
  pin. `test_presentation.gd`: status fixture and badge fit (below). `cost_cards.gd`: waits on
  `card_input_blocked()` (measurement only; not rerun this run).
- New files to commit: `godot/game/card_bar.gd`, `godot/game/card_bar.gd.uid`,
  `godot/assets/sprites/keep/mimi_keep_open.png.import`.

## Changed expected values (Revision 15.1/15.2/15.4: rewritten, not loosened)

`test_enemy_table.gd` (the `shield_left` key became `durability`; a standing base is 40, was 5 s):

| Check | Old | New |
|---|---|---|
| shield [fire] / [lightning] / [ice] | shield_left 5 s | durability **35** |
| shield [ice,fire] / [ice,lightning] / [ice,ice] / [fire,fire] / [fire,lightning] / [fire,ice] | 5 s | **30** |
| fallen-shield setup (×9) "after one fire hit + 5 s" | 5 s of burning | 4.375 s (35 / 8); same condition |
| one fire hit: falls after | 300 ticks ±1 | **263** ticks ±1 |
| ice after 2 s of burning | 3 s left ±1 tick | durability **14** ± one tick of burning (8/60) |
| 1 s later, progress kept | == 3 s value | == 14 |
| fire on the chilled, put-out shield | left unchanged | **9** (the Melt arrow chips 5) |
| next fire hit: falls after | 180 ticks ("2 + 3 = 5 s") | chips to 4, falls **30** ticks later ±1 |
| when the shield falls | `shield_burn_left` 0 | `shield_durability` 0 |
| paused timers | `shield_burn_left` unchanged | `shield_durability` unchanged (7.0 at the pause) |

New in it (+6): burning removes 8 over 1 s; 7 lightning arrows leave 5; the 8th breaks it (hp 40, speed 45, not
burning); after it falls an arrow hits the body (40 → 30); a breaking fire arrow lights nothing; a breaking ice
arrow's 3 s chill stays. **115 → 121.**

`test_element_effects.gd`: status view "1.5 s later … shield **0.3** used" → **0.425** (chip 5 + 12 burnt of
40); "the put-out shield keeps its used part" **0.3** → **0.55** (+ the ice arrow's chip); `_shield_flames`
reads `shield_durability` (same rule). Count unchanged, 27.

`test_card_effects.gd`:
- **B1 Blaze:** "falls after 5 s" (standing 299, down 301) → standing at **262**, down by **264** (35 / 8 s),
  with Blaze Lv 3 the same as without it.
- Unchanged checks that now also assert the durability:
  - A5 Sharp Arrows: **34 / 33 / 32**.
  - V High Voltage: **35** (the arrow chips, the shock doesn't).
  - L Chain (two checks): **40**.
  - S Storm: **40**.
  - M Melt: **30**, and not burning or chilled.
- New A6 (+2): one Pierce Lv 1 arrow chips two standing shields to 35 / 35; one Multishot Lv 1 volley (2
  arrows) chips one to 30. **78 → 80.**

`test_cards.gd` (36 → 46):
- C1 "HUD status ends with `Next card in 1`" → "bar shows 9 of 10, name `Next card: 9 of 10 kills`, status has
  no `Next card`".
- C1 "within the 0.5 s guard (guard > 0 and t < 0.5)" is split into two checks with the same keys (Space ×5,
  D, Enter, P, Esc) and the same expectations: one **during the fly-in** (guard still 0) and one **within the
  guard** (guard > 0 after the keys).
- New:
  - the bar at the start: 0 of 10, badge 0, Mimi closed;
  - while offered: Mimi open and the bar 10 of 10;
  - row scale < 1 with fly-in time left and the guard 0;
  - the fly-in lasts 0.6 s (0.6167 measured at 60, ±2 frames), with scale exactly 1 at its end and the guard
    0 throughout;
  - the guard starts at 0.5 (0.5000) when the fly-in ends;
  - after the take: Mimi closed, bar `0 of 15`, badge "1";
  - after Restart: bar 0 of 10, badge 0, Mimi closed;
  - C7: no bar, Mimi never opens (×2 encounters).
- `_wait_guard()` waits on `card_input_blocked()`.

`test_front_door.gd`: FACTS[shield] "Its shield stops arrows until the shield burns away." → "Arrows chip its
shield; fire burns it faster." (count 58, unchanged).

`test_presentation.gd`: the fit fixture "… Burned down 999     Next card in 99" is removed, because that text no
longer exists. A fit check of the badge at "41" is added. `card_bar.gd` is added to the P9 no-`draw_string`
list (9 → 10 files). Count 30, unchanged.

## Commands and real results

```
./scripts/run-all.sh evidence/a10-run8b/baseline-summary.txt   # before any edit: 81 rows, not as expected: 0
./scripts/run-one.sh test_enemy_table.gd 60                     # 121 passed, 0 failed
./scripts/run-one.sh test_element_effects.gd 60                 # 27 passed, 0 failed
./scripts/run-one.sh test_card_effects.gd 60 600                # 80 passed, 0 failed
./scripts/run-one.sh test_encounter_bots.gd 60 1200             # 22 passed, 0 failed (gate, below)
./scripts/run-one.sh test_encounter_bots.gd 30 1200             # 22 passed, 0 failed
./scripts/run-one.sh test_encounter_bots.gd 144 1200            # 22 passed, 0 failed
./scripts/import.sh evidence/a10-run8b/import-1.log             # clean; created mimi_keep_open.png.import, card_bar.gd.uid
./scripts/run-one.sh test_cards.gd 60 600                       # 46 passed, 0 failed
./scripts/run-one.sh test_presentation.gd 60 300                # 30 passed, 0 failed
./scripts/run-one.sh test_front_door.gd 60 300                  # 58 passed, 0 failed
./scripts/run-all.sh evidence/a10-run8b/summary.txt             # 81 rows, not as expected: 0
./scripts/import.sh evidence/a10-run8b/import-2.log             # clean
```

`git diff --no-index` of the two summaries: only `test_enemy_table` 115→121, `test_cards` 36→46,
`test_card_effects` 78→80 (each at 30/60/144) changed. Every other row is identical.

Encounter 2 bot comparison (`logs/godot_test_encounter_bots_60fps.log`; 30 and 144 give the same losses):

| seed | right loss | wrong loss | rmove+wrongel | wrongmove+rel (info) | naive (info) |
|---|---|---|---|---|---|
| 1 | 8.33 | 100 (44.0 s) | 100 (27.5 s) | **0.00** (was 100) | 100 (39.5 s) |
| 2 | 1.33 (was 0.08) | 100 (44.0 s) | 100 | **0.00** (was 41.33) | 100 |
| 3 | 10.83 (was 1.92) | 100 (44.0 s) | 100 | **0.00** (was 100) | 100 |
| 4 | 18.75 (was 15.00) | 100 (44.5 s) | 100 | **0.00** (was 38.33) | 100 |
| 5 | 16.50 (was 13.50) | 100 (45.6 s) | 100 | **0.00** (was 43.92) | 100 |

Before run 8b the wrong policy's gate fell at 27.5 s; now it falls at 44–46 s, because its ice/fire arrows now
chip the shields (it breaks 3–4 of them). Seed 1 right was 7.00.

## Log diffs (`git diff --stat -- logs/`), every line explained

- `test_enemy_table` ×3, `test_element_effects` ×3, `test_card_effects` ×3, `test_cards` ×3: the rewritten and
  new checks above (labels, INFO lines, RESULT).
- `test_encounter_bots` ×3: every E2 RUN line (new losses, shield-fall times, kills, Space presses) and its
  PASS lines' numbers, the seed-1 replay line, and `INFO wall clock`. E1 lines unchanged (no shields in E1).
- `test_front_door` ×3: the shield fact line in the `CARD shield` and `A11Y … Fact` lines.
- `test_presentation` ×3:
  - the shield Fact FIT line (450 → 366 px, not judged);
  - two new Badge FIT lines (11 and 17 of 30 px);
  - the removed "Next card in 99" Status FIT line (787 px);
  - "51 → 52 Labels and Buttons read" (the badge);
  - P9 "9 → 10 files read".
- `test_modes` ×3: one information line only: "Endless, chase + fire only bot: seed 1 LOST at 55.03 s, kills
  12; seed 2 66.22 s, 16; seed 3 81.13 s, 23" → "70.83 s, 18; 73.72 s, 21; 82.52 s, 23". Endless has
  shields from 20 s, and a fire-only bot now breaks them with arrows. Not judged; the counts are unchanged.
- Not changed, though the plan expected it might: `test_scarecrow_walk_readback` (no instance-id line moved)
  and `test_save_game` (no backtrace line moved).

## Choices and measured facts Rui should see

1. **Encounter 2's lesson got weaker for one baseline.** "Wrong movement + right elements" (information only,
   not judged) now loses **0 HP on every seed** (was 38–100). The bot stays under the nearest shield but
   fires once and keeps shooting fire, and its arrows chip the shield, so it is no longer stuck. The judged
   rule (right ≤ ½ wrong, wrong ≥ 30) still holds with a wide margin, because repeating ice then fire still
   loses the gate. Worth seeing in play: with durability, "who first" matters less than "which element".
2. Breaking arrow: the element is spent on the shield. A fire arrow that breaks it lights neither the shield
   nor the body; an ice arrow's chill stays (tested).
3. The fly-in scales the whole card row about Mimi's mouth (640, 690) rather than each card, because the row's
   container resets its children's scale. Each card still moves from the mouth to its slot while growing.
   Card title and dim backdrop appear at once.
4. Mimi is drawn under the card screen's 60 % dim (the menus are canvas layer 5), so the open lid is visible
   but darkened while the cards are up. The bar is dimmed too.
5. The badge is a 30 px Label in a drawn orange disc just above the bar's left end (screen y about 684–714).

## What the next run may rely on

- `ShieldScarecrow.shield_durability` (0 = fallen) is the one shield value. `SHIELD_BURN_TO_BREAK` no longer
  exists.
- `RunMenus.card_input_blocked()` is true during the fly-in and the guard. Any helper that takes a card must
  wait on it, not on `card_guard_left` alone.
- `HUD/CardBar` (`fill()`, `accessibility_name`, `Badge`) and `Keep.is_mimi_open()` / `mouth_position()` are
  read-only and tested.
- Without cards and outside shields, every rule is unchanged (all other suites have identical counts).

## Unverified

- Nobody has seen the bar, the badge, Mimi's open lid or the fly-in, because headless draws nothing. The
  mouth point (640, 690) and the badge placement are guesses from the 96x120 render and need a window capture.
- The shield char now advances in steps of 5 per arrow as well as smoothly while burning. Nobody has looked
  at it.
- `cost_cards.gd` and `cost_effects.gd` were not rerun (measurements; `cost_cards` only changed its wait).
- `audit/` scripts were not run (untouched; `audit_enemies_in_play.gd` reads `is_shield_burning()` only).
- The outside-Godot snapshot of the real user:// folder was not taken. Inside Godot, `test_save_game` and
  `test_front_door` asserted the real folder unchanged at 30/60/144 (passed).
- `godot/shaders/`, `scripts/`, `teach/`, `audit/`: `git diff --stat HEAD` prints nothing for them.
  `scripts/check-session.sh` was not run.
- The plan-time HANDOFF/brief §4 wording "shield burn time left" stays in the brief's original text (Rui's);
  Revision 15.4 renames it to `shield_durability`.
