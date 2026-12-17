# HANDOFF — A10 run 4 (Modes), 2026-12-17

Written by the run-4 build session (Claude, Opus 5.5). Task: CHANGE-BRIEF.md §12 run 4 with Revision 4:
a mode on Main, Encounter 1, Encounter 2, Endless (no cards, no saving), and the §5 bot strategy
comparison as a test. Plan: `sessions/a10/session-4-plan.*`; Rui's answers are brief Revision 4.
Nothing was committed. Run 2's handoff is at `git show HEAD:HANDOFF.md` (run 3 was the audit, no handoff).

## Start-of-run check

`./scripts/run-all.sh <scratchpad>/pre-summary.txt` before any edit: 59 rows, `not as expected: 0`,
`diff` against `evidence/a10-run2/summary.txt` printed nothing, `git diff --stat -- logs/` listed no file
(only git's CRLF warnings).

## Deviations from the approved plan (read these first)

1. **Q10 fallback not used.** `test_encounter_bots` takes 26–66 s of wall clock per rate (printed in its
   log), so it is not slow: `run-all.sh` runs it at 30, 60 and 144 like every frame-counted suite,
   rather than at 60 only. Its 30/144 logs are in `logs/` with the others.
2. **One test fixture bug, caught and fixed.** The first `test_modes` run at 60 had 1 FAIL: Encounter 2
   spawn #2 got x 1113.03759765625, want 1113.03765869141. An enemy's `position` is a `Vector2`, which
   stores single-precision floats, so `cx + 400` loses digits; my expected value was double precision.
   The check now rounds the independently computed expected x through `Vector2(x, 0).x` before the exact
   comparison (same for the prototype check). The expected values still come from the test's own
   RandomNumberGenerator, not from `main.gd`. After the fix: 26/26 at every rate.
3. Files were written with the editor tools (a `cp` from the scratchpad was refused by the sandbox);
   the content is what was drafted.
4. `scripts/check-session.sh` needs the session's `.jsonl`, so I ran its git checks directly (below).

## Files changed

| File | Change |
|---|---|
| `godot/game/main.gd` | `enum Mode { PROTOTYPE, ENCOUNTER_1, ENCOUNTER_2, ENDLESS }`, `var mode` (default PROTOTYPE), `start_mode(m)` (the only writer: sets mode, calls `reset()`), `mode_name()`, `has_time_limit()`, static `encounter_schedule(m)`, `_encounter_tick()`, `_endless_tick()`, `_endless_type()`. `_spawn_pack()` now calls a new `_place_pack()` (same rng draw, same spawns). `reset()` seeds rng with the encounter's seed in ENCOUNTER_1/2 only. The PROTOTYPE branch of `_physics_process` is today's spawning block word for word, including `spawn_table` |
| `godot/game/tuning.gd` | appended: `ENCOUNTER_1_SEED` 1, `ENC1_SCARECROW_FIRST` 1, `ENC1_SCARECROW_EVERY` 3, `ENC1_SLIME_PACK_TIMES` [10,30,50,70], `ENCOUNTER_2_SEED` 2, `ENC2_GROUP_TIMES` [1,26,51,76], `ENC2_SLIME_PACK_TIME` 45, `ENC2_IRON_X_MIN/MAX` 460/820, `ENC2_SHIELD_OFFSET` 400, and the Endless numbers, each commented "Claude's proposal" (Revision 4.4); `static func endless_interval(t)`. Nothing existing changed |
| `godot/game/hud.gd` | PROTOTYPE: the status line and banners are unchanged. Encounters: `"Encounter 1     " + today's line`, win banner `"Encounter 1 cleared, gate 73 / 100"`. Endless: `"Endless     Gate g / 100     Survived m:ss     Burned down k"`, loss banner `"The gate fell after m:ss"` |
| new `godot/previews/play_mode.gd` + `play_encounter_1.tscn`, `play_encounter_2.tscn`, `play_endless.tscn` | the temporary way to play each mode (main.tscn + `start_mode()`), until run 6's title screen |
| new `godot/tests/encounter_bot.gd` | the bot; its header names every rule and every read, including the two reads beyond §4 that Rui allowed (`archer.position.x`, `archer.nearest_target()`) |
| new `godot/tests/test_modes.gd` (26 checks), `godot/tests/test_encounter_bots.gd` (22 checks) | see below |
| `scripts/run-all.sh` | optional third field `name:fps:timeout` (passed to `run-test.sh`; default 120, so the earlier rows call it exactly as before); the two new suites at 30/60/144 |
| `README.md` | three launch lines for the mode previews (only those) |
| new `evidence/a10-run4/summary.txt`, `evidence/a10-run4/import.log` | |
| `logs/` | six new logs; **no tracked log changed** |

**`.uid` files created by the one import** (`godot --headless --path godot --import >
evidence/a10-run4/import.log 2>&1`; the log has no `ERROR`, `WARNING` or `Failed` line), all to commit:
`godot/previews/play_mode.gd.uid`, `godot/tests/encounter_bot.gd.uid`,
`godot/tests/test_encounter_bots.gd.uid`, `godot/tests/test_modes.gd.uid`, and
**`godot/audit/audit_enemies_in_play.gd.uid`**: run 3's audit script was committed without its `.uid`, and
this import created it. The new `.tscn` files got no `.uid` (scenes carry no uid header here, as in run 2).

Not touched (checked with `git diff --stat HEAD -- godot/shaders/ scripts/run-test.sh teach/
godot/game/scarecrow.gd godot/game/archer.gd godot/game/arrow.gd godot/game/crowd_steering.gd
godot/game/steering.gd godot/effects/ godot/previews/enemy_playground.gd`: empty; `git status --short --
godot/shaders/ teach/`: empty): Rui's shaders, `run-test.sh`, `teach/`, every enemy script, archer,
arrow, steering, effects, the A7 clips, the playground and `spawn_table` (kept, PROTOTYPE only, as planned).

## Exact commands and real results

```bash
./scripts/run-all.sh evidence/a10-run4/summary.txt
```
65 rows, `not as expected: 0`, every row `errlines=0`. The 59 earlier rows and the last line are
byte-identical to run 2: `grep -vE 'test_modes|test_encounter_bots' evidence/a10-run4/summary.txt | diff -
evidence/a10-run2/summary.txt` printed nothing. New rows:

```
yes  godot     test_modes                     @30   exit=0 pass=26 fail=0 errlines=0 | RESULT test_modes: 26 passed, 0 failed
yes  godot     test_modes                     @60   exit=0 pass=26 fail=0 errlines=0 | RESULT test_modes: 26 passed, 0 failed
yes  godot     test_modes                     @144  exit=0 pass=26 fail=0 errlines=0 | RESULT test_modes: 26 passed, 0 failed
yes  godot     test_encounter_bots            @30   exit=0 pass=22 fail=0 errlines=0 | RESULT test_encounter_bots: 22 passed, 0 failed
yes  godot     test_encounter_bots            @60   exit=0 pass=22 fail=0 errlines=0 | RESULT test_encounter_bots: 22 passed, 0 failed
yes  godot     test_encounter_bots            @144  exit=0 pass=22 fail=0 errlines=0 | RESULT test_encounter_bots: 22 passed, 0 failed
```

- **Across rates:** `test_modes` logs are byte-identical at 30/60/144. `test_encounter_bots` logs differ
  only in the printed line `INFO wall clock` (60: 37.6 s, 30: 26.2 s, 144: 65.8 s).
- **Error lines:** no file in `logs/` has `SCRIPT ERROR`, `SHADER ERROR`, `Failed loading resource` or
  any `ERROR:` line (Grep over `logs/` found none).
- **Log diff against git:** `git diff --stat -- logs/` listed no file. Unlike runs 1 and 2,
  `test_scarecrow_walk_readback`'s printed Sprite2D instance id did not move this time.

## The §5 claim: holds on every seed with the brief's numbers (Revision 4.3)

Gate loss per seed (`logs/godot_test_encounter_bots_60fps.log`; 100 = the gate fell):

| | seed 1 | 2 | 3 | 4 | 5 | total |
|---|---|---|---|---|---|---|
| **E1 right** (slime-chase move; ice → lightning on slimes, else fire) | 0.00 | 29.17 | 7.17 | 9.25 | 0.83 | 46.42 |
| **E1 wrong** = naive (chase, fire only) | 100 (36.87 s) | 100 (36.92 s) | 100 (36.45 s) | 100 (36.77 s) | 100 (36.45 s) | 500 |
| E1 info: right move + fire only | 100 | 100 | 100 | 100 | 100 | 500 |
| E1 info: chase + right elements | 4.53 | 30.83 | 36.90 | 8.00 | 83.70 | 163.97 |
| **E2 right** (unlit shields → slimes → iron; fire/lightning, ice only on slimes) | 7.00 | 0.08 | 1.92 | 15.00 | 13.50 | 37.50 |
| **E2 wrong** (stay on nearest shield; chilled → fire, else ice) | 100 (27.47 s) | 100 (27.47 s) | 100 (27.47 s) | 100 (27.47 s) | 100 (27.47 s) | 500 |
| E2 info: right move + wrong elements | 100 | 100 | 100 | 100 | 100 (26.80 s) | 500 |
| E2 info: wrong move + right elements | 100 (61.88 s) | 41.33 | 100 (62.00 s) | 38.33 | 43.92 | 323.58 |
| E2 info: naive (chase, fire only) | 100 (38.08 s) | 100 | 100 | 100 | 100 | 500 |

- **All 20 per-seed checks pass, and both determinism checks pass** (E1/E2 seed 1, right policy, twice: same
  loss, kills, end time and event log).
- **Tightest margin:** E1 seed 2, right 29.17 against a limit of 50. In E2 the largest right loss is 15.00.
- **What the grid says:**
  - In both encounters the element choice carries most of the difference: right movement with wrong
    elements still loses the gate on every seed.
  - Movement adds to it. In E1, the right elements with chase movement lose more on 4 of 5 seeds (seed 4
    is the exception: 8.00 against 9.25), and on seed 5 they lose 83.70.
- **E1 details:**
  - Slimes that reached the wall: right 0–1 of 12; wrong 4–5 of the 6 that spawned before the gate fell.
  - Hits on an already frozen slime under the right policy: 11–14 per run, of which 2–5 dealt 10 damage
    (ice or fire on a frozen slime, the audit's F1 waste) and 8–9 dealt 20 (the intended lightning).
- **E2 details:**
  - Under the right policy both shields of every group fall 5.9–10.5 s after they spawn, and every iron
    dies 7.4–10.3 s after it spawns.
  - Under the wrong policy no shield ever falls (the O2 trap). The gate falls at 27.47 s on every seed,
    because the seed only moves the formation sideways: the two chilled shields reach the wall at the
    same time whatever their x, and 2 × 5 dps empties 100 HP in about 10 s. Not separately probed.

## What the next run may rely on

- **Mode:**
  - `Game.Mode`, `game.mode`, `game.start_mode(m)` (the only writer), `game.mode_name()`,
    `game.has_time_limit()`.
  - `main.tscn` with no mode set is PROTOTYPE, with today's rng calls; with seed 7 the spawn x values
    match a fresh RNG seeded 7.
  - R / Enter restarts the same mode, and an encounter replays its built-in seed (checked over the first
    31 s).
- **Encounters:**
  - Spawns land on the tick of their table time (within half a tick) with exactly the rng x of the
    Revision 4 tables: 42 spawns in E1, 15 in E2.
  - Both are WON at 90 s.
  - Note: `elapsed` at the win is 90.0167 s, one tick after 90, because a sum of 1/60 deltas lands just
    under 90.0. The prototype has always done this; `test_rules` only checks for WON.
- **Endless, for run 5 (save):**
  - The time survived is `game.elapsed`, read when `state_changed` emits `Game.State.LOST` while
    `game.mode == Game.Mode.ENDLESS`.
  - After the loss it does not change (checked over 60 more ticks), and it stops while the game is
    paused (physics time).
  - There is no win in Endless.
  - An encounter's result for the save (cleared, gate HP left) is `state == WON` and `gate_hp` at
    `state_changed(WON)`.
- **Endless spawning:** first event at 1 s; every gap is `endless_interval(t)` within one tick (×3 after a
  slime pack); no type appears before its unlock.

## Unverified / for Rui

- **How it looks and plays.** Nobody has played the three preview scenes; headless draws nothing. Check
  whether the longer status line fits at 1280 px:
  ```
  godot --path godot res://previews/play_encounter_1.tscn
  godot --path godot res://previews/play_encounter_2.tscn
  godot --path godot res://previews/play_endless.tscn
  ```
- **Endless may be too hard (information only):** the "chase, fire only" bot lost the gate at 55.03,
  66.22 and 81.13 s (seeds 1–3), soon after the iron (45 s) and slime (70 s) unlocks. The numbers are
  Claude's proposals; tuning them is §13 T3.
- **The bot is a stand-in, not a player.** The pass says the right tactic can protect the wall; whether a
  new player finds it is §9's playtest.
- **Not measured this run:** the cost scripts and the §6 audit (rerun it in run 6 when the title screen
  exists). Shield gate damage of 5 /s is still Claude's assumption.
- **The hit-on-frozen counter** cannot tell two hits on the same tick apart, and it does not count a
  killing hit (so it stays the same at every rate).

## Next run starts with

```bash
./scripts/run-all.sh        # expect 65 rows, "not as expected: 0", rows equal to evidence/a10-run4/summary.txt
```

## Addendum, 2026-12-17 (Claude, after Rui played the modes): brief Revision 5

Rui could not clear Encounter 1 ("关卡一太难了，小稻草人出的太多了…"). Claude changed
`Tuning.ENC1_SCARECROW_EVERY` 3.0 → 6.0 (15 scarecrows, not 30) and updated `test_modes.gd`'s
expected Encounter 1 table to match (15 scarecrows from Revision 5; replay check 12 spawns in 31 s, not
17). Sweep at 4/5/6/8 s and the failing first rerun are in `evidence/a10-e1-retune/`.
`./scripts/run-all.sh evidence/a10-e1-retune/summary-after.txt` → 65 rows, `not as expected: 0`; only
`test_modes` and `test_encounter_bots` logs changed (the new table and the new bot numbers). Encounter 1
right policy: loss 0 on seeds 1–5; wrong policy: the gate falls on every seed. The next run starts with
`./scripts/run-all.sh` and expects rows equal to `evidence/a10-e1-retune/summary-after.txt`.
