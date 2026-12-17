# Run 4 plan: Modes (no edits made)

## 0. Start-of-run state

- **Files read:** CLAUDE.md, HANDOFF.md (run 2), CHANGE-BRIEF.md with Revisions 1–3, `evidence/a10-audit/AUDIT.md`, `project.godot`, `main.gd`, `main.tscn`, `tuning.gd`, `archer.gd`, `hud.gd`, `scarecrow.gd`, `shield_scarecrow.gd`, `water_slime.gd`, `enemy_playground.gd`, `tools/balance_sim.gd`, `tests/test_rules.gd` and `scripts/run-all.sh`. I also grepped every test for `spawn_table`, `rng.seed`, `SURVIVE_TIME` and HUD text.
- **README.md** was only searched, not read in full. I'll read it fully before the build run changes it. GDD.md doesn't exist, as you said.
- **No tests were run.** As you asked, today's result is `evidence/a10-run2/summary-claude-rerun.txt`: 59 rows, `not as expected: 0`.
- **I checked your premise with git.** Neither `git diff --stat 3ab1c74 HEAD` nor `git diff --stat HEAD` shows any change under `godot/game`, `godot/effects`, `godot/tests`, `project.godot` or `scripts/`. The only untracked files are the three run-4 plan files.
- **What the build run would run first:** `./scripts/run-all.sh <scratchpad>/pre-summary.txt`, expecting 59 rows identical to `evidence/a10-run2/summary.txt`. Then `scripts/check-session.sh`. If anything differs, it stops.

## 1. How the mode is stored and set

**Storage in `main.gd`:**
- `enum Mode { PROTOTYPE, ENCOUNTER_1, ENCOUNTER_2, ENDLESS }`
- `var mode: Mode = Mode.PROTOTYPE`
- `func start_mode(m: Mode)`: sets `mode`, then calls `reset()`.

`main.gd` is the only writer of `mode`, as the One-authority list requires. The previews now, and the title screen in run 6, only call `start_mode()`.

**Why the prototype wave stays the same (§11):**
- `_ready()` still calls `rng.randomize()` and then `reset()`.
- In `_physics_process`, `if mode == Mode.PROTOTYPE:` wraps today's spawning block word for word, including the `spawn_table` branch and the A9 pack rule. The win check at `SURVIVE_TIME` is unchanged.
- For PROTOTYPE, `reset()` makes no new rng call, so the rng calls are the same as today.
- The new modes go through a separate `_spawn_mode_tick()`.

**Encounter seeds:** for ENCOUNTER_1 and ENCOUNTER_2, `reset()` sets `rng.seed = Tuning.ENCOUNTER_n_SEED` (my proposal: 1 and 2). So R/Enter replays the same run. Tests can still set `game.rng.seed` after `reset()`, which is the existing convention.

**Endless** keeps today's `randomize()`.

**`spawn_table` and `enemy_playground`: I recommend keeping both, unchanged, and only in PROTOTYPE mode.** Two things depend on them:
- `test_element_effects` has a check that the playground spawns all four types. Removing it would change that suite's count of 27.
- The §6 audit script drives `spawn_table`, and AUDIT.md says to rerun it in run 6.

Endless replaces the playground as the way to play all four types. You can retire it later in a dated decision.

## 2. Spawn tables (*P* = my proposal, not the brief's)

Every enemy spawns at y −40. A "pack" means today's `_spawn_pack` shape: 3 enemies 20 px apart, with the centre drawn by `rng.randf_range(80, 1200)`.

**Timing rule for all timed events:**
- An event fires on the first tick where `elapsed >= t − 1e-6`.
- Events due on the same tick fire in table order.
- Each event draws its rng values when it fires, in that order.

**Encounter 1 (seed 1 *P*, 90 s, WON at 90 s):**

| What | Times | Position |
|---|---|---|
| Scarecrow | every 3.0 s from 1.0 s (1, 4, …, 88; 30 in total) *P* | x from `rng.randf_range(60, 1220)` |
| Slime pack | 10, 30, 50, 70 s (brief) | pack rule |

- *P:* the scarecrow rate is a constant 3.0 s (the prototype's opening rate), with no A9 straw packs, so the slime packs stand out.
- On the ticks at 10 and 70 s, the scarecrow fires before the pack.

**Encounter 2 (seed 2 *P*, 90 s):**

| What | Times | Position |
|---|---|---|
| Group: shield, iron, shield | 1, 26, 51, 76 s (*P*: "at the start" = 1 s, like the prototype's first spawn) | `cx = rng.randf_range(460, 820)`. Shields at cx ∓ 400, iron at cx (*P*) |
| Slime pack | 45 s (*P*: "the middle") | pack rule |

- There are no plain scarecrows (see Q4).
- The fixed formation is deliberate. With nearest-target aiming, the right policy only works if the iron can be the nearest target. At ±400 px, an archer under the iron targets it rather than the faster shields at every height I checked by hand, including shields standing at the wall (402 px against at most 332 px).
- With random positions, a shield could sit between the archer and the iron, and "go to the iron" might be impossible. That would be a test of the layout, not of the tactic.

**Endless (randomized, no end except the gate):**
- **Interval** *P*: `max(0.6, 3.0 − t/90)` seconds. That gives 3.0 at 0 s, 2.0 at 90 s, 1.0 at 180 s, and the 0.6 floor from 216 s.
- **Unlocks** *P*: shield from 20 s, iron from 45 s, slime pack from 70 s.
- **Each event** draws one unlocked type by weight *P*: straw 4, shield 2, iron 1, slime 1. A slime event is a pack, and the next event waits 3 intervals, which is today's `PACK_TIMER_SCALE`.
- **Every number goes into `tuning.gd`:** `ENCOUNTER_1_SEED`, `ENC1_SCARECROW_EVERY`, `ENC1_SLIME_TIMES`, `ENC2_GROUP_TIMES`, `ENC2_SLIME_TIME`, `ENC2_SHIELD_OFFSET`, the `ENDLESS_*` constants, and so on.
- The counters `spawn_events` and `next_spawn_index` are still incremented in every mode.

## 3. Playing before the menus exist, and the HUD

**New preview scenes** (each a Node holding a `main.tscn` instance, with a three-line script that calls `$Main.start_mode(...)`):
- `godot/previews/play_encounter_1.tscn`
- `play_encounter_2.tscn`
- `play_endless.tscn`

To launch one: `godot --path godot res://previews/play_encounter_1.tscn`. Run 6's title screen replaces them, and `previews/` is excluded from the export anyway.

**HUD (`hud.gd` only; no new nodes):**
- **PROTOTYPE:** the status text stays byte-identical.
- **Encounters:** `Encounter 1     Gate 73 / 100     Time 0:41 / 1:30     Burned down 12`
  - Banner when won: `Encounter 1 cleared, gate 73 / 100` plus the restart line.
- **Endless:** `Endless     Gate 73 / 100     Survived 2:14     Burned down 40`
  - Banner when lost: `The gate fell after 2:14` plus the restart line.

No test reads the status or banner text; I grepped for it.

## 4. The bot (`godot/tests/encounter_bot.gd`, a helper with no `class_name`)

**Movement:** real `Input.action_press/release("move_left"/"move_right")` toward a chosen x, with a dead zone of ±8 px, exactly as `balance_sim.gd` does it.

**Element switching:** real Space `InputEventKey` events (`physical_keycode = KEY_SPACE`, pressed then released), each followed by `Input.parse_input_event` and `Input.flush_buffered_events()`, the method `test_element_input` already uses. To move from the current element to the target element, it presses Space `(target − current) mod 3` times. The press count is printed.

**What it reads:**
- each enemy's `position`, `enemy_type()`, `is_frozen()`, `is_freeze_immune()`, `is_chilled()`, `is_shield_standing()` and `is_shield_burning()`;
- `archer.current_element`;
- **two items outside §4's list (Q9):** `archer.position.x` (balance_sim already reads it) and `archer.nearest_target()`, a public method with no side effects.

**Definitions:**
- "On screen" means `position.y >= 0`.
- "N" means `archer.nearest_target()`.

**Encounter 1 policies:**
- **Right, movement:** if any slime on screen is neither frozen nor immune, go under the one with the largest y. Otherwise, if any slime is on screen, go under the one with the largest y. Otherwise "chase": go under the enemy with the largest y.
- **Right, element:**
  - N is a slime that is neither frozen nor immune: ice.
  - N is a frozen or immune slime: lightning.
  - Anything else: fire.

  This is the brief's "ice until each slime is frozen, then lightning, otherwise fire", applied to the enemy being shot.
- **Wrong:** chase movement and fire only. Space is never pressed.

**Encounter 2 policies:**
- **Right, movement**, in this priority:
  1. a standing shield that isn't burning (largest y), until it burns;
  2. a slime, using the Encounter 1 rule;
  3. the iron with the largest y;
  4. chase.

  See Q6 on whether slimes should come before or after the iron.
- **Right, element:**
  - N is a standing shield: fire.
  - N is iron: lightning.
  - N is a slime: the Encounter 1 rule.
  - N is a fallen shield: fire.
  - Ice is never used on anything but a slime.
- **Wrong, movement:** go under the shield-type enemy nearest the archer and stay with it until it dies, then the next one. Chase when no shield-type enemy is left.
- **Wrong, element:** fire if N is chilled, otherwise ice. On a standing shield this gives ice, fire, ice, fire, and the shield never breaks, which is the O2 trap. See Q5.

**Extra runs, information only:** for each encounter, also run right movement with wrong elements and wrong movement with right elements. That makes a 2×2 grid. All four cells are printed; only the diagonal (right/right and wrong/wrong) is judged. This separates how much of the difference comes from movement and how much from elements.

## 5. Pass rule (`tests/test_encounter_bots.gd`)

- **Seeds** *P*: 1–5 for each encounter. Each encounter's built-in seed is among them.
- **Loss:** `GATE_HP − gate_hp` at the end of the run. If the gate falls early, the loss is 100, and the time it fell is printed.
- **Judged on the total over the seeds** *P*:
  - FAIL unless Σright ≤ 0.5 · Σwrong, and
  - FAIL unless Σwrong ≥ 30 · 5.

  Per-seed results are printed as information.
- **Determinism check:** each encounter runs the right policy on seed 1 a second time and requires an identical gate HP, kills and `elapsed`. This covers the §10 failure case where a fixed seed doesn't repeat.
- **Rates:** 30, 60 and 144, through `run-test.sh` with a timeout of 900 s. I expect identical numbers at all three, because physics ticks don't depend on the rate and the Space events are flushed synchronously. Any difference gets explained.
- **Runtime is not measured yet.** 2 encounters × 4 cells × 5 seeds × 90 s is up to 3,600 s of game time per rate. `run-all.sh` calls `run-test.sh` with the default 120 s timeout, so `run-all.sh` needs a `name:fps:timeout` form. That's allowed: only `run-test.sh` is protected.
- **If a claim fails with the brief's numbers, the build run stops.** It keeps the log in `evidence/a10-run4/` and reports. No number changes and the rule isn't weakened. `run-all` would then show `not as expected: ≥1`, and I'd report it as the result, not hide it.

## 6. How Endless ends, and what run 5 can rely on

- Endless has no 90 s win. It ends only through `_end(State.LOST)` when the gate reaches 0. After that, `World` is disabled and `_physics_process` returns early, so `game.elapsed` stops changing.
- **Run 5 should read the survival time from `game.elapsed`** when `state_changed(State.LOST)` fires with `game.mode == Mode.ENDLESS`. It counts physics time, so it pauses with the game, includes the tick on which the gate fell, and is finite and ≥ 0.
- `test_modes` will check that `elapsed` is unchanged 1 s after the loss.

## 7. New and changed files, and checks

**Changed:**
- `main.gd`
- `tuning.gd` (only new constants)
- `hud.gd`
- `run-all.sh` (new suites, plus the timeout form)
- README (only the lines on how to launch the modes)

**New:**
- the three previews
- `tests/encounter_bot.gd`
- `tests/test_modes.gd` at 30/60/144
- `tests/test_encounter_bots.gd` at 30/60/144

**`test_modes` checks:**
- with no mode set, the mode is PROTOTYPE, and the first 10 spawn x values match a copy of the rng seeded 7 and drawn with today's formula;
- each mode's spawn record matches its table: time to the tick, type and position, read through the `Enemies` node's `child_entered_tree`;
- encounters end WON at 90 s;
- Endless is still PLAYING at 90 s (gate damage on, no archer, a sparse fixture), then ends LOST with `elapsed` frozen;
- R keeps the mode and its seed;
- the unlock times are respected;
- Endless chase-bot survival over seeds 1–3 is printed as information.

**Not touched:** `godot/shaders/`, `run-test.sh`, `teach/`, `archer.gd`, `arrow.gd`, every enemy script, `crowd_steering.gd`, `steering*.gd`, the effects, the A7 clips, the playground, and `spawn_table`.

**What must not change:**
- the prototype wave and its rng calls;
- fire as the starting element;
- the scarecrow's numbers;
- the 59 earlier rows.

**Import:** I'm asking to run `godot --headless --path godot --import` once, as in run 2 Q9. It creates the `.uid` files for the new scripts; they'll be listed for committing.

## 8. Earlier logs that could change, and how I'll show the 59 rows are unchanged

- I'll filter the new suites out of the new summary and `diff` it against `evidence/a10-run2/summary.txt`. It must print nothing, and the counts must stay identical.
- I'll run `git diff --stat -- logs/` and explain each changed line.
- **Expected change:** `test_scarecrow_walk_readback` will probably print a different Sprite2D instance id again, because there are more objects now. That's the same effect as in run 2, A9 step D and run 1.
- **No expected change:**
  - `test_element_effects` and its playground: PROTOTYPE mode is unchanged.
  - `test_rules`, `test_pins_a9` and `test_steering_game`: they never set a mode.

## 9. Questions before the build (ambiguities; I haven't chosen)

1. **Encounter 1 scarecrow density:** a constant 3.0 s, today's 3.0→1.5 ramp, or the ramp plus A9 straw packs? Density decides whether "the scarecrows around them take too many arrows" (§2.4).
2. **Encounter 2 timing:** is "at the start" 1 s or 0 s, and is "the middle" 45 s?
3. **Encounter 2 positions:** a fixed formation (shields at cx ± 400 around the iron, cx drawn by rng) or fully random? With random positions, nearest-target aiming may make the right policy impossible.
4. **Encounter 2 enemies:** confirm it has no plain scarecrows (the brief lists only shields, iron and slimes).
5. **Wrong policy, Encounter 2 alternation:** status-based (chilled → fire, otherwise ice), which reads only §4 state, or a literal alternation per arrow, which needs the archer's `fired` signal? Both give the same result on a shield. They differ on a frozen slime: status-based fires ice forever.
6. **Right policy, Encounter 2:** do slimes come before or after the iron? The brief says "then go to the iron". I'd put slimes first, because they're fast.
7. **Pass rule:** is it judged on the total over seeds (my proposal) or must it hold per seed? Is "wrong loses at least 30 HP" per seed or a mean? Are 5 seeds enough?
8. **Endless ramp and unlocks** (all *P*): do they need your numbers first, or do mine stand until T3?
9. **Bot read list:** may the bot read `archer.position.x` and call `archer.nearest_target()`, which aren't in §4's list? Otherwise it would have to recompute the 120° cone from positions, which risks a copy that drifts from the archer's real rule.
10. **Run-all cost:** if the bot suite takes more than about 5 minutes per rate, is it OK to run it only at 60 in `run-all.sh`, with 30 and 144 run once as evidence?

Nothing has been edited, run or committed. Once you approve and answer these, the build run implements only this plan.