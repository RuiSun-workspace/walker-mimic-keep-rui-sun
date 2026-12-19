Run 8c is built and clean: the full check set gives **87 rows, `not as expected: 0`**, and every row has 0 error lines. Nothing is committed.

| Run | Rows | Not as expected | Summary |
|---|---|---|---|
| Baseline, before any edit | 81 | 0 | `evidence/a10-run8c/baseline.txt`, identical to `evidence/a10-rev16/summary.txt` |
| After Phase A (items 1–3) | 84 | 0 | `evidence/a10-run8c/summary-a.txt` |
| After Phase B (item 6), after the import | 87 | 0 | `evidence/a10-run8c/summary.txt` |

My first baseline run was cut off by a 10-minute background limit I set too short; I reran it.

**Phase A (mouse lock, Brittle and Frost Nova, spawn count)**
- **Mouse lock:** left click marks an enemy within 28 px and right click clears it. The archer aims at the mark while it is alive, on screen and in the cone; otherwise it aims at the nearest enemy, as before. `nearest_target()` is unchanged.
- **New suite `test_target_lock`:** 19 checks at 30/60/144, with real mouse clicks.
- **Brittle** is applied in one place that every source of damage goes through. Without the card the factor is exactly 1.0, and a check confirms the old numbers with `==`.
- **Frost Nova** applies each enemy type's own ice rule to its neighbours. It deals no damage, doesn't chip shields and never chains.
- **Spawn count:** each Endless spawn event now brings 1 enemy before 150 s and one more every 90 s after. The HP growth is gone.
- **Changed specs, each listed old → new in HANDOFF.md:**
  - `test_cards`: pool 15 → 17 cards, 14 → 16 available.
  - `test_modes`: the `endless_hp_factor` check is replaced by an `endless_spawn_count` check.
  - Counts: `test_modes` 27 → 29, `test_card_effects` 80 → 101.

**Phase B (three bosses)**
- Straw Giant, Iron Colossus and Slime Mother extend their minions' scripts and scenes, with a 2.2× body and a crown.
- In Endless a boss arrives every 120 s, drawn by its own `boss_rng`; the spawn and card RNGs are untouched.
- The game now has a boss HP bar, and a boss kill opens an extra card offer without moving the kill thresholds.
- **New suite `test_bosses`:** 41 checks at 30/60/144.
- Its first runs found one real bug, which I fixed: the boss bar read the enemy list before Main was ready. That would have put a SCRIPT ERROR in every suite. I also fixed the source of a timing issue: a boss now has its scaled HP the moment it enters. The other failures were mistakes in my own new tests. No check was loosened.

**Logs:** every changed line in `logs/` is explained in HANDOFF.md. Besides the planned results, the differences are:
- the different seeded card draws (17 cards instead of 15);
- a printed wall-clock time and a printed Sprite2D instance id;
- a backtrace line number in `test_save_game`;
- one information-only bot line in `test_modes` at 30 fps.

That bot line now passes 120 s and meets a boss with an unseeded `boss_rng`, so it can vary between runs. It is not a check.

**Not verified**
- **Looks:** nothing was seen on screen (headless draws nothing): the crown, the boss bodies, the boss bar, the target ring and the Frost Nova ring are untested by eye.
- **Balance tool:** `tools/balance_endless.gd` wasn't run, because this session may only start Godot through the three scripts. The bot it uses did play among all three bosses without error.
- **Real save folder:** it is outside the folders this session may read, so I took no outside snapshot. `test_save_game`'s own before/after check of it passed at all three rates.
- **Deviations from the plan:**
  - I skipped the plan's extra full run between adding the boss hooks and the boss scripts; the final full run covers it.
  - A few small fixes came after the import. They changed script bodies only, with no new classes.

**New files to commit, with their `.uid` files:** `target_mark.gd`, `boss_bar.gd`, `straw_giant.gd/.tscn`, `iron_colossus.gd/.tscn`, `slime_mother.gd/.tscn`, `test_target_lock.gd`, `test_bosses.gd`, plus the new logs and `evidence/a10-run8c/`.

HANDOFF.md is rewritten for run 8c.