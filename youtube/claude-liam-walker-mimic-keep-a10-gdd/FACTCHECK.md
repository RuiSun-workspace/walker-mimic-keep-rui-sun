# FACTCHECK — Mimic Keep: Why It Is Specified That Way (A10 GDD film)

Every checkable claim in the narration, with its source in the repository (game source `d356dd0`, frozen). Checked by Claude
on 2026-12-20.

| Beat | Claim | Source | Status |
|---|---|---|---|
| B00 | the prompt is a reconstruction; 33 dated revisions | CHANGE-BRIEF.md (Revisions 1-33) | checked |
| B01 | two 90 s encounters, Endless with 17 cards and 3 bosses, save, keyboard front door, Windows export; teaching levels not built, hidden | README.md; GDD.md F-38; `godot/game/tuning.gd` (17 CARDS, BOSS_KINDS) | checked |
| B02 | 48 features: 27 tested, 14 implemented, 7 proposed; 16 goals human decision pending | GDD.md §14 status column (counted 2026-12-20), §5 | checked |
| B03 | fire on straw 10 + 6, burn 4/s; iron 2 + 20 with lightning; slime frozen 3 s; shield chips; damage-table test | `tuning.gd` (ARROW_DAMAGE, IGNITE_DAMAGE, BURN_DPS, IRON_PHYSICAL_FACTOR, IRON_CONDUCTION, FREEZE_DURATION, SHIELD_CHIP_FACTOR); `test_enemy_table` | checked |
| B04 | A8 review: too simple; Encounter 2: right play 0, right elements + wrong movement about 45, wrong elements 100; 5 seeds, 3 frame rates | the A8 comment (CHANGE-BRIEF.md §1); `logs/godot_test_encounter_bots_*fps.log` (44.50-45.00); take enc2 | checked, shown |
| B05 | R31 by Codex, built by Claude; Blessing removed; main and extra arrows; 240 starts, median 6:48, B4 kills 6 %; Rui's verdict; Multishot 29 points | CHANGE-BRIEF.md Revision 31; `evidence/a10-rev31/summary-main.txt`, `summary-compare.txt`; FRICTIONAL.md (Rui's words) | checked |
| B06 | ten promises and one "out"; 5 delivered, 5 changed promises + the save system changed; none dropped | GDD.md Appendix C; `pitch/PROJECT-BRIEF.md` (tag a8) | checked |
| B07 | crowd steering in one pass; every enemy incl. bosses and summons; audit: no enemy over top speed; about 11 µs dense vs 10 budget | `crowd_steering.gd`; `evidence/a10-audit/AUDIT.md` (+0.0000 px/s); PERFORMANCE.md; take crowd | checked, shown |
| B08 | the five save rules; tests for round trip, missing, corrupt, newer, unwritable; real save folder checked before and after | CHANGE-BRIEF.md §7; `save_store.gd`; `test_save_file`, `test_save_game`; `evidence/a10-*/real-save-folder-*.txt` | checked |
| B09 | Windows Desktop, Forward+; preset excludes tests and tools; 306 files; release with templates; Rui played it; not shown elsewhere | `godot/export_presets.cfg`; `evidence/a10-final-export/NOTES.md`, `pack-listing.txt`; Rui's words in `prompts/a10/rui-playtest-notes.md` | checked |
| B10 | the five capacities and their moments (Rui's choices) | FRICTIONAL.md, SOURCES.md (commits 1295b8f, 3109791, f54e58a, 439a670…b326c63; Revisions 21, 22, 32) | checked |
| B11 | the suggested prompt; no new-player tryout yet | TEST-REPORT.md (one playtester) | stated |
| B12 | who did what | SOURCES.md, labour-separation disclosure | checked |

**Note added after the render (2026-12-20, documents only; the film was not re-rendered).** After this film was
built, a friend of Rui's played both encounters on the shared export (TEST-REPORT "A10 new-player tryout", relayed by
Rui). B11's last line, "That is the test this project has not run yet", refers to the structured test it describes (a
new player told only the enemy facts, changing tactics on the second try, with a planned way to show it). The
friend's play was informal: no record of the briefing, a second try or gate HP. So that test is still not run, and
the line stands. B05's "the one human player" refers to Endless, which the friend did not report on.
