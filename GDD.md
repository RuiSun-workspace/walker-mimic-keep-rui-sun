# Current game design supplement, revisions 25–30

This Codex supplement supersedes conflicting gameplay numbers and UI descriptions in the earlier draft. Appendix C below preserves the pitch comparison at that earlier point. Reaching a measurable target is provisional until a human checks the feel.

| Feature | State | Behaviour and evidence |
|---|---|---|
| Title, two encounters, Endless | Implemented and machine-tested | Keyboard focus starts on Encounter 1. Each practice encounter lasts 90 seconds. Endless is the highlighted main challenge. See test_front_door, test_modes and test_encounter_bots. |
| Endless progression | Implemented and machine-tested | First seven thresholds are 5, 12, 20, 30, 40, 50 and 72 XP. Iron and wooden shields award two XP. Bosses arrive every 150 seconds. Normal HP compounds at 1.25/min from 120–180 s, 1.18/min to 600 s, then 1.25/min. The final boss index adjustment stays at 0.60 for later bosses while exponential growth continues. See Tuning and test_bosses. |
| Multishot and Pierce | Implemented and machine-tested | Pierce deals 100, 90, 80 then 70 percent physical on consecutive targets. From the first boss kill only the first impact per release can trigger Chain Lightning and claim magic. Other arrows retain half physical and immediate lightning damage with status coverage. |
| Mimi's Blessing | Implemented and machine-tested | The first three boss kills grant 22, 54 and 96 flat magic respectively, plus 9/4/0/0 by Multishot level. A standing shield spends the claim. Wildfire adds an area hit on fire releases, Frost Nova on ice. Blessing 3 adds 25 plus 15 per Blaze level on every element. The pulse targets nearby other minor enemies within 3.25 m, excludes intact shields, and deals half to iron. See test_blessing. |
| Homing | Implemented and machine-tested | Available after Multishot 2. With a mark or a single target, concentrate fire. Otherwise side arrows seek distinct threats within 25 degrees or continue straight. Aim and mark manually to change the tradeoff. See test_homing. |
| Sound and presentation | Implemented, human decision pending | Music candidate b1, effects, focus, HUD, card comparison and save warnings. Playback, reading speed, comfort and learning need a live check. |
| Pitch and release | Changed, human decision pending | Updated tuning evidence in TUNING.md. Local Windows build status in the current test report. Independent distribution check, human session and film evidence pending. |

The AI labour breakdown and the distinction between machine observations and personal experience are recorded in SOURCES.md. No human acceptance is implied.

---

# Mimic Keep — Game Design Document (Assignment 10 update)

> **Draft.** Written by Claude (Opus 5.5) on 2026-12-20 from the repository's own records, for Rui Sun to
> review. It updates the Assignment 4 GDD (*Mimic Keep GDD v0.1*, 2026-10-19) so that every feature carries
> one status label. No human gate is signed (§1.2). Where this file and `CHANGE-BRIEF.md` disagree, the
> brief's dated revisions win and the conflict should be reported, not silently fixed here.

**Status labels** (exactly one per goal, mechanic, requirement or feature):

| Label | Meaning in this document |
|---|---|
| **tested** | A named check in a suite that `scripts/run-all.sh` runs covers it; the suite and the check's ID or label are cited. Balance simulations and captures never make a row *tested*. |
| **implemented** | In the code (file or function cited), but no run-all check covers it; at most a scripted capture or a simulation shows it. |
| **human decision pending** | Acceptance is a human judgment (fun, readable, fair, look, feel, difficulty for a person). Where `prompts/a10/rui-playtest-notes.md` records Rui's verdict, the date, a short English paraphrase and his words are given. |
| **proposed** | Designed or agreed, not built. |

Section numbering follows the eighteen sections of the reusable GDD prompt (`prompts/zelda-gdd.md`); the
appendices add tests, traceability, the pitch ledger and provenance.

---

## 1. Metadata

| Field | Value |
|---|---|
| Game | Mimic Keep |
| Repository | `walker-mimic-keep-rui-sun` |
| Document | GDD v0.2 draft (this file), supersedes *Mimic Keep GDD v0.1* (Assignment 4, Word/PDF, 2026-10-19) |
| Designer and owner | Rui Sun, CSYE 7270, Fall 2026 |
| Drafted by | Claude (Opus 5.5), 2026-12-20; not yet reviewed by Rui |
| Revision described | repository HEAD `d9e683f` (run 9 export rehearsal); game source `4c8550e` (brief Revision 24) |
| Engine | Godot `4.7.2.stable.official.ed1daf0bf`, Forward+, typed GDScript |
| Platform | Windows 11 desktop; keyboard, mouse optional |
| Main scene | `res://front/app.tscn` (`godot/project.godot` `run/main_scene`) |
| View | 1280 × 720 px, stretch mode `canvas_items`, nearest texture filtering |
| Player-facing unit | 40 px = 1 m (`Tuning.PX_PER_M`, Revision 24); internal values stay in px |
| Authoritative design record | `CHANGE-BRIEF.md` §1–§14 and Revisions 1–24 (Rui's decisions, with his words) |
| Every number | `godot/game/tuning.gd` (card table `Tuning.CARDS`) |
| Latest full check run | `evidence/a10-rev24/summary.txt`: 90 rows, `not as expected: 0` (game source `4c8550e`) |
| Latest balance run | `evidence/a10-rev24/balance-all.txt` (bot, 7 seeds, 900 s cap) |

### 1.1 Sources read for this draft

`CHANGE-BRIEF.md`; `prompts/a10/rui-playtest-notes.md`; `README.md`; `HANDOFF.md`; `SOURCES.md`;
`godot/game/tuning.gd`; `godot/project.godot`; `godot/export_presets.cfg`; `scripts/run-all.sh`;
`evidence/a10-rev24/summary.txt`, `balance-all.txt`; the 60 fps logs in `logs/` (committed with Revision 24);
`pitch/PROJECT-BRIEF.md` (tag `a8`); `evidence/a10-audit/AUDIT.md`; `evidence/a10-run9/NOTES.md`; the A4 GDD
(`Desktop/7270/GDD-Mimic-Keep/Mimic-Keep-GDD.pdf`, read as extracted text); selected scripts in `godot/game/`.

### 1.2 Human gates (from the GDD prompt)

| Gate | Reviewer | Date | Document revision | State |
|---|---|---|---|---|
| Vision | — | — | — | pending |
| Systems | — | — | — | pending |
| World | — | — | — | pending |
| Scope | — | — | — | pending |

Rui's design decisions are recorded in the brief, but nobody has reviewed *this document*. Agent drafting
signs no gate.

---

## 2. Vision

**A4 vision (kept where still true).** "A greedy little treasure-chest mimic lives in your keep … Slide along
the castle wall, let your weapon fire on its own, and mix fire, frost and lightning against wood, iron and
straw." The wall, the auto-firing archer, Mimi as the thing being protected, and elements against materials
are all in the build.

**The game as built (game source `4c8550e`).** Mimic Keep is a short, fixed-screen 2D wall-defence game. The
archer slides left and right along the castle wall and shoots on their own. The player decides where to
stand, which of three arrow elements to fire (fire, lightning, ice; one key cycles them), which enemy to mark
with the mouse, and, in Endless, which level-up card to take. Four enemy types and three bosses answer to each
element differently. Two 90 s encounters each reward a different choice; Endless runs until the gate falls
and is the main mode (Rui, Revision 14.1: "我认为这个游戏的主模式就应该是这个无尽模式").

**What changed since A4, in one line.** The A4 campaign roguelite (Camp, gems, five stages of ten waves,
Mimi's shop and moods, gold, hearts, dash, several weapons) was not built; the game became one screen, two
designed encounters and an Endless mode with cards and bosses (§19 gives each change and its reason).

| Item | A4 (v0.1) | Now |
|---|---|---|
| Genre | roguelite auto-shooter castle defence | auto-shooter wall defence with in-run cards (no meta-progression) |
| Session | one run = one stage = 10 waves, 12–15 min | encounters 90 s; Endless target 5–6 min (Rui, 2026-12-19) |
| Audience | players of short "one more run" games, 10+ | unchanged as intent; the A8 pitch adds the reader "hiring manager" for a "technical designer" portfolio piece |
| Platform | Windows PC, keyboard or gamepad | Windows desktop, keyboard (mouse optional); no gamepad |

---

## 3. Pillars

| ID | Pillar | Source | What it means for decisions now | Status |
|---|---|---|---|---|
| P1 | **Readable chaos** | A4 §2.3 | each enemy's material and the right element can be read at a glance: enemy fact cards before each mode, distinct body looks, element-coloured arrows and hits, boss notes | human decision pending |
| P2 | **Clever over strong** | A4 §2.3 | a fitting element choice should beat raw numbers. Rui's play found raw stacking dominant once (2026-12-19, Revision 18 build: Pierce + Chain Lightning + five-arrow Multishot "伤害还是太高了"), and his Revision 23 plan flags Multishot Lv 3 as a possible deciding card | human decision pending |
| P3 | **Protect someone you like** | A4 §2.3 | Mimi is visible behind the gate, blinks, trembles below 33 % gate HP and spits out the cards; the A4 moods, gifts and shop were not built | human decision pending |
| P4 | **Depth with simple controls** | instructor's A8 comment; brief §1 item 1 | one movement axis, one element key, an optional mouse mark; depth comes from enemies and elements, not inputs | human decision pending |

---

## 4. Core loop

**Moment to moment (seconds).** Read the field → walk under a threat or mark it with a left click → press
Space for the element it needs → the archer draws and releases on its own → the hit applies damage, a status
or a reaction → a kill adds card XP (Endless).

**Run loop (Endless, minutes).** Card XP reaches a threshold → the run pauses, Mimi opens and three cards fly
out → take one (a new card or the next level of a held one) → every 150 s a boss enters; killing it gives an
extra offer → the gate falls → the end summary → Retry or Title. A longer survival time is saved.

**Encounter loop (90 s).** A fixed-seed spawn table built around one tactical lesson; survive 90 s to clear;
the cleared flag and the best gate HP left are saved.

**No outer loop.** The A4 Camp, gems and permanent unlocks were not built (§15).

---

## 5. Player-experience goals

| ID | Goal | Linked mechanics | Status and evidence |
|---|---|---|---|
| G-01 | A new player is playing within seconds without reading (A8 pitch §4: "double-click the exe, press Enter … move with A/D") | M-01, M-02, M-21 | human decision pending: no stranger has launched the export (Appendix B) |
| G-02 | The player can tell what each enemy is made of and which element it needs (P1) | M-05–M-11, F-02 | human decision pending. Rui, 2026-12-17 (run 1): ice putting fire out and the slow-down are easy to see, "能看出来冰灭火，减速也能看清" |
| G-03 | In two situations, different choices work, and a new player changes tactics and can explain why (instructor, brief §1) | M-13, M-14 | human decision pending: the brief §9 new-player test has not been run (Revision 21.9). The bot claims are M-13 and M-14 (tested, TS-18) |
| G-04 | A sensible build gets 8–10 cards and a run of at least 5–6 min (Rui, 2026-12-19: "至少应该能拿到八到十张卡 … 至少在五到六分钟一把") | M-15, M-16, M-17, M-18 | human decision pending for Revision 24. Bot only: §8.3 |
| G-05 | No single build or card makes the choice meaningless (A8 pitch §7) | M-18 | human decision pending. Rui, 2026-12-19 (Revision 16 build): numbers acceptable but the three arrows unbalanced, "三种箭平衡其实不是很好" |
| G-06 | Menus work by keyboard alone and read clearly | M-21 | Rui, 2026-12-17 (run 6): the keyboard path and screens went smoothly and were readable, "都顺利、看得清" |
| G-07 | Records survive closing the game | M-20 | Rui, 2026-12-17 (run 6): the record was still there after restarting, "重开后记录还在" |
| G-08 | The three bosses feel different to fight | M-16 | human decision pending. Rui, 2026-12-19 (Revision 18 build): he could not see the difference, "三个 BOSS 打起来的区别，我根本就没有看出来"; skills and looks were added after (Revisions 19, 20) and not yet judged |
| G-09 | Losing feels like letting Mimi down, not a number reaching zero (P3) | F-18, F-19 | human decision pending |
| G-10 | Card pace near Rui's Revision 23 targets: 1 card by 0:20, 5 by 2:00, 6 by 2:30, 9–10 by 4:00, 15–17 by 6:00 ("后半段属于设计目标") | M-15, M-17 | human decision pending; not measured card by card (HANDOFF, Revision 23 "Unverified") |

---

## 6. Mechanics

Each mechanic lists purpose, inputs, state, rules, outputs, edge cases, scope boundary and evidence. Lengths
are px with metres where the player sees them; times are game seconds. Test IDs (TS-xx) are in Appendix A.

### M-01 Archer movement — **tested**

- **Purpose:** choose which enemies fall inside the shooting cone; the player's main decision (A4 §2.2 USP 3).
- **Inputs:** `move_left` (A, ←), `move_right` (D, →).
- **State:** `Archer.position.x`; the archer stands on the wall walk (y 572).
- **Rules:** 420 px/s (10.5 m/s; `ARCHER_SPEED`, A4 §5.1); x kept 40 px from each edge (`ARCHER_MARGIN`).
  The A4 dash (180 px, 2.5 s cooldown) was not built.
- **Outputs:** archer position; the cone moves with it.
- **Edge cases:** (1) both keys held: the axis is 0 and the archer stands (`Input.get_axis`; not checked); (2) at an
  edge the archer stops (TS-02 "the archer stops at the right edge"); (3) while paused or after the run ends,
  movement keys do nothing (TS-21 T3 freezes the run; TS-22 C1 "move nothing" during the card guard).
- **Scope boundary:** one axis only; no vertical movement, no dash, no hearts.
- **Evidence:** TS-02 test_input "D moves the archer +210 px in 0.5 s" and the three siblings.

### M-02 Auto-aim with lead (Revision 24) — **tested**

- **Purpose:** keep "the weapon fires on its own" (A4 §7.2) while fixing the miss Rui reported on fast, far
  enemies (2026-12-20: the enemy "会走到射出去的箭前面", especially slimes).
- **Inputs:** none from the player beyond position and the mouse mark (M-03).
- **State:** `Archer.aim_target()`, `auto_target()`, `aim_kind` (`&"mark"` or `&"auto"`), the locked target of
  the draw in progress.
- **Rules:** with no shootable mark the archer aims at `auto_target()`: the nearest live enemy on screen
  (0–1280 × 0–720) inside the 120° upward cone (`FIRE_CONE_DEG`). With none it holds fire ("不射，等敌人进射界",
  Rui, Revision 24). Every shot leads: `Archer.lead_point()` solves for the point where a 900 px/s arrow meets
  the target at its current velocity; the aim's y is capped at the wall line (y 530). History: nearest-target
  (A4–Revision 18) → straight up when unmarked (Revision 19.1, Rui: "场上有敌人就一直射") → auto-aim with lead
  (Revision 24, Rui: "把原来的自动追踪功能加回来").
- **Outputs:** draw direction; arrow velocity.
- **Edge cases:** (1) enemy above the screen or outside the cone: no draw (TS-27 AA2); (2) a target that leaves
  the cone during the 0.3 s draw cancels the shot with no arrow (A7 rule; TS-05 test_archer_edges); (3) a
  fast slime 560 px away is hit by the first led arrow without Homing (TS-27 AA4; it shows the led arrow hits,
  not how often an unled one would miss); (4) a frozen slime can stay the nearest target while another runs
  (audit F1, 6.3 % of ice shots in the run-2 audit); the mark (M-03) is the player's answer.
- **Scope boundary:** no manual aim, no fire button.
- **Evidence:** TS-27 test_auto_aim AA1–AA6; TS-01 test_rules "archer ignores a scarecrow outside the 120
  degree cone (Revision 24 …)"; TS-25 L3, L4, L8.
- **Requirement M-02.1** lead aim capped at the wall line (`archer.gd` line 59): **implemented** (no check
  names it).

### M-03 Mouse mark (Revision 17.1) — **tested**

- **Purpose:** let the player choose the target directly (Rui, 2026-12-19: "左键点敌人锁定，右键取消"), which
  also makes Encounter 2's lesson playable without walking.
- **Inputs:** `target_pick` (left button), `target_clear` (right button).
- **State:** `Archer.marked_target`; `World/TargetMark` ring (`target_mark.gd`, read-only `in_reach()`).
- **Rules:** a left click marks the nearest enemy whose centre is within 28 px (0.7 m; bosses 61.6 px) of the
  click; a left click on empty ground or a right click clears. A shootable mark (alive, on screen, in the cone)
  comes before auto-aim; otherwise the mark stays set and the archer auto-aims. The ring is solid while the mark
  can be shot, dashed with a walk arrow when it cannot (Revision 21.1).
- **Outputs:** aim choice; ring.
- **Edge cases:** (1) a click 29 px away marks nothing, 28 px marks (TS-25 L1); (2) clicks while paused or
  after the run do nothing (L6); (3) the marked enemy's death, a restart and the run's end clear the mark (L5).
- **Scope boundary:** one mark; no keyboard targeting key.
- **Evidence:** TS-25 test_target_lock L0–L9; TS-27 AA5, AA6; TS-26 B8 (boss pick radius).
- **Requirement M-03.1** dashed ring and walk arrow when out of reach: **implemented** (capture
  `evidence/a10-rev21/captures/03_mark_out_of_reach.png`).

### M-04 Shot cadence and arrows — **tested**

- **Purpose:** a readable, fixed rhythm the cards can change.
- **State and rules:** one arrow every 0.6 s (`FIRE_INTERVAL`; Quick Shot 0.50 / 0.43 / 0.37 s); the draw
  starts 0.3 s before release and the arrow leaves on the shot's active frame (A7). Arrows fly at 900 px/s
  (22.5 m/s) and hit the first enemy within 26 px (0.65 m) of its centre (`arrow.gd`, a `Node2D` distance test;
  no physics layers). An arrow takes the element selected when it is released.
- **Edge cases:** (1) a switch during the draw changes that arrow (TS-12 "Space mid-draw … gives arrow 2 the
  new element"); (2) the bow cannot release faster than every 20 ticks at 60 Hz (Revision 16.3); (3) cooldowns
  round up to whole ticks (TS-24 A4).
- **Scope boundary:** one weapon; the A4 crossbow, staff, slingshot, axes and support weapons were not built.
- **Evidence:** TS-04 test_archer_state_machine, TS-05 test_archer_edges, TS-06 test_pins_a7 (re-pinned in
  Revision 24 to measured values), TS-24 A4.

### M-05 Elements and switching — **tested**

- **Purpose:** the player's second decision: which element this enemy needs.
- **Inputs:** `element_next` (Space). Cycle fire → lightning → ice → fire; every run starts on fire.
- **State:** `Archer.current_element`; `HUD/ElementDisk` (accessibility name "Arrow element: Fire/Lightning/Ice").
- **Rules:** brief §2.1. A Space that confirms a menu or card never also switches (Rui's prediction §10.5 #1).
- **Outputs:** the next arrow's element, arrow look and bow-string tint.
- **Edge cases:** (1) Space while paused or after the run ended does not switch (TS-12); (2) Space during the
  card fly-in and guard takes no card and switches nothing (TS-22 C1); (3) Space on a focused menu button acts
  on the button only (TS-21 T2, T3; README "Routing").
- **Scope boundary:** no element per weapon slot (A4 runes); no fourth element.
- **Evidence:** TS-12 test_element_input; TS-21 T2/T3; TS-22 C1; TS-23 P1, P2.

### M-06 Damage model and the damage table — **tested**

- **Purpose:** make each element matter per enemy (A8 pitch §5: "a damage table … pinned by headless tests").
- **Rules:** every arrow deals physical 10 (`ARROW_DAMAGE`; Sharp Arrows 14 / 18 / 24) times the enemy's
  physical factor, plus its element's effect. Iron takes 0.2 of physical and of reaction damage; a standing
  wooden shield takes 0 on the body and loses durability instead; bosses have their own factors (M-16).
  Brittle (card) multiplies damage taken by a chilled enemy, judged on the state before the hit.
- **The table** (one arrow, no cards; HP left from full, as pinned by TS-14 and TS-11):

| Enemy (HP, speed, gate dps) | Fire | Lightning | Ice | Ice then fire |
|---|---|---|---|---|
| Straw scarecrow (40, 45 px/s, 5) | 10 + ignition 6, Burning 4/s for 4 s → 24 at once | 10 → 30 | 10, chilled 3 s → 30 | 10 + (10 + 15), chill ends, no burn → 5 |
| Wooden-shield scarecrow, shield standing (body 40, 40 px/s, 5) | body 0; shield chipped 5 and set burning | body 0; chipped 5 | body 0; chipped 5; chilled | reaction blocked; chipped 5 + 5; chill ends; shield **not** lit |
| Shield fallen (acts as straw, 45 px/s) | as straw (24) | 30 | 30, chilled | 5 |
| Iron (120, 20 px/s, 10) | 2, never burns → 118 | 2 + conduction 20 → 98 | 2, chilled → 118 | 2 + (10 + 15) × 0.2 → 113 |
| Water slime (50, 130 px/s, 8; 0 while frozen) | 10, never burns → 40 | 10 + conduction 10 → 30 | 10, **frozen** 3 s → 40 | 10 + 10 (frozen is not chilled) → 30 |

- **Edge cases:** (1) a fire re-hit refreshes Burning to 4 s with no second ignition (TS-11 "fire then fire":
  hp 14); (2) lightning on a chilled enemy leaves the chill (TS-11 "ice then lightning"); (3) the reaction is
  used up: the next fire hit is plain (TS-11 "ice then fire then fire").
- **Scope boundary:** no critical hits, no damage numbers on screen, no armour types beyond the factors above.
- **Evidence:** TS-14 test_enemy_table (121 checks, every cell and pair); TS-11 test_elements (30).

### M-07 Burning and first-ignition damage — **tested**

- **Purpose:** fire is the answer to straw (A4 6.3 "4 dmg/s for 4 s"), with an up-front hit so it keeps up with
  lightning's instant damage (Rui, notes row dated 2026-12-19, built as Revision 22: "电箭就能对稻草人造成额外的立即八点伤害。而火只有每秒四点").
- **State:** `burn_time_left`, `is_burning()`, `ignite_paid`.
- **Rules:** Burning 4 per s for 4 s (Blaze 6 / 8 / 10 per s; the Straw Giant takes ×3); a fire re-hit
  refreshes. A fire arrow that sets the enemy's own body burning deals ignition damage at once: 6 without
  Blaze; with Blaze 14 / 16 / 18, and 14 / 24 / 26 on a plain straw scarecrow (Revision 24 item 07; a
  fallen-shield scarecrow counts as "other"). No ignition for a refresh, a Wildfire spread, a standing shield
  catching fire, or the +15 reaction. Burning follows `Engine.time_scale` and stops while paused.
- **Edge cases:** (1) at time scale 2 Burning still lasts 4 s of scaled time (TS-01); (2) a kill by a burn tick
  emits `died` once and no `burning_ended` (TS-14); (3) Burning and Chilled never coexist (TS-11).
- **Scope boundary:** iron, the slime and the Slime Mother never burn.
- **Evidence:** TS-01 test_rules (Burning lasts 4.0 s, deals 16, refresh, pause); TS-11 "table [fire]: hp 24 …
  ignition 6 (Revision 22)"; TS-24 B0 (straw 14 / 24 / 26, Giant 18), B1 (Blaze per-second values).
- **Requirement M-07.1** (Revision 24 item 06) the first fire arrow on a body that Wildfire lit pays the
  ignition once per burn (`scarecrow.gd` `hit()`, `ignite_paid`; switch `IGNITE_AFTER_WILDFIRE`): **implemented**
  (no check; measured only by the fire balance runs, §8.3).

### M-08 Chill, freeze and Frost Lv 3 freeze — **tested**

- **Purpose:** ice buys time (the Encounter 1 lesson) and sets up reactions.
- **State:** `chill_time_left`, `freeze_time_left`, `freeze_immune_left`; read-only `is_chilled()`,
  `is_frozen()`, `is_freeze_immune()`.
- **Rules:** an ice hit chills straw, shield and iron: top speed × 0.5 for 3 s (Frost 4 / 5 / 5 s), reached
  through the A9 force limit; a re-hit refreshes, no stacking. On a water slime it freezes instead: velocity 0
  at once (the only exception to the force limit), 3 s (Frost 4 / 5 / 5 s), no gate damage while frozen; ice
  on a frozen slime does not refresh; after the thaw 2 s of immunity, during which ice chills. Frost Lv 3: ice
  on an already chilled ordinary enemy (not a slime, not a boss) freezes it 1.5 s, then 3 s immunity.
- **Edge cases:** (1) a chilled enemy at the wall still deals full gate damage (TS-14); (2) a frozen slime is
  not moved by its pushing neighbours (TS-15 "moves 0 px during its whole freeze"); (3) status timers freeze
  while paused and are cleared by a restart (TS-11, TS-14, TS-21 T3; Rui's prediction §10.5 #3).
- **Scope boundary:** no A4 three-stack Frozen; ordinary enemies freeze only through Frost Lv 3.
- **Evidence:** TS-11; TS-14 ("Frozen lasts 3 s", "freeze immunity lasts 2 s", "O4: ice during the immunity
  chills"); TS-13 test_chill_steering; TS-15; TS-24 B2, F3.

### M-09 Fire on chilled (+15) and ice putting fire out — **tested**

- **Purpose:** the one damage reaction without cards, and the trap in Encounter 2.
- **Rules:** a fire arrow on a chilled enemy deals its physical damage + 15 reaction damage (`FIRE_ON_CHILL_DAMAGE`,
  Revision 1.1, was +25), ends the chill and does not ignite (O1). Reaction damage is scaled like physical (O2):
  iron takes 3, a standing shield blocks it. An ice hit on a burning enemy ends Burning, then chills
  (Revision 1.2), so the two never coexist. Melt (card) raises +15 to +30 / +45 / +60.
- **Edge cases:** (1) a frozen slime is not chilled: fire deals 10 only (O3); (2) a slime chilled during its
  immunity takes +15 (Revision 2.5); (3) the first fire arrow on a chilled shield scarecrow chips the shield,
  ends the chill and lights nothing (TS-14 "shield [ice then fire]").
- **Scope boundary:** the A8 "ice plus lightning stun" was dropped (brief §14).
- **Evidence:** TS-11 "fire on a chilled scarecrow 1 s into the chill: hp 40 - 10 - (10 + 15) = 5"; TS-14 iron
  and shield rows; TS-23 P6 (steam effect on the reaction); TS-24 M (Melt).

### M-10 Wooden shield durability (Revision 15.1) — **tested**

- **Purpose:** fire is the fastest answer to a shield, but every arrow makes progress (Rui, 2026-12-18:
  the old 5 s wait "吞剑", "交互性非常差").
- **State:** `shield_durability` (40), `is_shield_standing()`, `is_shield_burning()`.
- **Rules:** every arrow on a standing shield chips 0.5 × its physical damage (5; 7 / 9 / 12 with Sharp
  Arrows); burning removes 8 per s and never goes out by itself; ice puts the fire out and lost durability stays
  lost. The body takes no damage or element effect while the shield stands. At 0 the shield falls and the enemy
  becomes a straw scarecrow (40 HP, 45 px/s); the breaking arrow spends its element on the shield. Overload's
  burst blows a standing shield off at once.
- **Edge cases:** (1) 7 lightning arrows leave it at 5, the 8th breaks it (TS-14); (2) a fire arrow that breaks
  it does not light the body (TS-14, Revision 15.4); (3) chain jumps, Storm and the High Voltage shock are
  blocked and do not chip (TS-24 V, L, S).
- **Scope boundary:** Blaze does not change shield burning (TS-24 B1).
- **Evidence:** TS-14 shield rows and timing checks; TS-16 shield flame and bar checks. Rui, 2026-12-19
  (run 8b): the shield has no problem, "木盾目前我看是没有任何问题的".

### M-11 Conduction — **tested**

- **Rules:** a lightning hit adds conduction on iron (+20) and the water slime (+10), not reduced by armour;
  no other enemy conducts without cards. High Voltage multiplies conduction (× 1.5, × 2) and adds a shock on
  straw (8 / 12 / 16). Chain Lightning carries it to other enemies (M-18).
- **Edge cases:** (1) two lightning arrows on iron: 22 + 22, no chaining without the card (TS-14); (2) straw
  takes 10 and no shock without High Voltage (TS-24 N); (3) a standing shield blocks the shock (TS-24 V).
- **Evidence:** TS-14 iron and slime rows; TS-24 V, L.

### M-12 Gate, winning and losing — **tested**

- **Rules:** the gate has 100 HP (A4 §7.2). An enemy at the wall line (y 530) attacks the gate at its gate dps
  (straw 5, shield 5, iron 10, slime 8 and 0 while frozen; bosses M-16). Thick Gate multiplies gate damage by
  0.8 / 0.65 / 0.5; Repairer adds 2 / 3 / 4 HP per s up to 100. Encounters and the test-only prototype wave are
  won by surviving 90 s; every mode is lost at 0 gate HP. R or Enter restarts after the end.
- **Edge cases:** (1) after a loss the field freezes (TS-01); (2) R does nothing during play (TS-02); (3)
  frozen enemies at the wall deal 0 (TS-14, TS-24 F3).
- **Scope boundary:** no archer hearts, no enemies that shoot the archer.
- **Evidence:** TS-01 ("one scarecrow at the wall takes 5 gate HP per second", "gate at 0 HP loses the run",
  "surviving 90 s wins the run"); TS-14 gate rows; TS-24 G1, G2.

### M-13 Encounter 1 "the fast enemy" — **tested**

- **Purpose:** the instructor's first situation: "freezing a fast enemy buys time to stop it" (brief §1).
- **Rules:** seed 1; a straw scarecrow every 5 s from 1 s (18 in all; Revision 9.1, Rui "每 5 秒一个"); a pack of
  three slimes at 10, 30, 50 and 70 s; survive 90 s; no cards. Enemy card: scarecrow and slime.
- **Claim:** on each seed 1–5, the right policy (ice until each slime is frozen, then lightning; fire
  otherwise) loses at most half the gate HP of the wrong policy (fire only), and the wrong policy loses at least
  30 (Revision 4.3; a fallen gate counts as 100). Bots mark their move target with a real click (Revision 19.14).
- **Edge cases:** (1) the same seed and policy give the same run twice (TS-18 "E1 seed 1 right policy twice");
  (2) R replays the same spawns (TS-17); (3) no card offer and no XP bar (TS-22 C7).
- **Evidence:** TS-17 "Encounter 1 (built-in seed 1): 30 spawns, each at its table time"; TS-18 E1 seeds 1–5
  (log at Revision 24: right 0.00, wrong 100.00 on every seed, `logs/godot_test_encounter_bots_60fps.log`).
- **Requirement M-13.1** (difficulty for a person): **human decision pending**. Rui, 2026-12-17 (run 4,
  scarecrow every 3 s): too hard, "关卡一太难了"; at 6 s: fine, "合适"; at run 6: too few, "关卡一的出怪还是有些少了".
  The current 5 s version has no recorded verdict.

### M-14 Encounter 2 "who first" — **tested**

- **Purpose:** the instructor's second situation: "targeting a different enemy first protects the wall better
  than repeating ice then fire" (brief §1).
- **Rules:** seed 2; at 1, 26, 51 and 76 s two wooden shields enter 400 px either side of an x drawn in
  [460, 820]; the group's iron appears in the field at y 290, 1.5 s later, with a pulsing "!" warning at its
  spot meanwhile (Revisions 21.3, 22.5); one slime pack at 45 s; no plain scarecrows; survive 90 s; no cards.
- **Claims:** (a) right (fire each shield once, then lightning on the iron, ice only on slimes) vs wrong (stay
  on the nearest shield alternating ice and fire), same rule as M-13; (b) who-first: right loss ≤ 0.5 × the
  loss of "wrong movement + right elements", which must be ≥ 30 (Revision 21.3).
- **Edge cases:** (1) with the right elements, standing under a shield the whole time must still lose ≥ 30
  (claim b); (2) a marked shield is shot although the iron is nearer (TS-25 L9); (3) the iron height was tuned
  once by measurement, y 260 → 290, when ignition damage made claim (b) fail (Revision 22.5).
- **Evidence:** TS-17 "Encounter 2 (built-in seed 2): 15 spawns", "Encounter 2 has no plain scarecrow"; TS-18
  E2 seeds 1–5 (Revision 24 log: right 0.00, wrong 100.00, wrong movement + right elements 56.00–56.50).
- **Requirement M-14.1** the iron warning marker (`card_fx_view.gd`, `Main.pending_irons`): **implemented**
  (capture `evidence/a10-rev21/captures/05_enc2_iron_warning.png`).
- **Requirement M-14.2** (difficulty for a person): **human decision pending**. Rui, 2026-12-17 (run 4):
  Encounter 2's difficulty was normal, "第二关的难度正常"; that build spawned the iron with the shields. The
  current version has no recorded verdict.

### M-15 Endless spawning — **tested**

- **Purpose:** rising pressure until the gate falls; the main mode.
- **Rules (`tuning.gd`, `main.gd` `_endless_tick`):**
  - Interval between ordinary spawn events: max(0.45, 4.0 − t / 120) s (4.0 at 0 s, 3.0 at 120 s, 1.0 at 360 s,
    0.45 from 426 s); the wait after a slime pack is × 3.
  - Slow-down factor on ordinary events, the largest that applies, never a product: × 2.0 in [135, 150) s, × 1.5
    while the first boss lives, × 1.3 in [270, 315) s (Revisions 22.3, 23.1, 24.1). Bosses, summons and the
    pack's × 3 are untouched; nothing is made up afterwards.
  - Types unlock at straw 0 s, shield 30 s, iron 90 s, slime 110 s; weights 4 / 2 / 1 / 1; a slime member is a
    pack of 3.
  - Members per event: 1 before 270 s; alternating 1 and 2 in [270, 300) s; then 2 + floor((t − 270) / 120)
    (2 from 300 s, 3 from 390 s, 4 from 510 s).
  - HP of every enemy spawned at t (bosses and summons included): × 1.25 ^ (max(0, t − 120) / 60), compounding
    (× 1.25 at 180 s, × 2.44 at 360 s, × 5.96 at 600 s). Shield durability is not scaled.
- **Edge cases:** (1) no time limit; ends only at 0 gate HP (TS-17); (2) no type before its unlock (TS-17);
  (3) card offers never touch the spawn RNG (TS-22 C8).
- **Evidence:** TS-17 endless_interval, endless_event_count, endless_spawn_count, endless_hp_factor, "every gap
  is endless_interval(t) (x3 after a slime pack)", "every enemy … entered with hp == max_hp()"; TS-22 R23.
- **Requirement M-15.1** × 2.0 in [135, 150) s and × 1.5 while the first boss lives: **tested** (TS-22 R23).
- **Requirement M-15.2** × 1.3 window starting at 270 s (Revision 24, was 285): **implemented**. R23 samples 290 s
  and 315 s only, so it passes under both starts; its label still says "285-315 s".
- **Requirement M-15.3** type weights 4 / 2 / 1 / 1: **implemented** (no check reads the weights).

### M-16 Bosses (Revisions 17.6, 18, 19.9) — **tested**

- **Purpose:** periodic peaks that each reward one element or reaction (Rui, 2026-12-19: "应该有对应属性或者反应对它有这个特殊加成").
- **Common rules:** in Endless one boss every 150 s (150, 300, 450 …), drawn by its own `boss_rng`, never the
  same kind twice in a row; the n-th boss has base HP × 1.6^(n − 1) × the Endless HP factor; a boss alive at the
  next 150 s does not delay the next. Bosses steer like other enemies (radius 123.2 px), are hit within 57.2 px
  and picked within 61.6 px; they summon at the wall; a weakness status pauses summon and skill timers. A boss
  kill opens an extra card offer at once (thresholds unchanged) and counts as one kill. A bar with name, HP and a
  note shows each live boss; "Boss in N s" shows in the last 15 s before each.

| Boss | HP / speed / gate dps | Summons | Weakness | Skills |
|---|---|---|---|---|
| Straw Giant | 350 / 15 px/s / 20 | 3 straw every 8 s | while burning: burn × 3, no summons, skills paused | Stomp every 10 s (0.8 s wind-up): on-screen non-boss enemies × 1.5 speed for 3 s. Enrage below 50 % HP: speed × 2, red |
| Iron Colossus | 500 / 10 px/s / 25 | 1 iron every 12 s | physical × 0.1, fire no effect; lightning conducts 40, × 2 while chilled; chilled: no summons, skills paused | Bulwark every 12 s for 3 s: takes 25 %. Charge every 15 s: 1 s glow, then 80 px forward in 0.4 s, never past the wall line |
| Slime Mother | 300 / 40 px/s / 20 | pack of 3 every 12 s | ice freezes 0.8 s (Frost does not lengthen it), then 5 s immune; frozen: × 2 from every source, no summons, no gate damage, skills paused; conducts 20; fire is physical only | Leap every 8 s: 150 px away from the archer in 0.25 s, x kept in [140, 1140]. Split once at ≤ 50 % HP (not on a lethal hit): 2 slimes at x ± 70 |

- **Edge cases:** (1) a boss kill on a threshold kill: the threshold offer first, then the boss offer (TS-26
  B6); (2) Enrage not at exactly 50 %, latched once below (B10); (3) Brittle and the Mother's frozen × 2
  multiply: (10 + 20) × 1.8 × 2 = 108 (B7).
- **Evidence:** TS-26 test_bosses B1–B14 (52 checks).
- **Requirement M-16.1** boss-bar notes (`boss_bar.gd` `notes()`, Revision 21.2): **implemented** (capture
  `evidence/a10-rev21/captures/04_boss_notes.png`).
- **Requirement M-16.2** boss warning "Boss in N s" (`hud.gd`, `Game.boss_warning_left()`): **implemented**
  (capture `evidence/a10-rev23/captures/03_boss_warning.png`).

### M-17 Card XP, thresholds and offers — **tested**

- **Purpose:** in-run growth through choices (A8 pitch §2).
- **State:** `Main.card_xp`, `kills`, `offers_made`; `card_rng` (separate from the spawn RNG).
- **Rules:** Endless only, in a run the title started. Kills give card XP: iron 2, shield scarecrow 2, every
  other enemy 1 (Revision 22.4). Offers at 5, 12, 20, 30, 42, 50 (Revision 23.2), 72, 90, 110, 132, then each
  gap 2 more. An offer pauses the run, opens Mimi and flies three distinct cards out of her mouth in 0.6 s; input
  is ignored during the fly-in and a further 0.5 s. Cards are drawn from those not at their maximum whose
  requirement is met; fewer when fewer remain; none when none remain. Each of the first 3 threshold offers holds
  at least one output card (every card except Homing, Frost, Repairer, Thick Gate; Revision 22.2). The first
  threshold offer after Storm becomes available shows Storm in one slot, once per run (Revision 23.5). A/D or ←/→
  move the focus; Enter or Space takes a card (a held card rises one level). An upgrade card also shows
  "Now: <current effect>".
- **Edge cases:** (1) Space, Enter, P and Esc during the fly-in and guard do nothing (TS-22 C1); (2) with all
  47 levels taken the next threshold offers nothing and does not pause (C5); (3) Restart clears card state (C6).
- **Evidence:** TS-22 test_cards C0–C10, R22 ("guarantee_output", "iron and shield kills give 2 card XP"), R23
  (6th threshold 50), C3 (its prediction mirrors the output guarantee and the Storm slot, Revision 23.8);
  TS-26 B6 (boss offers).
- **Requirement M-17.1** "Now:" line on upgrade cards (`run_menus.gd` line 192): **implemented** (captures
  `evidence/a10-rev23/captures/04_upgrade_card.png`, `evidence/a10-rev24/captures/01_cards_320.png`).

### M-18 Card effects (17 cards) — **tested**

Values per level from `Tuning.CARDS` (game source `4c8550e`). Lengths are shown to the player in metres.

| Card | Lv 1 | Lv 2 | Lv 3 | Requires | Check (TS-24 unless noted) |
|---|---|---|---|---|---|
| Pierce | passes 1 enemy | 2 | 3 | — | A1, A6, P1–P4 |
| Multishot | 2 parallel arrows, 12 px apart | 3 at 0°, ±8° | 5 at 0°, ±8°, ±16° | — | A2, A6 |
| Homing | arrows turn ≤ 270°/s toward their target | — | — | Multishot 2 (Revision 24) | A3; requirement TS-22 C9, C1 |
| Quick Shot | 0.50 s | 0.43 s | 0.37 s | — | A4 |
| Sharp Arrows | physical 14 | 18 | 24 | — | A5 |
| Blaze | burn 6/s, ignite 14 | 8/s, ignite 16 (straw 24) | 10/s, ignite 18 (straw 26) | — | B0, B1 |
| Wildfire | burning straw lights straw within 3.25 m (130 px), checked every 0.5 s | 4.25 m | 5.25 m | — | W |
| Frost | chill and freeze 4 s | 5 s | 5 s; ice freezes chilled ordinary enemies 1.5 s | — | B2, F3 |
| Brittle | chilled take +40 % (frozen +80 %) | +70 %; frozen ordinary enemies shatter on death: 10 within 2.5 m | +100 %; shatter | — | BR |
| Frost Nova | ice hit chills enemies within 2.75 m (110 px), freezes slimes | 3.75 m | 4.75 m | — | FN |
| High Voltage | shock straw 8 | shock 12, conduction × 1.5 | shock 16, × 2 | — | V |
| Chain Lightning | 2 jumps, 4 m (160 px), each 70 % of the last | 3 jumps, 5 m | 4 jumps, 6 m | — | L |
| Storm | every 6 s lightning strikes every on-screen enemy for its conduction or shock; every 4 s with both at Lv 3 | — | — | High Voltage 2 + Chain Lightning 2 (Revision 21.4) | S |
| Melt | fire on chilled +30 | +45 | +60 | — | M |
| Overload | lightning on a burning enemy bursts 30 within 2 m (80 px); iron takes 50 %; a standing shield is blown off | 45, 2.75 m | 60, 3.5 m | — | O |
| Repairer | gate +2 HP/s (worker drawn) | +3 | +4 | — | G2 |
| Thick Gate | gate damage −20 % | −35 % | −50 % | — | G1 |

- **Pierce detail (Revisions 19.2, 24):** only the first enemy hit takes the element; the second takes physical
  + 6 (`PIERCE_SECOND_BONUS`, × the physical factor: iron 0.2 × 16 = 3.2); later ones physical only.
- **Shatter detail (Revision 24 item 08):** not reduced by iron's factor; Brittle applies; a standing shield takes
  it as a chip; no recursion; bosses neither shatter nor take it. TS-24 BR checks the damage to two chilled
  neighbours at 60 px and nothing at 120 px. **Requirement M-18.1** (no recursion, boss exclusion, shield chip):
  **implemented** (no check names them).
- **Edge cases:** (1) a lethal hit still chains and still makes a Frost Nova (TS-24 L, FN); (2) a restart clears
  every card effect (TS-24 R); (3) Chain never returns to an enemy it has struck (TS-24 L).
- **Scope boundary:** no rerolls, no shop, no "synergy" gold border (A4 §7.3).
- **Evidence:** TS-24 test_card_effects (122 checks); TS-22 C9 ("17 cards … only Homing (Multishot 2, Revision
  24) and Storm … have requirements"), C10 (every line names its value; no line shows px).
- **Requirement M-18.2** (cards balanced for a person): **human decision pending** (§8.3).

### M-19 A9 steering in real play — **tested**

- **Purpose:** enemies spread out instead of stacking, under every A10 system (brief §3; README "Assignment 9").
- **Rules:** `World/CrowdSteering` (`crowd_steering.gd`, `steering.gd`) decides every walking enemy's velocity,
  then all move: seek straight down + hybrid separation (radius 56 px, weight 2), steering force ≤ 120 px/s²
  (2 px/s per tick at 60 Hz), x kept in [28, 1252] with a brake zone computed from each enemy's own top speed
  (`Tuning.brake_zone()`). Each enemy has its own top speed and radius; chill (× 0.5), haste (× 1.5) and freeze
  (0) change the cap; a frozen enemy is not moved but still counts as a neighbour. Nothing runs on the title or
  while paused. F3 shows the debug view.
- **Edge cases:** (1) a lone unchilled scarecrow walks exactly as in A9 (TS-07 R1, TS-15); (2) the freeze tick is
  the one velocity jump over the limit (TS-15); (3) slime packs at the screen edges stay inside and never move
  outward in their brake zone (TS-15).
- **Known limitation:** a 130 px/s slime can overlap a slower enemy for up to about 1 s (audit F2, Revision 3.2).
- **Evidence:** TS-07–TS-10, TS-13, TS-15; `evidence/a10-audit/AUDIT.md` (measurement, not a check).

### M-20 Save file — **tested**

- **Purpose:** persistence required by the course (brief §7; the A8 pitch had said "no save system").
- **Rules:** `user://save.json` (Windows `%APPDATA%\Godot\app_userdata\Mimic Keep\save.json`), JSON, `"version": 1`
  read before any other field. Contents: Level 1, Level 2 (slots kept although the levels are not built),
  Encounter 1, Encounter 2 (cleared, best gate HP 0–100), Endless best time (finite, ≥ 0), master volume (0–1).
  The whole file is checked before any live state changes; an unknown key or contradictory fields make it
  corrupt. Saved only for a new record and on a volume change, by writing `save.json.tmp` and renaming it over
  `save.json`; after a write the store keeps the values as the file reads them back (Revision 8). Owner:
  `godot/game/save_store.gd`; `main.gd` reports each finished run.

| Case | Behaviour |
|---|---|
| Missing | defaults, no warning; created on the first save |
| Corrupt | warn once; defaults; kept as `save.json.bad` (replacing an older one); saving works afterwards |
| Newer version, or unreadable | warn once; defaults; saving disabled for the session; file never overwritten |
| Unwritable | warn once; the game goes on; results stay in memory |

- **Edge cases:** (1) a value that does not round-trip through Godot 4.7.2's JSON (1.7166666666666655) is pinned
  (TS-19 F11); (2) a missing `"version"` is corrupt (F5); (3) if renaming to `.bad` fails, saving is disabled
  (Revision 6.5).
- **Scope boundary:** no gems, unlocks or diary (A4 §10.2 SaveData); a leftover `.tmp` is not recovered
  (Revision 6.7, documented limitation).
- **Test isolation:** every Godot run goes through `scripts/scratch-env.sh` (scratch `APPDATA`); TS-20 and TS-21
  assert the player's real folder is unchanged.
- **Evidence:** TS-19 test_save_file F1–F11; TS-20 test_save_game G1–G5; TS-21 T6, T8. Rui, 2026-12-17: the
  record was still there after restarting, "重开后记录还在".

### M-21 Front door and menus — **tested**

- **Rules (brief §2.7, Revision 7):** the title lists Encounter 1, Encounter 2, Endless (gold, 6 pt larger),
  Settings, Quit; Level 1 and Level 2 rows are hidden (Revision 23.6). Each mode first shows an enemy fact card
  (icons and one line of facts, never tactics) with Start and Back. Pause (Esc / P): Resume, Restart, Settings,
  Quit to title, plus the card list in Endless. End: Retry, Title, plus the summary line. Settings: master
  volume. Keyboard only: ↑/↓ move, Enter/Space confirm, Esc back (nothing on the title and end screen). Each
  screen grabs focus when it opens; every control is a `Button` or `Label` with an `accessibility_name`; no menu
  text uses `draw_string`. `hud.gd` is the only writer of `get_tree().paused`.
- **Fact lines:** Scarecrow "Straw. Catches fire."; shield "Arrows chip its shield; fire burns it faster."; Iron
  "Fire and plain arrows barely hurt it. Lightning runs through it."; Slime "Very fast, comes in threes, does
  not burn. Lightning runs through it; ice freezes it." (Revisions 7.2, 15.4).
- **Edge cases:** (1) Space on a focused button never switches the element (TS-21 T2, T3); (2) Esc in Settings
  closes Settings only (T4); (3) Quit to title frees the run and records nothing (T5).
- **Evidence:** TS-21 test_front_door T1–T9 (focus orders and accessible names printed); TS-23 P7, P8 (Fredoka,
  text fits). Rui, 2026-12-17: "都顺利、看得清".
- **Requirement M-21.1** end summary "Survived m:ss · Kills · Cards · Bosses killed" (`run_menus.gd`):
  **implemented** (capture `evidence/a10-rev23/captures/06_end_summary.png`).
- **Requirement M-21.2** pause card list in a 420 × 440 scroll area (`run_menus.gd` `owned_scroll`): **implemented**
  (capture `evidence/a10-rev24/captures/02_pause_scroll.png`).

### M-22 Units shown to the player — **tested**

- **Rules (Revision 24 item 5, Rui: "40 px = 1 米"; "不要把所有的 px 再出现在咱们游戏的任何地方"):** every length
  shown to the player is in metres at 40 px = 1 m (`Tuning.metres()`); internal values stay px. A straw
  scarecrow is about 80 px, 2 m, tall; the field is 32 m × 18 m.
- **Edge cases:** (1) values that are whole metres print without ".0" (`metres()`); (2) card lines with two
  numbers (Chain, Overload) show both; (3) the Blender keep render used 60 px = 1 m (Revision 12.2), a different
  scale that is not shown to the player.
- **Evidence:** TS-22 C10 "no card line shows px (lengths are in metres, 40 px = 1 m; Revision 24)". Only card
  lines are checked; no other player-facing text currently names a length.

---

## 7. Systems

| System | Owner (script / scene) | Responsibility |
|---|---|---|
| App and routing | `front/app.tscn`, `app.gd` | main scene; owns the session's one `SaveStore`; starts `game/main.tscn` with `menus_enabled = true` |
| Run | `game/main.tscn`, `main.gd` (`class Game`) | mode (PROTOTYPE default for tests, ENCOUNTER_1, ENCOUNTER_2, ENDLESS), spawning, bosses, card XP and offers, gate, win/lose, save reporting |
| Numbers | `game/tuning.gd` (`class Tuning`) | every gameplay constant and small pure functions (intervals, counts, HP factor, thresholds, metres) |
| Card state | `game/run_mods.gd` | levels held; each card's current value (`fire_interval()`, `ignite_damage()`, `storm_period()` …) |
| Archer | `game/archer.tscn`, `archer.gd` | movement, element, aim (`aim_target()`, `auto_target()`, `lead_point()`), draw/release via `Archer/AnimationTree` |
| Arrows | `game/arrow.gd` | flight, Pierce, Homing, distance hit test |
| Enemies | `game/scarecrow.gd` (base), `shield_scarecrow.gd`, `iron.gd`, `water_slime.gd`, `straw_giant.gd`, `iron_colossus.gd`, `slime_mother.gd` | HP, statuses, element rules (`hit()`, `pierce_hit()`, `conduct_hit()`, `_chain()`, `_overload()`, `_frost_nova()`, `_shatter()`), gate attack, boss skills |
| Steering | `game/crowd_steering.gd`, `steering.gd`, `steering_debug.gd` | A9 decide-then-move; F3 view |
| HUD | `game/hud.gd`, `element_disk.gd`, `card_bar.gd`, `boss_bar.gd`, `target_mark.gd` | status line, controls hint, element disk, XP bar, boss bars and notes, boss warning, save notice, mark ring |
| Run menus | `game/run_menus.tscn`, `run_menus.gd` | pause, end, card screen, card list |
| Presentation | `game/keep_view.gd`, `background.gd`, `enemy_body.gd`, `boss_look.gd`, `boss_skill_cue.gd`, `status_view.gd`, `arrow_look.gd`, `string_tint.gd`, `card_fx_view.gd`; `effects/*` | Mimi and the keep, drawn bodies, status displays, hit effects, card effects; presentation only, read state and never write rules |
| Save | `game/save_store.gd` | §6 M-20 |
| Front screens | `front/title_screen.gd`, `enemy_card_screen.gd`, `settings_panel.gd`, `card_icon.gd`, `enemy_icon.gd` | title, fact cards, Settings (only writer of the Master bus volume), drawn icons |

**Random number streams.** The spawn RNG, `card_rng` and `boss_rng` are separate, so card and boss draws never
change the Endless spawn sequence (TS-22 C8, TS-26 B1). Encounters use fixed seeds 1 and 2.

**Signals used for presentation.** `hit_taken` (A6 burst), `struck`, `reacted` (steam on the +15 reaction),
`burning_started` / `burning_ended`, `died`. No presentation script writes a rule value.

---

## 8. Progression

### 8.1 Within a run

Endless only: card XP → offers (M-17) → card levels (M-18); bosses every 150 s give extra offers. 17 cards,
47 levels in all. Encounters have no progression by design (brief §2.6: they test tactical choice).

### 8.2 Between runs

Only records: encounter cleared flags and best gate HP, Endless best time, master volume (M-20). No unlocks.
The A4 Camp, gems, weapons, Rune Library and challenge modifiers are out of scope (§15).

### 8.3 Tuning: targets (hypotheses), bot measurements and human verdicts, kept apart

**Targets (design hypotheses, not results).**
- Rui, 2026-12-19 (G-04): 8–10 cards with a sensible build, at least 5–6 min per run.
- Rui, Revision 19.12: a player holding every card should lose by about 8–10 min, without a long wait.
- Rui's Revision 23 plan (G-10): card pace 1 by 0:20 … 20+ by 7:30. The plan's own external simulation figures
  (for example 69 of 72 runs reaching six cards before the first boss) are its numbers, not reproduced here.

**Measured with the bot (`godot/tools/balance_endless.gd`, StrongBot policies; 7 seeds; cap 900 s;
`evidence/a10-rev24/balance-all.txt`).** The bot moves and switches elements with no reaction time; Rui lasted
far longer than an earlier bot (Revision 19: 10+ min and 17 min against a 6 min bot median), so these numbers
show how the tuning scales, not what a person experiences.

| Policy | Median survival | Range | Median cards |
|---|---|---|---|
| lightning build | 370.9 s | 307.9–423.7 | 16 |
| fire build | 299.0 s | 259.3–353.6 | 11 |
| ice build | 329.1 s | 259.4–381.6 | 12 |
| random picks | 312.8 s | 203.3–324.5 | 11 |
| every card at top level | 642.7 s | 620.2–671.8 | 47 levels |

Fire items 06 and 07 measured apart (fire policy medians, Revision 24.9): off/off 291.3 s, 06 only 297.2 s,
07 only 291.5 s, both 299.0 s. By Rui's rule ("按规则自动定") both stay, since fire is 71.9 s behind lightning,
not ahead. Pierce +6 and the Brittle shatter were measured only together with every other Revision 24 change.

**Human verdicts by build (from `rui-playtest-notes.md`).**

| Date | Build | Verdict (paraphrase) | Rui's words |
|---|---|---|---|
| 2026-12-17 | run 4 | Endless about 60 s, acceptable with cards to come | "无尽模式我大概能活60秒，考虑到可以选择加成这个强度可以接受" |
| 2026-12-19 | run 8b | all numbers too low | "重点是现在所有的数值都偏低" |
| 2026-12-19 | Revision 16 | numbers acceptable; arrows and cards unbalanced; ice needs a buff | "这版的数值还是可以的 … 迫切需要加强这个冰冻箭" |
| 2026-12-19 | Revision 18 | too easy: 10+ min with every card and no end | "难度我认为是有些低了" |
| 2026-12-19 (notes; the brief dates Revision 22 2026-12-20) | Revision 21 | too hard with poor early picks; first boss not passable | "我认为目前这版难度有点高了" |
| — | Revisions 22–24 | no verdict recorded; Rui asked for another round after playing ("还要再调一轮") | — |

**Status of balance at Revision 24: human decision pending.**

---

## 9. World

One fixed screen, no camera movement: a meadow seen from above at a slant, the castle wall across the bottom.
1280 × 720 px = 32 m × 18 m at the player-facing scale.

| Landmark | Position (px) | Metres |
|---|---|---|
| Enemy spawn line | y −40 (bosses −60), x in [60, 1220] | — |
| Wall line (enemies stop and attack) | y 530 | 14.25 m below the spawn line |
| Archer on the wall walk | y 572, x in [40, 1240] | — |
| Wall strip (Blender render) | placed at y 520, 1280 × 200 | — |
| Mimi | centre (640, 710), in the courtyard behind the gate, top showing | — |

Speeds at that scale: archer 10.5 m/s, arrow 22.5 m/s, straw 1.125 m/s, shield 1.0 m/s, iron 0.5 m/s, slime
3.25 m/s, Straw Giant 0.375 m/s, Iron Colossus 0.25 m/s, Slime Mother 1.0 m/s. The A4 five stage settings
(Meadow Gate, Old Forest Road, Iron Barracks, Storm Ridge, Sky Vault) were not built; the meadow is the only
setting (`background.gd`).

---

## 10. Narrative

**Minimal by design; no story is presented in the build.** The only fiction on screen is the title's subtitle
"Defend Mimi from the castle wall", Mimi herself behind the gate, and the enemy fact lines (M-21). The A4 story
(Grimgold the Hoard Dragon, the Sky Vault, Mimi's diary) was marked "Draft for review" in the A4 GDD and was not
carried into any A5–A10 brief; it is not part of this design. Nothing here replaces it.

---

## 11. Characters

| Character | In the build | Source |
|---|---|---|
| The archer | small guard in a green hood on the wall walk; cutout rig (body, bow, string) with idle and shoot clips; string tinted by the element | A7; `make_sprites.gd`, `archer.tscn`, `string_tint.gd` |
| Mimi | treasure-chest mimic in the courtyard behind the gate; blinks every 2.5–4.5 s; trembles below 33 % gate HP; opens to spit the cards | Revisions 12.3, 15.2; `keep_view.gd`, Blender renders |
| Straw scarecrow | 4-frame walk sheet; straw burst on hits; burning tint (Rui's A5 shader) and embers | A5–A7 |
| Wooden-shield scarecrow | straw body behind a plank shield that chars from the rim, with rim flames while burning and smoke when put out | Revisions 12.1, 15.1; `enemy_body.gd` |
| Iron | drawn armoured body ("iron" look) | `enemy_body.gd`; brief §13 T4 |
| Water slime | small blue blob, packs of three | `enemy_body.gd` |
| Straw Giant, Iron Colossus, Slime Mother | drawn in code: sack-headed giant with hat, crown and pitchfork; horned, crowned knight with tower shield and mace; translucent crowned dome with three babies inside | Revision 20.3; `boss_look.gd` |
| Repairer | small worker on the wall walk at about x 700 while the card is held | `card_fx_view.gd` |

The A4 villains (Goblin Raiders, Thief Goblin, Goblin Archer, Bomb Imp, Iron Knight) and the A4 hero variants
were not built. A4 described Mimi as "greedy, cowardly, very loyal"; the build shows no personality beyond the
blink, the tremble and the open mouth.

---

## 12. Art direction

**Direction (A4 §8, kept as intent).** Simple cartoon, one dark outline, flat colours; each element owns one
colour (fire orange `(1, 0.55, 0.15)`, lightning yellow, ice blue; `Tuning.ELEMENT_COLORS`); materials read from
the drawing, not a label. The A4 production plan (Inkscape or Krita sprite sheets, characters at 2×) was not
followed: almost every image is drawn by code.

**Images below are in-engine captures**, taken by scripted capture tools with held frames (not human play),
at the build named. None is a mock-up.

![Three bosses, Revision 20 looks (in-engine capture, scripted, build 3109791-era; HUD still reads "Burned down")](evidence/a10-rev19/captures/01_bosses.png)

*In-engine capture, `tools/capture_rev19.gd`: the three bosses, boss bars, the Blender wall and gate with Mimi
behind it, the element disk. Captured before Revision 21 renamed "Burned down" to "Kills".*

![Card offer, Revision 24 (in-engine capture)](evidence/a10-rev24/captures/01_cards_320.png)

*In-engine capture, `tools/capture_rev24.gd`: three 320 px cards with drawn icons, levels, metre text and the
"Now:" line; the Revision 24 controls hint.*

![Title screen, Revision 23 (in-engine capture)](evidence/a10-rev23/captures/01_title.png)

*In-engine capture, `tools/capture_rev23.gd`: Fredoka title, Endless in gold, level rows hidden. The bottom line
"Records are not saved in this session." appears because the capture runs without a save store.*

![End of an Endless run, Revision 23 (in-engine capture)](evidence/a10-rev23/captures/06_end_summary.png)

*In-engine capture, `tools/capture_rev23.gd`: end banner, Retry and Title, the summary line, the damaged gate.
The hint still says arrows fly straight up (Revision 23 build, before auto-aim returned).*

Further captures, by revision: `evidence/a10-run7b/captures/` (arrows and hit effects per element),
`evidence/a10-look/keep/` (gate at 100, 50 and 20 % HP), `evidence/a10-run8b/captures/` (XP bar, chipped shield,
cards flying out of Mimi), `evidence/a10-rev18/captures/` (mark ring, Frost Nova),
`evidence/a10-rev19/captures/` (Overload, steam, chain, Storm), `evidence/a10-rev21/captures/` (mark out of reach,
boss notes, Encounter 2 warning), `evidence/a10-rev23/captures/` (+2 XP, boss warning, upgrade card, pause list),
`evidence/a10-rev24/captures/` (pause scroll, shatter).

### 12.1 Asset sources and licences

| Asset | Made by | Licence / note |
|---|---|---|
| Archer, straw scarecrow, walk sheet, arrow, rig parts, old Mimi sprite | `godot/tools/make_sprites.gd` (code) | own work; `godot/assets/sprites/ATTRIBUTION.md` |
| Shield, iron, slime and boss bodies; status displays; hit, card and boss effects; icons; element disk | drawn at runtime in GDScript (`enemy_body.gd`, `boss_look.gd`, `hit_fx.gd`, `element_hit.gd`, `card_icon.gd`, …) | own work |
| Keep wall, two damaged-gate crops, Mimi open / blinking / mouth open (`godot/assets/sprites/keep/`) | rendered in Blender 5.1.2 by `tools/blender/build_keep_art.py`, every mesh built by the script | code-generated (procedural); not AI-generated, nothing downloaded (SOURCES.md) |
| Particle textures | `godot/tools/make_particle_textures.gd` | own work; `godot/effects/textures/ATTRIBUTION.md` |
| Burning tint shader | `godot/shaders/burning_tint.gdshader`, hand-written by Rui (A5) | own work |
| Fredoka (variable), weights 500 and 600 | Google Fonts repository, downloaded 2026-12-17 | SIL OFL 1.1; `godot/assets/fonts/ATTRIBUTION.md`; Rui's reason not yet written |
| Poly Haven Wood Planks (1K) | downloaded 2026-10-28 | CC0; used only by the A5 3D showcase (`showcase/shield_room.tscn`), not the 2D game |

SOURCES.md states "No purchased or AI-generated assets."

### 12.2 Look status

| Look | Status |
|---|---|
| Ice/lightning arrow marks | Rui, 2026-12-18: fine, "冰和电的标记都没问题" |
| Run 7b effects (flame-shaped fire arrow, redrawn ice and lightning hits) | Rui, 2026-12-18: accepted, "可以，继续 Run 8" |
| Shield burn look; Blender wall, gate and Mimi | Rui, 2026-12-18 (Revision 12, `dd8df01`): accepted, "可以，继续 Run 8" |
| Mimi spitting the cards | Rui, 2026-12-19: hardly noticed, the dimming is fine, "几乎注意不到灭灭跟图卡的那个瞬间，呃，就变暗倒无所谓" (open, Revision 16.6) |
| Boss looks, Overload fireball, steam, chain arcs, Storm bolts (Revision 20) | human decision pending (Rui had called the earlier reaction looks rough, 2026-12-19: "反应的画面还是非常粗糙的") |
| Boss notes, dashed mark ring, Encounter 2 warning, boss warning, +2 XP, pause list, end summary, shatter ring | human decision pending (seen only in Claude's scripted captures) |

---

## 13. Sound and music

**Nothing audible is built.** The brief planned a music loop and effects generated with the Assignment 2
MusicGen pipeline, each picked by Rui by ear (brief §2.7, Rui E3). No audio file or `AudioStreamPlayer` exists in
`godot/` at `4c8550e`. The Settings master volume slider exists, is saved and sets the Master bus (TS-21 T4), but
the bus carries no sound. No brief revision records a decision to drop sound.

| Item | Status |
|---|---|
| Music loop; shot, three element hits, burning, freezing, conduction, gate hit, win, lose, menu move, menu confirm (brief §2.7) | proposed |
| A4 §9 plan (themes per stage, Mimi music box, mixing buses) | proposed (A4 only; not carried into A10) |
| Master volume setting | tested (TS-21 T4, T7; TS-19 F9) |

---

## 14. Features

Owner = the main script or scene. Every row has one status.

| ID | Feature | Owner | Status | Evidence |
|---|---|---|---|---|
| F-01 | Title screen with records and save warning | `front/title_screen.gd` | tested | TS-21 T1, T8 |
| F-02 | Enemy fact card before each mode | `front/enemy_card_screen.gd` | tested | TS-21 T2, T6 |
| F-03 | Pause menu | `game/run_menus.gd` | tested | TS-21 T3 |
| F-04 | Settings, master volume | `front/settings_panel.gd` | tested | TS-21 T4, T7 |
| F-05 | End-of-run menu (Retry, Title) | `run_menus.gd` | tested | TS-21 T6 |
| F-06 | End summary line | `run_menus.gd` | implemented | capture rev23/06 |
| F-07 | Pause card list, 420 × 440 scroll | `run_menus.gd` | implemented | capture rev24/02 |
| F-08 | Card screen: Mimi opens, 0.6 s fly-in, 0.5 s guard | `run_menus.gd`, `keep_view.gd` | tested | TS-22 C1 |
| F-09 | 320 px cards | `run_menus.tscn` | implemented | capture rev24/01 |
| F-10 | XP bar with card badge, accessible name "Next card: k of n kills" | `game/card_bar.gd` | tested | TS-22 C1, C6; TS-26 B6 |
| F-11 | HUD status line ("Gate", "Survived", "Kills") | `game/hud.gd` | tested | TS-17 status lines; TS-23 P8 |
| F-12 | Two-line controls hint (Revision 21.1, reworded Revision 24) | `main.tscn` | implemented | capture rev24/01 |
| F-13 | Element disk | `game/element_disk.gd` | tested | TS-23 P1–P3; TS-12 |
| F-14 | Element arrow looks and bow-string tint | `arrow_look.gd`, `string_tint.gd` | tested | TS-23 P4, P5 |
| F-15 | Hit effects (A6 burst, fizzle, steam, ice, lightning) | `effects/*` | tested | TS-23 P6; TS-16 |
| F-16 | Status displays (chill, frozen, immunity, shield bar) | `game/status_view.gd` | tested | TS-16 display checks |
| F-17 | Shield burn look (char, rim flames, smoke) | `enemy_body.gd`, `shield_embers_driver.gd` | tested | TS-16 flame on/off checks |
| F-18 | Blender keep: wall, damaged gate steps at 66 % and 33 % | `keep_view.gd` | implemented | `evidence/a10-look/keep/` |
| F-19 | Mimi blink and tremble | `keep_view.gd` | implemented | — |
| F-20 | Boss bars | `game/boss_bar.gd` | tested | TS-26 B5 |
| F-21 | Boss-bar notes | `boss_bar.gd` | implemented | capture rev21/04 |
| F-22 | Boss warning "Boss in N s" | `hud.gd` | implemented | capture rev23/03 |
| F-23 | Boss looks | `game/boss_look.gd` | implemented | capture rev19/01 |
| F-24 | Boss skill cues (wind-ups) | `game/boss_skill_cue.gd` | tested | TS-26 B9, B11–B13 ("the cue shows it") |
| F-25 | Mark ring (solid) | `game/target_mark.gd` | tested | TS-25 L7 |
| F-26 | Mark ring dashed with walk arrow | `target_mark.gd` | implemented | capture rev21/03 |
| F-27 | Encounter 2 iron warning | `game/card_fx_view.gd` | implemented | capture rev21/05 |
| F-28 | Repairer worker drawing | `card_fx_view.gd` | tested | TS-24 G2, N |
| F-29 | Overload burst and Frost Nova ring drawn | `effects/hit_fx.gd` | tested | TS-24 O, FN |
| F-30 | Chain arcs, Storm bolts, shatter ring | `card_fx_view.gd`, `hit_fx.gd` | implemented | captures rev19/05–06, rev24/03 |
| F-31 | Gold "+2 XP" pop | `card_fx_view.gd`, `main.gd` | implemented | capture rev23/02 |
| F-32 | Save notice on the HUD (10 s) | `hud.gd` | tested | TS-20 G5 |
| F-33 | Level 1 / Level 2 rows hidden | `front/title_screen.gd` | tested | TS-21 T1 |
| F-34 | Steering debug view (F3) | `game/steering_debug.gd` | tested | TS-09 R11 |
| F-35 | Prototype wave (default mode, for earlier tests) | `main.gd` | tested | TS-17 "main.tscn with no mode set is PROTOTYPE" |
| F-36 | Play previews (encounters, Endless, enemy playground) | `godot/previews/` | tested | TS-17 previews; TS-16 playground |
| F-37 | Windows export preset and release build | `godot/export_presets.cfg` | implemented | `evidence/a10-run9/NOTES.md` |
| F-38 | Teaching Level 1 (straw + shield) and Level 2 (iron + slime) | — | proposed | Revision 13.3, deferred by Revision 14 |
| F-39 | Sound and music | — | proposed | brief §2.7 |
| F-40 | Frost Shatter on Frost Lv 3 (20 dmg, 100 px) | — | proposed | Rui's Revision 23 plan; Revision 23.7 not built |
| F-41 | Stricter "basic output" guarantee (Multishot, Quick Shot, Sharp Arrows, Blaze) | — | proposed | Revision 23.7 |
| F-42 | At most one slime group per spawn event, 4:45–5:15 | — | proposed | Revision 23.7 (backup) |
| F-43 | Storm requirement hint | — | proposed | Revision 23.7 |
| F-44 | Death screen: main damage sources in the last 15 s | — | proposed | Revision 23.7 |
| F-45 | Shorter first cooldown for the Colossus's skills | — | proposed | Revision 21.9 ("feedback first") |
| F-46 | Lower damage of Multishot's extra arrows, if the gap persists | — | proposed | Rui's Revision 23 plan §3.1 (conditional) |

---

## 15. Out of scope

From the A4 GDD, not built and not planned for this course: the Camp and gems; permanent unlocks; five stages
of ten waves; Mimi's happiness tiers, XP multiplier, gifts and shop; gold coins and thieves; hearts and enemies
that attack the archer (Goblin Archer, Bomb Imp); the dash; extra main weapons, support weapons and runes;
challenge modifiers; gamepad; web export; on-screen damage numbers, reaction words and screen shake; the A4
story. From the A8 pitch "Out": multiplayer; a second level (the teaching levels stay *proposed*, F-38). Also out:
3D collision interaction (brief §2.8; the 3D scene is A5's shield room).

---

## 16. Technical

- **Engine and project:** Godot 4.7.2, Forward+ (no renderer change for export, brief §8), typed GDScript;
  `godot/project.godot`, main scene `res://front/app.tscn`; no autoloads.
- **Input actions:** `move_left` (A, ←), `move_right` (D, →), `element_next` (Space), `pause` (Esc, P), `restart`
  (R, Enter), `toggle_ai_debug` (F3), `target_pick` (left mouse), `target_clear` (right mouse); menus use the
  built-in `ui_*` actions.
- **Collision:** none from the physics engine. Arrows test distance to enemy centres (26 px; bosses 57.2 px);
  the gate is a y line (530). The A4 collision-layer table does not apply.
- **Data:** constants in `tuning.gd`, not `.tres` resources (A4 §10.3 planned resources).
- **Saving:** §6 M-20.
- **Tests:** headless `SceneTree` scripts in `godot/tests/`, run by `scripts/run-all.sh` through
  `scripts/run-test.sh` at pinned frame rates (30, 60, 144 for frame-counted suites). A run is clean only with
  exit 0 and no `SCRIPT ERROR`, `SHADER ERROR` or `Failed loading resource`. Tests read only observable state
  (brief §4). Latest: `evidence/a10-rev24/summary.txt`, 90 rows (78 game runs, 12 A9 `teach/` checks), not as
  expected: 0. Index in Appendix A.
- **Measurements (not checks):** `tools/balance_endless.gd`, `tools/balance_sim.gd`, `audit/audit_enemies_in_play.gd`,
  `tests/cost_*.gd`. A9 priced steering at 7.00–7.79 µs per scarecrow per frame at 41 scarecrows (README). The A4
  target (60 FPS with 150 enemies and 400 projectiles) was not measured.
- **Export:** preset "Windows Desktop", excludes `tests/*, tools/*, previews/*, audit/*`. Run 9 rehearsal at
  `4c8550e`: `--export-pack` 206 files; `--export-release` exit 0, `MimicKeep.exe` 109,268,480 bytes and
  `MimicKeep.pck` 4,972,336 bytes, SHA-256 in `evidence/a10-run9/sha256.txt`; a headless smoke launch exited 0.
  Not played in a window; to be redone on the final revision (`evidence/a10-run9/NOTES.md`). `build/` is
  git-ignored.
- **Clean-clone check:** untracked files `evidence/a10-run9/clone-*.txt` show a clean-clone run in progress at
  the time of writing; not cited as a result.

---

## 17. Risks

| ID | Risk | Evidence | Mitigation in place / open |
|---|---|---|---|
| R-01 | Revision 24 balance is unplayed by a human | HANDOFF Revision 24 "Not played by a human" | Rui's next play; another tuning round requested |
| R-02 | Bot results mislead about human difficulty | Revision 19: Rui far outlasted the bot; Revision 20: bot weaker than Rui | bots used only to compare tunings (§8.3) |
| R-03 | Lightning dominates; fire trails | bot: lightning 370.9 s vs fire 299.0 s; Rui 2026-12-19 on lightning's instant damage | first-ignition damage and items 06/07 helped little (+7.7 s for fire) |
| R-04 | Multishot Lv 3 may decide runs | Rui's Revision 23 plan (its own data: 8 of 11 vs 5 of 30 second-boss kills) | F-46 proposed if the gap persists |
| R-05 | The instructor asked for a new-player test of both encounters; it has not happened | brief §9; Revision 21.9 | open (Q-02) |
| R-06 | No sound although planned; a silent volume slider | §13 | open (Q-05) |
| R-07 | Export not redone on the final revision; no stranger has downloaded it | run 9 NOTES | run 9 to finish |
| R-08 | Deadline 2026-12-20 23:59 with another tuning round requested | Rui 2026-12-19; Rui "还要再调一轮" | scope decisions are Rui's |
| R-09 | Documentation drift (README, SOURCES, comments, some check labels) | report of contradictions below | run 9 documents |
| R-10 | Untested Revision 22–24 details (M-07.1, M-15.2, M-18.1, M-02.1, F-06/07/09/21/22/31) | this document | add direct checks |
| R-11 | Fast slimes overlap slower enemies; a frozen slime can hold auto-aim | audit F1, F2 | mark (M-03); known limitation |
| R-12 | Pins re-pinned to measured values in Revision 24 (A7 and A9 pins) | Revision 24.7 | each change and first failure kept in `evidence/a10-rev24/first-failures/` |

---

## 18. Open questions (need a human decision)

| ID | Question | Owner |
|---|---|---|
| Q-01 | Is Revision 24 balanced for a person (G-04, G-05)? Which numbers change in the next round? | Rui |
| Q-02 | Who plays both encounters as a new player (brief §9), and when? Rui's own prediction (§13 T7) is not yet written in the brief. | Rui |
| Q-03 | Why Fredoka (§13 T5; `godot/assets/fonts/ATTRIBUTION.md` "to be written by Rui")? | Rui |
| Q-04 | Teaching Levels 1–2: build them, or state in the README that they were not built (Revision 14)? The save keeps their slots. | Rui |
| Q-05 | Sound: build the brief §2.7 set, or record that it is dropped and decide what the volume slider should do? | Rui |
| Q-06 | Do Encounter 1 at 5 s and Encounter 2 with the warned iron at y 290 play right for a person? | Rui |
| Q-07 | Are the Revision 20 boss and reaction looks, and the Revision 21–24 UI items, acceptable? | Rui |
| Q-08 | Mimi's card moment (Revision 16.6): change it or leave it? | Rui |
| Q-09 | Any of the Revision 23 backup items (F-40–F-44)? | Rui |
| Q-10 | Does ice still lag, and should the ice bot's re-application check from Rui's plan be run (Revision 23.4)? | Rui / Claude |
| Q-11 | Should Wildfire's interval and range be measured one at a time, as Rui's plan asked (Revision 23.3)? | Rui |
| Q-12 | Where will a stranger download the export? Uploading needs Rui's authorization. | Rui |
| Q-13 | Is the current Mimi enough for pillar P3? | Rui |
| Q-14 | Sign the four gates of §1.2 for this document. | Rui |

---

## 19. Changes since Assignment 4

| Area | A4 GDD v0.1 | Built | Why (source) |
|---|---|---|---|
| Structure | campaign of 5 stages × 10 waves; Camp | two 90 s encounters + Endless as main mode | course scope (A4 itself named M1–M3 as the realistic target); A8 pitch "one level plus endless"; the instructor asked for two encounters (brief §1); Endless main mode (Revision 14.1); teaching levels deferred (Revision 14) |
| Controls | move + Space dash; mouse only in menus | move; Space switches element; optional mouse mark | element switching with one key (brief §2.1); mark (Revision 17.1) |
| Aim | nearest enemy in a 120° cone | nearest in cone → straight up (Revision 19.1) → nearest in cone with lead (Revision 24) | Rui's play each time |
| Elements | runes enchant weapon slots | one current element for every arrow | simple controls (P4) |
| Statuses | Chilled stacks to Frozen; Brittle on iron; Shocked chains | Chilled 50 % for 3 s; Frozen for slimes (and Frost Lv 3); conduction | brief §2.3, O1–O4; Revisions 1–2 |
| Reactions | Melt × 2.5, Shatter, Blast | +15 fire on chilled (Melt card raises it); Overload card; Brittle shatter card | Revision 1.1 (+15); Revision 14.5/14.7 (Overload); Revision 24 item 08 (shatter) |
| Enemies | straw, Shield Goblin, Thief, Goblin Archer, Bomb Imp, Iron Knight | straw, wooden-shield scarecrow, iron, water slime | brief §2.4 (Rui B1–B4); shield durability (Revision 15.1) |
| Bosses | five stage bosses at wave 10 | three random Endless bosses every 150 s, with skills | Revisions 17.6, 18, 19.9 |
| Progression | XP orbs, level-up cards, shop, gold, happiness, gems | card XP from kills (iron and shield 2), 17 cards with levels | Revisions 13, 14, 16, 22, 23 |
| Mimi | moods, gifts, shop; on the wall | behind the gate; blinks, trembles, spits cards | Revisions 12.3, 15.2 |
| Save | gems, unlocks, settings (M4) | records and volume, strict rules | course requirement; brief §7 and Revision 6 |
| Art | Inkscape/Krita sprite sheets | code-drawn sprites, Blender renders by script, Fredoka | Revisions 9, 11, 12, 20 |
| Audio | full plan | none | not built; no revision records a decision |
| Architecture | ReactionSystem autoload, `.tres` data, collision layers, pools | `tuning.gd` constants; rules in enemy scripts; distance hits | as built from the A5 prototype onward |
| Testing | reaction-table tests, save round trip, 3+ playtesters per milestone | 90-row run-all incl. the full damage table and save rules; one human player (Rui) | brief §4; §9 new-player test still owed |

---

## Appendix A. Test index

Counts from `evidence/a10-rev24/summary.txt` (game source `4c8550e`; every row exit 0 and as expected).

| ID | Suite (`godot/tests/`) | Rates | Checks per run | Covers |
|---|---|---|---|---|
| TS-01 | `test_rules.gd` | 60 | 24 | spawning, cone, Burning, gate, win/lose |
| TS-02 | `test_input.gd` | 60 | 14 | real keys: move, pause, restart |
| TS-03 | `test_wall_targeting.gd` | 30, 60, 144 | 10 | enemies at the wall are shootable |
| TS-04 | `test_archer_state_machine.gd` | 60 | 93 | A7 draw / release |
| TS-05 | `test_archer_edges.gd` | 60 | 321 | A7 phase boundaries × interrupts |
| TS-06 | `test_pins_a7.gd` | 60 | 38 | A7 behaviour pins |
| TS-07 | `test_steering_rules.gd` | 30, 60, 144 | 32 | A9 R1–R8 |
| TS-08 | `test_steering_scenarios.gd` | 60 | 19 | A9 scenarios |
| TS-09 | `test_steering_game.gd` | 60 | 17 | A9 R7, R9–R11 in the game |
| TS-10 | `test_pins_a9.gd` | 30, 60, 144 | 17 | A9 pins |
| TS-11 | `test_elements.gd` | 30, 60, 144 | 30 | straw row of the damage table, chill, reaction |
| TS-12 | `test_element_input.gd` | 30, 60, 144 | 14 | Space switching |
| TS-13 | `test_chill_steering.gd` | 30, 60, 144 | 10 | chill through the force limit |
| TS-14 | `test_enemy_table.gd` | 30, 60, 144 | 121 | full damage table, shield, freeze, gate rates |
| TS-15 | `test_enemy_steering.gd` | 30, 60, 144 | 30 | per-enemy speed, radius, brake zone, freeze |
| TS-16 | `test_element_effects.gd` | 30, 60, 144 | 27 | hit effects, shield flames, status displays |
| TS-17 | `test_modes.gd` | 30, 60, 144 | 31 | encounters' tables, Endless functions |
| TS-18 | `test_encounter_bots.gd` | 30, 60, 144 | 27 | the two encounter claims, seeds 1–5 |
| TS-19 | `test_save_file.gd` | 60 | 44 | save rules F1–F11 |
| TS-20 | `test_save_game.gd` | 30, 60, 144 | 12 | saving from play G1–G5; real folder unchanged |
| TS-21 | `test_front_door.gd` | 30, 60, 144 | 58 | menus T1–T9 |
| TS-22 | `test_cards.gd` | 30, 60, 144 | 52 | card flow C0–C10, R22, R23 |
| TS-23 | `test_presentation.gd` | 30, 60, 144 | 30 | disk, arrows, string, effects, fonts P1–P9 |
| TS-24 | `test_card_effects.gd` | 30, 60, 144 | 122 | every card at every level |
| TS-25 | `test_target_lock.gd` | 30, 60, 144 | 19 | mouse mark L0–L9 |
| TS-26 | `test_bosses.gd` | 30, 60, 144 | 52 | bosses B1–B14 |
| TS-27 | `test_auto_aim.gd` | 30, 60, 144 | 7 | auto-aim and lead AA1–AA6 |
| TS-28 | A5–A7 presentation suites: `test_materials` 132, `normal_map_check` 9, `test_burning_tint` 49 (30/60/144), `test_impact_burst_config` 128, `test_impact_burst_state` 29, `test_burning_embers_config` 156, `test_burning_embers_state` 54, `test_scarecrow_sheet` 36, `test_scarecrow_walk_readback` 68, `test_archer_parts` 13, `test_archer_shot_readback` 166 | 60 (tint 30/60/144) | as listed | shaders, particles, animation |
| TS-29 | A9 `teach/` checks: five exercise checks + `smoke_scenes`, on the solution (pass) and the starter (fail on an assertion) | 60 | — | teaching package |

## Appendix B. Traceability

| ID | Owning Godot script / scene | Test suite(s) | Status |
|---|---|---|---|
| G-01 | `front/app.tscn`, `archer.gd` | — | human decision pending |
| G-02 | `enemy_card_screen.gd`, `enemy_body.gd`, `effects/*` | — | human decision pending (Rui 2026-12-17 partial) |
| G-03 | `main.gd` encounters | TS-17, TS-18 | human decision pending (new-player part) |
| G-04, G-05, G-10 | `main.gd`, `tuning.gd`, `run_mods.gd` | — (bot only) | human decision pending |
| G-06 | `front/*`, `run_menus.gd` | TS-21 | Rui verdict 2026-12-17 "都顺利、看得清" |
| G-07 | `save_store.gd` | TS-19, TS-20 | Rui verdict 2026-12-17 "重开后记录还在" |
| G-08 | `straw_giant.gd`, `iron_colossus.gd`, `slime_mother.gd`, `boss_look.gd` | TS-26 | human decision pending |
| G-09 | `keep_view.gd` | — | human decision pending |
| M-01 | `archer.gd` | TS-02 | tested |
| M-02 | `archer.gd` `aim_target()`, `auto_target()`, `lead_point()` | TS-27, TS-01, TS-25, TS-05 | tested |
| M-02.1 | `archer.gd` (lead y cap) | — | implemented |
| M-03 | `archer.gd` mark, `target_mark.gd` | TS-25, TS-27, TS-26 B8 | tested |
| M-03.1 | `target_mark.gd` dashed ring | — | implemented |
| M-04 | `archer.gd`, `archer.tscn`, `arrow.gd` | TS-04, TS-05, TS-06, TS-24 A4 | tested |
| M-05 | `archer.gd`, `element_disk.gd`, `run_menus.gd` | TS-12, TS-21, TS-22, TS-23 | tested |
| M-06 | `scarecrow.gd` and subclasses | TS-14, TS-11 | tested |
| M-07 | `scarecrow.gd` `hit()`, `run_mods.gd` `ignite_damage()` | TS-01, TS-11, TS-14, TS-24 B0/B1 | tested |
| M-07.1 | `scarecrow.gd` `ignite_paid` | — | implemented |
| M-08 | `scarecrow.gd`, `water_slime.gd` | TS-11, TS-13, TS-14, TS-15, TS-24 B2/F3 | tested |
| M-09 | `scarecrow.gd` | TS-11, TS-14, TS-23 P6, TS-24 M | tested |
| M-10 | `shield_scarecrow.gd` | TS-14, TS-16, TS-24 | tested |
| M-11 | `iron.gd`, `water_slime.gd`, `scarecrow.gd` `conduct_hit()` | TS-14, TS-24 V/L | tested |
| M-12 | `main.gd`, `run_mods.gd` | TS-01, TS-14, TS-24 G1/G2 | tested |
| M-13 | `main.gd` `encounter_schedule()`, `tests/encounter_bot.gd` | TS-17, TS-18, TS-22 C7 | tested |
| M-14 | `main.gd`, `_spawn_pending_irons()` | TS-17, TS-18, TS-25 L9 | tested |
| M-13.1 | `tuning.gd` `ENC1_*` | — | human decision pending |
| M-14.1 | `card_fx_view.gd` warning | — | implemented |
| M-14.2 | `tuning.gd` `ENC2_*` | — | human decision pending |
| M-15 | `main.gd` `_endless_tick()`, `tuning.gd` | TS-17, TS-22 R23 | tested |
| M-15.1 | `tuning.gd` `endless_interval_scale()` | TS-22 R23 | tested |
| M-15.2 | `tuning.gd` `ENDLESS_SLOW_WINDOWS` (270 s start) | — | implemented |
| M-15.3 | `tuning.gd` `ENDLESS_WEIGHT` | — | implemented |
| M-16 | `straw_giant.gd`, `iron_colossus.gd`, `slime_mother.gd`, `main.gd` `_boss_tick()` | TS-26 | tested |
| M-16.1 | `boss_bar.gd` notes | — | implemented |
| M-16.2 | `hud.gd`, `main.gd` `boss_warning_left()` | — | implemented |
| M-17 | `main.gd` `_offer_cards()`, `guarantee_output()`, `run_menus.gd` | TS-22, TS-26 B6 | tested |
| M-17.1 | `run_menus.gd` "Now:" | — | implemented |
| M-18 | `run_mods.gd`, `scarecrow.gd`, `arrow.gd`, `tuning.gd` `CARDS` | TS-24, TS-22 C9/C10 | tested |
| M-18.1 | `scarecrow.gd` `_shatter()` edge rules | — | implemented |
| M-18.2 | `tuning.gd` `CARDS` values | — (bot only) | human decision pending |
| M-19 | `crowd_steering.gd`, `steering.gd` | TS-07–TS-10, TS-13, TS-15 | tested |
| M-20 | `save_store.gd`, `main.gd` | TS-19, TS-20, TS-21 | tested |
| M-21 | `front/*`, `run_menus.gd`, `hud.gd` | TS-21, TS-23 | tested |
| M-21.1 | `run_menus.gd` summary | — | implemented |
| M-21.2 | `run_menus.gd` `owned_scroll` | — | implemented |
| M-22 | `tuning.gd` `metres()`, `CARDS` texts | TS-22 C10 | tested |
| F-01–F-46 | see §14 (owner column) | see §14 | see §14 |

## Appendix C. Pitch ledger (A8 "Will exist" and "Out")

The A8 list (`pitch/PROJECT-BRIEF.md`, tag `a8`): "Ice and lightning; the two reactions; two more enemy types
with resistances; level-up cards; title and end screens; endless mode; the pinned damage-table test; the
extended balance simulation; a tuning log; a Windows export that a stranger can download and run."

| A8 promise | Verdict | Evidence and reason |
|---|---|---|
| Ice and lightning | **delivered** | M-05, M-08, M-11; TS-11, TS-14 |
| The two reactions (pitch §3: fire on chilled; ice plus lightning stun) | **changed** | Fire on chilled kept as +15 (Revision 1.1; brief said +25) and raised by the Melt card. The stun was dropped (brief §14). Added: Overload, lightning on a burning enemy, card-only (Revisions 14.5, 14.7); the Brittle shatter on a frozen enemy's death, card-only (Revision 24). Ice putting fire out (Revision 1.2) and conduction are element rules, not damage reactions. Without cards the game has exactly one damage reaction (+15). TS-11, TS-14, TS-24 M, O, BR |
| Two more enemy types with resistances | **changed** | three: wooden-shield scarecrow, iron, water slime (brief §2.4), plus three bosses (Revision 17.6). TS-14, TS-26 |
| Level-up cards | **delivered** | in a changed form: 17 cards with levels from card XP, Endless only (Revisions 13, 14, 16, 22, 23, 24). TS-22, TS-24 |
| Title and end screens | **delivered** | plus pause, Settings, enemy fact cards, end summary (brief §2.7, Revision 23.6). TS-21 |
| Endless mode | **delivered** | the main mode (Revision 14.1). TS-17, TS-26 |
| The pinned damage-table test | **delivered** | `test_enemy_table.gd` (3 elements × 4 enemies, pairs, the shield before and after it falls) and `test_elements.gd`. TS-14, TS-11 |
| The extended balance simulation | **changed** | The pitch promised extending `balance_sim.gd` to report time-to-kill per element and enemy and win rate per build. Built instead: the encounter strategy comparison as a pass/fail suite (TS-18, brief §5) and a new Endless tool, `tools/balance_endless.gd`, reporting survival time and cards per build policy (§8.3). No time-to-kill table exists. |
| A tuning log | **changed** | Each tuning change is a dated brief revision with its trigger (Rui's words or a bot run) and evidence files (`evidence/a10-e1-retune/`, `a10-rev16/` … `a10-rev24/balance*.txt`). The brief §14 prediction "TUNING.md, A10 section" is not met yet: TUNING.md has no A10 section. |
| A Windows export that a stranger can download and run | **changed** | A local release export exists from the run 9 rehearsal at `4c8550e` (exit 0, SHA-256 recorded, headless smoke launch exit 0; `evidence/a10-run9/NOTES.md`). It has not been played in a window, will be redone on the final revision, and no stranger has downloaded it; distribution is not done and needs Rui's authorization. |
| A8 "Out": "no save system" | **changed** | the course required persistence; the save file of brief §7 (M-20). The brief says the change is recorded in FRICTIONAL.md; FRICTIONAL.md has no A10 entry yet. |

## Appendix D. Provenance of this draft

- Written by Claude (Opus 5.5) on 2026-12-20, from the files in §1.1, without running Godot and without changing
  any other file. No number here was measured for this draft; every figure is copied from a cited file.
- Rui's words are quoted from `prompts/a10/rui-playtest-notes.md` or the brief, in Chinese as recorded; the
  English paraphrases are Claude's.
- The four images in §12 were viewed for this draft; the other capture folders are described from the brief.
- Not reviewed by Rui. No gate in §1.2 is signed.
