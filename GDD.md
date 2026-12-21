# Current game design supplement, revisions 25–33

Codex wrote this supplement for revisions 25–30. Claude updated it on 2026-12-20 to game source `d356dd0` (Revision 33, the build of the final export), and brought the body below up to the same build. Where this file and `CHANGE-BRIEF.md` disagree, the brief wins. A measurable target that has been reached stays provisional until a person checks the feel. Each row carries one status label from the table under the draft note.

| Feature | Status | Behaviour and evidence |
|---|---|---|
| Title, two encounters, Endless | tested | Keyboard focus starts on Encounter 1. Each practice encounter lasts 90 seconds. Endless is the highlighted main challenge. Teaching levels 1 and 2 were never built and are hidden (F-38). See test_front_door, test_modes and test_encounter_bots. |
| Endless progression (Revision 31) | tested | Card XP thresholds 5, 12, 20, 30, 40, 50, then 62, 76, 92, 110, 130, 152 … (i ≥ 6: 50 + (i − 5)(i + 6)). Iron and wooden shields award two XP. Bosses arrive every 150 seconds; the n-th has base HP × (1.15 + 1.10k + 0.18k²), k = n − 1. Ordinary enemies get their HP once, at spawn: × (1 + 0.08x²/(x + 0.5) + 0.008x²), slime 0.004, x = max(0, (t − 120)/60). Natural spawns are paid for per enemy from a rate table, 15 … 285 per minute to 12:00, then +63 per minute. See test_modes, test_cards C9/R23 and test_bosses B1 (M-15–M-17). |
| Main and extra arrows, Pierce (Revisions 26, 31, 33) | tested | Arrow 0 of a release is the main arrow: 10, or Sharp Arrows 20 / 30 / 40, with the full shock, conduction and chain. Every extra arrow from Multishot deals 4 physical and 25 % of shock, conduction and chain; its other element effects are its own. Every arrow starts its own chain. The main fire or ice arrow's first hit deals the Wildfire (18 / 36 / 54) or Frost Nova (20 / 32 / 44) area damage. Pierce: the k-th enemy passed through takes 90 / 80 / 70 % of that arrow's physical damage and no element (Revision 26). After its first hit a Pierce arrow is drawn plain (Revision 33). See test_main_extra and test_card_effects A1, A2, A6, P1–P4 (M-18). |
| Homing (Revisions 24, 27) | tested | Available after Multishot 2. With a mark or a single eligible target, every arrow focuses it. Otherwise the centre arrow keeps the auto target and side arrows each seek a different enemy within 25 degrees or fly straight. Aim and mark manually to change the tradeoff. See test_homing. |
| Sound (Revision 25) | tested | 23 synthesised effects and a MusicGen music loop (candidate b1, provisional), played through Main/Sfx and App/Audio. See test_sfx (§13). |
| Sound quality and the music choice | tested | Rui's listening check (`evidence/a10-sound/listen.html`): "声音、音效和背景音乐整体都可以用，没有非常难听的。我在你添加音效之后就已经听了所有的音效，确认是都可以的。" (translation: the sound effects and the music are usable overall, none unpleasant; he listened to every effect after they were added and confirmed all of them.) The music candidate b1 is kept. |
| Art and interface (Revisions 30, 31 UI, 32) | implemented | Codex's Blender-rendered archer, enemies, bosses, wall and gate, Mimi with four expressions, element dial, framed HUD and card offer. They are presentation only, with sources in `art-source/r31-ui/`. Gate cracks are no longer shown; Mimi's face shows the gate state (Revision 32). Whether the screen reads well in play: human decision pending (§12.2). |
| Release | implemented | Windows release export of `d356dd0` with the 4.7.2 templates; headless and windowed launches exit 0 (`evidence/a10-final-export/NOTES.md`). Rui played the exported build: "导出版的游玩体验和原版游戏几乎没有区别" (almost no difference from the original). No stranger has downloaded it (Appendix C). |

History: Mimi's Blessing (Revisions 26–29) gave flat magic for the first three boss kills plus an all-element pulse and a once-per-release claimant rule. Revision 31 removed it entirely, and `test_main_extra` replaced `test_blessing`. Revision 28's chain gating went with it. Revision 31 also removed the slow-down windows, interval and members-per-event rules of Revisions 4.4–27.

The AI labour breakdown and the distinction between machine observations and personal experience are recorded in SOURCES.md. No human acceptance is implied.

---

# Mimic Keep — Game Design Document (Assignment 10 update)

> **Draft.** Written by Claude (Opus 5.5) on 2026-12-20 from the repository's own records, for Rui Sun to
> review. It was updated the same day to game source `d356dd0` (Revision 33, the build of the final export).
> It updates the Assignment 4 GDD (*Mimic Keep GDD v0.1*, 2026-10-19) so that every feature carries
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
| Drafted by | Claude (Opus 5.5), 2026-12-20; updated to `d356dd0` the same day; not yet reviewed by Rui |
| Revision described | repository HEAD `22d4497` (final export record); game source `d356dd0` (brief Revision 33), the build of the final export |
| Engine | Godot `4.7.2.stable.official.ed1daf0bf`, Forward+, typed GDScript |
| Platform | Windows 11 desktop; keyboard, mouse optional |
| Main scene | `res://front/app.tscn` (`godot/project.godot` `run/main_scene`) |
| View | 1280 × 720 px, stretch mode `canvas_items`, nearest texture filtering by default (the Revision 31 art uses linear filtering with mipmaps for its own sprites, README) |
| Player-facing unit | 40 px = 1 m (`Tuning.PX_PER_M`, Revision 24); internal values stay in px |
| Authoritative design record | `CHANGE-BRIEF.md` §1–§14, Revisions 1–25 and 31–33 (Rui's decisions, with his words), and Codex's implementation record of Revisions 26–30 at the top of the brief |
| Every number | `godot/game/tuning.gd` (card table `Tuning.CARDS`) |
| Latest full check run | `evidence/a10-rev33/run-all.txt`: 99 rows, `not as expected: 0`, no ERROR line (game source `d356dd0`) |
| Latest balance run | `evidence/a10-rev31/summary-main.txt` (`tools/balance_r31.gd`, StrongBot, 240 starts, 25 min cap; at game source `d2bf1f9`. Revisions 31 UI, 32 and 33 change no Endless rule) |

### 1.1 Sources read for this draft

`CHANGE-BRIEF.md`; `prompts/a10/rui-playtest-notes.md`; `README.md`; `HANDOFF.md`; `SOURCES.md`;
`godot/game/tuning.gd`; `godot/project.godot`; `godot/export_presets.cfg`; `scripts/run-all.sh`;
`evidence/a10-rev24/summary.txt`, `balance-all.txt`; the 60 fps logs in `logs/` (committed with Revision 24);
`pitch/PROJECT-BRIEF.md` (tag `a8`); `evidence/a10-audit/AUDIT.md`; `evidence/a10-run9/NOTES.md`; the A4 GDD
(`Desktop/7270/GDD-Mimic-Keep/Mimic-Keep-GDD.pdf`, read as extracted text); selected scripts in `godot/game/`.

For the update to `d356dd0`, these were also read: the brief's implementation record (Revisions 26–30) and
Revisions 25, 31, 31 UI, 32 and 33; the HANDOFF sections for Revisions 25–33; `godot/game/tuning.gd`,
`arrow.gd`, `keep_view.gd`, `hud.gd`, `run_menus.gd` and `main.gd` at `d356dd0`; the 60 fps logs in `logs/`
(committed with Revision 33); `evidence/a10-rev33/run-all.txt`; `evidence/a10-rev31/summary-main.txt` and
`summary-compare.txt`; `evidence/a10-enc2-iron/`; `evidence/a10-r31-ui/PACKAGE-README.md`;
`evidence/a10-final-export/NOTES.md`; the A10 sections of `TUNING.md` and `SOURCES.md`; `godot/art/README.md`;
`godot/assets/sprites/keep/ATTRIBUTION.md`.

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

**The game as built (game source `d356dd0`).** Mimic Keep is a short, fixed-screen 2D wall-defence game. The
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
| P2 | **Clever over strong** | A4 §2.3 | a fitting element choice should beat raw numbers. Rui's play found raw stacking dominant once (2026-12-19, Revision 18 build: Pierce + Chain Lightning + five-arrow Multishot "伤害还是太高了"), and his Revision 23 plan flags Multishot Lv 3 as a possible deciding card. Revision 31 cut every extra arrow to 4 physical and 25 % lightning. The bot comparison still shows a gap: Multishot taken first gives 44/59 second-boss kills after meeting it, taken last 25/55 (§8.3) | human decision pending |
| P3 | **Protect someone you like** | A4 §2.3 | Mimi stands in front of the gate (Revision 31 UI). She blinks, looks worried and shakes below 33 % gate HP, and spits out the cards. Since Revision 32 her face is the only gate-state signal. The A4 moods, gifts and shop were not built | human decision pending |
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
| G-01 | A new player is playing within seconds without reading (A8 pitch §4: "double-click the exe, press Enter … move with A/D") | M-01, M-02, M-21 | human decision pending: Rui played the exported build of `d356dd0`, but no verdict is recorded; no stranger has launched the export (Appendix C). A friend of Rui's ran the shared zip on their own computer and played both encounters (relayed by Rui, 2026-12-20); whether they started without reading was not reported |
| G-02 | The player can tell what each enemy is made of and which element it needs (P1) | M-05–M-11, F-02 | human decision pending. Rui, 2026-12-17 (run 1): ice putting fire out and the slow-down are easy to see, "能看出来冰灭火，减速也能看清" |
| G-03 | In two situations, different choices work, and a new player changes tactics and can explain why (instructor, brief §1) | M-13, M-14 | human decision pending: one new player (a friend of Rui's, relayed, 2026-12-20) changed tactics in both and said why. Encounter 2: fire on both shields, then lightning on the iron (the designed order), because the iron is hard to beat. Encounter 1: lightning on the slimes first, because they run fast; the ice freeze was not used. Both cleared; gate HP not reported (TEST-REPORT "A10 new-player tryout"). The bot claims are M-13 and M-14 (tested, TS-18) |
| G-04 | A sensible build gets 8–10 cards and a run of at least 5–6 min (Rui, 2026-12-19: "至少应该能拿到八到十张卡 … 至少在五到六分钟一把") | M-15, M-16, M-17, M-18 | human decision pending for the final build (Revision 31 numbers). Bot only: §8.3 |
| G-05 | No single build or card makes the choice meaningless (A8 pitch §7) | M-18 | human decision pending. Rui, 2026-12-19 (Revision 16 build): numbers acceptable but the three arrows unbalanced, "三种箭平衡其实不是很好". Revision 31 bot comparisons (Multishot order, fire with lightning early): §8.3 |
| G-06 | Menus work by keyboard alone and read clearly | M-21 | human decision pending for the Revision 30–31 restyle, which has no recorded verdict. Rui, 2026-12-17 (run 6 menus): the keyboard path and screens went smoothly and were readable, "都顺利、看得清" |
| G-07 | Records survive closing the game | M-20 | Rui, 2026-12-17 (run 6): the record was still there after restarting, "重开后记录还在" |
| G-08 | The three bosses feel different to fight | M-16 | human decision pending. Rui, 2026-12-19 (Revision 18 build): he could not see the difference, "三个 BOSS 打起来的区别，我根本就没有看出来". Skills and looks were added after that (Revisions 19 and 20, then Codex's rendered bosses in Revision 31 UI) and have not been judged yet |
| G-09 | Losing feels like letting Mimi down, not a number reaching zero (P3) | F-18, F-19 | human decision pending |
| G-10 | Card pace near Rui's Revision 23 targets: 1 card by 0:20, 5 by 2:00, 6 by 2:30, 9–10 by 4:00, 15–17 by 6:00 ("后半段属于设计目标") | M-15, M-17 | human decision pending; not measured card by card, neither at Revision 23 (HANDOFF "Unverified") nor for the Revision 31 thresholds |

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
  no physics layers). An arrow takes the element selected when it is released. Arrow 0 of each release is the
  main arrow; with Multishot the others are extra arrows with lower damage (M-18, Revision 31).
- **Edge cases:** (1) a switch during the draw changes that arrow (TS-12 "Space mid-draw … gives arrow 2 the
  new element"); (2) the bow cannot release faster than every 20 ticks at 60 Hz (Revision 16.3); (3) cooldowns
  round up to whole ticks (TS-24 A4).
- **Scope boundary:** one weapon; the A4 crossbow, staff, slingshot, axes and support weapons were not built.
- **Evidence:** TS-04 test_archer_state_machine, TS-05 test_archer_edges, TS-06 test_pins_a7 (re-pinned in
  Revision 24 to measured values), TS-24 A4.

### M-05 Elements and switching — **tested**

- **Purpose:** the player's second decision: which element this enemy needs.
- **Inputs:** `element_next` (Space). Cycle fire → lightning → ice → fire; every run starts on fire.
- **State:** `Archer.current_element`; `HUD/ElementDisk` (accessibility name "Arrow element: Fire/Lightning/Ice";
  drawn as Codex's enamel dial with three element coins since Revision 31 UI).
- **Rules:** brief §2.1. A Space that confirms a menu or card never also switches (Rui's prediction §10.5 #1).
- **Outputs:** the next arrow's element, arrow look and bow-string tint.
- **Edge cases:** (1) Space while paused or after the run ended does not switch (TS-12); (2) Space during the
  card fly-in and guard takes no card and switches nothing (TS-22 C1); (3) Space on a focused menu button acts
  on the button only (TS-21 T2, T3; README "Routing").
- **Scope boundary:** no element per weapon slot (A4 runes); no fourth element.
- **Evidence:** TS-12 test_element_input; TS-21 T2/T3; TS-22 C1; TS-23 P1, P2.

### M-06 Damage model and the damage table — **tested**

- **Purpose:** make each element matter per enemy (A8 pitch §5: "a damage table … pinned by headless tests").
- **Rules:** the main arrow of a release deals physical 10 (`ARROW_DAMAGE`; Sharp Arrows 20 / 30 / 40), and
  every extra Multishot arrow deals 4 (`SIDE_ARROW_DAMAGE`, Revision 31). That is multiplied by the enemy's
  physical factor, and the element's effect is added. Iron takes 0.2 of physical and of reaction damage; a standing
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
- **Rules:** Burning 4 per s for 4 s (Blaze 8 / 12 / 16 per s, Revision 31; was 6 / 8 / 10; the Straw Giant
  takes ×3); a fire re-hit refreshes. A fire arrow that sets the enemy's own body burning deals ignition damage
  at once: 6 without Blaze; with Blaze 14 / 16 / 18, and 14 / 22 / 30 on a plain straw scarecrow (Revision 31;
  Revision 24 item 07 had 14 / 24 / 26; a fallen-shield scarecrow counts as "other"). An extra Multishot arrow
  that lights a body pays the plain ignition 6, not scaled. No ignition for a refresh, a Wildfire spread, a
  standing shield catching fire, or the +15 reaction. Burning follows `Engine.time_scale` and stops while paused.
- **Edge cases:** (1) at time scale 2 Burning still lasts 4 s of scaled time (TS-01); (2) a kill by a burn tick
  emits `died` once and no `burning_ended` (TS-14); (3) Burning and Chilled never coexist (TS-11); (4) a second
  extra fire arrow on a burning straw only refreshes it, with no second ignition (TS-31 X).
- **Scope boundary:** iron, the slime and the Slime Mother never burn.
- **Evidence:** TS-01 test_rules (Burning lasts 4.0 s, deals 16, refresh, pause); TS-11 "table [fire]: hp 24 …
  ignition 6 (Revision 22)"; TS-24 B0 (straw 14 / 22 / 30, Giant 18; the check's label still quotes Revision 24's
  14 / 24 / 26), B1 (Blaze 8 / 12 / 16 per second); TS-31 X (extra arrows).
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
- **Rules:** every arrow on a standing shield chips 0.5 × its physical damage: 5 from a plain main arrow,
  10 / 15 / 20 with Sharp Arrows, 2 from an extra Multishot arrow (Revision 31), and 0.5 × the reduced damage
  when a Pierce arrow passes through (4.5 for the first, Revision 26). Burning removes 8 per s and never goes out by itself; ice puts the fire out and lost durability stays
  lost. The body takes no damage or element effect while the shield stands. At 0 the shield falls and the enemy
  becomes a straw scarecrow (40 HP, 45 px/s); the breaking arrow spends its element on the shield. Overload's
  burst blows a standing shield off at once.
- **Edge cases:** (1) 7 lightning arrows leave it at 5, the 8th breaks it (TS-14); (2) a fire arrow that breaks
  it does not light the body (TS-14, Revision 15.4); (3) chain jumps, Storm and the High Voltage shock are
  blocked and do not chip (TS-24 V, L, S).
- **Scope boundary:** Blaze does not change shield burning (TS-24 B1).
- **Evidence:** TS-14 shield rows and timing checks; TS-16 shield flame and bar checks; TS-24 A5, A6 (chips
  0.5 × 20 / 30 / 40; main 5 and extra 2; Pierce 5 then 4.5). Rui, 2026-12-19 (run 8b): the shield has no
  problem, "木盾目前我看是没有任何问题的".

### M-11 Conduction — **tested**

- **Rules:** a lightning hit adds conduction on iron (+20) and the water slime (+10), not reduced by armour;
  no other enemy conducts without cards. High Voltage multiplies conduction (× 1, × 1.25, × 1.5) and adds a
  shock on straw (6 / 9 / 12) (Revision 31; was × 1 / 1.5 / 2 and 8 / 12 / 16). Chain Lightning carries it to
  other enemies (M-18). An extra Multishot arrow deals 25 % of its shock and conduction (Revision 31).
- **Edge cases:** (1) two lightning arrows on iron: 22 + 22, no chaining without the card (TS-14); (2) straw
  takes 10 and no shock without High Voltage (TS-24 N); (3) a standing shield blocks the shock (TS-24 V);
  (4) an extra arrow on iron deals 0.8 + 5 = 5.8 (TS-31 L).
- **Evidence:** TS-14 iron and slime rows; TS-24 V, L; TS-31 L.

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
  (right 0.00, wrong 100.00 on every seed, unchanged through Revision 33, `logs/godot_test_encounter_bots_60fps.log`).
- **Requirement M-13.1** (difficulty for a person): **human decision pending**. Rui, 2026-12-17 (run 4,
  scarecrow every 3 s): too hard, "关卡一太难了"; at 6 s: fine, "合适"; at run 6: too few, "关卡一的出怪还是有些少了".
  The current 5 s version has no recorded verdict.

### M-14 Encounter 2 "who first" — **tested**

- **Purpose:** the instructor's second situation: "targeting a different enemy first protects the wall better
  than repeating ice then fire" (brief §1).
- **Rules:** seed 2; at 1, 26, 51 and 76 s two wooden shields enter 400 px either side of an x drawn in
  [460, 820]; the group's iron appears in the field at y 285, 1.5 s later, with a pulsing "!" warning at its
  spot meanwhile (Revisions 21.3, 22.5, 32.2); one slime pack at 45 s; no plain scarecrows; survive 90 s; no cards.
- **Claims:** (a) right (fire each shield once, then lightning on the iron, ice only on slimes) vs wrong (stay
  on the nearest shield alternating ice and fire), same rule as M-13; (b) who-first: right loss ≤ 0.5 × the
  loss of "wrong movement + right elements", which must be ≥ 30 (Revision 21.3).
- **Edge cases:** (1) with the right elements, standing under a shield the whole time must still lose ≥ 30
  (claim b); (2) a marked shield is shot although the iron is nearer (TS-25 L9); (3) the iron height was tuned
  twice by measurement: y 260 → 290 when ignition damage made claim (b) fail (Revision 22.5), then 290 → 285
  after Rui found a full-HP clear hard at 290 (Revision 32.2). 285 is the farthest back on a 5 px grid that keeps
  claim (b) on every seed. The right elements with the wrong movement lose 56.0–56.5 at 290, 44.5–45.0 at 285,
  15.7–22.0 at 280 (claim b fails) and 0 at 270 and below (`evidence/a10-enc2-iron/`).
- **Evidence:** TS-17 "Encounter 2 (built-in seed 2): 15 spawns", "Encounter 2 has no plain scarecrow"; TS-18
  E2 seeds 1–5 (Revision 33 log: right 0.00, wrong 100.00, wrong movement + right elements 44.50–45.00).
- **Requirement M-14.1** the iron warning marker (`card_fx_view.gd`, `Main.pending_irons`): **implemented**
  (capture `evidence/a10-rev21/captures/05_enc2_iron_warning.png`).
- **Requirement M-14.2** (difficulty for a person): **human decision pending**. Rui, 2026-12-17 (run 4):
  Encounter 2's difficulty was normal, "第二关的难度正常"; that build spawned the iron with the shields.
  Rui, 2026-12-20 (Revision 31 + UI build, iron at 290): a full-HP clear was hard for an ordinary player,
  "想要满血通关有点难", so the iron moved to 285 (Revision 32). He replayed it at 285 ("玩完了"); no verdict on
  its difficulty is recorded.

### M-15 Endless spawning — **tested**

- **Purpose:** rising pressure until the gate falls; the main mode.
- **Rules (Revision 31; `tuning.gd`, `main.gd` `_endless_tick`):**
  - Natural spawns are paid for per enemy. The first group comes at 1 s. From the next tick `spawn_owed` drops by
    rate(t) × delta / 60, and a group is drawn whenever it is ≤ 0, adding the group's size back (1 for straw,
    shield or iron; 3 for a slime pack) and keeping the remainder. This replaces the interval, members-per-event,
    alternation and slow-down windows of Revisions 4.4–27, which are all removed. Bosses and summons are not paid
    for.
  - Rate in enemies per minute (`ENDLESS_RATE_POINTS`), linear between points: 15 at 0 s, 20 at 120 s, 14 at
    150 s, 24 at 180 s, 30 at 240 s, 46 at 300 s, 80 at 360 s, 110 at 420 s, 134 at 480 s, 155 at 540 s, 175 at
    600 s, 222 at 660 s, 285 at 720 s (12:00), then +63 per minute.
  - Types unlock at straw 0 s, shield 30 s, iron 90 s, slime 110 s; weights 4 / 2 / 1 / 1; every group is one
    type, and a slime member is a pack of 3.
  - HP of an ordinary enemy spawned at t, summons of its type included, is set once at spawn: base ×
    (1 + 0.08 x² / (x + 0.5) + q x²), x = max(0, (t − 120) / 60), q 0.008 (0.004 for a slime). It is exactly 1.0
    up to 120 s, and an enemy already on the field never grows. Bosses take only their own multiplier (M-16).
    Shield durability is not scaled.
- **Edge cases:** (1) no time limit; ends only at 0 gate HP (TS-17); (2) no type before its unlock (TS-17);
  (3) card offers never touch the spawn RNG (TS-22 C8); (4) no group comes early or is missed: a tick-by-tick
  replay of the rate matches every recorded group (TS-17).
- **Evidence:** TS-17 "R31 endless_spawn_rate", "R31 endless_mob_hp_factor", "R31 Endless: first group at 1 s;
  every later group comes on the first tick its enemies are owed", "every natural group is one type … the groups
  follow the per-enemy rate to 462 s", "every enemy entered with hp == max_hp() == base x its factor at spawn".
- Requirements M-15.1 and M-15.2 (the slow-down windows of Revisions 23–24) were removed with every window in
  Revision 31; their IDs are not reused.
- **Requirement M-15.3** type weights 4 / 2 / 1 / 1: **implemented** (no check reads the weights).

### M-16 Bosses (Revisions 17.6, 18, 19.9) — **tested**

- **Purpose:** periodic peaks that each reward one element or reaction (Rui, 2026-12-19: "应该有对应属性或者反应对它有这个特殊加成").
- **Common rules:** in Endless one boss every 150 s (150, 300, 450 …), drawn by its own `boss_rng`, never the
  same kind twice in a row; the n-th boss has base HP × (1.15 + 1.10k + 0.18k²), k = n − 1 (1.15, 2.43, 4.07,
  6.07, 8.43, 11.15 …), and nothing else (Revision 31; no time factor); a boss alive at the next 150 s does not
  delay the next. Bosses steer like other enemies (radius 123.2 px), are hit within 57.2 px
  and picked within 61.6 px; they summon at the wall; a weakness status pauses summon and skill timers. A boss
  kill opens an extra card offer at once (thresholds unchanged) and counts as one kill; it changes no arrow (Mimi's
  Blessing was removed in Revision 31). Each live boss has a bar with its portrait, name, segmented HP and a note
  (portraits and segments since Revision 31 UI). "Boss in N s" shows in the last 15 s before each boss.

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
  other enemy 1 (Revision 22.4). Offers at 5, 12, 20, 30, 40, 50, then each gap 2 more: 62, 76, 92, 110, 130,
  152 … (0-based i ≥ 6: 50 + (i − 5)(i + 6); the 47th is 2182). Revision 31 set this table and folded in the
  overrides of Revisions 23.2 and 26. An offer pauses the run, opens Mimi and flies three distinct cards out of
  her mouth in 0.6 s; input is ignored during the fly-in and a further 0.5 s. Cards are drawn from those not at their maximum whose
  requirement is met; fewer when fewer remain; none when none remain. Each of the first 3 threshold offers holds
  at least one output card (every card except Homing, Frost, Repairer, Thick Gate; Revision 22.2). The first
  threshold offer after Storm becomes available shows Storm in one slot, once per run (Revision 23.5). A/D or ←/→
  move the focus; Enter or Space takes a card (a held card rises one level). An upgrade card also shows
  "Now / Lv n" with the current effect, a new card "NEW CARD"; lit diamonds show the level after the pick
  (Revision 30–31 layout). The HUD shows "k / n XP" next to the bar.
- **Edge cases:** (1) Space, Enter, P and Esc during the fly-in and guard do nothing (TS-22 C1); (2) with all
  47 levels taken the next threshold offers nothing and does not pause (C5; TS-31 O, also with a boss kill);
  (3) Restart clears card state (C6; TS-31 O); (4) a threshold and a boss card due on the same tick both open,
  the threshold first, and no threshold is skipped (TS-31 O).
- **Evidence:** TS-22 test_cards C0–C10 (C9 "offers at 5, 12, 20, 30, 40, 50, then 62, 76, 92, 110, 130, 152
  (Revision 31)"), R22 ("guarantee_output", "iron and shield kills give 2 card XP"), R23 ("the 6th card
  threshold is 50 and the 7th is 62"), C3 (its prediction mirrors the output guarantee and the Storm slot,
  Revision 23.8); TS-26 B6 (boss offers); TS-31 O.
- **Requirement M-17.1** "Now / Lv n" box on upgrade cards (`run_menus.gd` line 306): **implemented**. The
  captures `evidence/a10-rev23/captures/04_upgrade_card.png` and `evidence/a10-rev24/captures/01_cards_320.png`
  show the earlier "Now:" layout.

### M-18 Card effects (17 cards) — **tested**

Values per level from `Tuning.CARDS` (game source `d356dd0`; Revision 31 values unless noted). Lengths are
shown to the player in metres.

| Card | Lv 1 | Lv 2 | Lv 3 | Requires | Check (TS-24 unless noted) |
|---|---|---|---|---|---|
| Pierce | passes 1 enemy at 90 % | 2, at 90 / 80 % | 3, at 90 / 80 / 70 % (Revision 26) | — | A1, A6, P1–P4; TS-31 X |
| Multishot | 2 parallel arrows, 12 px apart; the extra arrow deals 4 and 25 % lightning | 3 at 0°, ±8°; each extra 4 and 25 % | 5 at 0°, ±8°, ±16°; each extra 4 and 25 % | — | A2, A6; TS-31 M, X, L |
| Homing | arrows home in at ≤ 270°/s; without a mark, side arrows each seek a different enemy within 25° at ≤ 150°/s (Revision 27) | — | — | Multishot 2 (Revision 24) | A3; TS-32 H0–H9; requirement TS-22 C9, C1 |
| Quick Shot | 0.50 s | 0.43 s | 0.37 s | — | A4 |
| Sharp Arrows | main arrow 20; extra arrows stay 4 | 30 | 40 | — | A5; TS-31 M |
| Blaze | burn 8/s, ignite 14 | 12/s, ignite 16 (straw 22) | 16/s, ignite 18 (straw 30) | — | B0, B1 |
| Wildfire | burning straw lights straw within 3.25 m (130 px), checked every 0.5 s; the main fire arrow's first hit deals 18 within 3.25 m | 4.25 m; 36 within 4.25 m | 5.25 m; 54 within 5.25 m | — | W; TS-31 A |
| Frost | chill and freeze 4 s | 5 s | 5 s; ice freezes chilled ordinary enemies 1.5 s | — | B2, F3 |
| Brittle | chilled take +40 % (frozen +80 %) | +55 % (frozen +110 %); frozen ordinary enemies shatter on death: 10 within 2.5 m | +70 % (frozen +140 %); shatter | — | BR |
| Frost Nova | ice hit chills enemies within 2.75 m (110 px), freezes slimes; the main ice arrow's first hit deals 20 within 3.25 m | 3.75 m; 32 within 3.25 m | 4.75 m; 44 within 3.25 m | — | FN; TS-31 A |
| High Voltage | shock straw 6 | shock 9, conduction × 1.25 | shock 12, × 1.5 | — | V |
| Chain Lightning | 2 jumps, 4 m (160 px), each 70 % of the last | 3 jumps, 5 m | 4 jumps, 6 m | — | L; TS-31 L |
| Storm | every 7 s lightning strikes every on-screen enemy for its conduction or shock; every 5.5 s with both at Lv 3 (Revision 28; was 6 / 4 s) | — | — | High Voltage 2 + Chain Lightning 2 (Revision 21.4) | S |
| Melt | fire on chilled +30 | +45 | +60 | — | M |
| Overload | lightning on a burning enemy bursts 30 within 2 m (80 px); iron takes 50 %; a standing shield is blown off | 45, 2.75 m | 60, 3.5 m | — | O |
| Repairer | gate +2 HP/s (worker drawn) | +3 | +4 | — | G2 |
| Thick Gate | gate damage −20 % | −35 % | −50 % | — | G1 |

- **Main and extra arrows (Revision 31):** arrow 0 of a release (a lone arrow, Multishot Lv 1's first, a fan's
  centre) is the main arrow. It deals 10, or Sharp Arrows' 20 / 30 / 40, and the full shock, conduction and
  chain. Every other arrow is an extra arrow: 4 physical and 25 % of its shock, conduction and of each jump of
  the chain it starts (taken once, not per jump). Every other element effect of an extra arrow is its own.
  Every arrow starts its own chain with its own visited list, and Storm is not scaled. Physical totals per
  release: 10 / 14 / 18 / 26 without Sharp Arrows (no Multishot / Lv 1 / 2 / 3), up to 40 / 44 / 48 / 56 at
  Sharp Arrows Lv 3. The main fire or ice arrow's first hit also deals the Wildfire (18 / 36 / 54 within its
  radius) or Frost Nova (20 / 32 / 44 within 3.25 m) area damage once. That area damage skips bosses, standing
  shields and the struck enemy; iron takes half; it is flat (no Brittle), with no status and no recursion. A
  boss kill changes no release (Mimi's Blessing of Revisions 26–29 was removed). Evidence: TS-31 M, X, L, A, B.
- **Pierce detail (Revisions 19.2, 26, 33):** only the first enemy hit takes the element. The k-th enemy passed
  through takes 90 / 80 / 70 % of that arrow's physical damage (`PIERCE_FALLOFF`, × the physical factor: iron
  0.2 × 9 = 1.8; an extra arrow's 4 gives 3.6 / 3.2 / 2.8). In Revision 26 this replaced Revision 24's +6 on
  the second enemy, which had made a later target take more. After its first hit a Pierce arrow is drawn as
  the plain sprite, with no element tint, trail or head (Revision 33; `Arrow.element_spent`, `arrow_look.gd`
  `shows_element()`). Its rules are unchanged (TS-31 X, two Revision 33 checks; captures
  `evidence/a10-rev33/captures/`).
- **Shatter detail (Revision 24 item 08):** not reduced by iron's factor; Brittle applies; a standing shield takes
  it as a chip; no recursion; bosses neither shatter nor take it. TS-24 BR checks the damage to two chilled
  neighbours at 60 px and nothing at 120 px. **Requirement M-18.1** (no recursion, boss exclusion, shield chip):
  **implemented** (no check names them).
- **Edge cases:** (1) a lethal hit still chains and still makes a Frost Nova (TS-24 L, FN); (2) a restart clears
  every card effect (TS-24 R); (3) Chain never returns to an enemy it has struck (TS-24 L).
- **Scope boundary:** no rerolls, no shop, no "synergy" gold border (A4 §7.3).
- **Evidence:** TS-24 test_card_effects (125 checks); TS-22 C9 ("17 cards … only Homing (Multishot 2, Revision
  24) and Storm … have requirements"), C10 (every line names its value; no line shows px); TS-31
  test_main_extra (22 checks); TS-32 test_homing (19 checks).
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

- **Rules (brief §2.7, Revision 7; restyled in Revisions 30 and 31 UI):** the title lists Encounter 1,
  Encounter 2, Endless (featured: a taller, highlighted button in larger type), Settings, Quit, beside Mimi and
  the wall. Level 1 and Level 2 rows are hidden (Revision 23.6). Each mode first shows an enemy fact card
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
  text fits). Rui, 2026-12-17 (run-6 menus, before the restyle): "都顺利、看得清".
- **Requirement M-21.1** end summary "Survived m:ss · Kills · Cards · Bosses killed" (`run_menus.gd`):
  **implemented** (capture `evidence/a10-rev23/captures/06_end_summary.png`).
- **Requirement M-21.2** pause card list in a scroll area, 575 × 423 since the Revision 30–31 layout (was
  420 × 440), with Page Up / Page Down (`run_menus.gd` `owned_scroll`): **implemented** (the capture
  `evidence/a10-rev24/captures/02_pause_scroll.png` shows the Revision 24 layout).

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
| App and routing | `front/app.tscn`, `app.gd` | main scene; owns the session's one `SaveStore` and App/Audio; starts `game/main.tscn` with `menus_enabled = true` |
| Run | `game/main.tscn`, `main.gd` (`class Game`) | mode (PROTOTYPE default for tests, ENCOUNTER_1, ENCOUNTER_2, ENDLESS), spawning (`spawn_owed`, Revision 31), bosses, card XP and offers, gate, win/lose, save reporting |
| Numbers | `game/tuning.gd` (`class Tuning`) | every gameplay constant and small pure functions (spawn rate, HP factor, boss HP multiplier, thresholds, metres) |
| Card state | `game/run_mods.gd` | levels held; each card's current value (`fire_interval()`, `arrow_damage()`, `ignite_damage()`, `storm_period()` …) |
| Archer | `game/archer.tscn`, `archer.gd` | movement, element, aim (`aim_target()`, `auto_target()`, `lead_point()`), Homing plan per arrow (`homing_plan()`, Revision 27), main and extra arrows at release (Revision 31), draw/release via `Archer/AnimationTree` |
| Arrows | `game/arrow.gd` | flight, Pierce falloff, Homing modes, main-arrow area damage (`_area()`), the spent-element look after a Pierce arrow's first hit (Revision 33), distance hit test |
| Enemies | `game/scarecrow.gd` (base), `shield_scarecrow.gd`, `iron.gd`, `water_slime.gd`, `straw_giant.gd`, `iron_colossus.gd`, `slime_mother.gd` | HP, statuses, element rules (`hit()`, `pierce_hit()`, `conduct_hit()`, `_chain()`, `_overload()`, `_frost_nova()`, `_shatter()`), gate attack, boss skills |
| Steering | `game/crowd_steering.gd`, `steering.gd`, `steering_debug.gd` | A9 decide-then-move; F3 view |
| HUD | `game/hud.gd`, `element_disk.gd`, `card_bar.gd`, `boss_bar.gd`, `target_mark.gd`; `art/regalia/battle_hud.gd` (Revision 31 UI) | framed readout (gate, timer, kills) over the accessible status line, controls strip, element dial, XP bar, boss portraits, bars and notes, boss warning, save notice, mark ring |
| Run menus | `game/run_menus.tscn`, `run_menus.gd`; `art/regalia/card_frame.gd`, `offer.gd` | pause, end, card screen, card list |
| Presentation | `game/keep_view.gd`, `background.gd`, `enemy_body.gd`, `boss_look.gd`, `boss_skill_cue.gd`, `status_view.gd`, `arrow_look.gd`, `string_tint.gd`, `card_fx_view.gd`; `effects/*`; `art/` (Revision 31 UI: `ranger.gd`, `field_art.gd`, `siege/*`, `regalia/*`); `front/keep_ui.gd`, `twilight.gd` | Mimi and the keep, enemy and boss bodies, status displays, hit effects, card effects, UI trim; presentation only, read state and never write rules |
| Sound | `game/sfx.gd` (Main/Sfx), `front/app_audio.gd` (App/Audio), `game/audio_output.gd` | effects from game signals and the music loop (§13); no sound is played in a headless run (`AudioOutput`, Revision 26); presentation only, with its own pitch RNG |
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
- Revisions 26–31 (the brief's implementation record): Rui asked for stronger second-boss conversion, access to
  later bosses and less reliance on Multishot. Codex's design goal under his delegation was a fourth-boss kill
  in about 5 % of all normal starts.

**Measured with the bot (`godot/tools/balance_r31.gd`, StrongBot acting every 12 ticks; three card pick
orders × 80 environments, 10001–10080; 25 min cap; `evidence/a10-rev31/summary-main.txt`, at the Revision 31
game source; no later revision changes an Endless rule).** The bot moves and switches elements with no reaction
time. Rui lasted far longer than an earlier bot (Revision 19: 10+ min and 17 min against a 6 min bot median), so
these numbers show how the tuning scales, not what a person experiences.

| Pick order | Starts | Median survival | B1 kill | B2 seen | B2 kill / seen | B3 seen | B4 seen | B4 kill | Median cards |
|---|---|---|---|---|---|---|---|---|---|
| fire | 80 | 448.7 s (7:28.7) | 77/80 | 76/80 | 54/76 | 39/80 | 8/80 | 0/80 | 22 |
| ice | 80 | 376.1 s (6:16.1) | 80/80 | 80/80 | 57/80 | 23/80 | 10/80 | 9/80 | 17 |
| lightning | 80 | 426.7 s (7:06.7) | 80/80 | 78/80 | 53/78 | 38/80 | 15/80 | 6/80 | 20 |
| all | 240 | 407.5 s (6:47.5) | 237/240 | 234/240 | 164/234 (70.09 %) | 100/240 | 33/240 | 15/240 (6.25 %) | 19 |

Every "all" figure equals the instruction's external reference (brief Revision 31.11). 11 runs filled the card
pool naturally (ice 9, lightning 2) and lasted a median 158.6 s after it; no run reached the cap.

Two comparisons, report only with no tuning (`evidence/a10-rev31/summary-compare.txt`). Multishot first vs last
(environments 10001–10020 per route): second-boss kills after meeting it 44/59 (74.58 %) vs 25/55 (45.45 %), a
29.12-point gap, above the instruction's 20-point reference. Fire with lightning taken early (environments
10001–10048): fourth-boss kills 21/48 against 0/48 for the plain fire order (median survival 481.3 s vs 445.0 s).

Earlier measurements, kept as history: Revision 24 (`evidence/a10-rev24/balance-all.txt`, `tools/balance_endless.gd`,
7 seeds per policy, medians: lightning 370.9 s, fire 299.0 s, ice 329.1 s, random 312.8 s, every card 642.7 s), and Codex's
Revisions 26–30 runs (`TUNING.md` A10 section, `evidence/a10-rev30/`). Revision 24's fire items 06 and 07 are still
on (`IGNITE_AFTER_WILDFIRE`, `IGNITE_STRAW_TABLE`, the latter now 14 / 22 / 30). They were measured apart only at
Revision 24 (fire policy medians: off/off 291.3 s, both 299.0 s).

**Human verdicts by build (from `rui-playtest-notes.md`).**

| Date | Build | Verdict (paraphrase) | Rui's words |
|---|---|---|---|
| 2026-12-17 | run 4 | Endless about 60 s, acceptable with cards to come | "无尽模式我大概能活60秒，考虑到可以选择加成这个强度可以接受" |
| 2026-12-19 | run 8b | all numbers too low | "重点是现在所有的数值都偏低" |
| 2026-12-19 | Revision 16 | numbers acceptable; arrows and cards unbalanced; ice needs a buff | "这版的数值还是可以的 … 迫切需要加强这个冰冻箭" |
| 2026-12-19 | Revision 18 | too easy: 10+ min with every card and no end | "难度我认为是有些低了" |
| 2026-12-19 (notes; the brief dates Revision 22 2026-12-20) | Revision 21 | too hard with poor early picks; first boss not passable | "我认为目前这版难度有点高了" |
| — | Revisions 22–24 | no verdict recorded; before leaving, Rui asked for another tuning round after Revision 24 | "还要再调一轮" |
| 2026-12-20 | Revision 31 + Codex UI (`ad80ea8`) | no Endless verdict; Encounter 2 hard to clear at full HP for an ordinary player; gate cracks hidden behind Mimi | "想要满血通关有点难" |
| 2026-12-20 | Revision 32 (`58aa39a`) | replayed Encounter 2 at y 285, no difficulty verdict; asked to drop the element look of a pierced arrow | "玩完了" |
| 2026-12-20 | final export of `d356dd0` | "导出版的游玩体验和原版游戏几乎没有区别，我玩了两个前置关卡和无尽模式，在前置关卡2中我使用的正确的策略，但是切换箭的属性稍微慢了一些，所以导致最后扣了一点血。然后在无尽模式中，我通过了第二个 boss，但是，在击杀第二个 boss 后，城墙前面堆了太多的怪，我没有处理掉这些怪，然后最终输掉了游戏。" (Claude's translation: the exported build played almost exactly like the original; he played both encounters and Endless; in Encounter 2 he used the right strategy but switched elements a little slowly and lost a little gate HP; in Endless he got past the second boss, but after killing it too many enemies piled up in front of the wall, he could not clear them, and lost.) | — |

**Status of balance in the final build (Revision 31 numbers): human decision pending.**

---

## 9. World

One fixed screen, no camera movement: a meadow seen from above at a slant, the castle wall across the bottom.
1280 × 720 px = 32 m × 18 m at the player-facing scale.

| Landmark | Position (px) | Metres |
|---|---|---|
| Enemy spawn line | y −40 (bosses −60), x in [60, 1220] | — |
| Wall line (enemies stop and attack) | y 530 | 14.25 m below the spawn line |
| Archer on the wall walk | y 572, x in [40, 1240] | — |
| Wall strip (Blender render; Codex's wall since Revision 31 UI) | placed at y 520, 1280 × 200 | — |
| Mimi | sprite at (640, 641), drawn at 1/4 scale, standing in front of the gate (Revision 31 UI; `keep_view.gd` `MIMI_REST`) | — |

Speeds at that scale: archer 10.5 m/s, arrow 22.5 m/s, straw 1.125 m/s, shield 1.0 m/s, iron 0.5 m/s, slime
3.25 m/s, Straw Giant 0.375 m/s, Iron Colossus 0.25 m/s, Slime Mother 1.0 m/s. The A4 five stage settings
(Meadow Gate, Old Forest Road, Iron Barracks, Storm Ridge, Sky Vault) were not built; the meadow is the only
setting (`background.gd`, which draws Codex's baked `art/meadow.png` since Revision 31 UI).

---

## 10. Narrative

**Minimal by design; no story is presented in the build.** The only fiction on screen is the title's subtitle
"Defend Mimi from the castle wall", Mimi herself at the gate, and the enemy fact lines (M-21). The A4 story
(Grimgold the Hoard Dragon, the Sky Vault, Mimi's diary) was marked "Draft for review" in the A4 GDD and was not
carried into any A5–A10 brief; it is not part of this design. Nothing here replaces it.

---

## 11. Characters

| Character | In the build | Source |
|---|---|---|
| The archer | guard on the wall walk; since Revision 31 UI a Blender-rendered body and bow (Codex) on the A7 cutout rig, with idle and shoot clips; string tinted by the element | A7, Revision 31 UI; `art/ranger.gd`, `archer.tscn`, `string_tint.gd` (the A7 sprites from `make_sprites.gd` remain in the project) |
| Mimi | treasure-chest mimic standing in front of the gate, modelled in Blender by Codex (Revision 31 UI). Four poses: at rest; blinking every 2.5–4.5 s; open to spit the cards; worried and shaking below 33 % gate HP, the gate's only state signal since the crack overlays were removed (Revision 32) | Revisions 12.3, 15.2, 31 UI, 32; `keep_view.gd`, `art/regalia/mimi.png` |
| Straw scarecrow | Blender-rendered pose atlas (`art/bestiary.png`, Codex) driven by the existing 4-frame walk, with gate-attack poses; straw burst on hits; burning tint (Rui's A5 shader) and embers. Nobody has looked at the earlier layers on the new sprite yet (HANDOFF, Revision 31 UI) | A5–A7, Revision 31 UI |
| Wooden-shield scarecrow | straw body behind a plank shield that chars from the rim, with rim flames while burning and smoke when put out (the shield is still drawn in code) | Revisions 12.1, 15.1; `enemy_body.gd` |
| Iron | Blender-rendered armoured body from the same pose atlas | `enemy_body.gd`, `art/field_art.gd`; brief §13 T4 |
| Water slime | Blender-rendered blob from the same pose atlas, packs of three | `enemy_body.gd`, `art/field_art.gd` |
| Straw Giant, Iron Colossus, Slime Mother | since Revision 31 UI, eight Blender poses per boss (Codex): four walking, two skill and two gate-attack poses, with code-drawn state particles. They replace the Revision 20 code-drawn looks | Revision 20.3, Revision 31 UI; `boss_look.gd`, `art/siege/` |
| Repairer | small worker on the wall walk at about x 700 while the card is held | `card_fx_view.gd` |

The A4 villains (Goblin Raiders, Thief Goblin, Goblin Archer, Bomb Imp, Iron Knight) and the A4 hero variants
were not built. A4 described Mimi as "greedy, cowardly, very loyal"; the build shows no personality beyond her
four poses: rest, blink, open mouth and worried face.

---

## 12. Art direction

**Direction (A4 §8, kept as intent).** Simple cartoon, one dark outline, flat colours; each element owns one
colour (fire orange `(1, 0.55, 0.15)`, lightning yellow, ice blue; `Tuning.ELEMENT_COLORS`); materials read from
the drawing, not a label. The A4 production plan (Inkscape or Krita sprite sheets, characters at 2×) was not
followed. Effects, status displays, icons and the wooden shield are drawn by code. The bodies, wall, gate,
Mimi, dial and meadow come from script-built Blender scenes: Claude's Revision 12 keep, then Codex's Revision 31
art and interface package under Rui's direction, which the running game now shows.

**Images below are in-engine captures**, taken by scripted capture tools with held frames (not human play),
at the build named. None is a mock-up. All four predate the Revision 31 art and interface; the current look is
in Codex's staged stills in `evidence/a10-r31-ui/` (`battle.png`, `card_ready.png`, `low_gate.png`,
`title.png`, `upgrades.png`; made before Revision 32 removed the gate cracks, not viewed for this update) and in
Claude's Revision 33 captures in `evidence/a10-rev33/captures/`.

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
| Archer, straw scarecrow, walk sheet, arrow, rig parts, old Mimi sprite | `godot/tools/make_sprites.gd` (code) | own work; `godot/assets/sprites/ATTRIBUTION.md`. The walk frames and rig still drive the animation; the bodies shown since Revision 31 are Codex's renders (below) |
| Wooden shield; status displays; hit, card and boss-state effects; icons; UI trim, card frames and HUD panels | drawn at runtime in GDScript (`enemy_body.gd`, `hit_fx.gd`, `element_hit.gd`, `card_icon.gd`, `art/regalia/*.gd`, `art/siege/impact.gd`, …) | written for this project; the Revision 31 UI scripts by Codex, the rest by Claude Code |
| Revision 31 art: archer body and bow (`art/ranger_*.png`), ordinary-enemy pose atlas (`art/bestiary.png`), boss sheets (`art/siege/*.png`), Mimi's four poses (`art/regalia/mimi.png`), element dial and coins (`art/regalia/dial.png`, `tokens.png`), meadow (`art/meadow.png`), wall and gate (`assets/sprites/keep/keep_wall.png`, `keep_gate_1/2.png`, which replace the Revision 12 renders) | modelled and rendered in Blender 5.1.2 by OpenAI Codex, directed by Rui; nine scenes, builders and QA scripts in `art-source/r31-ui/` | made with an AI agent. No external models, textures, image-generation services or extra fonts (Codex's statement in `godot/art/README.md` and `godot/assets/sprites/keep/ATTRIBUTION.md`; SOURCES.md "A10 Revision 31 UI art") |
| Revision 12 keep: Mimi open / blinking / mouth open (`godot/assets/sprites/keep/mimi_keep_*`) | rendered in Blender 5.1.2 by `tools/blender/build_keep_art.py`, every mesh built by the script | code-generated (procedural), nothing downloaded (SOURCES.md); kept for compatibility, not shown by the running game |
| Sound effects (23, `godot/assets/audio/sfx/*.wav`) | synthesised by `tools/audio/make_sfx.py` (Claude); byte-for-byte reproducible | own work; covered by LICENSE (SOURCES.md "Sound") |
| Music loop (`godot/assets/audio/music/keep_loop.ogg`) | MusicGen medium, run locally with the Assignment 2 script; candidate b1 of 3, provisional | generated audio; the model weights are CC BY-NC 4.0 and the output is used non-commercially (SOURCES.md "Sound") |
| Particle textures | `godot/tools/make_particle_textures.gd` | own work; `godot/effects/textures/ATTRIBUTION.md` |
| Burning tint shader | `godot/shaders/burning_tint.gdshader`, hand-written by Rui (A5) | own work |
| Fredoka (variable), weights 500 and 600 | Google Fonts repository, downloaded 2026-12-17 | SIL OFL 1.1; `godot/assets/fonts/ATTRIBUTION.md`; Rui's reason not yet written |
| Poly Haven Wood Planks (1K) | downloaded 2026-10-28 | CC0; used only by the A5 3D showcase (`showcase/shield_room.tscn`), not the 2D game |

SOURCES.md's section "Art and meshes written by code" still states "No purchased or AI-generated assets." The
same file's later sections list the MusicGen music as generated audio and credit the Revision 31 art to OpenAI
Codex. README says: "Until Assignment 10 nothing was AI-generated."

### 12.2 Look status

| Look | Status |
|---|---|
| Ice/lightning arrow marks | Rui, 2026-12-18: fine, "冰和电的标记都没问题" |
| Run 7b effects (flame-shaped fire arrow, redrawn ice and lightning hits) | Rui, 2026-12-18: accepted, "可以，继续 Run 8" |
| Shield burn look; Revision 12 Blender wall, gate and Mimi (the wall, gate and Mimi were replaced in Revision 31 UI) | Rui, 2026-12-18 (Revision 12, `dd8df01`): accepted, "可以，继续 Run 8" |
| Mimi spitting the cards | Rui, 2026-12-19 (run 8b): hardly noticed, the dimming is fine, "几乎注意不到灭灭跟图卡的那个瞬间，呃，就变暗倒无所谓" (open, Revision 16.6). Revision 31 UI redrew the card flight; no verdict on it |
| Overload fireball, steam, chain arcs, Storm bolts (Revision 20); boss looks (Revision 20, replaced by Codex's renders in Revision 31 UI) | human decision pending (Rui had called the earlier reaction looks rough, 2026-12-19: "反应的画面还是非常粗糙的") |
| Revision 31 art and interface: rendered archer, enemies and bosses, wall and gate, Mimi's four poses, element dial, framed HUD, card offer, title | human decision pending. Rui played the Revision 31 build with the new interface; his one recorded remark on it is that Mimi now hides the gate cracks, "目前宝箱把门给挡住了", so the cracks were removed and her face shows the gate state (Revision 32). Nobody has looked again at the A5 tint, A6 particles and A7 animation on the new sprites (HANDOFF, Revision 31 UI) |
| Pierce arrow drawn plain after its first hit (Revision 33) | human decision pending: Rui asked for it; it was seen only in Claude's scripted captures (`evidence/a10-rev33/captures/`) |
| Boss notes, dashed mark ring, Encounter 2 warning, boss warning, +2 XP, pause list, end summary, shatter ring | human decision pending (seen only in Claude's scripted captures, before the Revision 31 restyle) |

---

## 13. Sound and music

**Built in Revision 25** (Rui, 2026-12-20: "声音的部分优先做，这个是我的命令"). The brief planned a music loop and
effects generated with the Assignment 2 MusicGen pipeline, each picked by Rui by ear (brief §2.7, Rui E3).

- **Effects (23):** bow, fire_hit, ice_hit, lightning_hit, thud, clank, splash, poof, gate_hit, steam, freeze,
  shatter, overload, storm, card_offer, card_pick, ui_move, ui_confirm, element_switch, boss_warning,
  boss_appear, win and lose. All are synthesised from code by `tools/audio/make_sfx.py`, which is reproducible
  (same SHA-256 on two runs). Peaks are −16 to −7 dBFS. This departs from §2.7's MusicGen-for-everything plan;
  the reasons are in brief Revision 25.1.
- **Music:** one loop from MusicGen medium through the Assignment 2 script, as §2.7 planned. It is 8 bars of a
  light medieval march, candidate b1 of three, in the game *provisionally*. It plays at −12 dB, looped, for the
  whole session.
- **Hookup (presentation only):** Main/Sfx (`game/sfx.gd`) maps game signals to effects. Each id has a minimum
  gap; there are 10 voices, and the oldest is cut when all are busy; pitch varies ±5 % from the script's own RNG.
  App/Audio (`front/app_audio.gd`) plays the music and the menu sounds. The Settings master volume now controls
  audible sound. No sound is played in a headless run (`AudioOutput`, Revision 26).

| Item | Status |
|---|---|
| Effects and music wired to game events, the voice limit, gate-hit rate limit, game RNG untouched, music looping | tested (TS-30 test_sfx S1–S11, 18 checks) |
| Each effect and the music candidate, keep or change | tested: Rui listened to every effect and kept all of them, and the music (`prompts/a10/rui-playtest-notes.md`, 2026-12-20) |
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
| F-07 | Pause card list, 575 × 423 scroll (420 × 440 before the Revision 30–31 layout) | `run_menus.gd` | implemented | code `owned_scroll`; capture rev24/02 shows the older layout |
| F-08 | Card screen: Mimi opens, 0.6 s fly-in, 0.5 s guard | `run_menus.gd`, `keep_view.gd`, `art/regalia/offer.gd` | tested | TS-22 C1 |
| F-09 | Card frames 364 × 446 with level diamonds and a "Now / Lv n" or "NEW CARD" box (Revision 30–31; were 320 px cards) | `run_menus.gd`, `art/regalia/card_frame.gd` | implemented | code; capture rev24/01 shows the older cards |
| F-10 | XP bar with card badge, accessible name "Next card: k of n XP" (Revision 30; was "kills"), "k / n XP" beside it | `game/card_bar.gd`, `hud.gd` | tested | TS-22 C1, C6; TS-26 B6 |
| F-11 | HUD status line ("Gate", "Survived", "Kills"), kept as the accessible sentence under the framed readout of Revision 31 UI | `game/hud.gd`, `art/regalia/battle_hud.gd` | tested | TS-17 status lines; TS-23 P8 |
| F-12 | Controls strip in the framed HUD: A / D Move, Space Switch arrow, Esc / P Pause, Mark target, Clear mark (Revision 31 UI; replaced the Revision 21.1 / 24 two-line hint) | `art/regalia/battle_hud.gd`, `hud.gd` | implemented | code |
| F-13 | Element dial: Codex's enamel dial with three element coins (Revision 31 UI), same order, Space and 0.2 s turn | `game/element_disk.gd` | tested | TS-23 P1–P3; TS-12 |
| F-14 | Element arrow looks and bow-string tint | `arrow_look.gd`, `string_tint.gd` | tested | TS-23 P4, P5 |
| F-15 | Hit effects (A6 burst, fizzle, steam, ice, lightning) | `effects/*` | tested | TS-23 P6; TS-16 |
| F-16 | Status displays (chill, frozen, immunity, shield bar) | `game/status_view.gd` | tested | TS-16 display checks |
| F-17 | Shield burn look (char, rim flames, smoke) | `enemy_body.gd`, `shield_embers_driver.gd` | tested | TS-16 flame on/off checks |
| F-18 | Wall and gate (Codex's Blender render, Revision 31 UI); the gate crack overlays at 66 % and 33 % are no longer shown (Revision 32) | `keep_view.gd` | implemented | `keep_view.gd` line 61; `evidence/a10-look/keep/` shows the Revision 12 cracks |
| F-19 | Mimi's four poses: rest, blink, open for the cards, worried with a shake below 33 % gate HP (the gate signal since Revision 32) | `keep_view.gd` | implemented | code |
| F-20 | Boss bars with portraits and segments (Revision 31 UI) | `game/boss_bar.gd` | tested | TS-26 B5 |
| F-21 | Boss-bar notes | `boss_bar.gd` | implemented | capture rev21/04 |
| F-22 | Boss warning "Boss in N s" | `hud.gd` | implemented | capture rev23/03 |
| F-23 | Boss looks: eight Blender poses per boss (Codex, Revision 31 UI) | `game/boss_look.gd`, `art/siege/` | implemented | code; capture rev19/01 shows the Revision 20 looks |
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
| F-37 | Windows export preset and the final release build of `d356dd0` | `godot/export_presets.cfg` | implemented | `evidence/a10-final-export/NOTES.md` (run 9 rehearsal: `evidence/a10-run9/NOTES.md`) |
| F-38 | Teaching Level 1 (straw + shield) and Level 2 (iron + slime) | — | proposed | Revision 13.3; deferred by Revision 14 when Endless became the main mode; never built, rows hidden (Revision 23.6; README) |
| F-39 | Sound effects (23) and music loop (Revision 25) | `game/sfx.gd`, `front/app_audio.gd` | tested | TS-30 S1–S11; listening verdict: human decision pending (§13) |
| F-40 | Frost Shatter on Frost Lv 3 (20 dmg, 100 px) | — | proposed | Rui's Revision 23 plan; Revision 23.7 not built |
| F-41 | Stricter "basic output" guarantee (Multishot, Quick Shot, Sharp Arrows, Blaze) | — | proposed | Revision 23.7 |
| F-42 | At most one slime group per spawn event, 4:45–5:15 | — | proposed | Revision 23.7 (backup); Revision 31 replaced spawn events with per-enemy groups, so the item would need restating |
| F-43 | Storm requirement hint | — | proposed | Revision 23.7 |
| F-44 | Death screen: main damage sources in the last 15 s | — | proposed | Revision 23.7 |
| F-45 | Shorter first cooldown for the Colossus's skills | — | proposed | Revision 21.9 ("feedback first") |
| F-46 | Lower damage of Multishot's extra arrows: 4 physical and 25 % lightning (built in Revision 31; proposed in Rui's Revision 23 plan §3.1) | `archer.gd`, `arrow.gd` | tested | TS-31 M, X, L; TS-24 A2 |
| F-47 | Area damage of the main fire / ice arrow (Wildfire 18 / 36 / 54, Frost Nova 20 / 32 / 44; Revision 31) and its ring | `arrow.gd` `_area()`, `card_fx_view.gd` `add_pulse` | tested | TS-31 A (the damage; the ring is not checked) |
| F-48 | Pierce arrow drawn plain after its first hit (Revision 33) | `arrow.gd`, `arrow_look.gd` | tested | TS-31 X (two Revision 33 checks) |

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
  (brief §4). Latest: `evidence/a10-rev33/run-all.txt`, 99 rows (87 game runs, 12 A9 `teach/` checks), not as
  expected: 0, no ERROR line, real save folder unchanged (game source `d356dd0`). Index in Appendix A.
- **Measurements (not checks):** `tools/balance_r31.gd` (the final Endless measurement, §8.3),
  `tools/balance_endless.gd`, `tools/balance_sim.gd`, `audit/audit_enemies_in_play.gd`, `tests/cost_*.gd`. A9 priced steering at 7.00–7.79 µs per scarecrow per frame at 41 scarecrows (README). The A4
  target (60 FPS with 150 enemies and 400 projectiles) was not measured.
- **Export:** preset "Windows Desktop", excludes `tests/*, tools/*, previews/*, audit/*`. Final export of game
  source `d356dd0` (`evidence/a10-final-export/NOTES.md`, 2026-12-20, export templates 4.7.2.stable):
  - `--export-pack`: exit 0, 306 files, 12.9 MB. Nothing from tests/, tools/, previews/ or audit/, and no
    credentials, .blend, .mp4 or .log (`pack-listing.txt`).
  - `--export-release`: exit 0; SHA-256 of `MimicKeep.exe` and `MimicKeep.pck` in `windows-sha256.txt`.
  - Headless launch of the exported build: exit 0, no ERROR line.
  - Four windowed launches with the Dummy audio driver: exit 0 every time. In 2 of 4, the exit prints "4 ObjectDB
    instances were leaked" and "ERROR: 2 resources still in use at exit": the music loop's Ogg playback is still
    held by the Dummy mixer at quit. One run with the real audio driver printed no ERROR. The NOTES call it a
    timing-dependent shutdown message, not seen during play.
  - Rui played the exported build: almost no difference from the original. Rui reports a friend ran the shared zip on their own
    computer and cleared both encounters; that machine's details were not recorded.
  The run 9 rehearsal at `4c8550e` (`evidence/a10-run9/NOTES.md`) is superseded. `build/` is git-ignored.
- **Clean-clone check** (`evidence/a10-final-clone/`): a fresh clone of `d356dd0` imports with no ERROR line,
  `git status --short` is empty after the import, the main scene runs 120 frames (exit 0), and run-all gives 99 rows,
  0 not as expected (teach/solution passes, teach/starter fails on assertions as designed). Tested.

---

## 17. Risks

| ID | Risk | Evidence | Mitigation in place / open |
|---|---|---|---|
| R-01 | The final balance (Revision 31 numbers) has no recorded human verdict | Rui played Revision 31 and the export; `rui-playtest-notes.md` records no Endless verdict | bot re-measurement only (§8.3); Rui's verdict open (Q-01) |
| R-02 | Bot results mislead about human difficulty | Revision 19: Rui far outlasted the bot; Revision 20: bot weaker than Rui | bots used only to compare tunings (§8.3) |
| R-03 | The fire route never kills the fourth boss in the bot runs | Revision 31: fire 0/80 fourth-boss kills (ice 9/80, lightning 6/80); fire with lightning taken early 21/48 | report only, no tuning (Revision 31 instruction); open (Q-15) |
| R-04 | Multishot order may decide runs | Revision 31 comparison: taken first 44/59 vs last 25/55 second-boss kills after meeting it (29.12-point gap, above the 20-point reference) | extra arrows cut to 4 and 25 % in Revision 31 (F-46); the gap remains, report only |
| R-05 | The instructor asked for a new-player test of both encounters; one participant has played them (relayed by Rui, 2026-12-20) and skipped Encounter 1's freeze | brief §9; Revision 21.9; TEST-REPORT "A10 new-player tryout" | open: one tryout (Q-02) |
| R-06 | No person has listened to the sound: every effect is a first draft by description, and the music candidate is provisional | §13; HANDOFF Revision 25 "Unverified" | open (Q-05) |
| R-07 | The export has run on one other machine by Rui's report only (a friend's computer, details not recorded), and no stranger has downloaded it from a public link; 2 of 4 windowed launches with the Dummy audio driver print an ERROR line at exit | `evidence/a10-final-export/NOTES.md` | open (Q-12); the exit message is timing-dependent and was not seen with the real audio driver |
| R-08 | Deadline 2026-12-20 23:59 | Rui 2026-12-19; the build is frozen at `d356dd0` for export (Revision 33, Rui: "然后就准备导出吧") | scope decisions are Rui's |
| R-09 | Documentation drift | two stale strings inside the frozen game source: the `test_card_effects` B0 label still quotes 14 / 24 / 26 while it checks 14 / 22 / 30, and a `tuning.gd` comment on shield chips says "6/7/8 with Sharp Arrows". Left unchanged so the submitted commit does not change the source shown in the films (`d356dd0`); the checks themselves are right | SOURCES.md's stale sentence and TUNING.md's missing R31 pointer were fixed in the documents |
| R-10 | Details with no direct check (M-02.1, M-07.1, M-15.3, M-18.1, F-06, F-07, F-09, F-12, F-18, F-19, F-21, F-22, F-23, F-31, the F-47 ring) | this document | add direct checks |
| R-11 | Fast slimes overlap slower enemies; a frozen slime can hold auto-aim | audit F1, F2 | mark (M-03); known limitation |
| R-12 | Pins re-pinned to measured values: Revision 24 (A7 and A9 pins) and Revision 31 (five suites rewritten as changed specs) | Revisions 24.7, 31.9 | each change and first failure kept in `evidence/a10-rev24/first-failures/` and `evidence/a10-rev31/first-failures/` |
| R-13 | Nobody has looked again at the earlier visual layers (A5 tint, A6 particles, A7 animation) on the Revision 31 sprites | HANDOFF Revision 31 UI "Unverified" | open (Q-07) |

---

## 18. Open questions (need a human decision)

| ID | Question | Owner |
|---|---|---|
| Q-01 | Is the final build (Revision 31 numbers) balanced for a person (G-04, G-05)? Rui's final session: past the second boss, then too many enemies piled up at the wall after he killed it and he lost (his words in `prompts/a10/rui-playtest-notes.md`). One player; still open for others. | Rui |
| Q-02 | Who plays both encounters as a new player (brief §9), and when? Rui's own prediction (§13 T7) is not yet written in the brief. In part answered: a friend of Rui's played both on 2026-12-20 (TEST-REPORT "A10 new-player tryout"). | Rui |
| Q-03 | Why Fredoka (§13 T5; `godot/assets/fonts/ATTRIBUTION.md` "to be written by Rui")? | Rui |
| Q-04 | Teaching Levels 1–2: README now records that they were never built (hidden on the title). Keep their save slots or drop them later? | Rui |
| Q-05 | Sound: keep or change each effect and the music candidate b1 (`evidence/a10-sound/listen.html`)? | Rui |
| Q-06 | Do Encounter 1 at 5 s and Encounter 2 with the warned iron at y 285 play right for a person? Rui, final build: "在前置关卡2中我使用的正确的策略，但是切换箭的属性稍微慢了一些，所以导致最后扣了一点血" (right strategy in Encounter 2; switching elements a little slowly cost a little gate HP). One new player cleared both (relayed by Rui; gate HP not reported) and used lightning, not ice, on Encounter 1's slimes. | Rui |
| Q-07 | Are Codex's Revision 31 art and interface, Revision 33's plain pierced arrow, the Revision 20 reaction looks and the Revision 21–24 UI items acceptable? Do the A5–A7 layers still read on the new sprites? | Rui |
| Q-08 | Mimi's card moment (Revision 16.6, redrawn in Revision 31 UI): change it or leave it? | Rui |
| Q-09 | Any of the Revision 23 backup items (F-40–F-44)? | Rui |
| Q-10 | Does ice still lag for a person? (Revision 31 bot: the shortest median, 376.1 s, but the most fourth-boss kills, 9/80.) Should the ice bot's re-application check from Rui's plan be run (Revision 23.4)? | Rui / Claude |
| Q-11 | Should Wildfire's interval and range be measured one at a time, as Rui's plan asked (Revision 23.3)? | Rui |
| Q-12 | Where will a stranger download the export? Uploading needs Rui's authorization. | Rui |
| Q-13 | Is the current Mimi enough for pillar P3? | Rui |
| Q-14 | Sign the four gates of §1.2 for this document. | Rui |
| Q-15 | Fire's late game: the fire pick order kills the fourth boss 0/80 times in the bot runs, against 21/48 with lightning taken early (report only). Accept it as a known limitation, or note it for the player? | Rui |

---

## 19. Changes since Assignment 4

| Area | A4 GDD v0.1 | Built | Why (source) |
|---|---|---|---|
| Structure | campaign of 5 stages × 10 waves; Camp | two 90 s encounters + Endless as main mode | course scope (A4 itself named M1–M3 as the realistic target); A8 pitch "one level plus endless"; the instructor asked for two encounters (brief §1); Endless main mode (Revision 14.1); teaching levels deferred (Revision 14) |
| Controls | move + Space dash; mouse only in menus | move; Space switches element; optional mouse mark | element switching with one key (brief §2.1); mark (Revision 17.1) |
| Aim | nearest enemy in a 120° cone | nearest in cone → straight up (Revision 19.1) → nearest in cone with lead (Revision 24) | Rui's play each time |
| Elements | runes enchant weapon slots | one current element for every arrow | simple controls (P4) |
| Statuses | Chilled stacks to Frozen; Brittle on iron; Shocked chains | Chilled 50 % for 3 s; Frozen for slimes (and Frost Lv 3); conduction | brief §2.3, O1–O4; Revisions 1–2 |
| Reactions | Melt × 2.5, Shatter, Blast | +15 fire on chilled (Melt card raises it); Overload card; Brittle shatter card; the main fire / ice arrow's Wildfire / Frost Nova area damage (card-only, not a reaction) | Revision 1.1 (+15); Revision 14.5/14.7 (Overload); Revision 24 item 08 (shatter); Revision 31 (area damage) |
| Enemies | straw, Shield Goblin, Thief, Goblin Archer, Bomb Imp, Iron Knight | straw, wooden-shield scarecrow, iron, water slime | brief §2.4 (Rui B1–B4); shield durability (Revision 15.1) |
| Bosses | five stage bosses at wave 10 | three random Endless bosses every 150 s, with skills | Revisions 17.6, 18, 19.9 |
| Progression | XP orbs, level-up cards, shop, gold, happiness, gems | card XP from kills (iron and shield 2), 17 cards with levels; Multishot's extra arrows weaker than the main arrow | Revisions 13, 14, 16, 22, 23, 31 (Mimi's Blessing of Revisions 26–29, a boss-kill bonus, was removed in Revision 31) |
| Mimi | moods, gifts, shop; on the wall | in front of the gate; four poses (rest, blink, open, worried); her face shows the gate state; spits cards | Revisions 12.3, 15.2, 31 UI, 32 |
| Save | gems, unlocks, settings (M4) | records and volume, strict rules | course requirement; brief §7 and Revision 6 |
| Art | Inkscape/Krita sprite sheets | code-drawn effects, icons and shield; script-built Blender renders (Claude's Revision 12 keep, then Codex's Revision 31 art and interface); Fredoka | Revisions 9, 11, 12, 20, 31 UI |
| Audio | full plan | 23 synthesised effects and one MusicGen music loop (provisional) | Revision 25 (Rui: "声音的部分优先做，这个是我的命令") |
| Architecture | ReactionSystem autoload, `.tres` data, collision layers, pools | `tuning.gd` constants; rules in enemy scripts; distance hits | as built from the A5 prototype onward |
| Testing | reaction-table tests, save round trip, 3+ playtesters per milestone | 99-row run-all incl. the full damage table and save rules; two human players (Rui; one new player, relayed) | brief §4; §9 new-player test: one participant |

---

## Appendix A. Test index

Counts from `evidence/a10-rev33/run-all.txt` (game source `d356dd0`; every row as expected; the five
`teach/starter` checks fail on purpose).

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
| TS-17 | `test_modes.gd` | 30, 60, 144 | 30 | encounters' tables; Endless spawn rate, HP factor, boss HP multiplier; per-enemy spawn replay |
| TS-18 | `test_encounter_bots.gd` | 30, 60, 144 | 27 | the two encounter claims, seeds 1–5 |
| TS-19 | `test_save_file.gd` | 60 | 44 | save rules F1–F11 |
| TS-20 | `test_save_game.gd` | 30, 60, 144 | 12 | saving from play G1–G5; real folder unchanged |
| TS-21 | `test_front_door.gd` | 30, 60, 144 | 58 | menus T1–T9 |
| TS-22 | `test_cards.gd` | 30, 60, 144 | 52 | card flow C0–C10, R22, R23 |
| TS-23 | `test_presentation.gd` | 30, 60, 144 | 30 | element dial, arrows, string, effects, fonts P1–P9 |
| TS-24 | `test_card_effects.gd` | 30, 60, 144 | 125 | every card at every level |
| TS-25 | `test_target_lock.gd` | 30, 60, 144 | 19 | mouse mark L0–L9 |
| TS-26 | `test_bosses.gd` | 30, 60, 144 | 52 | bosses B1–B14 |
| TS-27 | `test_auto_aim.gd` | 30, 60, 144 | 7 | auto-aim and lead AA1–AA6 |
| TS-28 | A5–A7 presentation suites: `test_materials` 132, `normal_map_check` 9, `test_burning_tint` 49 (30/60/144), `test_impact_burst_config` 128, `test_impact_burst_state` 29, `test_burning_embers_config` 156, `test_burning_embers_state` 54, `test_scarecrow_sheet` 36, `test_scarecrow_walk_readback` 68, `test_archer_parts` 13, `test_archer_shot_readback` 166 | 60 (tint 30/60/144) | as listed | shaders, particles, animation |
| TS-29 | A9 `teach/` checks: five exercise checks + `smoke_scenes`, on the solution (pass) and the starter (fail on an assertion) | 60 | — | teaching package |
| TS-30 | `test_sfx.gd` (Revision 25, +2 in Revision 26) | 30, 60, 144 | 18 | every effect loads, events ask for their sound, rate limit, 10 voices with stealing, game RNG untouched, music loops S1–S11 |
| TS-31 | `test_main_extra.gd` (Revision 31, +2 in Revision 33; replaced `test_blessing.gd`) | 30, 60, 144 | 22 | main and extra arrows M, X, L; area damage A; game RNG G; no Blessing B; offers O; plain pierced arrow (X, Revision 33) |
| TS-32 | `test_homing.gd` (Revision 27) | 30, 60, 144 | 19 | Homing focus and side arrows H0–H9 |

## Appendix B. Traceability

| ID | Owning Godot script / scene | Test suite(s) | Status |
|---|---|---|---|
| G-01 | `front/app.tscn`, `archer.gd` | — | human decision pending |
| G-02 | `enemy_card_screen.gd`, `enemy_body.gd`, `effects/*` | — | human decision pending (Rui 2026-12-17 partial) |
| G-03 | `main.gd` encounters | TS-17, TS-18 | human decision pending (new-player part) |
| G-04, G-05, G-10 | `main.gd`, `tuning.gd`, `run_mods.gd` | — (bot only) | human decision pending |
| G-06 | `front/*`, `run_menus.gd` | TS-21 | human decision pending for the Revision 30–31 restyle (Rui verdict 2026-12-17 on the run-6 menus: "都顺利、看得清") |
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
| M-07 | `scarecrow.gd` `hit()`, `run_mods.gd` `ignite_damage()` | TS-01, TS-11, TS-14, TS-24 B0/B1, TS-31 X | tested |
| M-07.1 | `scarecrow.gd` `ignite_paid` | — | implemented |
| M-08 | `scarecrow.gd`, `water_slime.gd` | TS-11, TS-13, TS-14, TS-15, TS-24 B2/F3 | tested |
| M-09 | `scarecrow.gd` | TS-11, TS-14, TS-23 P6, TS-24 M | tested |
| M-10 | `shield_scarecrow.gd` | TS-14, TS-16, TS-24 | tested |
| M-11 | `iron.gd`, `water_slime.gd`, `scarecrow.gd` `conduct_hit()` | TS-14, TS-24 V/L, TS-31 L | tested |
| M-12 | `main.gd`, `run_mods.gd` | TS-01, TS-14, TS-24 G1/G2 | tested |
| M-13 | `main.gd` `encounter_schedule()`, `tests/encounter_bot.gd` | TS-17, TS-18, TS-22 C7 | tested |
| M-14 | `main.gd`, `_spawn_pending_irons()` | TS-17, TS-18, TS-25 L9 | tested |
| M-13.1 | `tuning.gd` `ENC1_*` | — | human decision pending |
| M-14.1 | `card_fx_view.gd` warning | — | implemented |
| M-14.2 | `tuning.gd` `ENC2_*` | — | human decision pending |
| M-15 | `main.gd` `_endless_tick()`, `spawn_owed`; `tuning.gd` `endless_spawn_rate()`, `endless_mob_hp_factor()` | TS-17, TS-22 C8 | tested |
| M-15.3 | `tuning.gd` `ENDLESS_WEIGHT` | — | implemented |
| M-16 | `straw_giant.gd`, `iron_colossus.gd`, `slime_mother.gd`, `main.gd` `_boss_tick()`, `tuning.gd` `boss_hp_multiplier()` | TS-26, TS-17 | tested |
| M-16.1 | `boss_bar.gd` notes | — | implemented |
| M-16.2 | `hud.gd`, `main.gd` `boss_warning_left()` | — | implemented |
| M-17 | `main.gd` `_offer_cards()`, `guarantee_output()`, `run_menus.gd`; `tuning.gd` `card_threshold()` | TS-22, TS-26 B6, TS-31 O | tested |
| M-17.1 | `run_menus.gd` "Now / Lv n" | — | implemented |
| M-18 | `run_mods.gd`, `scarecrow.gd`, `archer.gd`, `arrow.gd`, `tuning.gd` `CARDS` | TS-24, TS-22 C9/C10, TS-31, TS-32 | tested |
| M-18.1 | `scarecrow.gd` `_shatter()` edge rules | — | implemented |
| M-18.2 | `tuning.gd` `CARDS` values | — (bot only) | human decision pending |
| M-19 | `crowd_steering.gd`, `steering.gd` | TS-07–TS-10, TS-13, TS-15 | tested |
| M-20 | `save_store.gd`, `main.gd` | TS-19, TS-20, TS-21 | tested |
| M-21 | `front/*`, `run_menus.gd`, `hud.gd` | TS-21, TS-23 | tested |
| M-21.1 | `run_menus.gd` summary | — | implemented |
| M-21.2 | `run_menus.gd` `owned_scroll` | — | implemented |
| M-22 | `tuning.gd` `metres()`, `CARDS` texts | TS-22 C10 | tested |
| F-01–F-48 | see §14 (owner column) | see §14 | see §14 |

## Appendix C. Pitch ledger (A8 "Will exist" and "Out")

The A8 list (`pitch/PROJECT-BRIEF.md`, tag `a8`): "Ice and lightning; the two reactions; two more enemy types
with resistances; level-up cards; title and end screens; endless mode; the pinned damage-table test; the
extended balance simulation; a tuning log; a Windows export that a stranger can download and run."

| A8 promise | Verdict | Evidence and reason |
|---|---|---|
| Ice and lightning | **delivered** | M-05, M-08, M-11; TS-11, TS-14 |
| The two reactions (pitch §3: fire on chilled; ice plus lightning stun) | **changed** | Fire on chilled kept as +15 (Revision 1.1; brief said +25) and raised by the Melt card. The stun was dropped (brief §14). Added: Overload, lightning on a burning enemy, card-only (Revisions 14.5, 14.7); the Brittle shatter on a frozen enemy's death, card-only (Revision 24). Ice putting fire out (Revision 1.2) and conduction are element rules, not damage reactions. Without cards the game has exactly one damage reaction (+15). TS-11, TS-14, TS-24 M, O, BR |
| Two more enemy types with resistances | **changed** | three: wooden-shield scarecrow, iron, water slime (brief §2.4), plus three bosses (Revision 17.6). TS-14, TS-26 |
| Level-up cards | **delivered** | in a changed form: 17 cards with levels from card XP, Endless only (Revisions 13, 14, 16, 22, 23, 24, 31). TS-22, TS-24, TS-31 |
| Title and end screens | **delivered** | plus pause, Settings, enemy fact cards, end summary (brief §2.7, Revision 23.6); restyled in Revisions 30 and 31 UI. TS-21 |
| Endless mode | **delivered** | the main mode (Revision 14.1). TS-17, TS-26 |
| The pinned damage-table test | **delivered** | `test_enemy_table.gd` (3 elements × 4 enemies, pairs, the shield before and after it falls) and `test_elements.gd`. TS-14, TS-11 |
| The extended balance simulation | **changed** | The pitch promised extending `balance_sim.gd` to report time-to-kill per element and enemy and win rate per build. Built instead: the encounter strategy comparison as a pass/fail suite (TS-18, brief §5) and new Endless tools that report survival time, boss reach and kills and cards per pick order. They are `tools/balance_endless.gd` (to Revision 24), Codex's probes for Revisions 26–30 (`evidence/a10-rev30/`) and `tools/balance_r31.gd` (240 starts, §8.3). No time-to-kill table exists. |
| A tuning log | **changed** | Each tuning change is a dated brief revision with its trigger (Rui's words, a bot run or Codex's instruction) and evidence files (`evidence/a10-e1-retune/`, `a10-rev16/` … `a10-rev24/balance*.txt`, `a10-rev30/`, `a10-rev31/`). The brief §14 prediction "TUNING.md, A10 section" is met only in part: TUNING.md now opens with an A10 section for Revisions 26–30 ("A10 R26–30 · delegated iteration log", by Codex). The other tuning revisions (for example 5, 9 and 16–24, and 31) are logged in the brief, not in TUNING.md. |
| A Windows export that a stranger can download and run | **changed** | A release export of the final game source `d356dd0` exists. The release export exited 0 with SHA-256 recorded, the headless launch and four windowed launches exited 0, and 2 of the 4 printed a timing-dependent audio message at exit (`evidence/a10-final-export/NOTES.md`). Rui played the exported build: almost no difference from the original. Rui reports a friend ran the shared zip on their own computer and cleared both encounters (machine details not recorded). No stranger has downloaded it from a public link. |
| A8 "Out": "no save system" | **changed** | the course required persistence; the save file of brief §7 (M-20). The brief says the change is recorded in FRICTIONAL.md. FRICTIONAL.md, Assignment 10, "Changes from the Assignment 8 pitch", records it with Rui's relaunch check. |

The other A8 "Out" items held: no permanent unlocks between runs, no multiplayer. In place of A8's "one level",
the build has two 90 s encounters (the instructor's two situations, brief §1) and Endless. The two teaching
levels were never built (F-38).

## Appendix D. Provenance of this draft

- Written by Claude (Opus 5.5) on 2026-12-20, from the files in §1.1, without running Godot and without changing
  any other file. No number here was measured for this draft; every figure is copied from a cited file.
- Updated by Claude (Opus 5.5) the same day to game source `d356dd0`, from the files added to §1.1, again
  without running Godot or changing any other file. Codex's supplement at the top was corrected in place. Mimi's
  Blessing appears only as history. Statements Rui made about builds after Revision 24 are quoted only where
  `rui-playtest-notes.md` records them. He played the exported build, but none of his words about it are
  recorded, so every verdict on it is marked human decision pending.
- Rui's words are quoted from `prompts/a10/rui-playtest-notes.md` or the brief, in Chinese as recorded; the
  English paraphrases are Claude's.
- The four images in §12 were viewed for the first draft and predate the Revision 31 interface. Codex's
  Revision 31 stills and the other capture folders are described from the brief, not viewed.
- Not reviewed by Rui. No gate in §1.2 is signed.
