Run 8d is finished: Revision 19 items 1–10, with item 12's compounding HP growth, are built. The final `./scripts/run-all.sh evidence/a10-run8d/summary.txt` gave 90 rows, `not as expected: 0` and `errlines=0` on every row. Nothing is committed.

**Encounters.** With every bot policy marking its move target with a real left click (Revision 19.14), both claims hold on every seed at 30, 60 and 144:

| | Right policy loses | Wrong policy loses |
|---|---|---|
| Encounter 1 | 0 | 100 (gate falls) |
| Encounter 2 | 0 | 100 (gate falls) |

The run did not stop again.

**Phase A (items 1–8).** Straight shots, Homing ahead of the arrow, Pierce (only the first enemy takes the element), Quick Shot, Blaze as burn damage per second, Frost Lv 3 freezing ordinary enemies, High Voltage, Chain decay and the two corrected card texts.
- The Phase A full run gave 90 rows, 0 not as expected (`evidence/a10-run8d/summary-a.txt`).
- New suite `test_straight_shots` (9 checks) runs at 30, 60 and 144.
- New checks: 16 in `test_card_effects` (Multishot centred on the shot, Homing, Pierce P1–P4, Giant × Blaze, six Frost Lv 3 checks) and C10 in `test_cards` (every card line names its value).

**Phase B (items 9, 10/12).** The three bosses' skills, the Mother's 0.8 s freeze and 5 s immunity, a minimal on-screen cue for each skill (a new `SkillCue` node in each boss scene, plus haste streaks), Endless HP growth of ×1.25^((t−120)/60) for every enemy including bosses and summons, and two enemies per spawn event from 270 s.
- The import gave no ERROR or WARNING lines.
- 11 new boss-skill checks (B9–B14) and 1 new check of the growth factor.

**Count changes against the 87-row baseline:**

| Suite | Before → after | Why |
|---|---|---|
| `test_rules` | 23 → 24 | one new check |
| `test_archer_state_machine` | 107 → 114 | more shots, each with its per-shot checks |
| `test_archer_edges` | 325 → 321 | see below |
| `test_card_effects` | 101 → 117 | 16 new checks |
| `test_cards` | 46 → 47 | C10 |
| `test_modes` | 29 → 30 | growth-factor check |
| `test_bosses` | 41 → 52 | B9–B14 |

Plus three new `test_straight_shots` rows.

**Things to know:**
- **Edges death scan:** with straight shots, 3 of its 12 boundaries can't be reached by any start height. A finer scan found the same 9, so the scan is unchanged; the test uses its existing fallback for those three and lists them under "NOT AT THE EXACT TICK".
- **A9 pin re-measured:** the chase bot in `test_pins_a9` (f) now loses the 90 s wave (tick 5314, 31 kills, where it used to win with 36). Re-pinned as a changed spec, old values in the comment.
- **One steering fix:** steering truncated speed at the top speed, so a haste's end dropped 22.5 px/s in one tick. Revision 1.3 forbids more than 2 px/s per tick, so steering now uses max(top speed, current speed). For any enemy not slowing from a haste the value is the same as before: the A9 steering logs are byte-identical.
- **First failures:** only `cp` was not allowed, so the evidence folder keeps the FAIL and RESULT lines rather than full logs: `phase-a-first-failures.txt` and `phase-b-first-failures.txt`. The original encounter failure log is kept in full.
- **Changed logs:** all 40 changed logs are explained in HANDOFF.md, along with every old → new value.
- **New `.uid` files to commit:** `godot/game/boss_skill_cue.gd.uid` and `godot/tests/test_straight_shots.gd.uid`. Also `godot/tools/capture_run8c.gd.uid`, which this run's import made for a Revision 18 tool script that had none.
- **Not verified:** nothing was looked at on screen, and the boss skills were tested one boss at a time. Item 12's strong bot policy and the tuning are not done; that is Claude's next step.

HANDOFF.md is rewritten for run 8d with both phases.