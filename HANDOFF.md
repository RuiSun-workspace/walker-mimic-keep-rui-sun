# HANDOFF — A10 Revision 16 (Endless and card numbers), 2026-12-19

Written by Claude (Opus 5.5), interactively in Rui's main session (no separate agent run: a numbers-only
change, measured with a bot and gated like every run). Previous handoff (run 8b): `git show a629d07:HANDOFF.md`.

**Task:** CHANGE-BRIEF.md Revision 16, from Rui's play of run 8b ("所有的数值都偏低"; 8–10 cards and 5–6 minute
runs with some synergy; the first card at 5 kills). **Not changed:** any enemy rule, the encounters, the shield,
the card rules (only their numbers), the save format, art, sound.

## Files changed

- `godot/game/tuning.gd`: card thresholds `[5, 12, 20, 30, 42]` with `CARD_GAP_STEP` 2; `HV_SHOCK` 8; card values
  and one-line texts for Pierce, Quick Shot, Sharp Arrows, Blaze, Wildfire, Frost, High Voltage, Chain Lightning,
  Storm, Melt, Overload, Repairer and Thick Gate (table in Revision 16.3); the Endless ramp (`ENDLESS_INTERVAL_START`
  4.0, `_DROP` 100, `_MIN` 0.45, unlocks shield 30 / iron 90 / slime 110 s); new `ENDLESS_HP_GROWTH_START` 210,
  `ENDLESS_HP_GROWTH` 0.2 and `endless_hp_factor(t)`.
- `godot/game/main.gd`: `spawn_scarecrow()` sets `hp = max_hp() x endless_hp_factor(elapsed)` in Endless only.
- `godot/tools/balance_endless.gd` (new): the balance measurement (a printed fixture, not a test; not in run-all).
- Tests, rewritten to Revision 16 as a changed spec (no check deleted or loosened):
  - `test_cards.gd`: `THRESHOLDS_BRIEF` 10, 25, 45, 70, 100, 135, 175, 220, 270 → 5, 12, 20, 30, 42, 56, 72, 90, 110;
    C1 "9 kills / 9 of 10 / fill 0.9 / 10 of 10 / next at 25 / 0 of 15" → "4 kills / 4 of 5 / 0.8 / 5 of 5 / 12 /
    0 of 7"; C2 kills to 25 → 12; C6 "0 of 10" → "0 of 5".
  - `test_card_effects.gd`: B1 Blaze fixture hits for 0 physical (Blaze 16 s would otherwise kill the straw before
    the read; the checked rule is unchanged); V fallen shield 10 + 5 → 10 + 8; L layouts and expected losses for
    2/3/5 jumps within 160/220/280 px, effect count = struck enemies; L with HV 15 / 5 → 18 / 8; S Storm period
    6 → 4 s, discharge iron 40 → 50, straw 10 → 20, second discharge 360 → 240 ticks and the straw dead after two
    shocks (was 20 HP left); O Overload Lv 1 neighbour 20 → 30.
  - `test_modes.gd`: `endless_interval` 3.0/2.0/1.0/0.6 → 4.0/3.0/2.0/1.0/0.45; new `endless_hp_factor` check; the
    100 s window now expects straw, shield and iron and no slime (slime unlocks at 110 s; was "all four by 100 s").

## Commands and real results

```
source scripts/scratch-env.sh && godot --headless --fixed-fps 60 --path godot --script res://tools/balance_endless.gd -- 900 7
./scripts/import.sh evidence/a10-rev16/import-2.log
./scripts/run-all.sh evidence/a10-rev16/summary.txt
```
- First run-all on the new numbers, before the test rewrites: `not as expected: 9` (test_modes 2 failed,
  test_cards 10–11 failed, test_card_effects 8 failed and one SCRIPT ERROR from the Blaze fixture's straw dying),
  kept in `evidence/a10-rev16/summary-first.txt` and `evidence/a10-rev16/first-failures/`.
- Quick Shot Lv 3 was first 0.28 s; A4 measured 20 ticks (0.333 s), the bow's fastest release, so Lv 3 became
  0.33 s (Revision 16.3).
- Final: import clean (`import-2.log`, 0 error lines); `run-all.sh` → **81 rows, `not as expected: 0`**
  (`evidence/a10-rev16/summary.txt`); the real save folder unchanged (95 files, `real-save-folder-before.txt` =
  `-after.txt`). A first "after" snapshot was taken by mistake with APPDATA still pointing at the scratch folder
  (`source scripts/scratch-env.sh` ran first in that command); it was retaken from the real path.
- Balance (`balance-after.txt`, seeds 1–7, cap 900 s): lightning build median 336 s / 11 cards (243–379 s);
  fire build 280 s / 8 cards (218–335 s); random picks 242 s / 7 cards (190–314 s). Before Revision 16 (seeds 1–3):
  median 69 s and 1 card for every policy.

## What the next task may rely on

- A run without cards is unchanged except in Endless: the encounters, the earlier suites and the save format
  are as in run 8b.
- Balance (bot, not human): `evidence/a10-rev16/balance-after.txt`.

## Unverified

- No human has played these numbers. The bot moves and switches elements perfectly and has no reaction time;
  Rui's play decides.
- Mimi's card moment is still hard to notice in play; the Overload and Storm looks are unchanged (later).
