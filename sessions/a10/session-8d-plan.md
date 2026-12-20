# Run 8d plan: Revision 19, items 1–10 (with item 12's growth formula)

This is a planning run, so I edited nothing and started no Godot. As you asked, I took the baseline from `evidence/a10-rev18/summary.txt`: 87 rows, `not as expected: 0`.

**The brief on disk has an item 12 that isn't in the text you pasted.** It records Rui saying, during planning, that HP growth should compound: ×`1.25^(max(0, t−120)/60)` instead of item 10's linear formula. It also asks for a "strong" bot policy in `tools/balance_endless.gd`. I plan the compounding formula. I leave the strong policy to Claude's tuning step afterwards (Q16).

---

## 1. Straight shots and Homing (item 1)

### `archer.gd`
- **Draw rule.** When the cooldown allows and the tree is idle:
  - if `aim_target()` returns an enemy, the draw is a **mark draw**;
  - otherwise, if `enemy_on_screen()` is true, it is a **straight draw**.
- **`enemy_on_screen()`** (new, read-only): any live enemy inside 0..1280 × 0..720, bounds inclusive. Chain, Storm and the mark already use this definition.
- **`aim_target()`** changes meaning: it returns the mark if it can be shot (alive, on screen, in the 120° cone), otherwise **null**. Today it falls back to `nearest_target()` (Q1).
- **`aim_kind`** (new, written only by `archer.gd`): `&"mark"` or `&"up"` from the draw until the release or cancel, `&""` otherwise. Tests read it.
- **`locked_target`** is set only on a mark draw. It is null during a straight draw.
- **Holding a draw.**
  - A mark draw keeps `_target_held()` as today: the shot cancels if the mark dies or leaves the cone (Q3).
  - A straight draw holds while `enemy_on_screen()` is true and cancels during startup otherwise, the same A7 §5.5 cancel (Q2).
  - Revision 17.8 still applies: a draw in progress keeps its kind.
- **Release.** A mark shot flies toward the mark, or toward its last recorded position if the mark was lost on that tick. A straight shot flies along `Vector2.UP` from (x, 548).
- **`_fire_at(dir)`** now takes a direction. The Multishot fan is centred on it as today: Lv 1 puts two parallel arrows ±6 px left and right; Lv 2/3 fan out at ±8° and ±16° around UP.
- **`column_target()`** (new, read-only helper, never used by a rule): the live enemy with the largest y whose |dx| ≤ its `hit_radius()`. It exists for the bot.
- **`nearest_target()`** is unchanged and becomes a read-only helper only.

### `arrow.gd` (Homing)
- Homing only acts until the first hit, as now.
- **Straight shots:** the arrow turns (at most 270°/s) toward the nearest live enemy *ahead* of it, meaning one with a smaller y than the arrow. It picks again when that enemy dies or falls behind (y ≥ the arrow's y).
- **Mark shots:** the arrow homes on the mark while it is alive and ahead, then follows the same rule (Q4).

### The bot's element choice (`encounter_bot.gd`)
- `n = aim_target()` if there is one; else `column_target()`; else the bot's own move target (the enemy it is walking under) (Q17).
- The movement policies are unchanged. The encounter numbers are unchanged.
- `test_encounter_bots` must still meet both claims on every seed. **If any seed fails, the run stops and reports, with the log kept, and changes no encounter number.**
- `tools/balance_endless.gd` gets only the fix it needs to keep running: element choice through the same rule, and its print of `locked_target` reads `aim_kind`.

### Existing checks this changes (changed specs: same rule, new setup, nothing loosened)

How old setups are rewritten:
- Put the enemy in the archer's column (x 640).
- Or restore an aimed shot with a real left click on the enemy (`InputEventMouseButton` through `Input.parse_input_event`), then a real right click right after its `fired`, so the following straight shots miss.
- "Exactly N arrows" becomes "exactly N hits on the target" (counted with `hit_taken`).

Every fixture is printed.

| Test | Old | New |
|---|---|---|
| `test_rules` L117 | an enemy outside the cone at (40, 560): 0 shots | an enemy at (40, −30), above the screen: 0 shots; plus a new check: at (40, 560) the archer fires straight up (24 checks, was 23) |
| `test_wall_targeting` L44 ×6 | `nearest_target() == s` iff within reach | with `s` marked, `aim_target() == s` iff within reach (the real rule now) |
| `test_wall_targeting` L55 | an auto-fired arrow hits the enemy at +60 | the same, with the enemy at +60 marked |
| `test_archer_state_machine` (cancel) L374–388 | cancelled when the target leaves the cone; no new draw while it is outside | the (640, 530) enemy is marked; the mark draw cancels on the tick it leaves the cone (same checks); "no new draw" becomes "no draw on the cancel tick; the next draw is `&"up"`"; "no arrow from the cancelled shot" becomes "no arrow in the window is aimed at the mark" |
| `test_archer_state_machine` (walk) L445 | no arrow is fired | straight arrows are fired and the enemy reaches the wall with HP 40 |
| `test_archer_state_machine` (restart) L477, L495 | lost mid-startup; no arrow at all | the loss tick still falls in a startup (120 mod 36 = 12; printed); "no late arrow" counts only arrows after R |
| `test_archer_edges` cone L472 and `_check_cancel` L355–369 ×2 | the next draw locks "walker" | the wall enemy is marked in both the baseline and the scenario; the cancel checks keep their meaning; the expected next draw is `aim_kind &"up"` |
| `test_archer_edges` gameend L615 ×12 | `lock == "walker2"` | `aim_kind == &"up"` on the same tick |
| `test_archer_edges` death `_check_cancel(…, "")` | cancelled when the target dies | unchanged; holds because of Q2 (a straight draw cancels once nothing is on screen) |
| `test_pins_a7` (b) | near (600, 350) and far (690, 250): nearest first | both on x 640: every shot hits B_near, then B_far; frames re-measured and re-pinned, old → new listed |
| `test_pins_a7` (c) L436, L443, L445 | no shot outside the cone with cooldown 0 | C1 enters from y −60: no draw until y ≥ 0 (that frame pinned); the movement checks are kept |
| `test_pins_a7` (e) L533 and globals L651, L658 | no shot without a target in the cone; nearest every time | every unmarked shot is (0, −1); each hits the lowest enemy in the column or nothing |
| `test_impact_burst_state` | N at (680, 530); burn-out "exactly one arrow"; A5 R at −40/−50/−60 | N at (640, 530); "exactly one hit on B"; one R at dx 0 |
| `test_burning_embers_state` sc2, sc7, sc8, sc10 and the labels at L128 | arrow counts; `nearest_target()` labels | S2 and T are marked, then the mark is cleared after the first `fired`; counts are hits; labels name the enemy that took the hit; sc8 becomes "no hit on S1 during its burn-out" |
| `test_burning_tint` (L323, L355 ×3, L394, L449, L381, L456, L479) | steer into the cone and out with D/A; count arrows | mark, then clear after the first `fired`; targets stay off the column; count hits |
| `test_target_lock` L4, L8 | `aim_target() == nearest_target()` | `aim_target()` is null and every arrow is (0, −1) |
| `test_target_lock` L3 | name only | renamed "A, straight above, is hit" |
| `test_pins_a9` (f) | ends at tick 5401, WON, gate 100, 36 kills | re-measured; if it differs, re-pinned as a changed spec with the old values kept in HANDOFF |
| `test_card_effects` A3 (Homing) | the arrow starts aimed at the slime | the arrow starts straight up and must hit the slime at (900, 200); the target-dies case uses "nearest live enemy ahead" |

The inventory found nothing to change in `test_elements`, `test_chill_steering`, the steering suites, `test_input`, `test_presentation`, `test_element_input` (its enemy is already at x 640), `test_archer_shot_readback`, `test_archer_parts`, `test_front_door` or `test_cards`.

`audit/audit_enemies_in_play.gd` (Rui's audit, outside agent runs) is not changed. Its "shots on frozen slimes" figure will read 0 from now on; I'll note this in HANDOFF.

## 2. Pierce (item 2)

The first-hit rule lives in `arrow.gd`:
- The first enemy hit gets `s.hit(damage, element)`.
- Every enemy after it gets a new `s.pierce_hit(damage)`.

Every element path (element effect, conduction and shock, Melt, Overload, Frost Nova, the start of a Chain) is inside `hit()`, so a pass-through skips all of them by construction.

`Scarecrow.pierce_hit(d)`:
- `hp -= d × physical_factor() × damage_taken_factor()`.
- Emits `hit_taken` (the A6 straw chips), not `struck`.
- Then checks for death.

`ShieldScarecrow.pierce_hit` also chips a standing shield, per Revision 15.1 (Q5).

Bulwark and Brittle apply through `damage_taken_factor()`. Pierce values become 1/2/3 and the texts follow.

## 3. Cards (items 3–8)

- **Quick Shot:** 0.50 / 0.43 / 0.37 s. The A4 check reads the table, so it adapts: 30 / 26 / 23 ticks.
- **Blaze:**
  - `RunMods.burn_dps()` returns 6 / 8 / 10, or `BURN_DPS` without the card.
  - `burn_duration()` is always 4 s.
  - `Scarecrow.burn_dps()` returns `mods.burn_dps()`; the Straw Giant's is × 3.
  - Shield burning is unchanged.
  - Text: "Burning deals 6 per second" (8, 10). The icon stays a flame (Q15).
- **Frost:**
  - Values 4 / 5 / 5 s (Q7). `RunMods.frost_freezes()` is true at level ≥ 3.
  - `freeze_time_left` and `freeze_immune_left`, their tick, and the `frozen_started` / `thawed` signals move from `water_slime.gd` up to `scarecrow.gd`. For the slime nothing changes.
  - The base `freeze_duration()` is 1.5 s and `freeze_immunity_time()` 3 s. The slime overrides them with `mods.freeze_duration()` and 2 s; the Mother with 0.8 s and 5 s.
  - One helper, `_chill_or_freeze()`, is used by the straw, iron and shield ice branches. With Lv 3, an ice hit on an enemy that is chilled (before the hit), not frozen, not immune and not a boss freezes it and ends the chill. While frozen, ice does nothing more. Otherwise ice chills.
  - The movement loop gives gate damage 0 to any frozen enemy (generic). `speed_cap()` is 0 when frozen. `CrowdSteering` already zeroes the velocity of any `is_frozen()` enemy at once (the Revision 2.1 exception, now covering these enemies too). Brittle's ×2 for frozen applies.
  - The frozen display reuses the existing ice chunk (`StatusView` already reads `is_frozen()`).
- **High Voltage:** values [1.0, 1.5, 2.0], giving shock 8 / 12 / 16 and conduction × 1.5 / × 2. Texts follow.
- **Chain Lightning:**
  - Values 2 / 3 / 4 jumps, 160 / 200 / 240 px.
  - `CHAIN_DECAY` 0.7. Jump k deals the target's own conduction × 0.7^k, so the first jump is 70 % (Q6).
  - `conduct_hit(factor := 1.0)`; Storm passes 1.0.
- **Brittle text:** 40 / 70 / 100 %. **Frost Nova text:** 90 / 130 / 170 px.

### Changed specs in `test_card_effects`, `test_cards` and `test_bosses`

- **B1 Blaze:** was "burns for 8 / 12 / 16 s"; now "burns 4 s and loses dps × 1 s in each second", 6 / 8 / 10.
- **B2 Frost Lv 3:** 6 s becomes 5 s (the check reads the table).
- **L Chain:** the layout fits 200 / 240 px. The expected values become 22, 14, 9.8, … The cases at L570, L581, L592 and L603 become 14 / 14 / 14 / 5.6.
- **S Storm L650:** "two shocks kill the straw" becomes three (16 × 3 > 40).
- **BR L776** and **`test_bosses` B7 L619:** 40 / 80 become 28 / 56.
- **New checks:**
  - **P (Pierce):** an ice arrow chills only the first enemy; a lightning arrow conducts only into the first (iron 22, then 2); fire on a chilled pass-through gives no Melt and leaves the chill; Frost Nova, Overload and Chain start only from the first; a pass-through chips a standing shield by 5.
  - **F3 (Frost Lv 3):** straw, shield and iron freeze 1.5 s; velocity is 0 at once; no gate damage at the wall; frozen Brittle; 3 s of immunity, then chill; no refresh; the slime is unchanged at 5 s; the Giant and Colossus stay chilled.
  - **HV:** 12 and 16.
  - **`test_cards` C10:** every card's line names its level value (this catches the Brittle / Frost Nova kind of slip).

## 4. Boss skills (item 9)

All new numbers go in `tuning.gd`. Each boss script owns its timers, as public variables with no underscore, plus read-only queries:

| Boss | State and queries | Rule |
|---|---|---|
| Straw Giant | `skill_state()` is `&"idle"` or `&"stomp_windup"`; `is_enraged()` | Stomp: every 10 s, a 0.8 s wind-up, then `haste(3.0)` on every live, non-boss, on-screen enemy. Enrage: latched when hp < 50 % (strict), checked in an override of `_check_death()`; `base_speed()` × 2. |
| Iron Colossus | `skill_state()` is `&"idle"`, `&"charge_windup"` or `&"charging"`; `is_bulwark_up()` | Bulwark: every 12 s, up for 3 s; `damage_taken_factor()` × 0.25 (every source); chill still applies. Charge: every 15 s, a 1 s wind-up, then 200 px/s added to `position.y` for 0.4 s, capped at `SCARECROW_STOP_Y`, in its own script, on top of the walk; at the wall it moves nothing (Q10). |
| Slime Mother | `skill_state()` is `&"idle"` or `&"leaping"`; `split_done` | Freeze 0.8 s at every Frost level; immunity 5 s. Leap: every 8 s, 150 px over 0.25 s, away from the archer's x, x clamped to [140, 1140] (Q10). Split: in an override of `_check_death()`, the first time hp ≤ 50 % and it is still alive, emits `split_requested(2)`; Main places two slimes at x ± 70 at its y, `summoned = true` (Q11). |

- **Pause rule (Q9).** Each cooldown and wind-up pauses while the weakness status is on: Giant burning, Colossus chilled, Mother frozen. An effect that has already started (the 3 s Bulwark, a charge in motion, a leap, haste on the minions) runs to its end.
- **Haste** belongs to each enemy's own script, as `haste_time_left`, the public `haste(t)` (it refreshes, never stacks) and `is_hasted()`.
  - `speed_cap()` = base × chill × haste.
  - A new hook `top_speed()` = base × haste; `CrowdSteering` reads it for the truncation and the brake zone instead of `base_speed()`.
  - Without haste, both are exactly the old values (written as conditionals, not × 1.0).
  - The speed changes through the force limit (45 → 67.5 px/s in about 0.19 s).
- **The archer reference for Leap:** Main hands the Mother a read-only reference to the archer before she enters the tree. Without one (in a test), she leaps away from x 640.
- **Minimal cues, presentation only:**
  - a new `game/boss_skill_cue.gd` node in each boss scene draws the wind-up ring or glow, the Bulwark arc, the red enrage aura and the landing splash, and exposes `cue_state()` for tests;
  - `StatusView.display_state()` gains a `"hasted"` key drawn as three short streaks (no test compares the whole dictionary).
- **Changed specs in `test_bosses`:**
  - B2 / B3 / B7: the Mother's freeze 1.5 → 0.8 s; immunity 4 → 5 s; summon 13.5 → 12.8 s; the frozen gate window becomes 9.0–9.8 s.
  - B7 L645 "Frost scales her freeze to 2 s" becomes "0.8 s at Frost Lv 1–3".
  - B3 gets a printed note on where the 8 s Leap moves her.
- **New checks B9–B14:** Stomp (wind-up state, only on-screen minions, × 1.5 reached through the force limit, 3 s, paused while burning); Enrage (strict 50 %, latched, × 2); Bulwark (0.25 on arrows, Chain and Storm; paused while chilled); Charge (80 px ± 1e-3 over 0.4 s, wall cap, paused while chilled); Leap (direction, 150 px, clamp, paused while frozen); Split (once, 2 summoned, none on a lethal hit).

## 5. HP growth and spawn count (items 10 and 12)

- **Growth:**
  - `Tuning.endless_hp_factor(t) = pow(1.25, max(0, t − 120) / 60)` (exactly 1.0 up to 120 s).
  - In Endless, Main's `_spawn()` sets `hp_scale` = boss scale × `endless_hp_factor(elapsed)` for every enemy, bosses and summons included.
  - Every type's `max_hp()` becomes `X_HP × hp_scale`, so HP is still written only in the enemy's own script.
  - Shield durability is not scaled (Q14).
- **Spawn count:** `ENDLESS_COUNT_START` 270, step 120.
- **`test_modes`:**
  - `endless_spawn_count` becomes 1 at 0 and 269.98 s, 2 at 270 and 389.98 s, 3 at 390 s, 4 at 510 s.
  - L325 "full `max_hp()`, no growth" becomes "every enemy, bosses and summons included, enters with hp == max_hp() == base × `endless_hp_factor(spawn t)`".
  - New: the factor is 1.0 at 0 and 120 s, 1.25 at 180 s, 1.25⁴ at 360 s.
- **`test_bosses` B1:** bosses at 150 and 300 s now carry × 1.25^0.5 and × 1.6 × 1.25³.

## 6. Tests and rates

- New suite **`test_straight_shots.gd`** at 30, 60 and 144:
  - no draw with nothing on screen, or with an enemy at y −10;
  - the first draw on the tick an enemy reaches y ≥ 0;
  - (0, −900) arrows that miss an off-column enemy;
  - a mark in the cone is aimed at; a mark outside the cone gives a straight shot;
  - a straight draw cancels when the only enemy dies during startup;
  - `aim_kind` and `locked_target` during each kind of draw;
  - the Multishot fan around UP at Lv 1–3;
  - Homing: ahead only, re-chosen when its enemy dies, and enemies behind ignored;
  - `column_target()`.
- `run-all.sh`: 87 rows become 90.
- Everything else goes into the existing suites, which already run at 30, 60 and 144. Card icons are unchanged.

## What must not change

- The encounter tables, seeds and numbers.
- The damage table and statuses without cards (`test_enemy_table`, `test_element_effects`).
- The A9 walk for an enemy that is neither hasted nor frozen (`test_pins_a9` (a)–(e)).
- The save format.
- The A6 effect configurations.
- The A7 clips and their state machine (still resources).
- `godot/shaders/`, `teach/` and `scripts/run-test.sh`.
- The single writer of every property: `CrowdSteering` stays the only writer of velocity; Charge and Leap write `position` in the boss's own script.

## Questions, each with my recommended answer

1. With no shootable mark, `aim_target()` returns **null**.
2. A straight draw **cancels** during startup once no live enemy is on screen.
3. A mark draw whose mark dies or leaves the cone **cancels as today**. The next tick may start a straight draw.
4. Homing: a **mark shot homes on the mark** while it is alive and ahead. A straight shot homes on the nearest enemy ahead, and picks again when that enemy dies or falls behind.
5. A Pierce pass-through **still chips a standing shield** and raises the straw chips, but shows no element effect.
6. Chain: jump k deals the **target's own conduction × 0.7^k**, so the first jump is 14 on an iron.
7. Frost Lv 3 duration is **5 s** (Lv 2's value) plus the freeze. Text: "Chill and freeze 5 s; ice freezes chilled enemies 1.5 s".
8. Frost Lv 3:
   - fire on a frozen enemy acts normally and the freeze keeps running;
   - Frost Nova also freezes chilled neighbours;
   - a standing-shield scarecrow counts as an ordinary enemy.
9. Weakness pauses **cooldowns and wind-ups**. Effects that have already started run to their end.
10. Charge **adds to the walk**. Leap lasts **0.25 s** and is clamped to [140, 1140].
11. Split puts two slimes at x ± 70 at the Mother's y. There is **no split on a lethal hit**, and the split still happens while she is frozen.
12. Enrage starts strictly below 50 % and is **latched**.
13. Stomp hastes live non-boss enemies **on screen at the end of the wind-up**. Haste refreshes rather than stacks.
14. Growth uses item 12's compounding formula, applied at the spawn tick. **Shield durability is not scaled.**
15. The Blaze icon is unchanged.
16. Item 12's **strong policy is not built in this run**; Claude builds it with the tuning.
17. The bot's element is chosen for `column_target()`, otherwise for its own move target.

After approval, the run implements only this, reruns `run-all.sh`, and pastes the real output. Any `ERROR:` line that isn't a `SCRIPT`, `SHADER` or `Failed loading resource` error is listed and explained. The run ends by writing HANDOFF.md with every old → new value.