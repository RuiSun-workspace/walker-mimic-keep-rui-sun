# Run 6 plan: front door and card screen (planning only, no edits)

**Start-of-run check.** As you asked, I didn't start Godot. Today's result comes from `evidence/a10-run5/summary-claude-rerun.txt`: 69 rows, `not as expected: 0`, every row `errlines=0`. The build run would start with `./scripts/run-all.sh <scratchpad>/pre-summary.txt`, expect those same 69 rows, and edit nothing until it finishes. Run 5 broke that last rule.

**One conflict in the template.** It says to run tests through `./scripts/run-test.sh`, but CLAUDE.md says to use only `run-all.sh`, `run-one.sh` and `import.sh`. I'll follow CLAUDE.md. `run-one.sh` takes the same arguments.

## The finding that shapes the plan

Several earlier tests send real key presses to `main.tscn` alone. A focused menu button would change what those presses do:

- **`test_element_input` "paused"** presses P, Space, P. With a pause menu, Space (part of `ui_accept`) would press the focused Resume button, so the second P would pause again and the check fails.
- **`test_element_input` "after a loss"** presses Space after the loss and expects the element to stay ice. With an end screen, Space would press Retry and the element would reset to fire.
- **`test_modes._endless_bot_info`** has a bot firing in Endless. A card screen at 10 kills would pause the tree, `elapsed` would stop, and the loop would run until the timeout.

So my proposal is that **`main.tscn` alone behaves exactly as today**, and the new screens exist only when the game is launched from the title (Q1 below).

## 1. Scene structure

| File | Change |
|---|---|
| new `godot/front/app.tscn` + `app.gd` | The new `run/main_scene`. Children: `Title`, `EnemyCard`, `Settings` (each a CanvasLayer with its own script: `title_screen.gd`, `enemy_card_screen.gd`, `settings_panel.gd`). Owns the session's one `SaveStore`. It creates the store only in a normal launch, using the same check as `main.gd:73`; in a test session the test injects a path with `App.use_save_file(path)`. |
| `godot/project.godot` | Only `run/main_scene="res://front/app.tscn"`. The input map is unchanged. |
| new `godot/game/run_menus.tscn` + `run_menus.gd` | Pause menu, end-of-run buttons and card screen. `main.gd` instances it under itself only when `menus_enabled` is true. **`main.tscn` gets no new node**, so `test_scarecrow_walk_readback`'s printed instance id has no reason to move. |
| `godot/game/main.gd` | Additions below; nothing existing changes. |
| `godot/game/hud.gd` | Two guarded changes, below. |
| `godot/game/tuning.gd` | Stand-in card constants, named `CARD_STANDIN_*`. |
| `scripts/run-all.sh`, `README.md`, `HANDOFF.md` | 6 new rows (§8), a "Menus" section, the handoff. |

**Unchanged:** `main.tscn`, `save_store.gd` (its run-5 API is enough), the archer, arrows, enemies, steering, shaders, `teach/`, `run-test.sh`, and the previews.

**Additions to `main.gd`:**
- `menus_enabled := false`, written only by App before `add_child`. False means every line behaves as today.
- `use_save_store(store)`: a second entry point inside `main.gd` (still the only writer of `_save`), so a session has one store. This matters because a NEWER file must disable saving "for the whole session", and a second load would undo that.
- `signal title_requested`, `signal settings_requested`.
- Card state: `card_offer`, `cards_taken`, `next_card_kills` (read-only), plus `take_card(id)`. `reset()` clears it.

**How a mode starts.** Title button → `EnemyCard.show_for(mode)` → Start → App instances `main.tscn`, sets `menus_enabled = true`, injects the store, adds it to the tree, then calls `start_mode(m)`.

**How a run returns to the title.** Pause menu "Quit to title" or end screen "Title" → `game.title_requested` → App calls `queue_free()` on Main and shows the title. The audit's restart/title check then holds by construction: the next run is a new Main with all counters at 0.

**Previews: keep them unchanged.** `test_modes._previews` has 3 checks on them, and removing them would change an earlier count. Without menus they play as today. `enemy_playground` is also kept. All are excluded from export.

## 2. Screens

All controls are `Button`, `Label`, `HSlider` or `TextureRect`, each with an `accessibility_name` (the property exists: the run-1 log shows `= true (Godot 4.7.2-stable)`). There is no `draw_string`. Each screen grabs focus on open with `grab_focus.call_deferred()`.

| Screen | Controls, in focus order (★ = focused on open) | Esc |
|---|---|---|
| Title | `GameTitle` Label · `Level1`, `Level2` disabled Buttons "Level 1 — coming soon" (see note) · ★`Encounter1`, `Encounter2`, `Endless`, `Settings`, `Quit` Buttons · one record Label beside each encounter and Endless · `SaveWarning` Label | nothing (Q4) |
| Enemy card | `ModeName` Label · one row per enemy: `TextureRect` (that enemy's own sprite) + fact Label · ★`Start`, `Back` | back to title |
| Pause | the existing Banner ("Paused…") · ★`Resume`, `Restart`, `Settings`, `QuitToTitle` | resume (same as P) |
| End of run | the existing Banner text, unchanged (`test_modes` checks its start) · ★`Retry`, `Title` | nothing (Q4) |
| Settings | `SettingsTitle` Label · ★`MasterVolume` HSlider (0–1, step 0.05, ←/→) · `VolumeValue` Label "80 %" · `Back` | back; focus returns to the button that opened it |
| Card screen | `CardTitle` Label · ★`Card0`, `Card1`, `Card2` Buttons in a row (each has an icon TextureRect marked stand-in, a name and one line) · ←/→ **and A/D** move | ignored (the card must be chosen) |

**Level 1 and Level 2:** disabled, with `focus_mode = FOCUS_NONE` so ↑/↓ skip them. Disabled rather than hidden so the layout doesn't change in run 7. I'm not sure whether a disabled Button can still take keyboard focus in 4.7.2 by default; FOCUS_NONE settles it either way, and the test checks it.

**A/D on the card row:** Godot's default `ui_left`/`ui_right` are the arrow keys only, so the card screen handles `move_left`/`move_right` itself.

**Title records** (refreshed each time the title is shown):
- Each encounter: "Cleared, best gate 72 / 100" or "Not cleared yet".
- Endless: "Best 1:23".
- `SaveWarning` shows `store.warning_text()` for as long as the title is open. This is what your quit-and-relaunch check will look at.
- In-play warnings (unwritable at the end of a run) stay on the HUD for 10 s. When the HUD receives its store from App, it starts counting from the store's current warning count, so a load warning isn't shown again in the first run. Standalone behaviour is unchanged, so `test_save_game` G5 still holds.

## 3. Input routing: one key press does one thing

| Key | Gameplay | Pause / card screen | End screen | Title / enemy card / settings |
|---|---|---|---|---|
| Space | `element_next` → archer | `ui_accept` on the focused button | Retry | confirms the focused button |
| Enter | – | confirms | Retry | confirms |
| R | – | – | `main.gd` restart (as today) | – |
| Esc / P | `hud.gd` pauses | P/Esc resume from the pause menu; ignored on the card screen | – | Esc = back (settings takes Esc and P in `_input` and marks them handled) |

**Why one press cannot do two things:**
- GUI input runs before `_unhandled_input`, and a focused Button takes `ui_accept`.
- The archer is under `World`, so it gets no input while the tree is paused (pause and card screens) or after the run ends (`World` disabled). The enemy card and title are shown before a Main exists.
- Every screen hides when it closes, and hiding a control releases its focus. So in gameplay nothing has focus, and Space reaches the archer.
- `is_action_pressed` ignores echoes and releases, so it doesn't matter whether a Button fires on press or on release. I'm not certain which it does in 4.7.2, so the test sends press and release in separate frames as well as together.

**`get_tree().paused` keeps a single writer: `hud.gd`.** It gets `set_paused(bool)`, and `run_menus.gd` (Resume, Restart, Quit to title, opening and closing the card screen) calls it. Quit to title unpauses before Main is freed. App never writes `paused`.

## 4. Card flow (Endless only, stand-ins for T1/T2)

- **Threshold (stand-in):** a card every 10 kills (`CARD_STANDIN_EVERY := 10`).
- **Flow:** in the tick after the kill count reaches the threshold, Main fills `card_offer`. The HUD opens the card screen and pauses. Space or Enter calls `take_card(id)`, and play resumes.
- **Stand-in pool.** Every card changes only state `main.gd` already owns:
  - "Mend (stand-in)": gate +20, capped at `GATE_HP`.
  - "Breather (stand-in)": the next spawn waits 5 s longer.
  - "Thick gate (stand-in)": the gate takes 25 % less damage. The factor defaults to 1.0, and `amount * 1.0` is exact, so nothing changes without the card.
  - Tier 2, "Mend II (stand-in)": gate +40, offered only after Mend is taken.
- **Draw:** the first three available cards in pool order. There is no rng, so Endless's spawn sequence is untouched. When fewer than one card is left, no screen opens.
- **Scope:** no cards in the encounters, or when menus are off.
- **Reset:** a restart clears `cards_taken` and sets the next threshold back to 10. Quit to title frees Main.

## 5. Settings and pause

**Volume:**
- Each slider change calls `store.set_master_volume(v)`, which writes only when the value changes (§7).
- `App/Settings` is the **only** writer of the Master bus: `AudioServer.set_bus_volume_db(0, linear_to_db(v))`. It applies the saved value at startup. The pause menu's Settings button emits `settings_requested`, and App shows the same panel above the run (PROCESS_MODE_ALWAYS). There is one panel, not two writers.
- The test reads `AudioServer.get_bus_volume_db(0)`.
- Two unknowns to probe: whether the headless dummy audio driver keeps the bus volume, and what is stored for 0 (`-inf` dB). If 0 is a problem I'd also mute the bus.

**Pause:**
- **Stops** (INHERIT under the paused tree): steering, enemy walking, status timers, burning, the run clock, spawning, arrows, the archer cooldown, effects.
- **Runs:** HUD, run menus, Settings, and `SteeringDebug` (drawing only).
- **Records nothing when abandoned:** Restart from the pause menu calls `reset()`, and Quit to title frees Main. Neither reaches `_end()`, so `record_run` is never called.

## 6. Tests (new suites, 30/60/144, real `InputEventKey` through `Input.parse_input_event`)

**`test_front_door.gd`:** instances `app.tscn` with a save path injected under `../scratch-home/save-tests/test_front_door/`.

| Check | Brief rule |
|---|---|
| Each screen's focus owner after opening is ★ | §2.7 |
| Every Button, Label, HSlider and TextureRect in every screen has a non-empty `accessibility_name`; no screen script's source contains `draw_string` | §2.7 |
| ↓/↑ focus order printed and matched; Level 1/2 skipped and disabled | §2.7 |
| Path: title → Enc 1 → card (lists scarecrow and slime) → Start → PLAYING, ENCOUNTER_1 → P → pause → Enter resumes → Esc → Quit to title → title shown, Main freed, not paused, no enemies in the group → Endless → loss (printed fixture: scarecrows at the wall, archer disabled) → end screen → Retry → PLAYING, elapsed 0 → loss → Title → title shows the saved Endless best = `elapsed` | §2.5, §2.7, §7 |
| Space on title, enemy card, pause menu and end screen confirms the focused button only; the element is unchanged afterwards; Space in gameplay then switches it; no focus owner during play; `ui_accept` contains Space (printed) | §2.1, §10.5 #1 |
| Volume: ← twice → 0.9 in the store and on reload, 2 writes, bus dB ≈ `linear_to_db(0.9)`; opening and closing with no change → no write; also from the pause menu | §7, §2.7 |
| Pause freezes elapsed, enemy position and HP for 120 ticks; Restart or Quit from the pause menu leaves the file's bytes and `write_count` unchanged | §7, §10.5 #3 |
| The real save folder is unchanged (the `test_save_game` method with `REAL_APPDATA`) | Revision 6.9 |

**`test_cards.gd`:**
- Fixture: Endless, menus on, archer at x 640, scarecrows spawned one at a time at (640, 200), gate damage off.
- At 10 kills the screen opens: paused, elapsed frozen, offer is [Mend, Breather, Thick gate].
- D and → move focus; Enter takes the card; play resumes.
- Space tapped 5× on the screen takes exactly one card, and the element is unchanged (§10.5 #1).
- At 20 kills, the offer excludes the taken card and includes Mend II if Mend was taken.
- Mend's effect is exact.
- Encounter 1 with menus on: more than 10 kills, no screen.
- A restart clears the card state.

The audit needs only `App.game` (read-only; null at the title), `App.screen()` (StringName) and the existing public state. To rerun the NOT TESTED line it keeps references to the enemies, arrows and effects before Quit to title and checks `is_instance_valid` afterwards.

## 7. Earlier logs

- **Expected to stay identical:** with menus off, `main.tscn`, the input map and every earlier code path are unchanged, and no test reads `run/main_scene` (I searched).
- **Proof:** `grep -v 'test_front_door\|test_cards' summary.txt | diff - evidence/a10-run5/summary.txt` should print nothing, giving 75 rows.
- **Known noise:** `test_encounter_bots`' `INFO wall clock` line.
- Any other log diff gets explained before it is accepted.

## 8. Questions for you (I haven't chosen these)

1. **Menus only when launched from the title.** `main.tscn` alone and the previews keep today's banner, with no pause menu, end buttons or cards. The alternative is menus everywhere, which needs fixture changes to two `test_element_input` checks and to `test_modes`' Endless bot. My recommendation is menus only from the title.
2. **Guard against an accidental card pick.** If Space is pressed right as the card screen opens, it takes a card. The brief doesn't cover this. I'd ignore input for 0.5 s after the screen opens.
3. **Enemy fact lines are your words** (§2.5, facts not tactics). My drafts:
   - Scarecrow: "Straw. Catches fire."
   - Wooden shield: "Its shield stops arrows until the shield burns away."
   - Iron: "Fire and plain arrows barely hurt it."
   - Water slime: "Very fast, comes in threes, does not burn."
   Should conduction ("lightning runs through iron and water") count as a fact?
4. **Esc on the title and on the end screen:** I'd have it do nothing, rather than Quit or Title, to avoid quitting or skipping by accident.
5. **Stand-in threshold and pool:** every 10 kills, with Mend, Breather, Thick gate and Mend II as in §4, all labelled stand-in.
6. **Volume writes on every slider step** (at most 20 writes from 1.0 to 0). That's how I read "when the volume changes". The alternative is one write when Settings closes.