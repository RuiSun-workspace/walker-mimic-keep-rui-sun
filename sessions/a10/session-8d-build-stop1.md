I stopped run 8d in Phase A, as you instructed: Encounter 2 no longer meets its claim on seed 4. I changed no encounter number, bot movement policy or check, and committed nothing.

**Baseline.** `./scripts/run-all.sh evidence/a10-run8d/baseline.txt` gave 87 rows and `not as expected: 0`. It is identical to `evidence/a10-rev18/summary.txt` (`git diff --no-index` printed nothing).

**The failure.** I put in the Phase A game code (items 1–8) and the bot's new element choice (Q17), then ran `./scripts/run-one.sh test_encounter_bots.gd 60 600`. It exited 1 with 21 passed and 1 failed:

```
FAIL E2 seed 4: right loss 50.08 <= 0.5 x wrong loss 100.00 (= 50.00)
```

| Encounter 2, gate HP lost by the right policy | seed 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| committed code | 8.33 | 1.33 | 10.83 | 18.75 | 16.50 |
| straight shots | 44.42 | 49.75 | 47.33 | **50.08** | 47.08 |

- **Still holding:** Encounter 1 passes on every seed: the right policy loses 0, and fire only loses the gate at 35.9–38.2 s. The Encounter 2 wrong policy still loses the gate on every seed.
- **Telling result:** the printed cell "wrong movement + right elements" (stand under the nearest shield and stay) loses 0 on every seed. So it is the right policy's walking that now costs the gate HP.
- **Likely cause, not measured:** while the bot walks from shield to shield and then to the iron, every straight arrow flies up an empty column. Before, the cone aim hit the nearest enemy wherever it was. Shields and irons now fall 1–3 s later in the log.
- **Failing log kept:** `evidence/a10-run8d/first-failures/godot_test_encounter_bots_60fps.log`.

**State of the working tree (not green, do not commit).**
- **What is in:** the Phase A game code is in `archer.gd`, `arrow.gd`, `scarecrow.gd`, `water_slime.gd`, `iron.gd`, `shield_scarecrow.gd`, `straw_giant.gd`, `run_mods.gd` and `tuning.gd`. The bot's element choice is in `encounter_bot.gd`.
- **What isn't:** none of the planned test rewrites, the new `test_straight_shots` suite, its `run-all.sh` entry, the Phase A `run-all`, Phase B or the import. The test_straight_shots draft is only in my scratchpad, not in the project.
- **Untested:** only `test_encounter_bots` at 60 was run on this tree. From reading the code, the other suites in the plan's changed-spec table will fail until they are rewritten.
- **New `.uid` files:** none, because no script was added to the project.
- **Changed logs:**
  - `logs/godot_test_encounter_bots_60fps.log` is now the failing run's log.
  - From the baseline run, `test_bosses` at 30/60/144 differ only in B6's INFO line listing the boss offer's cards; B6 doesn't seed the card generator, so the cards change from run to run.
  - From the baseline run, `test_encounter_bots` at 30/144 differ only in the wall-clock line.
- **HANDOFF.md** is rewritten for this stopped run with all of the above.

**Decision needed.** §5 says a failing claim is answered by a dated revision with the failing log kept, never by weakening the claim. Three ways forward:
1. Revise the bot's Encounter 2 right movement for straight shots, for example stay under each shield until it burns, then stand under the iron. This changes a printed fixture from Revision 4.5, so it needs a revision.
2. Change an Encounter 2 number in a revision.
3. Have the encounter bots mark their target with the mouse, as the L9 check in `test_target_lock` already does for a player.

My recommendation is option 3, or option 1. Both keep the rule Rui chose and the encounter numbers, and option 3 plays the way Rui said he plays. Once you choose, the run can continue from this tree.