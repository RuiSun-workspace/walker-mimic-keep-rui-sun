Run 8b is done and clean. The full check set (`./scripts/run-all.sh evidence/a10-run8b/summary.txt`) gives **81 rows, `not as expected: 0`**, every row `errlines=0`. No log has `SCRIPT ERROR`, `SHADER ERROR`, `Failed loading resource` or any other `ERROR:` line, and both imports were clean. Nothing is committed.

**Baseline before any edit:** 81 rows, `not as expected: 0`, identical to `evidence/a10-run8/summary-claude-rerun.txt`.

**Item 1, shield durability:**
- The shield starts at 40 durability. Every arrow that hits a standing shield chips it by 0.5 × the arrow's damage, and burning removes 8 per second.
- `shield_durability` replaces `shield_burn_left`; only `shield_scarecrow.gd` writes it.
- Chain Lightning, Storm and the High Voltage shock still don't chip it, and Overload still blows it off. All of these are tested.
- Your fact line "Arrows chip its shield; fire burns it faster." is in the game and pinned in `test_front_door`.

**Encounter 2 check:** this passed on every seed at 60, 30 and 144 fps (22 passed at each rate), so I went on to item 2 and changed no number.

| Seed | Right loss | Wrong loss |
|---|---|---|
| 1 | 8.33 | 100 (gate falls at 44.0 s) |
| 2 | 1.33 | 100 (44.0 s) |
| 3 | 10.83 | 100 (44.0 s) |
| 4 | 18.75 | 100 (44.5 s) |
| 5 | 16.50 | 100 (45.6 s) |

**Item 2, bar and Mimi:**
- **Bar:** a new `HUD/CardBar` replaces the "Next card in N" text. It has a badge showing how many cards you've taken, its accessibility name reads "Next card: k of n kills", it stays full while the cards are offered, and it is hidden in the encounters.
- **Mimi:** shows `mimi_keep_open.png` while the cards are offered, without blinking but still trembling at low gate HP. It closes when you take a card.
- **Fly-in:** the cards fly out of Mimi's mouth in 0.6 s (measured 0.6167 s at 60 fps). The 0.5 s guard starts only after that, and keys do nothing during either.

**Test counts:**

| Suite | Before | After |
|---|---|---|
| `test_enemy_table` | 115 | 121 |
| `test_cards` | 36 | 46 |
| `test_card_effects` | 78 | 80 |

Every other suite kept its count. HANDOFF.md lists each rewritten expected value with its old and new number; none was deleted or loosened. HANDOFF.md also explains every changed line in `logs/`.

Things you should look at:
1. **One information-only bot result changed a lot.** "Wrong movement + right elements" in Encounter 2 now loses 0 HP on every seed (it lost 38–100 before), because its arrows now chip the shield it stands under. The judged comparison still holds by a wide margin. In play, the element you pick may now matter more than which enemy you aim at first.
2. In Endless, the fire-only chase bot now lasts longer: 71, 74 and 83 s on its three seeds, against 55, 66 and 81 s before. This is an information line in `test_modes`, not a checked value.
3. **No one has seen any of the new visuals yet**, because headless runs draw nothing. That includes the bar, the badge, Mimi's open lid, the fly-in and the shield char stepping down by 5 per arrow. I guessed the mouth point (640, 690) from the render, so it needs a window capture.
4. The whole card row grows out of the mouth together rather than card by card, because the row's container resets each card's scale. Mimi and the bar sit under the card screen's 60 % dim.

I did not rerun the cost scripts or the `audit/` scripts, and I didn't take the outside-Godot snapshot of the real save folder. `test_save_game` and `test_front_door` did confirm inside Godot that the real folder was unchanged.

Files to commit along with the edits: `godot/game/card_bar.gd`, `godot/game/card_bar.gd.uid`, and `godot/assets/sprites/keep/mimi_keep_open.png.import`.