# FACTCHECK — Mimic Keep: The Finished Game (A10 walkthrough)

Every checkable claim in the narration, with its source in the repository (game source `d356dd0`, frozen) or in the capture
notes (`capture/`). Checked by Claude on 2026-12-20.

| Beat | Claim | Source | Status |
|---|---|---|---|
| B00 | the prompt is a reconstruction | labelled CONSTRUCTED on screen | stated |
| B01 | title, two 90 s encounters, Endless with cards and bosses, a save file, a Windows export; captures are scripted input | README.md "Assignment 10 — final build"; `evidence/a10-final-export/NOTES.md`; `build/capture_a10_film.gd` | checked |
| B02 | keyboard menus, focus on the first button, Up/Down and Enter; an enemy card of facts before each mode | `godot/front/title_screen.gd` (focus_later), `test_front_door` (30/60/144); capture take front 0:00-0:13 | checked, shown |
| B03 | the archer fires on their own and leads moving targets; left click marks; Space cycles fire → lightning → ice; slimes fast, packs of 3; ice freezes a slime 3 s; a frozen slime deals no gate damage; lightning conducts +10 on a slime | `godot/game/archer.gd` (lead_point, auto_target); `tuning.gd` (ELEMENTS, SLIME_SPEED 130, PACK_SIZE 3, FREEZE_DURATION 3.0, SLIME_CONDUCTION 10.0, "0 while frozen"); take front 0:34-0:52 | checked, shown |
| B04 | 90 s held, gate untouched: a win; Retry or Title; the title shows encounter 1 cleared with its best gate HP | capture note "end state 1 gate 100.0"; take front 1:33-1:43 (title: "Cleared, best gate 100 / 100") | checked, shown |
| B05 | Encounter 2: two wooden shields and an iron; fire burns a shield; the iron appears after a warning; lightning hurts iron (2 + 20); the right element and order keep the gate whole | `tuning.gd` (ENC2_GROUP_TIMES, ENC2_IRON_Y 285, ENC2_IRON_WARN 1.5, IRON_CONDUCTION 20); capture note enc2 "end state 1 gate 100.0"; `test_encounter_bots` | checked, shown |
| B06 | kills fill the bar; Mimi offers three cards, chosen by keyboard; Escape pauses: resume, restart, settings, quit | `game/card_bar.gd`, `run_menus.gd`; take endless 1:09-1:21 (card chain_lightning at frame 2192, pause 2203, resume 2282) | checked, shown |
| B07 | F3 shows the steering; seek + separation; velocity change capped per tick; drives every enemy type, bosses included | `godot/game/steering.gd`, `crowd_steering.gd`, `steering_debug.gd`; `evidence/a10-audit/AUDIT.md`; take crowd 2:06-2:22 (F3 on from frame 1630) | checked, shown |
| B08 | a boss every 2:30; three bosses each summon their own kind; each has an element weakness; the bar names it | `tuning.gd` (BOSS_EVERY 150, BOSS_KINDS, summon settings); `test_bosses`; take endless 2:51-3:04 (Iron Colossus bar and its "Chilled" note) | checked, shown |
| B09 | fire only, chasing: slimes reach the wall, the gate falls; Retry restarts at once | capture note fail "end state 2 gate 0.0 at 54.88 s", "retry"; take fail 0:54-1:05 | checked, shown |
| B10 | a new process reads the save file; encounter 1 still cleared; version first, newer never overwritten, temp file then rename | take relaunch (a separate Godot process, same capture-only user data); `godot/game/save_store.gd`; CHANGE-BRIEF.md §7; `test_save_file`, `test_save_game` | checked, shown |
| B11 | steering about 11 µs per enemy dense, budget 10; balance numbers from a simulated player; fun untested beyond Rui | PERFORMANCE.md (10.87 / 11.01 / 11.16); `evidence/a10-rev31/summary-main.txt`; TEST-REPORT.md | checked |
| B12 | the suggested change (prefer the running slime) | `evidence/a10-audit/AUDIT.md` F1 (48 of 759 ice shots, 6.3 %) | cited |
| B13 | who did what | SOURCES.md, labour-separation disclosure | checked |
