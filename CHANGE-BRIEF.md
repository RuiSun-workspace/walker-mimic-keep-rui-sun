# Implementation record after the sound pass

This is a retrospective by Codex. The pre-edit plans sent to Claude Code are in [the coordination log](prompts/a10/revisions-26-29.md). Rui requested stronger second-boss conversion, access to later bosses and less reliance on Multishot. The AI design goal uses approximately 5% of all normal starts for the fourth kill. Codex chose the exact values and accepted the combat iteration for a UI pass. The historical student brief and any original predictions remain below.

- R26 separated boss and minion HP growth, softened late waves, moved the fifth offer, removed the reverse Pierce bonus, added a shared release claim and addressed audio teardown. Existing pins for the superseded values changed with the rules. Earlier encounters, save format and teaching projects stay in scope for regression.
- R27 added split targeting and tuned late boss pressure. R28 limited chain triggers and widened the alternatives to lightning. R29 compensated Blaze after the third kill when simply spacing waves farther apart failed to give fire a fourth kill in the replay sample.
- R30 corrects the XP bar's accessible unit and corresponding exact text checks (test_cards, test_bosses). It covers presentation, keyboard visibility, the card comparison layout, Blessing feedback and clean first import. Acceptance uses real viewport captures, checked text geometry and the existing menu, input, save and combat contracts. No new combat values.
- Machine evaluation cannot establish readability in motion, audio quality, human enjoyment or a personal design verdict. See TEST-REPORT.md.

---

# CHANGE-BRIEF — Assignment 10: Final Project, From Brief to Export

**Author:** Rui Sun
**Course:** CSYE 7270, Fall 2026
**Project:** Mimic Keep (`walker-mimic-keep-rui-sun`)
**Engine:** Godot 4.7.2 (`4.7.2.stable.official.ed1daf0bf`), Forward+, Windows 11
**Date:** 2026-12-16 (original). Revisions are added under "Revisions" with their dates; nothing above
that heading is rewritten after the first agent run.

Earlier briefs stay at their tags (`git show a9:CHANGE-BRIEF.md`, `a7`, `a6`, `a5`). The Assignment 8
pitch is `pitch/PROJECT-BRIEF.md` at tag `a8`.

**How this brief was written.** Rui made every design decision in a Chinese questionnaire,
`prompts/a10/brief-questions-zh.md` (committed with this brief; round 2 at its end records four answers
Rui gave by clicking options in the chat). Claude translated those decisions into English, drafted the
technical sections (test contract, save-rule wording, export, risks, run order) from Rui's choices, and
proposed the starting numbers marked *suggested* in the questionnaire, which Rui accepted or changed.
Rui's own predictions are §10.1–10.5, translated without additions. Items Rui chose to decide after
seeing the first playable build are listed in §13 as **TBD**; they will be settled in dated revisions.
Claude's additions that Rui did not write are labelled *(Claude)*.

---

## 1. What this assignment adds, and the comment it answers

The instructor's comment on the Assignment 8 pitch (from Canvas, pasted by Rui on 2026-12-16):

> A simple game is fine, but one elemental combo is not enough to show the depth needed for full marks.
> Keep the controls and scope simple. Show at least two situations where different choices work: in one,
> freezing a fast enemy buys time to stop it; in another, targeting a different enemy first protects the
> wall better than repeating ice then fire. Give both encounters to a new player and see whether they
> change tactics and can explain why.

Mimic Keep today has one element (fire), one enemy (the straw scarecrow), one 90 s wave, no menu, no
save and no sound. Assignment 10 adds, in this order of importance:

1. **Depth with simple controls:** three arrow elements switched with one key, four enemy types that
   answer to them differently, and two designed **encounters** that each reward a different choice.
2. **The finishing layers the assignment requires:** a save file under the rules in §7, a keyboard-only
   front door (§2.7), a Windows export (§8), a clean-clone reproduction, and the A9 steering technique
   audited where it now meets new systems (§3).
3. **Content and presentation:** two teaching levels, an endless mode with level-up cards, a designed
   HUD, a chosen font, and generated sound.

## 2. The game

### 2.1 Controls

| Key | Action |
|---|---|
| A / D, ← / → | move the archer along the wall (unchanged) |
| **Space** | **cycle the arrow element: fire → lightning → ice → fire** (new action `element_next`) |
| Esc / P | pause (unchanged) |
| R / Enter | restart after a run ends (unchanged) |
| F3 | steering debug view (A9, unchanged) |

- The run starts on **fire**, so a run in which Space is never pressed plays exactly as today.
- The archer still aims automatically at the **nearest** enemy inside its 120° cone
  (`godot/game/archer.gd:63`). The player chooses a target by moving; no targeting key is added.
- An arrow takes **the element selected at the moment it is released**, including a switch made during
  the 0.3 s draw (Rui, A2).
- In menus and on the card screen, Space and Enter confirm (Godot's built-in `ui_accept`). A Space press
  that confirms a menu or card must never also switch the element (Rui's prediction §10.5 #1).

### 2.2 Damage model

Every arrow deals **physical damage 10** (unchanged), the same for all three elements, plus the effect
of its element on the enemy it hits (§2.4). Fire's effect is the existing Burning: 4 damage per second
for 4 s, refreshed by a re-hit (`Tuning.BURN_DPS`, `BURN_DURATION`).

### 2.3 Status effects

| Effect | Rule | Source |
|---|---|---|
| Burning | 4 dps for 4 s, refreshed on re-hit (existing) | GDD 6.3 |
| **Chilled** | an ice hit sets speed to **50 %** for **3 s**; a re-hit refreshes the time; no stacking. Applies to the scarecrow, the wooden-shield scarecrow and iron | Rui, A4 |
| **Frozen** | an ice hit on the **water slime** stops it (speed 0) for **3 s**; damage while frozen is normal; after it thaws the slime is **immune to freezing for 2 s** | Rui, A5 |
| **Fire on chilled** | a fire arrow hitting a chilled enemy deals its 10 physical **plus 25 reaction damage**, and that arrow does **not** apply Burning | Rui, A7 + round 2 |
| **Conduction** | a lightning hit on **iron** adds **20**, on the **water slime** adds **10**; no other enemy conducts; no chaining (a card may add chaining later, §2.6) | Rui, A6 |

Four edge rules (§13 O1–O4, Claude's proposals, accepted by Rui on 2026-12-16):
- **O1.** The fire-on-chilled reaction **ends the chill**: the reaction uses the ice up, so one ice
  arrow buys at most one +25.
- **O2.** Reaction damage is treated like physical damage: a standing wooden shield **blocks it** (0),
  and iron's armour **reduces it** by the same factor as physical (10 → 2, so 25 → 5). Ice then fire
  on iron is therefore 2 + 2 + 5 = 9 per pair of arrows, against lightning's 22 per arrow, so
  lightning stays iron's answer. Because a fire-on-chilled arrow applies no Burning, it also does not
  ignite a shield: the first fire arrow on a chilled wooden-shield scarecrow is wasted (it deals 0,
  ends the chill and lights nothing). With ice also putting a burning shield out (§2.4), repeating
  ice then fire on a shield is the trap behind the instructor's comment.
- **O3.** A frozen slime is **not** chilled; fire on it is 10 physical and nothing else (Rui: fire on
  the slime never ignites).
- **O4.** During the slime's 2 s freeze immunity an ice hit **chills** it (50 % for 3 s) instead.

### 2.4 Enemies

| Enemy | HP | Speed | Gate damage | Fire | Ice | Lightning | Physical per arrow |
|---|---|---|---|---|---|---|---|
| Scarecrow (existing) | 40 | 45 px/s | 5 /s | ignites (Burning) | chills | no element effect | 10 |
| **Wooden-shield scarecrow** | 40 (body) | 40 px/s; 45 once the shield falls | 5 /s *(Claude: assumed, TBD)* | ignites the **shield** | chills, and **puts out a burning shield** | no element effect | **0 while the shield stands** |
| **Iron** | 120 | **20 px/s** | 10 /s | never ignites | chills | conduction +20 | **2** |
| **Water slime** | 50 | **130 px/s** | 8 /s | never ignites (physical only) | **freezes** | conduction +10 | 10 |

The scarecrow keeps today's numbers (Rui, B4); it is the baseline for every earlier test.

**Wooden shield (Rui, B1, all suggested values kept):**
- A fire hit sets the shield burning. A burning shield **never goes out by itself**; it is destroyed
  after **5 s** of accumulated burning.
- An ice hit on a burning shield puts the fire out. The burning already done is **kept**; the next fire
  hit continues from the time left.
- While the shield stands, arrows deal 0 physical damage, and the body cannot burn.
- When the shield falls, the enemy becomes an ordinary scarecrow: 40 HP, 45 px/s, can be ignited.

**Iron (Rui, B2):** speed 20 (changed from the suggested 30). Rui expects to lower the damage numbers
overall after playing the first build (§13 T3). Its look (iron-shielded scarecrow or all-iron small
mob) is TBD (§13 T4).

**Water slime (Rui, B3):** appears in packs of three. Rui asked whether, after three ice arrows freeze
three slimes, there is still time to kill them. Claude's hand estimate (unsimulated; the encounter
simulation in §5 replaces it):
- Slimes spawn at y −40 and stop at y 530: 570 px, about **4.4 s** at 130 px/s.
- Arrows leave every 0.6 s at 900 px/s; the first hit lands about 1 s after spawning.
- Ice → freeze one slime per arrow: the three are frozen by about 2.2 s. The moving ones pass the frozen
  one and become the nearest target, so nearest-target aiming spreads the freezes by itself.
- Switching to lightning (10 + 10 per arrow), each frozen slime (40 HP left) needs 2 arrows, 6 arrows =
  3.6 s. The first-frozen slime thaws at about 4 s, higher on screen, and is killed at about 5.8 s, before
  it can reach the wall (about 7.4 s).
- Lightning only (no freezing): 9 arrows, the last at about 6.4 s; about two slimes reach the wall first.
- Fire only: 15 arrows; most reach the wall.
- So the pack rule should hold, if the scarecrows around them do not take too many arrows. §5 tests it.

### 2.5 Modes and structure

The title screen offers: **Level 1**, **Level 2**, **Encounter 1**, **Encounter 2**, **Endless**,
**Settings** (volume), **Quit** (Rui, D1 + round 2).

| Mode | Length / end | Enemies | Cards | Purpose |
|---|---|---|---|---|
| Level 1, Level 2 | survive 90 s | TBD (§13 T6) | TBD | teaching levels that introduce the mechanics (Rui, D3) |
| Encounter 1 "the fast enemy" | survive 90 s | scarecrows throughout; a pack of 3 slimes at 10, 30, 50 and 70 s | no | freezing a fast enemy buys time to stop it |
| Encounter 2 "who first" | survive 90 s | 2 wooden shields + 1 iron at the start, the same group every 25 s, one slime pack in the middle | no | igniting the shields once and turning to the iron beats repeating ice then fire |
| Endless | until the gate falls | all four types, ramping | yes | the main game; best time saved (Rui, D2, D3) |

- Before every mode, an **enemy card** shows each enemy it contains: its icon and one line of facts
  (for example "Iron: fire and plain arrows barely hurt it"). It gives facts, never tactics, so the
  playtest (§9) can see whether a player finds the tactic (Rui, D7 + round 2).
- The two encounters' spawn tables use fixed seeds so a run can be repeated.
- *(Claude)* `main.gd` gains a mode, set by the menu. Its default is **today's prototype wave**, so every
  earlier test that instances `game/main.tscn` without setting a mode sees today's behaviour (§11).

### 2.6 Level-up cards (Rui, C1–C5)

- Cards come from **kills**; the thresholds are TBD after the first build (§13 T1).
- **Three cards, choose one;** the game pauses; A/D or ←/→ move the focus; Enter or Space confirms.
- **Each card can be taken once.** Taking some cards unlocks a stronger second-tier card in later draws.
- The card pool is TBD; Rui will design it after playing the first build (§13 T2). Every card has a
  drawn icon (the instructor criticised cards with no design in another student's pitch).
- **No cards in the two encounters** (they test tactical choice). Whether the teaching levels have
  cards is TBD (§13 T6). Endless has cards.

### 2.7 Front door, HUD, font, sound

- **Menus:** title (§2.5), pause (Resume, Restart, Settings, Quit to title), end of run (Retry, Title),
  settings (master volume). Keyboard only: ↑/↓ (and ←/→ on the card row) move, Enter/Space confirm,
  Esc goes back. Each screen grabs focus in code when it opens, for example
  `$StartButton.grab_focus.call_deferred()`. Every control is a `Button` or `Label` with an
  `accessibility_name`; no menu text is drawn with `draw_string`.
- **HUD (Rui, E2):** a drawn gate health bar; a progress ring or clock for the time left (the instructor
  asked whether "1/12" can be read as "1/12 of 3 minutes"); kills and kills until the next card.
- **Element disk (Rui, A3):** not three icons in a row. The three element icons sit at the corners of a
  triangle on a round disk; the current element is at the top, and the disk rotates when Space is
  pressed. Arrow and bow-string tint follow the element (fire orange, lightning yellow, ice blue).
- **Font (Rui, E1):** a free OFL cartoon font, Fredoka or Baloo 2; the choice and Rui's reason go into
  SOURCES and README (§13 T5).
- **Sound (Rui, E3):** a background music loop and effects (shot, the three element hits, burning,
  freezing, conduction, gate hit, win, lose, menu move, menu confirm), generated with the Assignment 2
  MusicGen pipeline on F:. Claude cannot hear audio; Rui picks every sound by ear.

### 2.8 Earlier layers that are not in this repository (Rui, E4)

Assignment 3's Blender assets were built in `walker-lamplight-rui-sun`, before the game changed to
Mimic Keep at Assignment 5, and Assignment 4 was a Word GDD with no Godot scene. The README will say
so: the 3D layer in this game is Assignment 5's shield room (`godot/showcase/shield_room.tscn`, a mesh
generated by `godot/tools/make_shield_mesh.gd`), and no 3D collision interaction was built.

## 3. The game-AI element: A9 steering in the finished game

**Where it works (Rui, J1):** every scarecrow-type enemy in all four levels and in Endless, as in A9:
seek straight down plus hybrid separation, decided for everyone, then moved (`crowd_steering.gd`,
`steering.gd`). It does nothing on the title screen and while paused.

**What changes when other systems are live around it** (Claude listed these; Rui: "start with these
and look again while building", J2):

1. The speed cap is one constant, `Tuning.SCARECROW_SPEED` (45). Each enemy type now has its own speed
   (20 to 130 px/s), and chilling and freezing change it for a time.
2. `STEER_BRAKE_ZONE` is derived from 45 px/s and `STEER_MAX_FORCE` (`tuning.gd`, A9 Revision 1). A
   130 px/s slime breaks that assumption: its stopping distance is about eight times longer.
3. A frozen slime has speed 0. Separation from its neighbours may push it anyway.
4. Iron may be larger than the 56 px sprite that `STEER_RADIUS` was chosen for.

**Planned design (Claude, for Rui's approval):** each enemy carries its own max speed and radius; a
status multiplies the max speed (chilled 0.5, frozen 0); a frozen enemy is not moved by steering but
still counts as a neighbour for others; the brake zone is computed from each enemy's own max speed.
A lone scarecrow, unchilled, must still walk exactly as in A9 (the A9 pins stay green).

## 4. Test contract (Rui, J3: "as suggested")

- Tests read only observable state: each enemy's `position`, `velocity`, **type**, and read-only status
  properties (burning, chilled, frozen, freeze-immune, shield standing, shield burn time left, HP);
  `main`'s gate HP, state, kills, elapsed time and mode; the archer's current element. They never read
  private variables (names beginning with `_`).
- The player moves only as a printed fixture (scripted key presses or a fixed archer x, stated in the
  test's output), never as a hidden helper.
- Frame-counted tests run at 30, 60 and 144 fps through `./scripts/run-test.sh`. A run is clean only if
  every test exits 0 and its log has no `SCRIPT ERROR`, `SHADER ERROR` or `Failed loading resource`;
  every other `ERROR:` line is listed and explained.
- No test may depend on the frame on which something first happens unless the brief names that frame.

**New tests planned:** the **damage table** (3 elements × 4 enemies, every cell pinned, including the
shield before and after it falls); status timing (chill 3 s, freeze 3 s + 2 s immunity, shield 5 s,
extinguish keeps progress, fire on chilled = 35 and no burn); element switching (release-time element,
no switch on a menu or card confirm); the encounter strategy comparison (§5); save rules (§7); menus by
keyboard (§2.7); the steering changes (§3); plus one audit of my own (§6).

## 5. The two encounters as testable claims (Rui, D4–D6)

A fixed-seed **bot** plays each encounter twice, once with each policy, in the same seed. The bot's
movement and element choices are printed fixtures.

| Encounter | Right policy | Wrong policy |
|---|---|---|
| 1, fast enemy | when a slime pack is on screen: ice until each slime is frozen, then lightning; otherwise fire | fire only |
| 2, who first | fire each wooden shield once, then go to the iron with lightning; ice only on slimes | stay on the nearest wooden shield and alternate ice, fire, ice, fire |

**Pass (Rui, D6 "a"):** over the agreed seeds, the right policy's gate HP loss is **at most half** the
wrong policy's, and the wrong policy loses **at least 30 HP**. If a claim fails, the numbers change in a
dated revision with the failing log kept; the claim is not weakened to pass.

## 6. My audit

Rui's predicted gap (§10.1): the single speed cap. The audit, written outside the build agent's runs in
the style of Module 14's `audit/` scripts, measures rather than checks for errors:

- for each enemy type, at its own speed and when chilled or frozen: the largest speed actually reached
  versus its cap, the closest distance to the screen edge (does the A9 hard clamp ever fire?), and the
  closest distance between two enemies;
- a frozen slime inside a pack: how far it moves during its 3 s freeze (expected 0);
- a restart and a return to the title in the middle of a pack: spawn counters and statuses reset.

## 7. Save rules (Rui, F1–F4: all as suggested, plus volume)

- **Path:** `user://save.json` (on Windows `%APPDATA%\Godot\app_userdata\Mimic Keep\save.json`).
  **Format:** JSON. **Version field:** `"version": 1`, read **before any other field**.
- **Contents:** per level and encounter, cleared (bool) and best gate HP left (0–100); Endless best
  survival time (seconds, finite, ≥ 0); settings: master volume (0–1).
- **Validation:** the whole file is parsed and every field checked for type and range **before any live
  state changes**. One bad field means the file is treated as corrupt.

| Case | Behaviour |
|---|---|
| Missing | defaults, no warning; created on the first save |
| Corrupt (not JSON, missing field, wrong type, out of range) | warn once; defaults; the bad file is renamed `save.json.bad` and kept; saving works afterwards |
| Newer version | warn once; defaults; **saving is disabled for the whole session**; the file is never overwritten |
| Unwritable | warn once; the game keeps going; results stay in memory |
| When saved | at the end of a run, only when there is a new record; and when the volume changes in Settings |
| How written | write `save.json.tmp`, then rename it over `save.json` |

In every case the game stays playable.

**Test isolation:** the save path is injectable. A test-mode session saves nothing unless the test sets
a path. One test asserts the real save folder is unchanged. As a backstop for older suites, every test
run points `APPDATA` at `../scratch-home`; this is verified on Windows 11 before relying on it, and how it
was verified is recorded in TEST-REPORT.

## 8. Export target and renderer (Rui, G1–G3)

- **Target: Windows Desktop. Renderer: Forward+**, the renderer the game was built on, so **no renderer
  change**.
- Features a renderer change would put at risk: none applies. *(Claude, checked 2026-12-16)* The
  project uses no decals, no compute shaders, no particle trails and no particle SDF collision; its
  shaders are `canvas_item` and the A5 spatial materials, which Forward+ draws as it does in the editor.
- **Preset:** one preset, "Windows Desktop", excluding `tests/`, `tools/` and `previews/`, keeping
  `showcase/`. `godot/export_presets.cfg` is committed; `.godot/export_credentials.cfg` never is.
- **Templates:** Rui will install the 4.7.2 templates (about 1.3 GB) from Editor → Manage Export
  Templates. **Expected claim: export-ready**, with evidence: the inspected `--export-pack` listing, the
  `--export-release` output, the exported build launched and played, and its SHA-256. If the release
  export fails, the claim is source-ready and the error is the evidence.

## 9. New-player test (Rui, I1–I2)

A person who has not played Mimic Keep (the A9 tryout classmate qualifies; the record will say they saw
the steering teaching package). No explanation is given beyond the enemy cards. They play Encounter 1
up to three times, then Encounter 2 up to three times; after each attempt the gate loss and the tactic
used are written down. Afterwards they are asked "Did you change how you played?" and "Why?", and their
words are recorded as said, quoted anonymously with consent. Rui's prediction of what they will do is
§13 T7, written before the playtest.

## 10. Predictions (Rui's, translated)

1. **A gap the A9 tests do not cover:** the speed cap is the single `SCARECROW_SPEED`; it has to become
   each enemy's own speed, and chilling and freezing change speed for a time.
2. **Where the existing tests' saves will go once persistence exists:** Godot on Windows writes
   `user://` to `%APPDATA%\Godot\app_userdata\<project name>\`, not under HOME. In Module 15, two old
   tests wrote to the player's real save and left a "best" of 0.0667 s.
3. **Files a fresh clone's import creates that are not committed:** the import caches `godot/.godot/`
   and `teach/*/.godot/`, and `.uid` files for new scripts. `.godot/` is ignored; `.uid` files are not
   ignored and must be committed.
4. **Without templates:** `--export-pack` still writes the pack; `--export-release` fails, because it
   needs templates for the exact engine version, here the `4.7.2.stable` folder.
5. **Predicted failures and how I will check them:**
   1. Space on the card screen may also switch the element. Open the card screen, press Space
      repeatedly, and check that only a card is chosen and the current element has not changed.
   2. After ice puts out a wooden shield, the fire effect may keep playing. Ignite a shield, put it out
      with ice, and check that the flame effect, the burning state and the burn progress all stop
      together.
   3. After pausing or returning to the title, chill and freeze timers may keep running or survive.
      Apply a status, pause and wait, then resume or restart, and check that the timers froze during the
      pause and are cleared after a return to the title.

*(Claude) Further failure cases the build runs will check:* earlier logs change because of the new
input action or the new mode default (A9 saw a log differ only by a printed instance id after adding an
input action); nearest-target aiming keeps firing at a frozen slime while another slime runs; a fixed
encounter seed does not give the same result twice.

## 11. What must not change

- Every earlier suite (A5–A9 game tests, A9 `teach/` checks) passes with identical counts; any log
  difference is explained before it is accepted.
- `game/main.tscn` with no mode set plays today's prototype wave; fire is the starting element; the
  scarecrow's numbers are unchanged.
- Agents never edit `godot/shaders/` (Rui's hand-written shaders).
- `teach/starter` and `teach/solution` are not touched.

## 12. Run order (Tool Orchestration)

Each agent run starts from CLAUDE.md and HANDOFF.md, reruns every listed test, and ends by writing
HANDOFF.md (files changed, exact commands, real results, what the next run may rely on, what is
unverified). Between runs: read the result event and the diff, import once, rerun every test through
`./scripts/run-test.sh`, then commit.

1. Elements: damage model, Space switch, status effects (chill, fire on chilled), damage-table test for
   the scarecrow row.
2. Enemies: wooden shield, iron, slime, per-enemy steering speed and radius; full damage table.
3. Audit (§6), outside the agent's runs.
4. Modes: the two encounters, Endless, the bot strategy comparison (§5).
5. Save (§7).
6. Front door and card screen (§2.7, §2.6 flow).
7. Card pool and teaching levels, once Rui has designed them (§13).
8. Export preset (§8).

HUD, font and sound are worked in alongside 4–7. Content runs come before the save and menu runs, unlike
the assignment's suggested order, because Rui needs to play the new enemies before setting the numbers
§13 waits on.

## 13. Open questions and items decided later

**Rule questions O1–O4:** decided before this brief was committed (Rui accepted Claude's proposals
on 2026-12-16); the rules are in §2.3.

**Decided after the first playable build (Rui):**
- T1. Card kill thresholds.
- T2. The card pool and its second-tier cards.
- T3. Lower damage numbers overall, especially iron.
- T4. Iron's look.
- T5. Fredoka or Baloo 2, and Rui's reason.
- T6. What Level 1 and Level 2 teach, their enemies, and whether they have cards. *(Claude's proposal:
  Level 1 = scarecrows and wooden shields, teaching fire, ice putting fire out, and fire on chilled;
  Level 2 = iron and slimes, teaching lightning and freezing.)*
- T7. Rui's prediction of the new player's tactics, written before the playtest.

## 14. Pitch ledger, predicted (Rui, H: "as suggested for now", updated by D2 and G2)

The "will exist" list from `pitch/PROJECT-BRIEF.md` (tag `a8`), word for word: "Ice and lightning; the
two reactions; two more enemy types with resistances; level-up cards; title and end screens; endless
mode; the pinned damage-table test; the extended balance simulation; a tuning log; a Windows export
that a stranger can download and run."

| A8 promise | Prediction |
|---|---|
| Ice and lightning | delivered |
| the two reactions (fire on chilled; ice plus lightning stun) | changed: fire on chilled kept (+25); stun dropped; added the shield's fire and ice, conduction on iron and slime, and freezing the slime |
| two more enemy types with resistances | changed: three (wooden shield, iron, water slime) |
| level-up cards | delivered (Endless) |
| title and end screens | delivered, with a pause screen and settings |
| endless mode | delivered (Rui, D2) |
| the pinned damage-table test | delivered (3 elements × 4 enemies) |
| the extended balance simulation | delivered as the encounter strategy comparison (§5) |
| a tuning log | delivered (TUNING.md, A10 section) |
| a Windows export that a stranger can download and run | delivered if the release export works (§8); otherwise changed to source-ready |

The pitch's "Out (deliberately)" list said "no save system"; Assignment 10 requires one, so the save
file of §7 is a change, recorded in FRICTIONAL.md.

---

## Revisions

### Revision 1 — 2026-12-16, after the run-1 plan (Rui's answers to the plan's Q1–Q4)

The run-1 planning session (`sessions/a10/session-1-plan.md`) asked four questions the brief did not
settle. Rui's answers change §2.3 as follows; the text above is kept as written.

1. **Fire on chilled is +15, not +25** (Rui). With +25, ice then fire dealt 10 + 35 = 45 and killed a
   fresh 40 HP scarecrow in two arrows every time; with +15 the pair deals 35 and a third arrow is
   needed. On iron the reaction is reduced like physical damage (O2): 15 × 0.2 = 3, so ice then fire
   on iron is 2 + 2 + 3 = 7 per pair against lightning's 22 per arrow.
2. **Ice puts out a burning straw scarecrow too** (Rui), the same rule as for the wooden shield: an ice
   hit on a burning enemy ends Burning, then chills it. Burning and Chilled therefore never exist on
   one enemy at the same time, so the plan's Q3 (fire on a chilled enemy that is already burning) cannot
   happen.
3. **Chill slows through the A9 force limit** (Rui): the status halves the enemy's maximum speed, and
   steering brings the speed down at the existing limit of 2 px/s per tick, about 0.2 s from 45 to 22.5
   (and back up when the chill ends). The A9 rule that velocity changes by at most 2 px/s per tick stays
   true for every enemy, with no exception for status changes.
4. Frame-counted tests run at 30, 60 and 144 fps (§4), as the plan proposed.

### Revision 2 — 2026-12-17, after Rui played run 1 and read the run-2 plan

Rui played the run-1 build and wrote: "能看出来冰灭火，减速也能看清，但是冰和电的命中效果还没有，
冰冻过后也需要有状态显示" (ice putting fire out and the slowdown are easy to see; ice and lightning have
no hit effect yet; after a freeze there needs to be a status display). Run 2 therefore adds an ice hit
effect, a lightning hit effect and a drawn status display (chilled, frozen, freeze immunity, the
shield's burn progress), as presentation only. The run-2 planning session
(`sessions/a10/session-2-plan.md`) asked ten questions; Rui's answers change §2.3, §3 and Revision 1.3:

1. **Freezing stops a slime at once** (Rui, plan Q1). On the tick an ice hit freezes it, its velocity
   becomes 0. This is the **only** exception to Revision 1.3's force limit; ramping down would slide a
   130 px/s slime about 70 px over about 1.1 s. After it thaws it speeds up again through the force limit
   (about 1.1 s from 0 to 130).
2. **Ice on a frozen slime does not refresh the freeze** (Rui, Q2): the arrow deals its 10 physical and
   the freeze keeps its remaining time. Refreshing would let one ice arrow every 0.6 s keep a slime
   frozen for ever and make the 2 s immunity pointless.
3. **A frozen slime deals no gate damage while frozen** (Rui, Q5). A chilled enemy at the wall still
   deals its normal gate damage.
4. **Fire hits on iron and the slime raise no straw chips** (Rui, Q7): the Assignment 6 straw burst
   stays on the straw scarecrow and the wooden-shield scarecrow; on iron and the slime a fire hit shows
   only the flash. The Assignment 6 tests, which use straw scarecrows, keep their counts.
5. Accepted as the plan proposed (Rui: "as recommended"): fire on a slime chilled during its immunity
   is +15 and ends the chill (Q3); a frozen slime pushes its neighbours only sideways, like an enemy
   standing at the wall (Q4); when the shield falls the body is not burning, fire on an already burning
   shield changes nothing, and `is_burning()` is the body's Burning only (Q6); the enemy's type is read
   through `enemy_type()` (Q8); the build run may run the import once (Q9).
6. **Correction to the plan (Claude):** at 120 px/s², a chill takes a slime from 130 to 65 px/s in
   65 / 120 = **0.54 s**, not the 1.1 s the plan wrote (1.1 s is the full 130 → 0 or 0 → 130).

### Revision 3 — 2026-12-17, after the §6 audit (`evidence/a10-audit/AUDIT.md`)

1. **Aiming stays nearest-target** (Rui, audit F1). The audit measured that with ice held, 6.3 % of
   shots went to an already frozen slime while another slime ran in the cone; §2.4's hand estimate,
   that nearest-target aiming spreads the freezes by itself, is only partly true. Rui keeps the rule:
   moving to aim at the runner is part of Encounter 1's right policy, and the §5 bot comparison
   includes the archer's movement in it.
2. **Slime overlap is a known limitation** (Rui, audit F2): a 130 px/s slime can pass through a slower
   enemy on screen for up to about 1 s. Left until the looks are redone.
3. Rui's remark after playing run 2 ("能分辨出来，但特效太粗糙了，以后再改，数值也有点问题") is recorded
   in `prompts/a10/rui-playtest-notes.md`; effects polish and the numbers (§13 T3) wait for run 4.

### Revision 4 — 2026-12-17, after the run-4 plan (`sessions/a10/session-4-plan.md`)

Rui's answers to the plan's questions; the plan's other proposals are accepted as written.

1. **Encounter 1:** a scarecrow every 3.0 s from 1 s (30 in all), no scarecrow packs, plus the slime
   packs at 10, 30, 50 and 70 s (Rui, Q1). Seed 1.
2. **Encounter 2:** the group (shield, iron, shield) at 1, 26, 51 and 76 s in a **fixed formation**:
   iron at a random x in [460, 820], the shields 400 px either side (Rui, Q3), so standing under the
   iron always makes it the nearest target. One slime pack at 45 s. No plain scarecrows. Seed 2.
3. **Pass rule of §5 holds on every seed** (Rui, Q7): on each of seeds 1–5, the right policy's gate HP
   loss is at most half the wrong policy's, and the wrong policy loses at least 30 HP. A fallen gate
   counts as a loss of 100. This is stricter than the plan's total over the seeds.
4. **Endless ramp, Claude's proposal for now** (Rui, Q8): interval max(0.6, 3.0 − t/90) s; shields
   from 20 s, iron from 45 s, slime packs from 70 s; weights straw 4, shield 2, iron 1, slime 1. Tuned
   with §13 T3 after Rui plays it.
5. Claude's answers on the rest, as the plan proposed: "at the start" is 1 s and "the middle" 45 s
   (Q2); the wrong Encounter 2 policy alternates by status (chilled → fire, otherwise ice), reading
   only §4 state (Q5); in the right Encounter 2 policy, slimes come before the iron because they are
   fast (Q6); the bot may read `archer.position.x` and call `archer.nearest_target()` so that it does
   not copy the cone rule (Q9); if the bot suite is slow, `run-all.sh` runs it at 60 and 30/144 run
   once as evidence (Q10).
6. **An extra information-only baseline (Claude):** besides the plan's 2 × 2 grid, the bot also plays
   each encounter as a "naive" player would start: chase the nearest enemy, fire only. Printed, not
   judged; it is the comparison the new-player test (§9) cares about.

### Revision 5 — 2026-12-17, after Rui played the three modes (an inspect-and-revise cycle)

Rui played Encounter 1, Encounter 2 and Endless at `1d0d664` and wrote: "关卡一太难了，小稻草人出的太多了，
很难再处理冰史莱姆的同时处理那么多小稻草人，我无法通关，第二关的难度正常，无尽模式我大概能活60秒，考虑到可以选择加成这个强度可以接受"
(Encounter 1 is too hard: too many scarecrows to handle while dealing with the slimes, and Rui could not
clear it; Encounter 2's difficulty is fine; Rui survives about 60 s in Endless, which is acceptable
given the cards to come).

The bot had passed Encounter 1 with a loss of 0–29 HP: a scripted bot switches elements and moves with
no reaction time, so it could not show that a person cannot do both jobs at once. Claude reran the
bot comparison with the scarecrow every 4, 5, 6 and 8 s (logs in `evidence/a10-e1-retune/`): the right
policy lost 0 HP on every seed at each spacing, and fire only lost the gate on every seed (35–55 s),
because the slime packs alone decide the result. Fewer scarecrows therefore keep the instructor's
situation intact.

1. **Encounter 1: a scarecrow every 6 s** from 1 s (15 in all, half as many), Rui's choice. The slime
   packs, the seed and the pass rule are unchanged. Encounter 2 and Endless are unchanged.
2. Changed by Claude directly, not by an agent run: one constant in `tuning.gd`, and `test_modes.gd`'s
   expected Encounter 1 table, which spelled out Revision 4.1's 30 scarecrows (the first run after the
   change failed 2 checks, 42 spawns expected and 27 got; the test now builds 15 scarecrows from
   Revision 5 and the replay check expects 12 spawns in the first 31 s, not 17). The rule being checked
   did not change, only the table it is checked against. Full check set rerun: 65 rows, all as
   expected; with the bot's right policy Encounter 1 now loses 0 HP on every seed, and fire only still
   loses the gate on every seed.

### Revision 6 — 2026-12-17, save-rule details before any save code (after the run-5 plan)

Written before implementation, as §7 requires. The run-5 planning session
(`sessions/a10/session-5-plan.md`) asked ten questions §7 did not settle. Rui had accepted §7 "as
suggested"; Claude answers these details the same way, with the plan's recommendation unless noted.

1. Best gate HP is stored as the exact float.
2. A version-1 file with an unknown extra key is corrupt (every field is checked; a new field means a
   new version).
3. Contradictory fields (for example `cleared: false` with a best gate HP above 0) make the file corrupt.
4. An existing `save.json.bad` is replaced; only the latest bad file is kept.
5. If renaming a corrupt file to `save.json.bad` fails, saving is disabled for the session, so a file
   that was never read is never overwritten.
6. A file that exists but cannot be read (locked, no permission) is treated like a newer file: warn
   once, defaults, saving disabled for the session.
7. A leftover `save.json.tmp` is not recovered; it is overwritten by the next save. Documented as a
   limitation: a crash between removing `save.json` and the rename (if the rename cannot overwrite on
   Windows) loses the last save.
8. The warning shows on the HUD for 10 s (until run 6 gives it a place on the title screen) and as one
   `push_warning` line in the log.
9. **"One test asserts the real save folder is unchanged"** (Claude, beyond the plan's answer): every
   Godot run now gets a scratch user:// through `scripts/scratch-env.sh`, which also exports
   `REAL_APPDATA`. `test_save_game` reads the real folder (read-only: list, sizes, SHA-256) at its start
   and end and asserts nothing changed; outside Godot, Claude compares a full snapshot before the build
   session and after the gate's full `run-all`.
10. The play previews are not test sessions, so they save to the real `user://save.json` when Rui plays
    them.
11. **Run order (Claude):** before this revision, `scripts/run-all.sh` already exports the scratch
    APPDATA, and the build session may start Godot only through `run-all.sh`, `run-one.sh` and
    `import.sh`, never `run-test.sh` or `godot` directly, so the session itself cannot touch the real
    folder.

### Revision 7 — 2026-12-17, after the run-6 plan (`sessions/a10/session-6-plan.md`)

1. **Menus only when the game is launched from the title** (Rui, plan Q1). The new main scene is the
   title (`front/app.tscn`); the pause menu, end-of-run buttons and card screen exist only in a run the
   title started. `game/main.tscn` on its own and the play previews behave exactly as before, so no
   earlier test changes.
2. **Enemy fact card lines** (Rui chose the plan's drafts plus the element facts; facts, not tactics):
   - Scarecrow: "Straw. Catches fire."
   - Wooden-shield scarecrow: "Its shield stops arrows until the shield burns away."
   - Iron: "Fire and plain arrows barely hurt it. Lightning runs through it."
   - Water slime: "Very fast, comes in threes, does not burn. Lightning runs through it; ice freezes it."
3. Accepted as the plan proposed (Claude): input on a newly opened card screen is ignored for 0.5 s so a
   Space meant for the game cannot pick a card (Q2); Esc does nothing on the title and the end screen
   (Q4); the stand-in card threshold is every 10 kills and the stand-in pool is Mend (gate +20),
   Breather (next spawn 5 s later), Thick gate (25 % less gate damage) and Mend II (gate +40, after
   Mend), all labelled stand-ins until Rui designs T1/T2 (Q5); the volume is saved on every slider step
   that changes it (Q6).

### Revision 8 — 2026-12-17, a save bug found by the run-6 tests

The run-6 build session's `test_front_door` failed one check at 30 and 60 fps: the Endless best time
in memory (1.71666666666666550) and the same value reloaded from `save.json` (1.71666666666666570)
differed by about 2e-16 s. The file text was the correct full-precision decimal
(`1.7166666666666655`); Godot 4.7.2's JSON parser reads some such texts back as the neighbouring
double. Run 5's tests used values that happen to round-trip, so they never showed it. The session
stopped and reported instead of changing the check (failing logs kept in `evidence/a10-run6/`).

1. **After every successful write, SaveStore keeps the values as the file reads them back** (Claude,
   the session's option 1). Memory and file then always agree, and the next run compares against what
   the file actually holds. Revision 6.1 ("best gate HP is stored as the exact float") now reads: the
   file holds the exact full-precision decimal of the value, and the session's value is what that text
   reads back as (at most one double step, about 2e-16, from the measured value).
2. Tests: the file text must be `JSON.stringify(value, "", false, true)` of the measured value (exact),
   memory must equal the reloaded file (exact), and a regression check pins one value that does not
   round-trip (1.7166666666666655).
3. Claude removed a `save.json` it had left in the scratch user:// folder during the run-5 gate's
   normal-launch check; `test_save_game` listed it in an INFO line.

### Revision 9 — 2026-12-17, after Rui played the run-6 build (title, menus, save)

Rui's remarks are in `prompts/a10/rui-playtest-notes.md`. The persistence HUMAN CHECK passed ("重开后记录还在":
the real save file then held Encounter 1 cleared with 99.7 and Encounter 2 cleared with 35); the
keyboard-only path was "都顺利、看得清". Rui picked **Fredoka** (§13 T5; Rui's reason still to come).

1. **Encounter 1: a scarecrow every 5 s** (18 in all). Rui: "关卡一的出怪还是有些少了，史莱姆出现前经常打完稻草人了"
   (at 6 s the scarecrows were often gone before the slimes came; at 3 s there were too many). The
   earlier sweep had already measured 5 s (`evidence/a10-e1-retune/every-5.0s.log`); after the change
   the bot comparison again holds on every seed (right 0 HP lost; fire only loses the gate at 37–55 s),
   `test_modes`' expected table now builds 18 scarecrows (13 spawns in the first 31 s), and
   `run-all.sh` gives 75 rows, all as expected (`evidence/a10-rev9/summary.txt`). Changed by Claude.
2. **New order (Rui: "先不要纠结卡了，现在我认为需要先提升一下UI质量").** Run 7 becomes a presentation run:
   - the three arrows look clearly different, not only tinted (fire, lightning, ice);
   - the element disk of §2.7 replaces the run-1 "Arrow: FIRE" label;
   - better hit effects for all three elements (the Assignment 6 straw burst and its pinned
     configuration stay as they are; anything new is added beside it);
   - Fredoka as the game's font.
   The card pool and thresholds (T1/T2; Rui so far: "越往后越难拿") and the teaching levels (T6) move to
   run 8; the export preset to run 9.

### Revision 10 — 2026-12-17, run-7 presentation decisions (after `sessions/a10/session-7-plan.md`)

Claude's answers to the run-7 plan's questions, all on looks; Rui judges the result from the captures
and in play and can change any of them.

1. The run-1 `HUD/Element` label is replaced by the element disk (top right); `test_element_input`'s
   label checks are restated to read the disk under the same rule (follows each press, shows the
   element's colour, has a readable name, now "Arrow element: Fire/Lightning/Ice").
2. A fire hit on iron or the slime shows a grey fizzle, not flames (fire never ignites them).
3. **Fire on a chilled enemy (+15) gets its own steam burst**, so the reaction, and the Encounter 2
   trap, can be seen. This needs a presentation-only signal from `scarecrow.gd` (a reaction is not
   signalled today); the damage rules do not change, and the damage-table tests keep their counts.
4. `Archer/StringTint` is the one writer of the bow string's `self_modulate`.
5. Fredoka at weight 500 for body text and 600 for the title and headings. If a fixed box overflows,
   the run may drop that text by up to 2 px and must report each change.
6. New hit effects that the Assignment 6 tests must not count go in a new `World/HitFx`; ice and
   lightning effects stay in `World/Effects`, where their tests read them.

### Revision 11 — 2026-12-18, after Rui played run 7 (`b0e1c9e`)

Rui's words are in `prompts/a10/rui-playtest-notes.md` (2026-12-18 rows). Presentation only; no rule,
number, signal or save field changes. Done in this interactive Claude Code session ("run 7b"), not a
`claude -p` run, because each change needs a look at a window capture before the next.

1. **Fire hit on straw and shields goes back to the pre-run-7 look.** No run-7 flame tongues or flash
   ring: a fire hit shows the Assignment 6 straw burst plus the existing burning tint and embers. The
   grey fizzle (fire on iron or the slime) and the steam (the +15 reaction) stay. `fire_hit.tscn` and
   `HitFx.Kind.FIRE` are removed; `test_presentation` P6 now expects 0 fire effects in `World/HitFx`
   (a changed spec, not a loosened check; the earlier expectation is in the run-7 logs).
2. **Fire arrow head and the disk's fire icon become a flame (火苗) shape**, not a teardrop: a round base,
   a tall centre tongue and two shorter side tongues, with a yellow core, flickering from a fixed
   table. One shared shape (`game/flame_shape.gd`). The fire arrow keeps a short, fainter trail (drawn
   at most 36 px; `trail_length()` and its 0-88 px range are unchanged).
3. **Ice and lightning arrows are unchanged** (Rui: "冰和电的标记都没问题").
4. **Ice hit, chill display and frozen display are redrawn** (Rui picked all three): no dark outlines,
   no big white disc; frost shards and sparkles for the hit; frost crust on the enemy and small
   snowflakes instead of the ring for chill (the crust shrinks as the chill runs out); a faceted ice
   chunk that melts down from the top for frozen; a few pale sparkles instead of the dashed ring for
   freeze immunity. `StatusView.display_state()` is unchanged, so its tests read the same values.
5. **Lightning hit becomes current jumping over the enemy** (Rui's choice "电流在敌人身上跳"): no bolt
   from above; a small flash at the hit and thin jagged arcs that jump across the body, re-shaped from
   fixed tables every few frames. A conducting hit (iron, slime) has more, brighter arcs that last
   longer and the spark ring, so it still reads as different. Scene files, `bolt` and `conducted` stay.

### Revision 12 — 2026-12-18, after Rui accepted run 7b (`eca215e`)

Rui's words are in `prompts/a10/rui-playtest-notes.md` (2026-12-18 rows): "可以，继续 Run 8", then before run
8 started: "先不要做任务八，先把盾牌燃烧的特效做一下吧，要跟普通的燃烧有区别，我希望是盾牌的部分燃烧，同时我还想改一下游戏的基础画面，
城墙和宝箱在2d平面的呈现太蠢了". Rui's answers to Claude's three questions: shield "盾面烧焦 + 边缘火苗"; wall and
gate "Blender 建模再渲染成图"; Mimi "城墙后的院子里". Presentation only; no rule, number, signal, timer or save
field changes. Done interactively in this Claude Code session (each step needed a look at a render or a
window capture). Run 8 (cards, teaching levels) and run 9 (export) move back by one step.

1. **Only the wooden shield shows its burning.** The planks char from the rim inward as the accumulated
   burning grows (`1 - shield_burn_left / SHIELD_BURN_TO_BREAK`, read, never written), with a glowing
   front and glowing cracks and small flames (the shared `FlameShape`) on the upper rim while it burns.
   After ice the char stays (the progress is kept, Revision 2.5), the glow and the flames go out, and a
   wisp of smoke rises for 1 s. The straw body is never tinted while the shield stands. The shield's
   particle set (`ShieldEmbers`, the A6 burning-embers scene) keeps its smoke at full rate and its embers
   at 35 %, so the straw-style sparks no longer carry the look. `ShieldEmbers.is_emitting()` and every
   check on it are unchanged. Drawn in `game/enemy_body.gd`; damping in `effects/shield_embers_driver.gd`.
2. **The castle wall, the gate and Mimi are modelled and rendered in Blender 5.1.2** by
   `tools/blender/build_keep_art.py` (headless, re-runnable, everything built from code; the scene is also
   saved as `blender/keep_art.blend`). Camera: orthographic, from the courtyard side, 50° down, 60 px = 1 m;
   the walkway lands on game y 578-607 under the archer (y 572), the merlon tops near y 545, the inner
   face's ground line on y 700. Freestyle draws the game's dark outline (2b2b2b). Outputs in
   `godot/assets/sprites/keep/`: the wall strip (1280 x 200, placed at y 520), two damaged-gate crops laid
   exactly over it (shown below 66 % and below 33 % gate HP), and Mimi open / blinking.
3. **Mimi sits in the courtyard right behind the gate**, only the top showing above the bottom edge
   (centre 640, 710); it blinks every 2.5-4.5 s and trembles while the gate is below 33 %. `game/keep_view.gd`
   reads `gate_hp` and writes only its own sprites; `game/background.gd` now draws the meadow only.
4. **What this does and does not settle for the course.** These are new Blender assets made for Mimic
   Keep in Assignment 10, not Assignment 3's (those stay in `walker-lamplight-rui-sun`, §2.7); the README
   will say both. No 3D collision interaction is added; the Assignment 5 shield room stays the 3D scene.

### Revision 13 — 2026-12-18, Rui's card and teaching-level answers (T1, T2, T6)

Rui's answers are in `prompts/a10/rui-playtest-notes.md` (2026-12-18). They replace the run-6 stand-ins
(Revision 7.3). The exact effects below are Claude's wording of Rui's picks (the option texts Rui chose);
the rules not named in those options (marked *Claude*) are proposals the run-8 plan must show to Rui.

1. **T1, card thresholds (Rui: "10/25/45/70/100"):** offers at 10, 25, 45, 70, 100 kills; after that each
   gap is 5 more than the last (135, 175, 220 ...). Endless only, as before.
2. **T2, the pool (Rui picked all eight options; nine cards, each taken once):**
   | Card | Effect | Tier |
   |---|---|---|
   | Blaze (烈火) | Burning lasts 6 s instead of 4 (the shield's burn-to-break time is unchanged) | 1 |
   | Frost (寒霜) | Chill and the slime's freeze last 4.5 s instead of 3 (freeze immunity stays 2 s) | 1 |
   | High Voltage (高压) | Conduction +50 % (iron 20 → 30, slime 10 → 15) | 1 |
   | Chain Lightning (连锁闪电) | A conducting lightning hit also conducts into the nearest other iron or slime within 160 px, once, for its conduction bonus only (no physical damage, no further jump) *Claude: range and once* | 2, needs High Voltage |
   | Quick Shot (快射) | 0.5 s between arrows instead of 0.6 | 1 |
   | Sharp Arrows (利箭) | Physical damage 13 instead of 10 per arrow (iron still takes 0.2 of it) | 1 |
   | Mend (修墙) | Gate +20 HP, capped at 100 | 1 |
   | Mend II (修墙 II) | Gate +40 HP, capped at 100 | 2, needs Mend |
   | Thick Gate (厚门) | The gate takes 25 % less damage | 1 |
   The run-6 stand-in "Breather" is dropped (Rui did not pick it). *Claude:* the three cards on offer are
   drawn at random from the available cards by the run's own card RNG, separate from the spawn RNG, so the
   Endless spawn sequence stays exactly as it is; a test can set the card seed. Every card keeps a drawn
   icon (`front/card_icon.gd`).
3. **T6, teaching levels (Rui: "按建议"):** Level 1 has only straw and wooden-shield scarecrows and teaches
   fire, ice putting a burn out, and the ice-then-fire reaction. Level 2 has only iron and water slimes
   and teaches lightning and the freeze. Each lasts 90 s, is easier than the two encounters, has no
   cards, and is open from the start (no unlock). Their spawn tables are the run-8 plan's proposal for Rui.
   They save a cleared flag and best gate HP in the save's existing level slots; the title enables their
   buttons and shows their records; each shows the enemy fact card for its two enemy types first.

### Revision 14 — 2026-12-18, a larger pool of cards with levels; Endless is the main mode

Rui's words (two messages during the run-8 plan session) are in `prompts/a10/rui-playtest-notes.md`. Claude
turned them into the pool below; Rui approved it as shown ("按这个做") and chose "先做卡牌，教学关有时间再做".
This replaces Revision 13 §2 (the nine-card pool). Revision 13 §1 (thresholds) stands. Revision 13 §3
(teaching levels) is **deferred**: done only if time is left before submission; otherwise the README says
it was not built. The two encounters (the instructor's two situations) are unaffected.

1. **Endless is the game's main mode** (Rui: "我认为这个游戏的主模式就应该是这个无尽模式"). Cards stay Endless-only.
2. **Cards have levels.** Taking a card you already hold raises it one level, up to its maximum. An offer
   draws three cards at random (the card RNG, separate from the spawn RNG) from the cards not yet at their
   maximum and whose requirement is met; fewer when fewer are left; none when none are left. The card shows
   its next level ("Lv 2") and what that level does.
3. **The pool (numbers are the first build's; Rui tunes them after playing):**
   | Card | Lv 1 | Lv 2 | Lv 3 |
   |---|---|---|---|
   | Pierce (穿透) | passes through 1 enemy | 2 | 3 |
   | Multishot (多重) | 2 arrows | 3 in a fan | 5 in a fan |
   | Homing (追踪) | arrows turn towards their target (one level only) | — | — |
   | Quick Shot (快射) | 0.52 s between arrows | 0.45 s | 0.38 s |
   | Sharp Arrows (利箭) | physical 12 | 14 | 16 |
   | Blaze (烈火) | burning 5 s | 6 s | 7 s |
   | Wildfire (野火) | a burning straw scarecrow sets other straw scarecrows within 50 px alight, checked every 1 s | 70 px | 90 px |
   | Frost (寒霜) | chill and freeze 3.5 s | 4 s | 4.5 s |
   | High Voltage (高压) | lightning also shocks scarecrows (+5, the "电击伤害" Rui asked for) | conduction +50 % | conduction +100 % |
   | Chain Lightning (连锁闪电) | the conduction jumps once, 120 px | twice, 160 px | three times, 200 px |
   | Storm (雷暴) | offered only after High Voltage Lv 3 and Chain Lightning Lv 3: every 6 s a discharge strikes every enemy on screen for its conduction (scarecrows: the shock) — the "满屏放电" (one level) | — | — |
   | Repairer (修理工) | a little worker on the wall repairs the gate 1 HP/s, capped at 100 | 1.5 HP/s | 2 HP/s |
   | Thick Gate (厚门) | the gate takes 15 % less damage | 25 % | 35 % |
   Mend and Mend II are dropped (Rui: replace them with a summoned helper that keeps repairing the wall).
   Chain Lightning no longer needs High Voltage (Rui: "可以做成平行的"); with High Voltage Lv 1 it may also
   jump to scarecrows. Every card has a drawn icon.
4. *Claude's working answers to the plan session's questions (Rui may overrule):* chain range is measured
   from the struck enemy's centre, inclusive, on-screen enemies only; a lethal hit still chains; the
   burning, chill and freeze displays divide by the run's current duration (identical without cards);
   the title keeps its current focus; the HUD shows "kills until the next card" in Endless (§2.7).
5. **Two reaction cards (Rui, same day, during the re-plan: add the lightning-fire and ice-fire
   reactions to the cards; "强化数值给的是有一点保守了 ... 你先做出来，玩完了再调吧").** The numbers in item 3
   stay for the first build; Rui tunes them, with the Endless late-game spawn strength, after playing.
   | Card | Lv 1 | Lv 2 | Lv 3 |
   |---|---|---|---|
   | Melt (融化, ice then fire) | the existing reaction deals +25 instead of +15 | +35 | +45 |
   | Overload (超载, lightning on fire) | a lightning hit on a burning enemy (body burning, or its shield burning) bursts: 20 to every enemy within 60 px, the struck one included; a burning body stops burning, a burning shield keeps burning | 30, 80 px | 40, 100 px |
   *Claude:* Overload exists only with the card (no card = today's rules, lightning on a burning enemy is a
   plain lightning hit). The burst is reaction damage, so it follows O2 (a standing shield blocks it,
   iron's armour scales it) and Melt's rule for the reaction applies unchanged otherwise. The pool is now
   15 cards plus Storm.
6. *Claude's answers to the re-plan's eight questions (Rui asked for a first build to play, "你先做出来，
   玩完了再调吧"; Rui may overrule any of these after playing):* Multishot Lv 1 = two parallel arrows 12 px
   apart, Lv 2 = 0° and ±8°, Lv 3 = 0°, ±8°, ±16°. Homing turns at most 270°/s; every arrow of a volley homes
   on the locked target; if that target dies first, the arrow homes on the live enemy nearest to it.
   High Voltage's shock hits straw scarecrows and shield scarecrows whose shield has fallen; a standing
   shield blocks it (O2); the shock scales with the level like conduction (5, 7.5, 10); a shocked scarecrow
   starts a chain like a conducting hit. Wildfire counts a fallen-shield scarecrow as straw and skips
   chilled scarecrows. Storm does not trigger Chain Lightning, shows a pale screen flash, and its 6 s timer
   starts when the card is taken. Each conducting hit of a piercing arrow starts its own chain. The
   Repairer stands on the wall walk at about x 700.
7. **Overload, corrected by Rui during the run-8 build** ("立着的木盾会被炸掉吧，铁怪的护甲对爆炸可以有抗性，但不应该有
   物抗那么高，百分之五十吧"). This replaces item 5's "follows O2" for the Overload burst only: a standing
   shield caught in the burst is blown off at once (the shield falls, as when its burning reaches 5 s);
   *Claude's reading:* that burst's damage goes into the shield, so the body takes 0 from it; later hits
   treat it as a straw scarecrow. Iron takes **50 %** of the burst (not the 0.2 physical factor). The slime
   and straw take it in full. Melt is unchanged (O2 as before). Applied as a follow-up to run 8, since the
   build session had already started.

### Revision 15 — 2026-12-18, after Rui played run 8 (`c7f3961`)

Rui's words are in `prompts/a10/rui-playtest-notes.md`: a standing shield "吞剑" for five seconds, which "交互性非常差", above all because the archer always aims at the nearest enemy; with shield scarecrows coming in a row the gate fell before the second card. Rui also wants the card text replaced by an experience bar at the bottom, and Mimi to spit out the three cards. Rui's choices (2026-12-18): "盾有耐久，箭会削盾", "底部经验条 + Mimi 张嘴吐卡", "先只改木盾，玩过再看".

1. **Shield durability** (replaces the "5 s of accumulated burning" rule, `SHIELD_BURN_TO_BREAK`):
   - A standing shield has `SHIELD_DURABILITY` 40.
   - Every arrow that hits a standing shield chips it by `SHIELD_CHIP_FACTOR` 0.5 x that arrow's physical damage: 5 without Sharp Arrows, 6 / 7 / 8 with it. Any element counts, every Multishot and Pierce arrow counts, and so does a Melt hit (fire on a chilled shield scarecrow, which still does not ignite and still ends the chill).
   - Burning removes `SHIELD_BURN_DPS` 8 per second, so burning alone still breaks it in 5 s. Blaze does not change shield burning.
   - Ice on a burning shield puts the fire out; durability already lost stays lost.
   - While the shield stands the body takes no damage and no element effect, as now. Nothing carries over when the shield falls.
   - A Chain Lightning jump, Storm and the High Voltage shock are still blocked by a standing shield and do not chip it. Overload still blows it off (Revision 14.7). Wildfire is unchanged.
   - The bar over its head and the char look both show the durability lost, 1 - durability / 40.
   - With no fire, 8 arrows (about 4.8 s) break a shield; ignite it and keep shooting and it breaks in about 2.5 s. Fire stays the fastest answer, and ice-then-fire stays a trap.
   - **Encounter 2** depends on the shield. The bot comparison is rerun under the existing rule (on every seed). If it no longer holds, the run stops and reports; no number is changed to make it hold.
   - The shield rows of `test_enemy_table`, `test_element_effects` and `test_card_effects` change with the rule. They are rewritten to this revision, and each changed expected value is listed in HANDOFF.md.
2. **Experience bar and Mimi** (Endless only; the encounters have no cards and show no bar):
   - A bar across the bottom of the screen, full width and about 12 px tall, fills with the kills from the last card threshold to the next. A small badge at its left shows how many cards have been taken. It replaces the "Next card in N" text. It is a Control whose `accessibility_name` reads "Next card: k of n kills" and stays current.
   - When the bar fills, the run pauses at once, as now. Mimi switches to `mimi_keep_open.png` (rendered by `tools/blender/build_keep_art.py`; 96x120, offset 18 px up so its base stays put). The three cards fly out of Mimi's mouth to their row in 0.6 s, growing from small with an ease-out. Only then does the existing 0.5 s input guard start. Mimi stays open until a card is taken, then closes. The bar empties and starts toward the next threshold.
   - The fly-in runs while the tree is paused, like the card screen today.
   - The flow checks in `test_cards` and `test_front_door` that time the guard change with it (the guard now starts after the 0.6 s fly-in). New checks: the bar's fill follows the kills; its accessibility name; no bar in the encounters; Mimi is open while the cards are offered and closed after.
3. Endless spawning and card numbers do not change until Rui plays again.
4. **Run-8b plan answers** (2026-12-18):
   - The shield scarecrow's fact line (Revision 7.2) becomes "Arrows chip its shield; fire burns it faster." (Rui chose "箭会削盾，火烧得更快").
   - Claude's working answers, accepted from the plan: the arrow that breaks the shield spends its element on the shield (the body takes 0 and is not lit; an ice arrow's chill stays on the enemy); item 1 and the Encounter 2 rerun come first, and the run stops before item 2 if any seed fails; the bar may cover Mimi's bottom 12 px; the test-contract name becomes `shield_durability`; while the cards are offered the bar stays full and Mimi does not blink but still trembles at low gate HP.

### Revision 16 — 2026-12-19, numbers after Rui played run 8b (`a629d07`)

Rui's words are in `prompts/a10/rui-playtest-notes.md`: the second card came but not the third; "所有的数值都偏低"; with some synergy a player should reach "八到十张卡" and a run should last "至少在五到六分钟"; the first card at 5 kills; the shield is fine; Mimi spitting the cards is hardly noticed (the dimming is fine); the Overload and Storm looks can wait.

1. **Measured with a bot, not a human.** `godot/tools/balance_endless.gd` (Claude) plays Endless with gate damage on. It moves and switches elements as the encounter bot "e2_right", and it picks cards by one of three policies: a lightning build, a fire build, or at random. It plays seeds 1–7 with a 900 s cap. It is a printed fixture: it shows how the numbers scale. It does not show what a person can do.
   - Before Revision 16, on seeds 1–3: median 69 s and 1 card for every policy. That matches Rui's run.
   - After Revision 16 (`evidence/a10-rev16/balance-after.txt`):

     | Policy | Median run | Range | Median cards |
     |---|---|---|---|
     | Lightning build | 336 s | 243–379 s | 11 |
     | Fire build | 280 s | 218–335 s | 8 |
     | Random picks | 242 s | 190–314 s | 7 |

2. **Card thresholds:** 5, 12, 20, 30, 42, then each gap grows by 2 (56, 72, 90, 110, 132, …). Rui set the first at 5; Claude chose the rest.
3. **Card values** (Claude, from the balance runs; every card's one-line text follows its value):

   | Card | Lv 1 / 2 / 3 |
   |---|---|
   | Pierce | 1 / 2 / 4 enemies |
   | Quick Shot | 0.45 / 0.36 / 0.33 s (0.28 was tried first; the bow cannot release faster than every 20 ticks, 0.333 s, so `test_card_effects` A4 failed and Lv 3 became 0.33) |
   | Sharp Arrows | 14 / 18 / 24 |
   | Blaze | 8 / 12 / 16 s |
   | Wildfire | 100 / 140 / 180 px |
   | Frost | 4 / 5 / 6 s |
   | High Voltage | shock 8, then conduction x1.75 and shock 14, then x2.5 and shock 20 |
   | Chain Lightning | 2 / 3 / 5 jumps, 160 / 220 / 280 px |
   | Storm | every 4 s |
   | Melt | +30 / +45 / +60 |
   | Overload | 30 / 45 / 60 within 80 / 110 / 140 px |
   | Repairer | 2 / 3 / 4 HP/s |
   | Thick Gate | 20 / 35 / 50 % less damage |

   Multishot and Homing are unchanged.
4. **The Endless ramp** (Claude): the interval starts at 4.0 s and drops by 1 s every 100 s, to a minimum of 0.45 s. Shields come from 30 s, iron from 90 s and slimes from 110 s.
   - New rule: enemies spawned in Endless after 210 s have more HP, +20 % per minute after that (`Tuning.endless_hp_factor`). Without it, one lightning-build run on seed 6 never ended within 900 s.
   - The encounters are unchanged.
5. Every test value that follows these numbers is rewritten to this revision as a changed spec, and HANDOFF.md lists each one. Rui plays again before any further change.
6. Mimi's moment (not noticed in play) and the Overload and Storm looks are recorded as open and come later.

### Revision 17 — 2026-12-19, after Rui played Revision 16 (`361a0b7`)

Rui's words are in `prompts/a10/rui-playtest-notes.md`: the numbers are "还是可以的", but the three arrows are not balanced. With Chain Lightning "基本上完全不需要冰冻箭处理这个史莱姆"; the cards are not balanced with each other; the ice arrow "迫切需要加强". For the late game Rui prefers more enemies to the HP growth of Revision 16.4, and suggested periodic bosses with rising HP. Rui also asked to choose the target with the mouse, with the nearest enemy as the fallback. Rui's answers (2026-12-19): ice gets "易伤和群体减速 … 在强化卡中加, 你自己测试一下数值"; targeting "左键点敌人锁定，右键取消"; the deadline is 12/20 23:59. Rui skipped the Boss question, so **no boss is built in this revision**.

1. **Mouse target lock** (Rui's choice):
   - Left click on an enemy locks it: within its body radius (28 px) of the click, the nearest such enemy. A ring marks the locked enemy.
   - While the locked enemy is alive, on screen and inside the archer's 120 degree cone, the archer aims at it. Otherwise it aims at the nearest enemy, as before. It does not wait.
   - Right click, or a left click on empty ground, clears the lock. So does the locked enemy dying, a restart, quitting to the title and the end of a run.
   - Clicks change nothing while the tree is paused (menus and card screen) or the run has ended. Menus keep their keyboard focus rules; mouse clicks on buttons work as before.
   - Keyboard-only play is unchanged: with no lock, the archer behaves exactly as in run 8b.
   - `archer.nearest_target()` keeps its meaning (the bots read it). A new read-only `archer.locked_target_choice()` (or similar) exposes the lock to tests.
   - Encounter 2's lesson (which enemy first) can now be played directly. The bots still use movement.
2. **Two ice cards** (Rui: "易伤和群体减速 … 在强化卡中加"; Claude sets and tunes the numbers with `tools/balance_endless.gd`):
   - **Brittle** (3 levels): a chilled enemy takes +20 / +35 / +50 % from every source of damage (arrows, reactions, burning, conduction, chain, Storm, Overload). A frozen slime takes twice that bonus. First numbers; tuned after the build.
   - **Frost Nova** (3 levels): an ice arrow's hit also chills every other enemy within 70 / 100 / 130 px, and freezes every slime there that is not immune. A standing shield's chill rules are unchanged. First numbers; tuned after the build.
   - The pool becomes 16 cards plus Storm.
3. **The late game**: Revision 16.4's HP growth is removed (`endless_hp_factor` goes). Instead each Endless spawn event brings more enemies later in a run: 1 before 150 s, then one more every 90 s (first numbers; tuned with the balance bot so a lightning, a fire and an ice build each last about 5–6 minutes and no build runs past 15 minutes).
4. **Balance work after the build** (Claude): `tools/balance_endless.gd` gains an ice-build card policy. Card and spawn numbers are tuned until the three builds are comparable, with random picks clearly worse. The table goes into a later revision.
5. **Not in this revision:** Mimi's card moment, the Overload and Storm looks, teaching levels.
6. **Three bosses** (added the same day). Rui: "三个，一个巨型稻草人，…一个巨型铁怪，一个巨型史莱姆 … 可以召唤它对应的小怪 … 应该有对应属性或者反应对它有这个特殊加成 … 我希望你设计一下 … 随机出现". Claude designed them; Rui chose "按这个做". All numbers are first numbers, tuned with the balance bot (item 4).
   - **When:** in Endless, every 120 s (at 2:00, 4:00, 6:00, …) one boss enters, drawn at random from the three by its own RNG (never the same boss twice in a row; the spawn and card RNGs are untouched). The n-th boss has base HP x 1.6^(n-1). Normal spawning goes on during a boss.
   - **Common rules:** each boss is drawn as its minion's body at about 2.2x with a crown, moves with the A9 steering like the other enemies (with its own larger radius), and attacks the gate at the wall like them. A bar at the top of the screen shows the boss's name and HP while it lives. Killing a boss opens a card offer at once (an extra card; the kill thresholds are unchanged).
   - **Straw Giant:** 600 HP, very slow, 25 gate damage per second at the wall. It summons 3 straw scarecrows around itself every 8 s. Weakness: while burning, its burning deals x3, and it cannot summon. Ice chills it normally (and puts its fire out); lightning has no element effect unless High Voltage applies, as on straw.
   - **Iron Colossus:** 900 HP, slowest, 40 gate damage per second. It summons 1 iron every 12 s. It takes 10 % of physical damage, and fire has no effect. Weakness: a lightning arrow conducts 40; while it is chilled, conduction doubles (80) and it cannot summon.
   - **Slime Mother:** 500 HP, fairly fast, 30 gate damage per second. It summons a pack of 3 slimes every 10 s. Weakness: an ice arrow freezes it for 1.5 s, then 4 s of immunity; while frozen it takes double damage from every source, cannot summon and does not attack the gate. Lightning conducts 20; fire deals only physical damage and never lights it.
   - Brittle, Frost Nova, Chain Lightning, Storm, Overload, Melt and Wildfire apply to bosses by the same rules as to their minion type.
   - The mouse lock (item 1) works on bosses.
7. **Schedule** (Rui, 2026-12-19): items 1–3 and 6 are built in one run (8c) tonight, then tuned. After Rui plays it, the game is frozen except for bug fixes, and 12/20 goes to export, documents and the two films.
8. **Run-8c plan answers** (Claude, 2026-12-19; Rui delegated the numbers and details):
   - From the items 1–3 plan (`sessions/a10/session-8c-plan.md`):
     - A shot already being drawn keeps its target; the next draw uses the mark.
     - Brittle is judged on the state before the hit, and does not raise shield chip. Burning and chill still never coexist.
     - Frost Nova puts out burning neighbours (Revision 1.2) and reaches only on-screen enemies, measured centre to centre and inclusive. Its look is a pale ring that expands for 0.3 s.
     - In a multi-enemy spawn event each member draws its own type and x, and the timer is x3 if any member was a slime pack.
     - The bot's ice build uses ice on any target that is neither chilled nor frozen; otherwise fire on straw and lightning on iron and slimes.
     - The mouse lock works in every mode.
   - From the boss plan (`sessions/a10/session-8c-replan.md`):
     - A boss still alive at the next 120 s does not delay the next one; the bars stack.
     - Bosses summon at the wall. A blocked summon timer pauses.
     - Frost scales the Mother's freeze to 2 / 2.5 / 3 s; her 4 s immunity stays. Brittle and her frozen x2 multiply.
     - First speeds: Giant 15, Colossus 10, Mother 70 px/s. The body is drawn at 2.2x and raised so its bottom matches a normal enemy; the hit and pick radii are 57 / 62 px.
     - The Colossus's chilled x2 applies after High Voltage, and to Chain and Storm too.
     - A boss-kill offer shows the experience bar's real progress.
     - The bot gets boss branches.
     - Boss kills and summoned minions count as normal kills.

### Revision 18 — 2026-12-19, Endless, ice cards and bosses tuned by simulation (Claude)

Rui asked Claude to pick the ice numbers by testing ("易伤和群体减速都可以在强化卡中加，你自己测试一下数值看看什么比例合适") and approved the boss design with first numbers to be tuned. Claude measured with `tools/balance_endless.gd` (7 seeds, cap 900 s, the e2_right bot; runs in `evidence/a10-rev18/`).

1. **What the first numbers did** (`balance-first.txt`): every build died around 2.5–3 min (median 162–176 s). Two causes, each isolated: with bosses off (`balance-noboss.txt`) all builds died just after 240 s, when spawn count 2 began; with bosses on, the Slime Mother at 120 s (speed 70, 500 HP) reached the wall in about 8 s.
2. **Two bot faults fixed first** (tools only, no test changes behaviour):
   - The bot chose its element for `nearest_target()` while the archer shot the mouse mark, so it fired fire arrows at the Slime Mother. It now chooses for `aim_target()`, which equals `nearest_target()` whenever nothing is marked, so the encounter bots and every test are unchanged.
   - The `ice_build` policy put ice on burning shields (the designed trap). It now uses fire on a standing shield, as e2_right does.
   - The balance tool marks a boss like a player would, but lets go while an ordinary enemy is within 150 px of the wall. Picks for the ice build: Frost Nova, Melt, Brittle, Multishot, ...
3. **New numbers:**

   | | Revision 17 (first) | Revision 18 |
   |---|---|---|
   | First boss / every | 120 s / 120 s | 150 s / 150 s |
   | Spawn count 2 from / +1 every | 150 s / 90 s | 330 s / 120 s |
   | Interval drop (s per 1 s) | 100 | 120 (0.45 s reached at 426 s) |
   | Straw Giant HP / gate dps | 600 / 25 | 350 / 20 |
   | Iron Colossus HP / gate dps | 900 / 40 | 500 / 25 |
   | Slime Mother HP / speed / gate dps / summons | 500 / 70 / 30 / every 10 s | 300 / 40 / 20 / every 12 s |
   | Brittle Lv 1/2/3 | +20 / 35 / 50 % | +40 / 70 / 100 % (frozen: x2 of that) |
   | Frost Nova Lv 1/2/3 radius | 70 / 100 / 130 px | 90 / 130 / 170 px |

   HP growth per boss (x1.6) and the boss weaknesses are unchanged.
4. **Result** (`balance-final.txt`, medians over 7 seeds): lightning 359 s (13 cards), fire 351 s (13), ice 322 s (10), random picks 294 s (9). Rui's target was 5–6 min and 8–10 cards with a sensible build: met by all three builds; random picks are about 30–65 s shorter. Longest run 472 s; none reached the 900 s cap. Ice is still the weakest build by about 30 s; Rui's play decides whether that matters.
5. **Changed specs** (first failures kept in `evidence/a10-rev18/first-failures/`; each check rewritten to the new number, none loosened): `test_modes` endless_interval, endless_spawn_count and the Endless count fixture (now to 462 s, so events of 1, 2 and 3 members occur); `test_bosses` B1 (bosses at 150 and 300 s in a 305 s run), B3 (Mother 20 gate dps; summon at 13.5 s), B4 (Mother every 12 s), B5 (350 and 800 HP rows).
6. **Not checked:** how any of this feels to a person; the boss, crown, boss bar, mark ring and Frost Nova looks beyond Claude's scripted captures.

### Revision 19 — 2026-12-19, after Rui played Revision 18 (straight shots, card rework, boss skills, HP growth back)

Rui's words are in `prompts/a10/rui-playtest-notes.md` (2026-12-19). He played Endless for over 10 minutes, took every card and did not lose: Pierce + Chain Lightning + 5-arrow Multishot was far too strong, and the bot simulation (median 6 min) was far weaker than a person. Claude listed every card; Rui gave the direction; Claude proposed numbers; Rui approved them (card answers "按这个改", aim "场上有敌人就一直射", boss skills "按这个做", difficulty "机器人中位数约 4 分钟").

1. **Default aim (Rui):** without a live mouse mark that can be shot, the archer no longer aims at the nearest enemy. While any live enemy is on screen it draws and fires **straight up** at its fire rate; with no enemy on screen it does not draw. A live mark inside the screen and the 120° cone is still shot at, as in Revision 17.1. Multishot's fan is centred on the shot direction. **Homing**: each arrow turns (270°/s, Revision 14.6) towards the nearest live enemy ahead of it (smaller y than the arrow), chosen again if that one dies. `nearest_target()` stays as a read-only helper (Homing, bots, A9 tests).
2. **Pierce (Rui):** only the first enemy an arrow hits takes its element (effect, conduction, reaction, Frost Nova, Overload, Chain). Each enemy it then passes through takes the physical damage only (Sharp Arrows value x that enemy's physical factor, x Brittle when chilled). Lv 1/2/3 pass through **1 / 2 / 3** (was 1/2/4).
3. **Quick Shot:** Lv 1/2/3 an arrow every **0.50 / 0.43 / 0.37 s** (was 0.45/0.36/0.33; +20/40/60 % rate).
4. **Blaze (Rui: duration did not matter):** now raises burn damage per second, duration stays 4 s: Lv 1/2/3 **6 / 8 / 10 per s** (was 4/s for 8/12/16 s). The Straw Giant's x3 applies to it.
5. **Frost (Rui: full level should let every enemy freeze):** Lv 1/2 chill and freeze **4 / 5 s**. **Lv 3:** additionally an ice hit on an ordinary enemy that is already chilled (not a slime, not a boss) freezes it for **1.5 s**, then it is immune to that freeze for **3 s** (ice only chills then). A frozen enemy does not move and deals no gate damage; Brittle's frozen x2 applies. Slimes keep their own freeze.
6. **High Voltage (Rui):** Lv 1: lightning shocks straw (and fallen-shield) scarecrows for **8**. Lv 2: shock **12** and conduction on iron and slimes **x1.5**. Lv 3: shock **16** and conduction **x2** (was x1.75/14, x2.5/20).
7. **Chain Lightning (Rui: no full damage per jump):** each jump deals **70 %** of the previous jump's damage. Lv 1/2/3: **2 / 3 / 4** jumps, **160 / 200 / 240 px** (was full damage, 2/3/5 jumps, 160/220/280 px).
8. Card texts of Brittle and Frost Nova are corrected to their Revision 18 values (a Revision 18 slip: the values changed, the texts did not).
9. **Boss skills (Claude's design, Rui approved):** each boss keeps its summon and weakness. Skill timers pause while the weakness status is on (Giant burning, Colossus chilled, Mother frozen).
   - **Straw Giant.** *Stomp:* every 10 s, a 0.8 s wind-up (visible), then every ordinary enemy on screen moves 50 % faster for 3 s. *Enrage:* below 50 % HP its speed doubles and it is tinted red.
   - **Iron Colossus.** *Bulwark:* every 12 s it raises its shield for 3 s; meanwhile it takes 25 % of all damage (chill still applies). *Charge:* every 15 s, a 1 s glowing wind-up, then it moves 80 px forward over 0.4 s (never past the wall line).
   - **Slime Mother.** *Ice resistance (Rui):* frozen for **0.8 s** only (Frost does not lengthen it), then **5 s** immune (was 1.5 s and 4 s). *Leap:* every 8 s it jumps 150 px sideways, away from the archer's x (kept inside the screen), with a splash. *Split:* once, when its HP first falls to 50 % or below, 2 slimes are summoned beside it.
10. **Difficulty (Rui: bring HP growth back; target a bot median of about 4 min):** in Endless every enemy spawned at elapsed t (bosses and summons included) has max HP x `1 + max(0, t - 120) / 60 x 0.25`. Spawn count 2 from **270 s**, +1 every 120 s. These are first numbers; Claude tunes them with `tools/balance_endless.gd` towards a median near 4 min for the lightning, fire and ice builds, and records the result in a later revision.
11. **Order of work today (Rui):** these numbers and rules first; then new looks for the reactions (Melt, Overload, Storm, conduction/chain) and redrawn bosses; Rui stops the work when he is back.
12. **Rui, during planning:** "我认为你可能还需要在测试前优化一下你这个机器人，或者你自己来测…我选完所有卡之后…只要切着是电箭根本就死不掉。在十七分钟死的时候，我也是故意送掉的…我不想再花很多时间去等这个呃刷出来足够高的血量的 BOSS 把我打死。" So item 10 changes before tuning:
    - `tools/balance_endless.gd` gains a **strong** policy that plays more like Rui: it marks with the mouse the enemy closest to the wall (a boss when nothing is close), stands under the shot, chooses elements as e2_right, and picks cards lightning-first. Tuning targets this policy, not the old bot.
    - The HP growth **accelerates**: max HP x `1.25 ^ (max(0, t - 120) / 60)` (x1.25 per minute compounding: about x2.4 at 6 min, x5.6 at 10 min, x13 at 14 min) instead of the linear +25 %/min. First numbers; the target is that the strong policy, holding every card, loses by about 8-10 min, and the old e2_right builds near 4 min.
13. **Run-8d plan answers** (2026-12-19, Claude for Rui, from this revision; the plan is `sessions/a10/session-8d-plan.md`): every recommended answer Q1-Q17 is accepted. In short: with no shootable mark `aim_target()` is null and the archer fires straight up while any enemy is on screen (a straight draw cancels if none is left); a mark shot homes on the mark, a straight shot on the nearest enemy ahead; a Pierce pass-through takes physical damage only, still chips a standing shield; Chain jump k deals the target's own conduction x 0.7^k; Frost Lv 3 lasts 5 s and also lets Frost Nova freeze chilled neighbours; weakness pauses skill cooldowns and wind-ups, started effects finish; Charge adds 80 px to the walk (wall-capped), Leap is 150 px in 0.25 s clamped to [140, 1140]; Split once at <= 50 % (not on a lethal hit), two slimes at x +- 70; Enrage strictly below 50 %, latched; Stomp hastes on-screen non-boss enemies, refreshing; HP growth is item 12's compounding formula, shield durability not scaled; the Blaze icon stays; the strong bot policy is Claude's, after the run.
14. **Encounter 2 after straight shots** (2026-12-19, Claude for Rui while he was away; Rui may overrule): run 8d stopped in Phase A as instructed. With straight shots the Encounter 2 right policy lost 44-50 gate HP (seed 4: 50.08 > 50.00, the claim failed); before, 1-19. The failing log is kept in `evidence/a10-run8d/first-failures/`. Cause: the bot walks between targets and its straight arrows fly up empty columns; "wrong movement + right elements" still loses 0. **Decision: the encounter bots mark their current move target with the game's own mouse mark** (a real left click at the target, as Rui plays: he uses the lock), and clear or move the mark when their target changes; movement and element policies are otherwise unchanged. This changes a printed fixture (Revision 4.5), not a claim or a number. If either encounter claim still fails with this, the run stops again.

### Revision 20 — 2026-12-19, tuning check with the stronger stand-in, and the new boss and reaction looks (Claude, while Rui was away)

1. **Stronger stand-in (item 19.12).** `tools/balance_endless.gd` now plays with `StrongBot` (an inner class extending `tests/encounter_bot.gd`): it walks under, and through the base class's real left click marks, the ordinary enemy nearest the wall when one is within 150 px of it; else the boss on screen; else e2_right's target. Elements are e2_right's (ice_build for the ice policy), chosen for the enemy the archer will shoot. The Revision 18 boss-marking loop in the tool is gone, because since run 8d every bot marks its move target. A new `allcards` policy takes every card to its top level on the first tick: it stands in for Rui's run in which he held every card and could not lose.
2. **Measured on run 8d's numbers** (`b326c63`, 5 seeds; `evidence/a10-rev19/balance-first.txt` and `balance-allcards-first.txt`):
   | policy | median time | range | median cards |
   |---|---|---|---|
   | lightning | 241.7 s | 177.9-288.2 | 8 |
   | fire | 202.3 s | 151.4-299.4 | 7 |
   | ice | 219.4 s | 167.5-287.0 | 7 |
   | random picks | 178.8 s | 168.6-218.7 | 5 |
   | every card at top level | 634.5 s | 587.2-638.3 | 47 levels |
   Item 19.12's targets were "the strong policy holding every card loses by about 8-10 min, the builds near 4 min". All-cards loses at about 10.6 min, and every run ends (no seed reaches the cap). The builds lose at 3.0-4.0 min. Every run now loses, and the bot is weaker than Rui (he lasted about 3x the old bot's time), so **no number is changed**. Rui decides after playing. Known: fire trails lightning by about 40 s; the bots lose most often to the first boss, or soon after it.
3. **New looks (item 19.11), presentation only:**
   - `game/boss_look.gd` draws each boss in code: the Straw Giant (sack head, stitched glowing eyes, hat and crown, patched coat, pitchfork; red when enraged, flames when burning), the Iron Colossus (horned helm with crown and visor, pauldrons, tabard, mace, tower shield raised with an arc during Bulwark) and the Slime Mother (translucent dome with three babies inside, bubbles, crown). The boss scenes hide the 2.2x minion Sprite/Body (still present, so the burn tint material and its tests are untouched) and drop the separate Crown node. The run-8d SkillCue stays.
   - `effects/hit_fx.gd`: Overload is now a fireball (core flash, layered fire, shock ring to the burst radius, flame petals, sparks, smoke; life 0.55 s, was 0.4). The +15 steam is a hot core, a cold ring, a round rising steam cloud and droplets. Still one node per burst in World/HitFx, so the counts the tests read are unchanged.
   - `game/card_fx_view.gd` (World/CardFx): each Chain Lightning jump draws a jagged arc from the enemy struck last to the next one (`Scarecrow._chain()` calls `add_arc()` through the "chain_fx" group; no rule reads it). Each Storm discharge draws a bolt from the top of the screen onto every on-screen enemy that Storm hurts. The first capture drew bolts on straw scarecrows too, which Storm does not hurt without High Voltage; that was fixed before the commit.
   - Captures: `evidence/a10-rev19/captures/` (`tools/capture_rev19.gd`; scripted, held frames; the Storm picture emits the signal directly). Seen by Claude: the bosses read at play size; the boss bars still cover the top of the field while a boss enters; the steam cloud covers a straw scarecrow for about 0.2 s.
4. **Checks after the port:** the import is clean, and run-all gives 90 rows, 0 not as expected, the same table as run 8d (`evidence/a10-rev19/summary.txt`). The real save folder is unchanged. The only log lines that changed are wall-clock times and one INFO line in `test_bosses`: the card offer after a boss kill, which comes from an unseeded offer draw and differs from run to run. No check reads it.

### Revision 21 — 2026-12-19, after an external Endless review of `3109791` (Rui's go-ahead and three decisions; built by Claude in this session)

Source: `evidence/a10-rev21/Endless-review-3109791.md`, a scripted review that Rui supplied (Rui: "根据这个文件的建议进行下一步修改"). Its numbers are its own, from 15 seeds; ours below come from `tools/balance_endless.gd`. Rui decided the three open points: Encounter 2 "改，加入场预告 (Recommended)"; Storm "高压 2 级 + 连锁 2 级解锁 (Recommended)"; 270–300 s "改成交替 1、2 只".
1. **Teaching the mark** (the review found the bot lasts about 115 s less without marking):
   - The HUD controls hint has a second line: "Left click: mark a target · Right click: clear · no mark in range: arrows fly straight up". The boss bar moves down 20 px so the two lines do not overlap.
   - The mark ring (`target_mark.gd`, new read-only `in_reach()`) is solid while the archer can shoot the mark. It is dashed and dim, with an arrow showing which way to walk, while the mark is outside the screen or the 120° cone; the archer then fires straight up.
   - The HUD count reads "Kills" (was "Burned down"), because every element's kills count towards cards.
   - On the title screen the Endless button is gold and 6 pt larger. The focus order and every accessible name are unchanged.
2. **Showing how each boss is countered:** `boss_bar.gd` has a right-aligned note per row (read-only `notes()`, `note_for()`):
   - Straw Giant: "Burning: no Stomp, no summons", or "Enraged: fast".
   - Iron Colossus: "Chilled: no Charge, no summons, lightning x2", or "Bulwark: takes 25 %".
   - Slime Mother: "Frozen N s: double damage" or "Ice immune N s". Her bar also marks the 50 % split line until she has split.
   - The accessible names are unchanged.
3. **Encounter 2: who-first now matters with the right elements.** The review showed that with the right elements, walking under a shield the whole time also lost 0. Now each group's shields come at the group's time as before, and its iron appears **in the field at y 260, 1.5 s later** (`ENC2_IRON_Y`, `ENC2_IRON_WARN`; no new rng call). Meanwhile World/CardFx draws a pulsing warning with an "!" and a countdown arc at that spot (`Main.pending_irons`). `test_encounter_bots` gains a check on every seed: right loss ≤ 0.5 × the "wrong movement + right elements" loss, which must be ≥ 30. Measured: right 0, wrong movement + right elements 41, wrong 100 on all five seeds, at 30, 60 and 144. The review's copy spawned the iron at once and measured about 79; the 1.5 s warning leaves the player time to react. The first claim still holds: right 0, wrong 100.
4. **Storm:** available from High Voltage 2 + Chain Lightning 2 (was 3 + 3). It strikes every 6 s, and every 4 s (`STORM_FAST_PERIOD`) once both are at 3: `RunMods.storm_period()`. The card text says so. The strike rules are unchanged.
5. **270–300 s:** spawn events alternate 1 and 2 members by event number (`Tuning.endless_event_count(t, n)`: odd 1, even 2). Elsewhere the count is `endless_spawn_count(t)` as before.
6. **Changed specs** (first failures kept in `evidence/a10-rev21/first-failures/`; old → new in the test comments):
   - `test_modes`: "Burned down" → "Kills"; the Encounter 2 table is now shield, shield at t and the iron at t + 1.5; the Endless count check uses `endless_event_count`; one new check of that function.
   - `test_cards`: C9 (Storm requires 2 + 2) and C3 (offered only from 2 + 2).
   - `test_card_effects`: S rewritten (2 + 2 unlock, 6 s, then 4 s with both at 3; strike amounts at High Voltage 2: iron 30, straw shock 12).
   - `test_presentation`: the fit strings say "Kills 999".
   - No check was deleted or loosened.
7. **Results:** the import is clean. Run-all gives 90 rows, 0 not as expected; the counts changed only in `test_modes` (30 → 31), `test_encounter_bots` (22 → 27) and `test_card_effects` (117 → 118). The real save folder is unchanged (95 files). Balance over 7 seeds (`evidence/a10-rev21/balance.txt`):
   | policy | median | range | median cards |
   |---|---|---|---|
   | lightning | 285.8 s | 177.9-315.2 | 9 |
   | fire | 240.0 s | 151.4-304.6 | 8 |
   | ice | 266.5 s | 167.5-318.8 | 9 |
   | random | 178.8 s | 166.2-289.4 | 5 |
   | every card | 612.0 s | 545.3-638.7 | 47 levels |
   Four build runs out of 21 now meet the second boss; before, none of the first 5 seeds did. No bot run took Storm.
8. **Captures:** `evidence/a10-rev21/captures/` (`tools/capture_rev21.gd`; held frames; the Encounter 2 warning is taken with `-- enc2` from a fresh start). Seen by Claude: the title, the two-line hint and "Kills", the ring solid and dashed with its arrow, the three notes and the split line, and the iron warning.
9. **Not done from the review:** a shorter first cooldown for the Colossus's skills (the review: feedback first, then decide), and any change to the fire build. A human full session is still owed: the review suggests recording the time of the first mark, the fifth card, the gate HP when the second boss arrives, the final time and the cause of the loss. So is a new player's try at both encounters.

### Revision 22 — 2026-12-20, after Rui played Revision 21 (four changes to test first; built by Claude in this session)

Rui (`5992dde`, normal launch): "我认为目前这版难度有点高了。在前期这个强化选不好的情况下连第一个boss都打不过去。不同强化卡之间的强度差异有点明显，还有一个问题就是在拿到电强化之后电箭就能对稻草人造成额外的立即八点伤害。而火只有每秒四点。而且电还有连锁伤害……以下是我希望首先要测试的改动：火箭增加首次点燃伤害 [table] 前三次选卡增加输出卡保底，第一只 Boss 出场时降低普通怪刷新压力，然后还有就是……可以把铁怪和木盾稻草人的击杀经验设置为二，让前期获得更多的强化卡。" (full words in `prompts/a10/rui-playtest-notes.md`)
1. **First-ignition damage (Rui's table):** a fire arrow that sets an enemy's own body burning (it was not burning before the hit) deals `IGNITE_DAMAGE` at once: 6 without Blaze, then 14 / 16 / 18 (Blaze "ignite"). Burn per second stays 4 / 6 / 8 / 10 for 4 s, so a full arrow is 32 / 48 / 58 / 68. Claude's readings, where Rui's table did not say:
   - No ignition damage for a refresh, a Wildfire spread, a standing shield catching fire (only the shield burns), or the +15 reaction (fire on a chilled enemy does not ignite).
   - Brittle applies, as to every hit. The Straw Giant takes the plain 6 / 14 / 16 / 18; only its burn per second is x3.
2. **Output guarantee:** each of the first 3 threshold offers holds at least one `OUTPUT_CARDS` card. That is every card but Homing, Frost, Repairer and Thick Gate. If the draw holds none, its last card is replaced by one drawn with `card_rng` from the available output cards (`Game.guarantee_output`, static; no rng call when the draw already holds one). Boss offers are not affected.
3. **First boss:** while the run's first boss is alive, the Endless spawn interval is x1.5 (`FIRST_BOSS_INTERVAL_SCALE`, `Game.first_boss_alive()`).
4. **Card XP:** iron and shield-scarecrow kills give 2 card progress (`ENEMY_XP`). Every other enemy gives 1. The thresholds compare `card_xp`, and the card bar shows it; the HUD "Kills" still counts kills.
5. **Encounter 2 consequence (Claude):** with the ignition damage, the Revision 21 who-first check failed: wrong movement + right elements lost only 6 (first failures in `evidence/a10-rev22/first-failures/`). Claude measured the iron's appearing height: y 260 lost 6, y 290 lost 56, y 320 and 380 lost 100. **`ENC2_IRON_Y` is now 290.** Right 0, wrong 100, wrong movement + right elements 56 on all five seeds. No check was changed for this.
6. **Changed specs and fixtures** (first failures kept; old → new in comments):
   - `test_elements` and `test_enemy_table`: the fire-first rows lose 6 more.
   - `test_card_effects` N: 14, was 20. `test_bosses` B2: Giant fire 16, was 10.
   - `test_pins_a7`: (a) gaps [36, 36], death at f 101; (b) 5 gaps.
   - `test_pins_a9` (f): the chase bot wins again (tick 5401, 36 kills; the 18th event is back).
   - `test_element_input` and `test_burning_embers_state`: their fixture scarecrows are spawned with `hp_scale` 1.5, so they live through the scenario. `test_burning_embers_state` sc10 also removes the arrows in flight before T is spawned, because one of them hit T as well.
   - No check was deleted or loosened.
7. **Balance** (7 seeds, `evidence/a10-rev22/balance-first.txt`; Revision 21 in brackets):
   | policy | median | median cards |
   |---|---|---|
   | lightning | 310.3 s (285.8) | 11 (9) |
   | fire | 292.4 s (240.0) | 10 (8) |
   | ice | 303.0 s (266.5) | 11 (9) |
   | random | 226.0 s (178.8) | 9 (5) |
   | every card | 619.4 s (612.0) | all |
   Fire is now 18 s behind lightning (was 46). 6 of the 7 lightning runs meet the second boss. Rui decides after playing.
8. **Checks:** the import is clean. Run-all gives 90 rows, 0 not as expected; the real save folder is unchanged. The only count change against Revision 21: `test_archer_state_machine` 114 → 100 passed (0 failed). Its checks run once per shot, and the scarecrows now die after fewer shots.

### Revision 23 — 2026-12-20, Rui's tuning plan (built by Claude in this session)

Source: a plan Rui pasted, kept verbatim in `evidence/a10-rev23/tuning-plan-from-rui.md` (Rui: "按照这些进行下一轮调整"). Built:
1. **Spawn curve:** the Endless spawn interval of ordinary spawn events is multiplied by the largest factor that applies now, never a product (`Tuning.endless_interval_scale`). The factors: x2.0 in [135, 150) s, x1.5 while the first boss lives (Revision 22), and x1.3 in [285, 315) s. Bosses, summons and the slime pack's own x3 wait are unchanged, and nothing is made up afterwards.
2. **6th card threshold 50** (was 56; `CARD_THRESHOLD_OVERRIDES`). 72, 90, 110, 132 are unchanged. Card XP stays as in Revision 22.
3. **Wildfire:** checks every 0.5 s (was 1 s), over 130 / 170 / 210 px (was 100 / 140 / 180). A spread still deals no ignition damage. Rui's plan suggested testing the interval and the range one at a time; for lack of time, both were changed together.
4. **Frost Nova:** 110 / 150 / 190 px (was 90 / 130 / 170). Rui's plan also suggested first checking whether the ice bot re-applies ice too often. That check was not done.
5. **Storm guarantee:** the first threshold offer after Storm becomes available shows Storm in one slot (the last, if the draw lacked it). It happens once per run; it adds no extra offer and makes no rng call, and the player may pass it over.
6. **UI:**
   - "Boss in N s" in the last 15 s before each boss (HUD, `Game.boss_warning_left()`).
   - The pause menu lists the cards taken, with each card's level and current effect (Endless).
   - An upgrade card also shows "Now: <current effect>". The accessible names keep the new line only.
   - The end screen shows "Survived m:ss · Kills · Cards · Bosses killed" (`Game.bosses_killed`).
   - A gold "+2 XP" pop appears over iron and shield kills.
   - The unbuilt Level 1 / Level 2 rows are hidden on the title screen.
7. **Not built** (Rui's plan marked these optional, backup or "if still needed"): Frost Shatter; the stricter "basic output" guarantee; the slime-pack cap at 4:45-5:15; a Storm requirement hint; the "last 15 s damage sources" death screen; any boss change.
8. **Changed specs** (first failures in `evidence/a10-rev23/first-failures/`):
   - `test_cards`: C9 thresholds, with 50 as the 6th. The C3 prediction now mirrors the output guarantee and the Storm slot, in `Game._offer_cards()` order.
   - `test_card_effects`: W reads at the 0.5 s check (was 1 s).
   - `test_front_door`: T1 now checks that the level rows are hidden (was "shown disabled"). The old check still passed after the change only because the buttons themselves stayed visible inside hidden rows.
   - New checks in `test_cards`: R22 `guarantee_output`, R23 `endless_interval_scale` and the thresholds, R22 card XP (iron 2, shield 2, straw 1). The first R22 card-XP run failed because the fixture hit a standing shield once; it is hit until dead now.
9. **Balance** (7 seeds, `evidence/a10-rev23/balance.txt`; Revision 22 in brackets): lightning 321.6 s (310.3), fire 296.9 (292.4), ice 295.5 (303.0), random 261.5 (226.0), every card 642.5 (619.4). Median cards: 12 / 11 / 10 / 9. Ice dropped slightly, as Rui's plan warned a larger Frost Nova might. One bot run took Storm (none before).
10. **Captures:** `evidence/a10-rev23/captures/` (`tools/capture_rev23.gd`; scripted, held frames). Seen by Claude: the title without the level rows, the boss warning, "+2 XP", the upgrade card with "Now:", the pause card list, and the end summary. The first end capture showed the summary over the Title button; it was moved below before the commit.
11. **Checks:** the import is clean. Run-all gives 90 rows, 0 not as expected; the only count change is `test_cards` 47 → 51 (the new checks). The real save folder is unchanged.

### Revision 24 — 2026-12-20, Rui's P0/P1 list, auto-aim back, metres (built by Claude in this session)

Rui's words are in `prompts/a10/rui-playtest-notes.md`. His decisions, asked before he left: auto-aim "全部都做，包括自动瞄准"; scale "40 px = 1 米"; out of the cone "不射，等敌人进射界"; iron "穿透按抗性，冰碎不按"; fire items "按规则自动定" (keep both unless the fire median beats lightning by more than 30 s, then drop 07 and keep 06); after this round "还要再调一轮".
1. **P0:**
   - The second slow-down window starts at 270 s (was 285), x1.3 until 315 s.
   - Cards are 320 px tall (was 240); the row moved up to y 190-510.
   - The pause card list is a 420 x 440 scroll area.
2. **Auto-aim is back (reverting run 8d's straight shots):**
   - With no shootable mark, the archer aims at `Archer.auto_target()`: the nearest live enemy on screen and inside the 120° cone. With none, it holds fire.
   - A shootable mark comes first.
   - **Every shot leads its target:** `Archer.lead_point()` gives the point where an arrow at 900 px/s meets the target moving at its current velocity, capped at the wall line. This fixes the miss Rui described on fast, far enemies.
   - `aim_kind` is &"mark" or &"auto" (&"up" is gone).
   - The HUD hint and the dashed ring now say the archer aims at the nearest enemy when there is no shootable mark.
3. **Homing** is offered only once Multishot is at level 2 (three arrows). It homes on the shot's own target first.
4. **P1:**
   - 05 Pierce: the second enemy hit takes +6 physical (iron x0.2 = +1.2); later pass-throughs as before; no element.
   - 06: the first fire arrow on a body that Wildfire lit pays the ignition once per burn (`ignite_paid`, cleared when the burn ends). Refreshes and spreads pay nothing.
   - 07: Blaze ignition on a plain straw scarecrow is 14 / 24 / 26. Other enemies and bosses keep 14 / 16 / 18; a fallen-shield scarecrow counts as "other" (Claude's reading).
   - 08: from Brittle Lv 2, a frozen ordinary enemy that dies shatters: 10 to every other non-boss enemy within 100 px (2.5 m). The shatter is not reduced by iron's physical factor, and Brittle applies. A standing shield takes it as a chip. An enemy killed by a shatter does not shatter in turn; bosses neither shatter nor take it. A ring of shards is drawn.
5. **Metres:** every length shown to the player is in metres at 40 px = 1 m (`Tuning.metres()`). The card texts are Wildfire 3.25 / 4.25 / 5.25 m, Frost Nova 2.75 / 3.75 / 4.75 m, Chain 4 / 5 / 6 m, Overload 2 / 2.75 / 3.5 m, and Brittle's shatter 2.5 m. Internal values stay in px. `test_cards` C10 checks that no card line says px.
6. **A bug of Claude's own, caught by the tests:** while adding item 06, a text replacement moved one `burning_ended.emit()` out of its `if`, so every burn ended after one tick.
   - It was found when `test_rules`, `test_elements`, `test_enemy_table` and `test_burning_embers_state` failed on burn timing.
   - It was fixed before any number was rewritten. The diff against HEAD shows those lines unchanged.
   - The first all-changes balance run used the broken burn, so it was discarded (`balance-all-INVALID-burn-bug.txt`) and rerun.
7. **Changed specs** (first failures in `evidence/a10-rev24/first-failures/`):
   - Restored to their pre-run-8d auto-aim versions (`git show b326c63~1:…`): `test_target_lock`, `test_archer_state_machine` and `test_archer_edges`. `test_target_lock` L9 now compares shots with `lead_point()`.
   - `test_pins_a7`: also restored to its pre-run-8d version. `_aimed_at()` compares with `lead_point()`. Re-pinned to measured values: (a) gaps [36, 36], death at f 101; (b) 5 gaps; (f) LOST at 107.
   - `test_pins_a9` (f): 38 kills (was 36).
   - `test_rules`: "ignores a scarecrow outside the cone" is back in place of the straight-shot check.
   - `test_card_effects`:
     - Pierce A1 / A6 / P1-P4 include +6.
     - A3: the unmarked arrow now leads and hits the slime.
     - BR: from Lv 2, the frozen slime's death shatters into its two chilled neighbours.
     - B0 (new): straw ignition 14 / 24 / 26, Giant 18.
     - Homing is given directly in this suite (its requirement is checked in `test_cards`).
     - The Blaze fixture straw has hp_scale 2.
   - `test_cards`: C9 (Homing requires Multishot 2), C1 / C6 (15 cards available at the start), C10 in metres, and a new no-px check.
   - **`test_straight_shots.gd` is removed** (its spec was withdrawn). In its place, **`test_auto_aim.gd`** (7 checks, at 30, 60 and 144) covers `lead_point()`, holding fire above the screen and outside the cone, auto-aim with lead, a fast slime 560 px away hit without Homing, the mark first, and a mark outside the cone. AA4 shows that the led arrow hits; it does not measure how often an unled one would have missed.
8. **Checks:** the import is clean. Run-all gives 90 rows, 0 not as expected (`evidence/a10-rev24/summary.txt`). The real save folder is unchanged.
9. **Fire items measured apart** (fire policy, 7 seeds, both switches in `tuning.gd`: `IGNITE_AFTER_WILDFIRE`, `IGNITE_STRAW_TABLE`). Fire medians:
   | 06 | 07 | median |
   |---|---|---|
   | off | off | 291.3 s |
   | on | off | 297.2 s |
   | off | on | 291.5 s |
   | on | on | 299.0 s |
   Both effects are small. By Rui's rule both stay: fire (299.0 s) is 71.9 s behind lightning, not ahead of it.
10. **Balance with every change** (7 seeds, `evidence/a10-rev24/balance-all.txt`; Revision 23 in brackets): lightning 370.9 s (321.6), fire 299.0 (296.9), ice 329.1 (295.5), random 312.8 (261.5), every card 642.7 (642.5). Median cards: 16 / 11 / 12 / 11. Lightning gained most (auto-aim with lead plus Pierce +6). One bot run took Homing and one took Storm.
11. **Captures:** `evidence/a10-rev24/captures/` (`tools/capture_rev24.gd`; held frames). Seen by Claude: the 320 px cards (the metre text fits), the scrolling list of 18 cards, and a shatter (each chilled neighbour lost 17 = 10 x 1.7).
12. **Addendum (2026-12-20, found by the GDD draft's cross-check):** the first Revision 24 run-all also failed the Encounter 2 who-first check. Wrong movement with the right elements lost only 24.83-25.00, below the required 30 (`evidence/a10-rev24/first-failures/godot_test_encounter_bots_60fps.log`). That run had the burn bug of item 6, under which every burn ended after one tick. After the fix the same cell loses 56.00-56.50 on every seed, with no change to the encounter or the check. The burn bug is the likely cause; it was not isolated by a separate run.
13. **Run 9 rehearsal** (`d9e683f`, game source `4c8550e`): the Windows Desktop preset, the pack listing (206 files; no tests, tools, previews, audit or credentials), a release export with the installed 4.7.2 templates (exit 0) and a headless smoke launch of the exported build (exit 0). See `evidence/a10-run9/NOTES.md`. The export is redone on the final revision.

### Revision 25 — 2026-12-20, sound (Rui: "声音的部分优先做，这个是我的命令"; built by Claude)

Rui, before sleeping: "现在开始 GPT 对你就有命令权限", then "声音的部分优先做，这个是我的命令，你现在就可以开始做了". §2.7 had planned a music loop and effects "generated with the Assignment 2 MusicGen pipeline", with Rui picking every sound by ear. Until now the game had no sound at all, and the Settings volume worked on a silent bus.
1. **Effects** (23): bow, fire_hit, ice_hit, lightning_hit, thud, clank, splash, poof, gate_hit, steam, freeze, shatter, overload, storm, card_offer, card_pick, ui_move, ui_confirm, element_switch, boss_warning, boss_appear, win and lose.
   - They are **synthesised from code** by `tools/audio/make_sfx.py` (oscillators, seeded noise, filters, envelopes; 44.1 kHz mono). This departs from §2.7's MusicGen-for-everything plan. Reasons:
     - MusicGen is a music model, and short transients from it were unreliable in Assignment 2.
     - Synthesis is reproducible: two runs gave the same SHA-256 for every file.
     - Claude, who cannot hear, can shape synthesis by description and by measurement: peak, RMS and spectral centroid in this revision's notes, and no clipping.
   - Peaks are -16 to -7 dBFS.
2. **Music:** a loop generated with **MusicGen medium** through the Assignment 2 script (`tools/audio/musicgen_generate.py`), as §2.7 planned. The prompt was a light heroic medieval castle-defence march at 112 bpm, with lute and pizzicato, no vocals (`tools/audio/music_jobs.json`). It used seed 5101 and three candidates. Each was cut to 8 bars with `tools/audio/audio_tools.py loop`. **Candidate b1** is in the game *provisionally*: its tempo is 113.2 bpm and its seam jump is 0.0071 against a median step of 0.0037. b0 and b2 read as 75 bpm with larger seams. It plays at -12 dB, looped, for the whole session.
3. **Hookup** (presentation only; no rule reads it):
   - `game/sfx.gd` (Main/Sfx) maps the game's signals to effects. Each id has a minimum gap, and there are 10 voices; when every voice is busy, the oldest is cut so a new sound is never lost. Pitch varies ±5 % from its own RNG, so the game RNG is untouched.
   - `front/app_audio.gd` (App/Audio) plays the music, plus ui_move on a key-driven focus move and ui_confirm on Enter/Space at a button.
   - The Settings volume (Master bus) now controls audible sound.
4. **Test:** a new suite, `test_sfx.gd`, with 16 checks at 30, 60 and 144: every effect loads, each event asks for its sound, the gate hits are rate-limited, the voice limit holds with stealing, the game RNG is untouched, and the music loops.
   - The first run failed 6 checks. Headless audio never finishes a sound, so the 10 voices filled and later sounds were dropped. That is the same failure a busy real field would hit, so voice stealing was added rather than changing the checks.
   - One check of Claude's own compared the RNG across a `reset()` that reseeds it; it now reads the state just before the sound requests.
5. **Human check owed:** Rui listens (`evidence/a10-sound/listen.html`, keep or change for each sound and for the music candidate). Every sound is a first draft by description until he does.
6. **Checks:** the import is clean. Run-all gives 93 rows (90 + `test_sfx` at three rates), 0 not as expected, with the music in place: S11 "music file true, playing true". The real save folder is unchanged.

### Revision 31 — 2026-12-20, Endless set E (Codex-written instruction; Rui: "按照这个指令对游戏进行修改"; built by Claude)

Rui played R30 and handed Claude Codex's instruction `prompts/a10/revision-31-for-claude.md` (a copy of `Mimic-Keep-Revision-31-for-Claude.md`) with "按照这个指令对游戏进行修改，修改后应该就能够保持一个比较好的游戏平衡了". Sections 1-7 are implemented as written; section 8 is the acceptance and report. R26-R30 were committed first as the baseline (`b06feab`, Codex's recorded 99/99; Claude had not rerun them).

1. **Mimi's Blessing removed** (R26-R29): its state, levels, flat magic, all-element pulse, Multishot extra, claimant rule, HUD line and pause-note text. `game/volley.gd` and `tests/test_blessing.gd` are deleted (their subject is gone; the last Blessing run is in `evidence/a10-rev30`). A boss kill still gives one extra offer; the three-card rule, unlocks and the first-three-offers output guarantee are unchanged.
2. **Main and extra arrows** (`archer.gd`, `arrow.gd`, `scarecrow.gd`, `shield_scarecrow.gd`): arrow 0 of a release is the main arrow (a lone arrow, Multishot Lv 1's first, a fan's centre). The main arrow deals 10 or Sharp Arrows' 20 / 30 / 40 and full shock / conduction / chain. Every extra arrow deals 4 and 25 % of its shock, conduction and of each jump of the chain it starts (taken once); every other element effect is its own. Every arrow starts its own chain with its own visited list; Storm is not scaled. The main fire / ice arrow's first hit deals the Wildfire (18 / 36 / 54 within its radius) or Frost Nova (20 / 32 / 44 within 3.25 m) area damage once (no boss, no standing shield, not the struck enemy, iron half, flat, no status, no recursion).
3. **Cards** (`tuning.gd`, `run_mods.gd`): Sharp Arrows 20 / 30 / 40 on the main arrow; Blaze 8 / 12 / 16 per s, straw ignition 14 / 22 / 30; Wildfire and Frost Nova area values; Brittle 40 / 55 / 70 %; High Voltage shock 6 / 9 / 12 and conduction x1 / x1.25 / x1.5. Card texts follow, in metres. 17 cards, 47 levels.
4. **Card XP thresholds:** 5, 12, 20, 30, 40, 50 in one table, then each gap 2 more (62, 76, 92, 110, 130, 152 ...; i >= 6: 50 + (i - 5)(i + 6); the 47th is 2182). The Revision 23 / 26 overrides are folded in.
5. **Endless HP at spawn:** 1 + 0.08 x^2 / (x + 0.5) + q x^2, x = max(0, (t - 120) / 60), q 0.008 (0.004 for a slime), set once at spawn for ordinary enemies and summons of their own type.
6. **Natural spawns paid per enemy:** first group at 1 s, then `spawn_owed` drops by rate x delta / 60 per tick and a group comes whenever it is <= 0 (1 for straw / shield / iron, 3 for a slime pack); rate table 15 ... 285 per minute to 12:00, then +63 per minute. Every old interval function, member count, alternation and slow-down window is removed; bosses and summons are not paid for.
7. **Boss HP:** base x (1.15 + 1.10 k + 0.18 k^2), k = n - 1, nothing else.
8. **One presentation fix found by the tests:** the boss bar showed "403 of 402 HP" (350 x 1.15 is 402.4999... in floating point and the max was rounded); the max is now shown with ceili like the HP.
9. **Tests:** five suites rewritten as changed specs (`test_card_effects` A2 / A5 / A6 / High Voltage, `test_cards` C9 / C10 / R23 / a C8 fixture unpause, `test_modes` the Endless rules and a tick-by-tick replay of the per-enemy rate, `test_bosses` B1 / B5, `test_homing` H1 / H2); old values are in the comments and the first failures in `evidence/a10-rev31/first-failures/`. New `test_main_extra.gd` (20 checks) covers section 8's functional items: the 16 physical totals, card order, a boss kill changing nothing, extra arrows on their own, the brief's 20-jump case (main 22 / 14 / 9.8 / 6.86 / 4.802, extra 5.8 / 3.5 / 2.45 / 1.715 / 1.2005), area once, a threshold and a boss card on one tick (both, threshold first, 50 -> 62), no screen with a full pool, a restart clearing progress, no Blessing left.
10. **Gate:** import clean; run-all 99 rows, 0 not as expected, no SCRIPT / SHADER ERROR or "Failed loading resource" line and no other ERROR line in any log (`evidence/a10-rev31/run-all.txt`); the real save folder is unchanged (before / after snapshots). The encounters are unchanged: Encounter 1 and 2 right play lose 0 and wrong play 100 on all five seeds; Encounter 2 with the right elements and the wrong movement loses 56.23 on average, as in the R30 baseline the instruction gives.
11. **Endless re-measurement** (`tools/balance_r31.gd`, StrongBot every 12 ticks, the three pick orders, env 10001-10080 with the instruction's seed rule, 25 min cap; `evidence/a10-rev31/sim/`, `summary-main.txt`): 240 starts, median 407.5 s (6:47.5); first-boss kill 237/240, second encountered 234/240, second killed 164/234 (70.09 %), third encountered 100/240, fourth encountered 33/240, fourth killed 15/240 (6.25 %). Every figure equals the instruction's external E-set reference. By route: fire 448.7 s median, fourth kills 0/80; ice 376.1 s, 9/80; lightning 426.7 s, 6/80. 11 runs filled the pool naturally (ice 9, lightning 2) and lasted a median 158.6 s after it. No run reached the cap.
12. **Not run as a separate probe:** the instruction's 27 first hits across the three modes. The damage code has no mode branch (Endless HP is 1.0 before 120 s), and the per-type, per-element first hits are pinned in `test_enemy_table` / `test_elements` in one mode; both pass.
13. **The two comparisons (report only; no tuning, as the instruction says;** `evidence/a10-rev31/sim-compare/`, `summary-compare.txt`):
   - Multishot first vs last (env 10001-10020 per route): second-boss kills after meeting it 44/59 (74.58 %) vs 25/55 (45.45 %), a 29.12-point gap, above the 20-point reference. Equal to the instruction's figures. The runs record each run's total chain hits and arrows fired by kind (main / extra), not the jump hits of each extra arrow of a release; that attribution was not recorded.
   - Fire with lightning early ("firemix", the instruction's order; env 10001-10048): fourth-boss kills 21/48 against 0/48 for the original fire order (median survival 481.3 s vs 445.0 s). Equal to the instruction's figures.

### Revision 31 UI — 2026-12-20, Codex's art and interface package (Rui: "先将它的优化实现到现有的游戏当中"; merged by Claude)

While Claude built Revision 31, Codex (directed by Rui) made an art and interface pass in a separate copy and delivered `Mimic-Keep-UI-for-Claude.zip` (`Mimic-Keep-Art/Polish/`, SHA-256 in `evidence/a10-r31-ui/package-sha256.txt`). Its own description is kept as `evidence/a10-r31-ui/PACKAGE-README.md`.

1. **Merge rule** (the package's `manifest.json`): all 63 files were checked by SHA-256. Every local file equalled the package's "before" (its baseline was Claude's committed Revision 31), so every file was replaced by its "after" version, and all 63 now equal "after". No hand merge was needed.
2. **What changes on screen** (Codex's words, summarised): Blender-rendered archer, ordinary enemies (a shared pose atlas), the three bosses with walk, skill and gate-attack poses, a new wall and gate, a meadow background, a new Mimi with four expressions (it looks worried below a third of gate HP), an enamel element dial with three coins, a framed battle HUD (gate, timer and kills; boss portraits and segmented bars; shield durability), the card offer flying out of Mimi with level diamonds, and the title scene with the same Mimi and wall.
3. **What does not change:** rules, numbers, audio, settings, save path and `project.godot`. Claude read every changed line of the 15 scripts for writes to game state: the only ones are the existing pause, reset and take_card calls of the HUD and the run menus; the decorative motion uses its own random generators (Mimi's blink, the title's stars), never the game's.
4. **Sources:** the nine Blender 5.1.2 scenes, their Python builders and Codex's QA scripts are in `art-source/r31-ui/` (outside the Godot project, so they are not imported or exported). The 14 s preview video (10 MB, SHA-256 in `package-sha256.txt`) stays out of the repository; its stills and Codex's check list are in `evidence/a10-r31-ui/`. The earlier keep art (Revision 12, Claude's Blender script) remains in the project for compatibility; the running game uses the new images.
5. **Gate:** import clean (no ERROR line); run-all 99 rows, 0 not as expected, every row's pass and fail counts identical to the Revision 31 run, no SCRIPT / SHADER ERROR, "Failed loading resource" or other ERROR line; the real save folder unchanged. Human checks owed: Rui plays it (the dial, the card flight, Mimi's worried face, boss portraits), and the earlier layers (A5 shader and material, A6 particles, A7 animation) are looked at again on the new sprites before the freeze.

### Revision 32 — 2026-12-20, Rui's playtest of R31 with the new interface

Rui: "目前宝箱把门给挡住了……门的裂缝……其实已经看不见了……就直接通过表情来判断吧，把那个裂缝删掉。……关卡二……想要满血通关有点难。……可以把那个铁怪稍微往后挪一下，你自己决定一下往后挪多少。" (whole words in `prompts/a10/rui-playtest-notes.md`).

1. **Gate cracks off** (`game/keep_view.gd`): the two crack overlays (`keep_gate_1 / 2.png`, below 66 % and 33 % gate HP) are no longer shown, since the new Mimi stands in front of the gate. Mimi's face carries the state as before: worried and shaking below a third. The images stay in the project (unused).
2. **Encounter 2's iron appears at y 285** (was 290; `Tuning.ENC2_IRON_Y`). Claude's choice, measured with the encounter bots at 60 fps (`evidence/a10-enc2-iron/`): the right elements with the wrong movement lose 56.0-56.5 at 290, 44.5-45.0 at 285, 15.7-22.0 at 280, and 0 at 270, 260, 240 and 220. The who-first check (wrong movement loses at least 30 and at least twice the right play, on every seed) fails from 280 back, so 285 is the farthest back on the 5 px grid that keeps the teacher's who-first situation. Right play still loses 0; wrong elements still lose 100.
3. **Checks:** `test_encounter_bots`, `test_modes`, `test_presentation` and `test_cards` pass at 30, 60 and 144 with 285; the full run-all result is in `evidence/a10-enc2-iron/run-all.txt`.
4. **Gate:** import clean; run-all 99 rows, 0 not as expected, no ERROR lines; Encounter 2 wrong movement with the right elements 44.50-45.00 on the five seeds. The real save folder differs from the last snapshot only by Rui's own play (a Godot log at 15:41 and `save.json` at 15:45, before the import at 16:22 and the run-all that ended 16:47); nothing in it is newer than his session.

### Revision 33 — 2026-12-20, a piercing arrow drops its element look (Rui)

Rui, after replaying Encounter 2 at 285: "穿透箭后，不是把箭属性给取消了吗？但是剑的特效还在。应该在穿透之后把箭特效删掉。……马上把这个修改完，然后确认显示没有问题，然后就准备导出吧。" (Revision 19.2 made every enemy after a Pierce arrow's first take physical damage only; the arrow still looked elemental.)

1. **Change** (presentation only): `Arrow.element_spent` turns true when a Pierce arrow passes its first enemy and flies on; the sprite's tint goes back to white and the Trail and Head look nodes (`arrow_look.gd`, new `shows_element()`) draw nothing, so the arrow is the plain sprite. `element` itself and every rule are unchanged; an arrow without Pierce is freed at its hit as before.
2. **Checks:** two new checks in `test_main_extra` (a lightning Pierce arrow shows its tint, trail and head before its first hit and none after it, `element` still lightning; an arrow without Pierce is never marked spent): 22 passed at 60 fps. Full run-all in `evidence/a10-rev33/run-all.txt`.
3. **Seen** (Claude, `evidence/a10-rev33/captures/`, `tools/capture_rev33.gd`; scripted, held frames, not play): fire, lightning and ice Pierce arrows with their heads before the first hit; after it, three plain arrows between the first and second scarecrow, the first one's hit effects still playing.
4. **Encounter 2 at 285:** Rui replayed it; his later words: "在前置关卡2中我使用的正确的策略，但是切换箭的属性稍微慢了一些，所以导致最后扣了一点血" (right strategy; a little slow switching elements cost a little gate HP).
5. **Gate:** import clean; run-all 99 rows, 0 not as expected, no ERROR lines; the real save folder unchanged (before / after snapshots).


### Rui's final checks — 2026-12-20, on `d356dd0` (editor and exported build)

His words are in `prompts/a10/rui-playtest-notes.md`; in short (Claude's translation): the exported build plays almost
exactly like the original; Encounter 2 with the right strategy cost a little gate HP when he switched elements slowly;
in Endless he passed the second boss, then too many enemies piled up at the wall and he lost; no enemy walked back and
forth, bunched up, clipped or got stuck; the burning colour change and the embers and chips are visible on the new art;
every sound effect and the music are usable, none unpleasant (he had listened to all of them after Revision 25).
These close the human checks of Revision 25 (listening), Revision 31 UI (the A5 and A6 layers on the new art) and the
export. Still open: a new player (the A8 comment), the five capacities and the labour stage in his words.
