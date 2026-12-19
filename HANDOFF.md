# HANDOFF — A10 run 8c (Revision 17 items 1-3 and 6), 2026-12-19

Written by Claude (Opus 5.5), build session for run 8c, plan approved by Rui (`sessions/a10/session-8c-plan.md`,
`sessions/a10/session-8c-replan.md`; answers in CHANGE-BRIEF.md Revision 17.8). Previous handoff (Revision 16):
`git show 361a0b7:HANDOFF.md`. Nothing was committed.

## Before any edit

`./scripts/run-all.sh evidence/a10-run8c/baseline.txt` → 81 rows, `not as expected: 0`, identical to
`evidence/a10-rev16/summary.txt` (`git diff --no-index` printed nothing). A first attempt was stopped by the shell's
10-minute background limit (my error: too short a timeout) and was rerun with a 2-hour limit; the rerun is the baseline.

## Phase A — items 1-3 (mouse target lock, Brittle and Frost Nova, spawn count)

### Files changed

- `godot/project.godot`: two input actions, `target_pick` (left mouse button) and `target_clear` (right mouse button).
- `godot/game/archer.gd`: `marked_target` (written only here), `aim_target()` (the mark while it is alive, on screen
  and in the 120° cone, otherwise `nearest_target()`, which is unchanged), `has_live_mark()`, `pick_at()` (nearest
  live enemy within its `pick_radius()` of the click, inclusive, ties to the lower `spawn_index`), `clear_mark()`; the
  mark clears on a right click, a left click on empty ground, the marked enemy's `died`, `Game.reset()` and `Game._end()`.
  The draw takes `aim_target()` instead of `nearest_target()` (`archer.gd` line of `var target := ...`).
- `godot/game/target_mark.gd` (new) + `World/TargetMark` in `godot/game/main.tscn` (before `SteeringDebug`, which stays
  last, as `test_presentation` P6 requires): the ring, presentation only, `PROCESS_MODE_ALWAYS`.
- `godot/game/scarecrow.gd`: `damage_taken_factor()` (Brittle: 1 + b chilled, 1 + 2b frozen, exactly 1.0 without the
  card) applied to every HP write: `hit()` (judged on the state before the hit), `conduct_hit()` (Chain, Storm),
  `overload_hit()`, the burning tick (through `_lose_hp()`); Frost Nova (`_frost_nova()`, `frost_nova_hit()`, signal
  `frost_novaed`); `pick_radius()` hook (28 px).
- `godot/game/run_mods.gd`: `brittle_bonus()`, `frost_nova_radius()`.
- `godot/game/tuning.gd`: cards `brittle` (0.2 / 0.35 / 0.5) and `frost_nova` (70 / 100 / 130 px) after `frost`;
  `FROZEN_BRITTLE_SCALE` 2, `FROST_NOVA_FX_TIME` 0.3, `MARK_PICK_RADIUS` 28; `ENDLESS_COUNT_START` 150,
  `ENDLESS_COUNT_STEP` 90, `endless_spawn_count(t)`; **removed** `ENDLESS_HP_GROWTH_START`, `ENDLESS_HP_GROWTH`,
  `endless_hp_factor()`.
- `godot/game/main.gd`: `spawn_scarecrow()` no longer writes `hp` (HP growth removed); `_endless_tick()` spawns
  `endless_spawn_count(elapsed)` members per event (each draws its type, then its x or pack x; timer x3 if any member
  was a slime pack; with one member the rng calls are the run-8b ones); `reset()` and `_end()` call `archer.clear_mark()`.
- `godot/effects/hit_fx.gd`, `godot/effects/hit_fx_spawner.gd`: `Kind.FROST_NOVA`, a pale ring growing to the radius in
  0.3 s.
- `godot/front/card_icon.gd`: icons for Brittle (cracked ice shard) and Frost Nova (ring of shards round a flake).
- `godot/tests/encounter_bot.gd`: element policy `ice_build` (used only by the balance tool).
- `godot/tools/balance_endless.gd`: an `ice` card policy (plays with `ice_build`); Brittle and Frost Nova appended to the
  other pick lists. Not run in this session (Revision 17.4's tuning is Claude's later step).
- `scripts/run-all.sh`: `test_target_lock` at 30, 60 and 144.
- New suite `godot/tests/test_target_lock.gd` (19 checks: actions, 28/29 px pick, nearest of two, the ring, the next
  draw on the mark, the cone fallback and return, every way the mark clears, clicks while paused and after the run ended,
  no clicks = `nearest_target()` on every tick, Encounter 2 with the left shield marked).
- New `.uid` files (must be committed with the scripts): `godot/game/target_mark.gd.uid`,
  `godot/tests/test_target_lock.gd.uid`.

### Changed specs (rewritten, not loosened)

| Test | Old | New |
|---|---|---|
| `test_cards` C9 | pool 15 cards, 13 at three levels | 17 cards, 15 at three levels, Brittle and Frost Nova at 3 |
| `test_cards` C1 | "the 14 others are" available | 16 |
| `test_cards` C6 | `available_cards().size() == 14` after Restart | 16 |
| `test_modes` | `endless_hp_factor` 1.0 to 210 s, 1.2 at 270, 1.6 at 390 | `endless_spawn_count` 1 at 0 / 149.98, 2 at 150 / 239.98, 3 at 240, 4 at 330 |

New checks: `test_modes` +2 (every Endless event brings `endless_spawn_count(t)` members, slimes in whole packs, events
of 1, 2 and 3 members seen; every enemy enters with its full `max_hp()`); `test_card_effects` +21 (Brittle Lv 0-3,
the immune slime, Chain, Overload, Storm; Frost Nova Lv 0-3, fire/lightning make none, a lethal ice hit still makes one).

### Commands and real results

```
./scripts/import.sh evidence/a10-run8c/import-a.log          # no ERROR/WARNING lines
./scripts/run-one.sh test_target_lock.gd 60 300               # first try 17/2 (see below), then 19 passed, 0 failed
./scripts/run-one.sh test_card_effects.gd 60 600              # 101 passed, 0 failed
./scripts/run-one.sh test_cards.gd 60 600                     # 46 passed, 0 failed
./scripts/run-one.sh test_modes.gd 60 600                     # 29 passed, 0 failed
./scripts/run-all.sh evidence/a10-run8c/summary-a.txt         # 84 rows, not as expected: 0, every errlines=0
```
The first `test_target_lock` run failed two checks of the new test itself:
- L7 compared the ring with a walking enemy. The ring is placed in `_process`, so it trailed by one tick (0.7 px). The
  check now uses an enemy at the wall and compares exactly.
- L9 asserted the iron untouched since 0 s. The archer had shot it before the click, and the draw in progress at the
  click keeps its target (Revision 17.8). The check now skips that one arrow and reads the iron's HP 60 ticks after the
  click.

`summary-a.txt` against `baseline.txt`: only `test_modes` 27→29, `test_card_effects` 80→101, and the 3 new rows.

### Log lines that changed (logs/, against the committed run-8b logs)

- `test_cards_*`: the pool and max-level INFO lines list the two new cards; with 17 cards the seeded draws differ
  (offer 1 is now Frost Nova, Sharp Arrows, Frost; C4's last card is Thick Gate; 45 further offers, 47 takes, Storm first
  offered at 702 kills; C8's cards taken). Every draw is still the predicted one. The C1/C6/C9 lines changed as listed above.
- `test_modes_*`: the replaced check, the new FIXTURE/INFO lines and the two new checks.
- `test_card_effects_*`: the BR and FN sections.
- `test_encounter_bots_*`: only `INFO wall clock` (62.4 → 66.1 s at 60).
- `test_scarecrow_walk_readback_60fps`: only the printed Sprite2D instance id (as in A9 step D, after new input actions
  and a new node).

### What run 8c Phase A does not do

No balance tuning (Revision 17.4, later, with `tools/balance_endless.gd`). Brittle with Burning is never tested because
Burning and Chilled never coexist (Revision 1.2); the factor is still applied on the burning tick.

## Phase B — item 6 (three bosses)

### Files changed

- `godot/game/scarecrow.gd`: boss hooks, each returning exactly the run-8b value for every existing enemy:
  `is_boss()`, `boss_name()`, `hit_radius()` (26), `burn_dps()` (4), `summon_every()` (0), `summon_blocked()`,
  `summon_type()`, `summon_count()`, `freeze_immunity_time()` (2); vars `hp_scale` (its setter sets `hp = max_hp()`
  in this script, so a boss has its scaled HP when it enters the tree), `summoned`, `summon_left`, `summons_done`;
  signal `summon_requested(type, count, n)`; `_tick_summon()` (bosses only; the timer pauses while blocked and
  runs at the wall). The burning tick uses `burn_dps()`.
- `godot/game/straw_giant.gd` (extends Scarecrow), `iron_colossus.gd` (extends Iron), `slime_mother.gd` (extends
  WaterSlime), and their scenes `straw_giant.tscn`, `iron_colossus.tscn`, `slime_mother.tscn` (each inherits its
  minion's scene; the visual node and StatusView are scaled 2.2 and raised 48 / 40.8 / 28.8 px so the bottom
  matches a normal enemy; a `Crown` node).
- `godot/game/enemy_body.gd`: `look = &"crown"` draws a gold crown.
- `godot/game/water_slime.gd`: the freeze uses `freeze_duration()` and the immunity `freeze_immunity_time()`
  (the same values for the slime; the Mother overrides them).
- `godot/game/status_view.gd`: the immunity display divides by `freeze_immunity_time()`; `body_rect()` maps the
  Colossus and the Mother to the iron and slime rectangles.
- `godot/game/arrow.gd`: hits within `s.hit_radius()` (26 for every enemy but a boss).
- `godot/game/tuning.gd`: the boss numbers (Revision 17.6/17.8 first numbers) and `boss_hp_scale(n)`.
- `godot/game/main.gd`: one `_spawn()` for every enemy (sets `hp_scale`, `summoned`; connects a boss's summons and
  death); `spawn_boss(kind, at)`; `draw_boss()`; `_boss_tick()` in Endless (a boss on the first tick at or after
  120, 240 ... s; kind and x from the new `boss_rng`, randomized once in `_ready()`, never reseeded by `reset()`);
  summon placement (`summon_position()`); `pending_boss_offers`, `offer_is_bonus` and `_offer_cards(bonus)` (a boss
  kill's offer never touches `offers_made` or `next_card_kills`; a threshold offer due on the same tick comes first);
  `reset()` zeroes the boss state.
- `godot/game/card_bar.gd`: during a boss offer the bar shows its real progress.
- `godot/game/boss_bar.gd` (new) + `HUD/BossBar` in `main.tscn`: one Label and drawn bar per live boss, oldest first,
  accessibility name "Boss: Straw Giant, 420 of 600 HP"; hidden with no boss.
- `godot/tests/encounter_bot.gd`: e2_right boss branches (Giant fire; Colossus ice, then lightning while chilled;
  Mother as a slime); `ice_build` treats the Colossus and the Mother like iron and slime.
- `godot/tests/test_modes.gd`: the Endless count check leaves bosses and summoned enemies out (they are not
  spawn-event members) and prints how many it left out.
- New suite `godot/tests/test_bosses.gd` (41 checks, B1-B8), in `run-all.sh` at 30, 60 and 144.
- New `.uid` files (commit them): `godot/game/boss_bar.gd.uid`, `straw_giant.gd.uid`, `iron_colossus.gd.uid`,
  `slime_mother.gd.uid`, `godot/tests/test_bosses.gd.uid` (plus Phase A's `target_mark.gd.uid`,
  `test_target_lock.gd.uid`).

### Commands and real results

```
./scripts/import.sh evidence/a10-run8c/import.log             # no ERROR/WARNING lines
./scripts/run-one.sh test_bosses.gd 60 600                     # 1st: parse errors (untyped := in the test); 2nd: 39/2;
                                                               # 3rd: 41 passed, 0 failed
./scripts/run-all.sh evidence/a10-run8c/summary.txt            # 87 rows, not as expected: 0, every errlines=0
```
What the second `test_bosses` run found, and the fixes (none loosens a check):
- `boss_bar.gd` read `game.enemies` in its `_ready()`, before Main's `@onready` vars exist: a SCRIPT ERROR that every
  suite loading `main.tscn` would have hit. It now finds `World/Enemies` by path.
- B1 read a boss's HP in `child_entered_tree`, before the boss's own `_ready()` had set its scaled HP (600 / 960).
  The source changed: the `hp_scale` setter sets HP at once, so a boss enters with its full scaled HP (now 960 / 960).
- B2 compared "full HP" after the hits (test bug), and B8 called `Array.map` over a freed boss (test bug; an
  `ERROR: Cannot convert argument` line in that run's log). Both were rewritten.
- The summon-time checks are measured from the boss's own spawn time (e0, printed: 0.0333 s at 60). The setup
  frames advance time by 2 ticks at 60 and 4 at 30.
After those fixes the import was not rerun. The fixes changed script bodies only, with no new class or file.

`summary.txt` against `summary-a.txt`: only the 3 `test_bosses` rows (41 each).

### Log lines that changed in Phase B

- `test_modes_*`: the count INFO line adds `not counted: { "bosses": 2, "summoned": 0 }`. At 30 fps the information-only
  chase-bot INFO line changed for seed 1 (LOST at 129.10 → 128.87 s): that run passes 120 s, so a boss now enters.
  That bot leaves `boss_rng` unseeded, so this INFO line can differ between runs after 120 s. It is not a check.
- `test_save_game_*`: only a backtrace line number of the expected save warning (`main.gd:115` → `main.gd:128`;
  main.gd grew).

### Not verified / open

- Nothing in this run was looked at on screen: the crown, the 2.2x bodies, the boss bar, the target ring and the
  Frost Nova ring are drawn but unseen (headless draws nothing). Rui's play decides.
- `tools/balance_endless.gd` was not run: this session may start Godot only through run-all/run-one/import. The bot
  it uses ran among the three bosses in B8 without error.
- The real save folder (`%APPDATA%\Godot\app_userdata\Mimic Keep`) is outside this session's allowed folders, so no
  outside snapshot was taken; `test_save_game`'s own before/after check of that folder passed at 30, 60 and 144.
- Known limitation (planned): a boss near the screen edge can show about 40 px of body off-screen (the A9 edge margin
  is measured at the centre). Bosses spawn at y −60; a summoned enemy can enter above the top edge.
- No balance numbers were tuned (Revision 17.4 is next).

## What the next run may rely on

- `./scripts/run-all.sh` → 87 rows, `not as expected: 0` (`evidence/a10-run8c/summary.txt`).
- Without cards, without a mouse click and before 120 s of Endless, every earlier number is unchanged: the
  encounters, the A5–A9 suites and the save format.
- Before 150 s, the Endless spawn sequence is the run-8b one, rng call for rng call.
