# Assignment 10 — final test report (game source `d356dd0`)

Run by Claude Code on 20 December 2026 · Windows 11 Home (10.0.26300) · Godot **4.7.2.stable.official.ed1daf0bf** ·
**Forward+** (Vulkan 1.4.303, NVIDIA RTX 3070 Laptop GPU). Every command runs from the repository root in Git Bash
through the wrappers in `scripts/` (they point `user://` at `../scratch-home`). Human checks are Rui's; where his own
words are not yet recorded the row says so. Later revisions of this file change documents only.

| Check | Evidence | Result |
|---|---|---|
| Clean clone | `git clone` of the repository, checkout `d356dd0`, into `../a10-check-1730`: `./scripts/import.sh`, `git status --short`, `timeout 120 godot --headless --path godot --quit-after 120`, `./scripts/run-all.sh` ([evidence/a10-final-clone/](evidence/a10-final-clone/)) | `godot --version` 4.7.2.stable.official.ed1daf0bf; import exit 0 with no ERROR line; `git status --short` empty after the import (every `.uid` is committed); main-scene run exit 0, no ERROR; run-all 99 rows, 0 not as expected, no `SCRIPT ERROR`, `SHADER ERROR`, `Failed loading resource` or other `ERROR:` line in any log of the clone |
| Teaching package | the last 12 rows of the same clone run-all (`GODOT_PROJECT=teach/solution` and `teach/starter`) | `teach/solution`: all six checks pass; `teach/starter`: the five exercise checks fail on assertions (exit 1, no script error) and `smoke_scenes` passes, as designed |
| Renderer | Forward+ throughout; no renderer switch (desktop export) | The earlier look checks stand (A5 controlled values, A6 on-screen verdicts). The Revision 31 art replaced the sprites the A5 burning tint and the A6 particles sit on. Rui, on the new art: "变色和火星碎屑看得出来" (translation: the colour change and the embers and chips are visible.) |
| Game-AI element | `test_steering_rules`, `test_pins_a9` (30/60/144), `test_steering_scenarios`, `test_steering_game` (60), `test_enemy_steering`, `test_chill_steering` (30/60/144) in run-all; the audit [evidence/a10-audit/AUDIT.md](evidence/a10-audit/AUDIT.md) (real spawning, arrows and elements for minutes, every type, 30/60/144) | all pass (run-all below). Audit: no enemy over its own top speed (+0.0000 px/s), velocity limit held, a frozen slime moved 0.000 px, a mid-fight restart leaves nothing; finding F1 (6.3 % of ice shots went to an already frozen slime while another ran) kept by Rui's decision (CHANGE-BRIEF Revision 3) |
| HUMAN CHECK: play against it | Rui's own play since run 2, the final build included | Rui: "我没有发现敌人出现来回走、挤成一团、穿模卡住等等这种怪异的情况。" (translation: he saw no enemy walking back and forth, bunching up, clipping through others or getting stuck.) |
| Persistence | `test_save_file` (60) and `test_save_game` (30/60/144): round trip, missing, corrupt, newer-version and unwritable files, version read first, temporary file then rename; the real save folder unchanged (`test_save_game`, and before/after snapshots of `%APPDATA%\Godot\app_userdata\Mimic Keep` around every A10 round, e.g. [evidence/a10-rev33/](evidence/a10-rev33/)) | all pass; the real folder was changed only by Rui's own play. HUMAN CHECK (quit, relaunch, confirm): Rui, 2026-12-17, "重开后记录还在" (`prompts/a10/rui-playtest-notes.md`) |
| The whole game | Rui's sessions of the final build (both encounters and Endless, editor and exported build) | Rui: "导出版的游玩体验和原版游戏几乎没有区别，我玩了两个前置关卡和无尽模式，在前置关卡2中我使用的正确的策略，但是切换箭的属性稍微慢了一些，所以导致最后扣了一点血。然后在无尽模式中，我通过了第二个 boss，但是，在击杀第二个 boss 后，城墙前面堆了太多的怪，我没有处理掉这些怪，然后最终输掉了游戏。" (Claude's translation: the exported build played almost exactly like the original; he played both encounters and Endless; in Encounter 2 he used the right strategy but switched elements a little slowly and lost a little gate HP; in Endless he got past the second boss, but after killing it too many enemies piled up in front of the wall, he could not clear them, and lost.) The layers seen in it: the elements and reactions, the steering crowd, the new art over the A5 tint and A6 particles (row above), the sound (Rui: "声音、音效和背景音乐整体都可以用，没有非常难听的。我在你添加音效之后就已经听了所有的音效，确认是都可以的。" (translation: the sound effects and the music are usable overall, none unpleasant; he listened to every effect after they were added and confirmed all of them.)), the menus and the save (rows below) |
| Menu | `test_front_door` (30/60/144): start, play, pause and quit by keyboard alone, focus on open, every control's accessible name printed | pass. Rui, 2026-12-17, keyboard path: "都顺利、看得清". No screen reader was tried |
| Export | [evidence/a10-final-export/NOTES.md](evidence/a10-final-export/NOTES.md): `--export-pack` (306 files; nothing from tests/, tools/, previews/, audit/; no credentials, .blend, .mp4 or .log), `--export-release` with the 4.7.2 templates, SHA-256 (`MimicKeep.exe` d34d36f3…0562, `MimicKeep.pck` 3d859a7b…51bf4), headless and windowed launches | exit 0 throughout. 2 of 4 windowed launches on the Dummy audio driver print an exit-time "resources still in use" error (the music's Ogg playback); none with the real driver. Rui played the exported build: "导出版的游玩体验和原版游戏几乎没有区别" (translation: almost no difference from the original). Served: a local Windows executable, no server |
| Frame budget | [PERFORMANCE.md](PERFORMANCE.md): the A6 particle cost script and the A9 steering cost script on the final build | see PERFORMANCE.md |
| Pitch ledger | [GDD.md](GDD.md), Appendix C | see GDD.md |
| Human playtest | Rui's sessions, in his words in `prompts/a10/rui-playtest-notes.md` (every round since run 1) | Rui, plus one new player (a friend of Rui's, relayed by Rui, 2026-12-20: both encounters cleared; see "A10 new-player tryout") |

**Run-all on the final source** (working copy, [evidence/a10-rev33/run-all.txt](evidence/a10-rev33/run-all.txt)): 99 rows,
0 not as expected; no `SCRIPT ERROR`, `SHADER ERROR`, `Failed loading resource` or other `ERROR:` line in any log.

**The two encounters** (`test_encounter_bots`, 5 seeds each, 30/60/144): right play loses 0 gate HP and wrong play 100
in both; in Encounter 2 the right elements with the wrong movement lose 44.50-45.00 (who goes first matters).

**Endless** (simulated, not a playtest; `tools/balance_r31.gd`, 240 starts, [evidence/a10-rev31/summary-main.txt](evidence/a10-rev31/summary-main.txt)):
median survival 6:47.5; first boss killed 237/240; second met 234/240 and killed 164/234; third met 100/240; fourth met
33/240 and killed 15/240.

**Inspect-and-revise cycles driven by an observation** (each in CHANGE-BRIEF.md):
- Revision 32: Rui found Encounter 2 hard at full HP. Claude measured the iron's start at 290, 285, 280, 270, 260, 240
  and 220 (`evidence/a10-enc2-iron/`): wrong movement cost 56, 45, 16, then 0 gate HP, so 285 is the farthest back
  that keeps the who-first situation.
- Revision 33: Rui saw a Pierce arrow keep its element look after its element was spent; the look now drops (captures
  in `evidence/a10-rev33/captures/`).
- Revision 31: the boss-bar test showed "403 of 402 HP" (350 × 1.15 is 402.4999… in floating point); the max now uses
  ceili.
- Revision 22: first-ignition damage broke the Encounter 2 who-first check (6 < 30); the iron's start moved to 290.

**What these checks do not show:** that the game is fun or fair for players other than Rui and one friend; more than one
new player's tactics in the encounters (one tryout, relayed, below); the other machine's details (the export ran there
by Rui's report only); anything about a
screen reader; the balance for people (the Endless numbers come from a simulated player).

---

# A10 rehearsal on 20 December 2026 · R30

Prepared by Codex on Windows with Godot 4.7.2 Forward+. This is an isolated working-tree rehearsal based on f79da8f. It is not a clone of the final course tag. Current results and harnesses are in [evidence/a10-rev30](evidence/a10-rev30).

## A10 new-player tryout (HUMAN CHECK, one participant, relayed by Rui, 2026-12-20)

| | |
|---|---|
| Who | a friend of Rui's who had not played Mimic Keep; quoted anonymously with Rui's OK ("可以匿名引用") |
| Build | the shared Windows export `build/Mimic-Keep-Windows-d356dd0.zip` (game source `d356dd0`), run on the friend's own computer (Rui: "我发的 zip，在他自己电脑上"); that machine's details were not recorded |
| What | Encounter 1 and Encounter 2 |
| Result | both cleared (Rui: "两关都通关了"); gate HP was not reported |
| How recorded | Rui relayed the friend's words in Chinese; the translation is Claude's |

The friend's words, as Rui relayed them:

> "第一关我一开始让角色自动攻击，后来发现史莱姆跑得太快了，所以我会优先使用雷箭打史莱姆，再处理稻草人。"
> (Encounter 1: "At first I let the character auto-attack. Then I found the slimes ran too fast, so I put
> lightning arrows on the slimes first and dealt with the scarecrows after.")

> "第二关我发现铁人很难打，所以先用火箭点燃两边的木盾稻草人，再使用电箭攻击铁人。"
> (Encounter 2: "I found the iron one hard to beat, so I first used fire arrows to light the shield scarecrows on
> both sides, then used lightning arrows on the iron one.")

> "整体感觉第一关比较考验反应速度，第二关同时考验攻击顺序，策略还有反应速度。"
> ("Overall, the first level mostly tests reaction speed; the second tests attack order, strategy and reaction
> speed together.")

**Against the designed plans** (CHANGE-BRIEF.md §5 table; the bot policies in `godot/tests/encounter_bot.gd`):

- **Encounter 2 matches the designed right plan.** The brief's right plan is "fire each wooden shield once, then go
  to the iron with lightning". The friend found that order without being told, and said why (the iron is hard to beat).
- **Encounter 1 does not match it.** The designed plan freezes each slime with ice (`e1_right`: an unfrozen slime gets
  ice, a frozen one lightning, everything else fire). The friend changed tactics for the slimes and said why (too
  fast), but used lightning, not ice, and still cleared. A slime has 50 HP and a lightning arrow deals 10 physical
  plus 10 conduction, so three arrows kill one; nothing forced the freeze. This agrees with Rui's own note of
  2026-12-19 that with Chain Lightning he did not need ice for the slimes. The game was frozen at `d356dd0`, so
  nothing was changed.

**What this shows:** one new player changed tactics in both encounters and explained why (the instructor's A8
request, GDD G-03), and the export ran on a second computer by Rui's report. **What it does not show:** more than one
player; gate HP, time or mistakes (not reported); whether the friend read the enemy fact cards; Endless; the other
machine's hardware or Windows version.

## Scope and reproduction

Run from the repository root in Git Bash with Godot 4.7.2 on PATH. See scripts/run-all.sh for every file, timing mode and timeout. The first script imports godot, teach/solution and teach/starter. The scratch environment protects the Windows save folder. Use a separate scratch path for other systems.

```bash
source scripts/scratch-env.sh
./scripts/import.sh ../import.log
timeout 120 godot --headless --path godot --quit-after 120
./scripts/run-all.sh ../checks.log
```

The rehearsal ran the same 99 manifest rows through scripts/run-test.sh in parallel groups, keeping save fixtures serial per suite, with the game's real user data checked before and after. See [summary](evidence/a10-rev30/summary.log.txt) and [runner result](evidence/a10-rev30/finalqa.log.txt). Five starter assertions are intentional exercise failures. The other 94 rows should exit zero. The first clean import originally failed to load a default font before the importer generated it. UI layers now resolve Fredoka after import, and the clean first import recorded zero errors. The first UI prototype also missed accessible row names and body weights. The title and presentation checks were rerun following fixes.

## Supplemental probes

Run the following with scratch APPDATA after the import above. Set PROBE to the absolute path of evidence/a10-rev30 (pwd -W under Git Bash). The external scripts use the game's project and are excluded from the export. The last command requires a graphical device. Its images are staged fixtures captured from the Godot viewport, using a silent audio device. They are not evidence of a live play session.

```bash
PROBE="$(pwd -W)/evidence/a10-rev30"
godot --headless --path godot --fixed-fps 60 --script "$PROBE/card_layout.gd"
godot --headless --path godot --fixed-fps 60 --script "$PROBE/scroll.gd"
godot --headless --path godot --fixed-fps 60 --script "$PROBE/homing_probe.gd"
godot --headless --path godot --fixed-fps 10 --script "$PROBE/endless_probe.gd" -- fresh30 1901 4 12 1500 fire
godot --path godot --audio-driver Dummy --fixed-fps 60 --script "$PROBE/viewports.gd" -- "$(pwd -W)/../viewports"
```

The layout probe checked all 47 level descriptions and comparisons. The scroll probe exercised Page Down and Page Up at full cards and the end-screen retry. Automated sound assertions use the Dummy driver. No speaker, human listening or screen-reader verdict was recorded.

## Endless batches

Repeat the survival command with fire, ice and lightning. Each invocation in the 300-run matched sample started four consecutive seeds, stepping from 701 through 797. The 96-run UI build replication stepped from 1901 through 1929. Each seed initializes the spawn, boss and card streams. The physics tick is 60 Hz and the StrongBot acts every 12 ticks. Time excludes real deliberation on choices. These are pick priorities and element policies, not exclusive elements. Every regular run ended at gate loss before 1500 simulated seconds. Combined, the 396 starts had median survival 411.32 s, 390 first kills, 294 second kills in 390 encounters, 145 third encounters, 49 fourth encounters and 24 fourth kills. Second encounters (98.5%) and conversion (75.4%) slightly exceeded their targets. Fourth kills account for 6.1% of starts. See the [CSV](evidence/a10-rev30/runs.csv) and [breakdown](evidence/a10-rev30/balance.txt).

```text
Stats: N, median seconds, four kills/seen, median cards at 120/150/240/360 among survivors, full during play, capped
fresh30 [96, 409.74, '92/96', '72/92', '13/31', '6/11', 5.0, 6.0, 9.0, 15, 1, 0]
fire [32, 410.22, '30/32', '23/30', '3/11', '1/2', 5.0, 6.0, 9.0, 15.0, 0, 0]
ice [32, 383.95, '30/32', '22/30', '4/6', '4/4', 5.0, 6.0, 9.0, 15, 1, 0]
lightning [32, 437.1, '32/32', '27/32', '6/14', '1/5', 5.0, 6.0, 9.0, 15.0, 0, 0]
final29 [300, 412.69, '298/299', '222/298', '42/114', '18/38', 5.0, 6, 9.0, 15, 1, 0]
fire [100, 416.27, '100/100', '75/100', '14/38', '2/13', 5.0, 6.0, 9.0, 15.0, 0, 0]
ice [100, 373.0, '98/99', '64/98', '14/24', '10/12', 5.0, 6, 9.0, 15.0, 1, 0]
lightning [100, 453.16, '100/100', '83/100', '14/52', '6/13', 5.0, 6.0, 9.0, 15, 0, 0]
full29 [8, 769.05, '8/8', '8/8', '8/8', '8/8', 47.0, 47.0, 47.0, 47.0, 8, 0]
allcards [8, 769.05, '8/8', '8/8', '8/8', '8/8', 47.0, 47.0, 47.0, 47.0, 8, 0]
rush28 [72, 390.02, '71/72', '58/71', '0/0', '0/0', 5.0, 6.0, 9, 15, 0, 47]
fire [24, 390.02, '23/24', '20/23', '0/0', '0/0', 5.0, 6.0, 9, 15, 0, 17]
ice [24, 390.02, '24/24', '20/24', '0/0', '0/0', 5.0, 6.0, 9.0, 15.0, 0, 14]
lightning [24, 390.02, '24/24', '18/24', '0/0', '0/0', 5.0, 6.0, 9.0, 15.0, 0, 16]
avoid28 [72, 352.65, '70/72', '44/70', '0/0', '0/0', 5.0, 6.0, 9.0, 15.0, 0, 18]
fire [24, 335.35, '22/24', '12/22', '0/0', '0/0', 5.0, 6.0, 9.0, 15, 0, 7]
ice [24, 347.03, '24/24', '16/24', '0/0', '0/0', 5.0, 6.0, 9.0, 15.0, 0, 4]
lightning [24, 373.9, '24/24', '16/24', '0/0', '0/0', 5.0, 6.0, 9.0, 15, 0, 7]
one28 [72, 382.16, '70/72', '56/70', '0/0', '0/0', 5.0, 6.0, 9.0, 15, 0, 31]
fire [24, 374.88, '22/24', '17/22', '0/0', '0/0', 5.0, 6.0, 9.0, 15.0, 0, 12]
ice [24, 380.08, '24/24', '20/24', '0/0', '0/0', 5.0, 6.0, 9.0, 15.0, 0, 8]
lightning [24, 385.38, '24/24', '19/24', '0/0', '0/0', 5.0, 6.0, 9.0, 15, 0, 11]
```

Rows marked hold27 and hold28 are earlier, excluded from the final estimate. full29 uses allcards preloaded at seed 49–56 with a 1500 s ceiling. The separate avoid28, one28 and rush28 comparison used 49–72 per build and a 390 s ceiling. Only the early fights are judged there. R29's only gameplay change starts after the third kill and R30 changes presentation. Repeating the same seeds is a check on the change, not additional independent evidence.

## Export state

The pack and release were built from copies of the tested project using matching release templates. Their 266 recorded resource paths matched. The [pack listing](evidence/a10-rev30/pack-files.txt) includes the game and audio, excluding tests, audit, tools and previews. Keep the exe and pck together. Both local launches exited zero. Neither run establishes playability on another machine.

```bash
mkdir -p build/windows
godot --headless --path godot --export-pack "Windows Desktop" ../build/inspect.pck
godot --headless --path godot --export-release "Windows Desktop" ../build/windows/MimicKeep.exe
build/windows/MimicKeep.exe --headless --quit-after 300
build/windows/MimicKeep.exe --audio-driver Dummy --position -4000,-4000 --quit-after 180
```

```text
d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562  MimicKeep.exe
d34b7ce6d3198e3dea423978793ca2a09381181a889c1c33b5e1bb3349a485a9  MimicKeep.pck
16a2c19edeab4b1b7b7c7d4346b62527d8e359ae9a10693419db4e10c24b0b4c  Mimic-Keep-R30-Windows-x64.zip
```

Pending human work includes a full exported game session, normal restart and record verification, personal observation and follow-up, listening decision, films and a final clean tag check. Performance estimates are explicitly dated in PERFORMANCE.md.

---

# Test Report — Mimic Keep, Assignment 5

| | |
|---|---|
| Source revision tested | `b77e30d` (main; the commit before this report) |
| Godot | 4.7.2.stable.official.ed1daf0bf, portable, Windows 11 |
| Renderer | Forward+ (`forward_plus`), Vulkan 1.4.303, NVIDIA GeForce RTX 3070 Laptop GPU |
| Viewport | 1280×720, `rendering/viewport/hdr_2d` = false |
| Machine checks | `scripts/run-test.sh <test> <fps>`, headless (dummy renderer: draws nothing), run 2026-10-29 |
| Captures | windowed runs of the tools in `godot/tools/`, real renderer, read from the viewport in-engine |
| Human checks | Rui, 2026-10-29; Rui's own notes are `my-observations.txt` (quoted below with line numbers) |

Rui's words in Chinese are given verbatim with an English translation marked *(translated by Claude)*.
Everything Rui wrote in English is quoted as written.

## Summary

| Check (course "Use It") | Result | Evidence |
|---|---|---|
| Baseline | Earlier suites keep their counts: test_rules 23/0, test_input 14/0 at 30, 60 and 144 fps | `evidence/baseline/`, `logs/test_rules_*`, `logs/test_input_*` |
| Shaders parse | Uniform lists asserted for both shaders; no `SHADER ERROR` in any log; both shader mutations exit 1 | `logs/`, `evidence/mutations/` |
| Driver | Sampled every frame at 30, 60, 144 fps through real auto-fired arrows, retrigger included; 4.000000 s of game time each | `logs/test_burning_tint_{30,60,144}fps.log` |
| Controlled values (HUMAN CHECK) | 15 of 15 named pixels match the hand calculation; 2.0 set from code is not clamped | `evidence/controlled_values/` |
| In play (HUMAN CHECK) | Rui's playtest: tint on the hit scarecrow only, gone at the end, smooth fade, obvious refresh, frozen while paused, details legible; two gameplay bugs found (outside A5, see below) | `evidence/in_play/`, Rui's words below |
| Hint experiment (HUMAN CHECK) | Measured 64/128/192 and 137/188/225, as predicted; Rui confirmed the brighter unhinted row in the editor | `evidence/hint_experiment/` |
| Interface sweep (HUMAN CHECK) | 7 uniforms × min/default/max captured; Rui recorded what changed and what breaks | `evidence/sweep/` |
| One shader, two materials (HUMAN CHECK) | Shader edit changed both shields; material edit changed only ShieldA; both restored byte-identical | `evidence/two_materials/` |
| Material wiring | test_materials 132/0; 132/0 after a fresh import; source_color mutation exits 1 (130/2) | `logs/test_materials_60fps.log`, `evidence/audit/`, `evidence/mutations/` |
| Texture data | curl_ratio under both conventions for the calibration pair and both bound maps | `logs/normal_map_check_60fps.log` |
| Import settings | No `.import` file was rewritten by the editor | git history (below) |

## 1. Machine checks

### Suites at `b77e30d`

| Suite | 30 fps | 60 fps | 144 fps | Baseline (`29ebc5b`) |
|---|---|---|---|---|
| `test_rules.gd` | 23/0 | 23/0 | 23/0 | 23/0 at 60 |
| `test_input.gd` | 14/0 | 14/0 | 14/0 | 14/0 at 60 |
| `test_burning_tint.gd` | 49/0 | 49/0 | 49/0 | new in A5 |
| `test_materials.gd` | — | 132/0 | — | new in A5 |
| `normal_map_check.gd` | — | 9/0 | — | new in A5 |

Every run exited 0 and no log contains `SHADER ERROR` or `SCRIPT ERROR`. The 60 fps logs are
byte-identical to the committed ones; the 30 and 144 fps logs of test_rules and test_input are added
with this report. Pinned rates as in CLAUDE.md: earlier suites at 60, the tint at 30, 60 and 144
(CHANGE-BRIEF Rule 2); here the earlier suites were also run at 30 and 144.

### Driver (`test_burning_tint.gd`)

The driver is sampled every frame while real auto-fired arrows hit a scarecrow.

| | 30 fps | 60 fps | 144 fps |
|---|---|---|---|
| First frame after the hit (time_scale 1) | 0.650000 (2 ticks in the frame) | 0.650000 | 0.650000 |
| Last value | 0.0 in the frame `burning_ended` is emitted, > 0 the frame before | same | same |
| Game time 0.65 → 0.0, time_scale 1 / 0.5 / 2 | 4.000000 s each | 4.000000 s each | 4.000000 s each |
| Real time at time_scale 0.5 / 2.0 | 8.0000 s / 2.0000 s | 8.0000 s / 2.0000 s | 8.0000 s / 2.0000 s |
| Retrigger (Rule 3) | 0.167917 → 0.650000 in the hit frame | 0.167917 → 0.650000 | 0.170625 → 0.650000 |
| Pause (Rule 4) | 0.395417 held over 30 paused frames | 0.400833 over 30 | 0.403542 over 31 |
| Three scarecrows, middle hit (Rule 6) | outer two 0.0 in all 134 frames | all 267 frames | all 639 frames |

Also asserted at every rate: death while burning frees the Sprite and its ShaderMaterial the next
frame (Rule 5); every sample of a live scarecrow equals `0.65 × clamp(left / 4, 0, 1)` within 1e-6.
At 30 fps and time_scale 2 the first frame reads 0.644583 because two ticks of 1/30 s game time
pass before the first `_process` (CHANGE-BRIEF revision A).

### Shaders parse, and the mutations

| Mutation (Rui edited the shader by hand) | Test | Result | What caught it |
|---|---|---|---|
| 1. Semicolon deleted in `burning_tint.gdshader` | test_burning_tint @60 | exit 1, 45/4 | `SHADER ERROR`; the uniform list came back empty |
| 2. `burn_mix` renamed `burn_amount` | test_burning_tint @60 | exit 1, 46/3 | uniform-name and source-text checks only |
| 3. `source_color` removed from `wood_albedo_texture` | test_materials @60 | exit 1, 130/2 | source-text hint checks only |

Each shader was restored afterwards and its md5 checked. Mutation 2 passed every behaviour check:
the driver still writes `burn_mix`, and `set_shader_parameter()` accepts an undeclared name
silently, so only the name checks fail. Mutation 3 is invisible to `get_shader_uniform_list()`,
which does not report hints on samplers.

### Material wiring and texture data

- `test_materials.gd` 132/0, and 132/0 again after `godot/.godot` was deleted and reimported
  (`evidence/audit/fresh_cache_import.log`). It checks each uniform's type, group, hint and default
  from the source text, each sampler's hints, both materials' values and bound textures, the import
  settings, and the uniform list.
- `normal_map_check.gd` 9/0, using the course's `curl_ratio()` unchanged (stride 4) on the imported maps:

| Map | directx = false | directx = true | Reads as |
|---|---|---|---|
| `wood_planks_nor_gl_1k.png` (bound on both shields) | 0.6703 | 1.3297 | OpenGL |
| `wood_planks_nor_dx_1k.png` (calibration only) | 1.3286 | 0.6714 | DirectX |

The pair came out the right way round, so the sign convention was not flipped. Threshold
(0.6714 + 1.0) / 2 = 0.8357, CHANGE-BRIEF revision C.

### Import settings

`git log -- '*.import'` lists only the three commits that added textures (`cab3d5c`, `57c89af`,
`100257b`). `git status` was clean of `.import` changes after every editor session, including Rui's
sessions on 2026-10-28 and 2026-10-29, so there is no editor rewrite to explain. The editor did
rewrite two scenes; both were checked and committed separately: `ccb9529` (Step 2) and `b77e30d`
(`hint_experiment.tscn`: six Environment lines equal to their defaults dropped, uids added; loading it
gives the same environment).

## 2. Human checks

### Controlled values

`tools/capture_burn_values.gd` sets `burn_mix` 0.0, 0.5, 0.65, 1.0 and 2.0 from code on five frozen
scarecrows (driver stopped) and samples the three pixels named in CHANGE-BRIEF §6
(`evidence/controlled_values/pixels.txt`):

- 15 of 15 within one step of the hand calculation. 0.0, 0.65 and 1.0 match exactly; at 0.5 the three
  half-integer channels (146.5, 30.5, 188.5) came out 146, 30, 188.
- At 1.0 every pixel is exactly (255, 192, 32): `burn_color` reaches the screen unconverted in a
  canvas_item shader with HDR 2D off.
- **hint_range question:** at 2.0, read back from the material as 2.0, the straw body is (255, 188, 0),
  the patch (255, 255, 35), the sack head (255, 199, 0). Clamped to 1.0 each would be (255, 192, 32).
  `hint_range` does not clamp a value set from code.

**One capture against an OS screenshot.** `tools/os_screenshot.ps1` grabbed the game window with GDI
while the same frame was held; `tools/compare_os_screenshot.gd` compared them
(`evidence/controlled_values/os_compare/os_compare.txt`): the 15 named pixels are identical; 618 of
921,600 pixels differ, at the window's rounded bottom corners and along the archer's face and belt
and the gate edges. The cause of the archer and gate differences is not established. Rui:

> "For exact pixel evidence, I trust the in-engine screenshot more. It comes directly from the game
> renderer at `1280 × 720`. The OS screenshot also goes through the game window and desktop capture
> process, so there are more places where small edge differences could be introduced. Both are fine
> for the 15 test pixels because those values are identical." (`my-observations.txt:26`)

### In play

Rui played the game normally on 2026-10-29 and took `evidence/in_play/one_burning.png` (an OS
screenshot of part of the window) with one scarecrow burning and one not. Rui reported:

> "横向距离远的时候子弹瞄准的过于靠后会导致打空" — *when the sideways distance is large the
> arrow aims too far behind and misses (translated by Claude)*
>
> "小怪到墙前面开始打墙后子弹打不中墙了" — *once a monster reaches the wall and starts attacking it,
> the arrows can no longer hit it (translated by Claude)*
>
> "别的试玩也没什么问题" — *the rest of the playtest had no problems (translated by Claude)*

Both are gameplay faults, not tint faults; see section 5. Asked afterwards about five looks the brief
names (§5), Rui answered from the playtest, numbered as asked (same day, in chat):

> "1.结束时消失了 2.淡出部分比较平滑 3.再次被打中颜色刷新明显 4.暂停时颜色不变5.能看清稻草人的细节"
> — *1. it disappeared at the end; 2. the fade-out is fairly smooth; 3. the colour refresh is obvious
> when hit again; 4. the colour does not change while paused; 5. the scarecrow's details can be seen
> (translated by Claude)*

Rui could not catch a death frame in an OS
screenshot ("我截图有延迟，截不到死亡的那一帧" — *my screenshot lags, I can't catch the death frame;
translated by Claude*), so `tools/capture_in_play.gd` produced **scripted** frames in the real game
(archer and spawning off, driver running, ignite and kill through `Scarecrow.hit()`):
`scripted_1_before.png`, `scripted_2_middle_burning.png` (middle 0.569, outer two 0.0),
`scripted_3_after_death.png` (killed with 3.5 s of burn left; 0 warm pixels where it stood). Rui:

> "In `scripted_2_middle_burning.png`, the middle scarecrow is the only one that turns orange. The
> other two keep their normal colours, so it is easy to tell which one is burning." (`my-observations.txt:5`)
>
> "In `scripted_3_after_death.png`, the middle scarecrow is gone. I do not see any orange colour or
> other effect left behind where it used to be." (`my-observations.txt:6`)

### Hint experiment

`evidence/hint_experiment/band_values.txt`: with `source_color` 64/128/192, without 137/188/225, all
six exactly as predicted in CHANGE-BRIEF §7. Rui ran the scene in the editor:

> "The lower row, labelled `no hint`, is clearly brighter than the upper `source_color` row. [...] The
> three sections also have clear edges, so the texture is not being blurred into a gradient."
> (`my-observations.txt:30`)
>
> "I cannot tell the exact RGB values by looking at the screen. Visually, I can only confirm that the
> lower row is brighter. The exact values come from `band_values.txt` [...]" (`my-observations.txt:32`)

### Interface sweep

`tools/capture_shield_room.gd -- sweep`: each uniform at the minimum, default and maximum read from
the shader source, every other value as in the material; Surface uniforms on ShieldA, Damage uniforms
on ShieldB (at ShieldA's `scorch_amount` 0.05 they barely show). Room lighting as saved; no SSAO,
SSR, SSIL or glow in that environment. `evidence/sweep/sweep_sheet.png`, `sweep.txt`. Rui's notes
(`my-observations.txt:13-19`):

| Uniform | What changed, and what breaks the look (Rui) |
|---|---|
| `wood_tint` | "At the minimum, the shield is almost black and most of the wood detail disappears. The default and maximum look the same because both are white. The minimum is too dark to use." |
| `texture_scale` | "The minimum makes the texture look too large and stretched across the shield. The default looks the most natural. At the maximum, the texture repeats too many times and the tiling becomes obvious." |
| `roughness_scale` | "This difference is fairly hard to see in the screenshots. The minimum has slightly stronger highlights, while the default and maximum look more matte. The minimum looks a little too smooth for old wood, but none of these images looks completely broken." |
| `normal_strength` | "The minimum looks flatter. The default gives the wood some visible depth. At the maximum, the horizontal seams become very dark and look deeper than they should." |
| `scorch_amount` | "The minimum and default look the same because both use zero. At the maximum, the dark scorch pattern is fully visible. Zero makes the burned shield look too clean, but the maximum also looks a little too blotchy. A value between them works better." |
| `scorch_color` | "The minimum and default both make the scorch marks dark. At the maximum, the marks become white, which does not look like burned wood at all." |
| `char_roughness` | "At the minimum, the scorched areas have bright, glossy reflections. The default and maximum are more matte and look very similar. The minimum looks too polished for a burned surface." |

### One shader, two materials

Same lighting and camera throughout (`evidence/two_materials/`). Changed pixels against `0_before.png`,
left half / right half of the frame:

| Step | Who | Change | Left / right |
|---|---|---|---|
| `1_shader_edit.png` | Rui | `shield_wood.gdshader:68` × `vec3(0.3, 0.3, 1.0)` | 98,610 / 98,610 |
| `1b_shader_restored.png` | Rui | line restored, md5 `c69c4d88` again | byte-identical to before |
| `2_material_edit.png` | Rui | `shield_new.tres` `scorch_amount` 0.05 → 0.8 | 48,286 / **0** |
| `2b_material_restored.png` | Rui, then Claude | value set back; Claude restored the file's committed text (the editor had added uids and a default `scorch_color`) | byte-identical to before |

> "After I added the temporary blue multiplier to `shield_wood.gdshader`, both shields changed.
> ShieldA became noticeably blue-purple, while ShieldB became much darker with a cooler colour."
> (`my-observations.txt:46`)
>
> "In `2_material_edit.png`, dark scorch patches appeared across ShieldA on the left. ShieldB on the
> right did not show the same new change and kept its previous dark brown appearance."
> (`my-observations.txt:53`)

### Shield comparison and normal direction

> "ShieldA on the left looks like clean, light-coloured wood. ShieldB on the right is much darker and
> has a reddish-brown burned colour. It also has dark scorch patches, especially near the top."
> (`my-observations.txt:36`)
>
> "The horizontal seams look dark with a small amount of light along their lower edges. That generally
> makes them look recessed instead of raised. The difference is subtle, so I would not say the normal
> direction is completely obvious, but I also do not see a clear sign that the normal map is
> inverted." (`my-observations.txt:39`)

## 3. Specification coverage

| CHANGE-BRIEF rule or prediction | Machine check | Human check |
|---|---|---|
| Uniform names and types (§5) | test_burning_tint, mutations 1-2 | — |
| Rule 1 start and end values | test_burning_tint, 30/60/144 | appears on the hit scarecrow (Rui's screenshot and notes); "结束时消失了" (it disappeared at the end) |
| Rule 2 four-second duration | test_burning_tint, 30/60/144 | "淡出部分比较平滑" (the fade-out is fairly smooth) |
| Rule 3 restart on a second hit | test_burning_tint retrigger, 30/60/144 | "再次被打中颜色刷新明显" (the refresh is obvious when hit again) |
| Rule 4 time scale and pause | test_burning_tint time_scale 0.5/1/2 and pause | "暂停时颜色不变" (no change while paused); time scales other than 1.0 are not reachable in play, so machine-checked only |
| Rule 5 early end | test_burning_tint death case | scripted frame after death, Rui's notes |
| Rule 6 multiple instances | test_burning_tint three scarecrows | Rui's screenshot and scripted frame: only one tinted |
| Exact tint calculation (§6) | not provable headlessly | controlled-value captures, 15/15 |
| Readability (§5) | not provable headlessly | Rui: "it is easy to tell which one is burning" (`my-observations.txt:5`) |
| Colour choice (§5) | not provable headlessly | "能看清稻草人的细节" (the scarecrow's details can be seen) |
| Grayscale prediction (§7) | — | hint experiment, measured and seen |
| Materials differ (§8) | test_materials | shield comparison, two-materials edits |
| Failure 1 re-ignition | test_burning_tint retrigger | — |
| Failure 2 shared material | test_burning_tint three scarecrows | Rui's screenshot |
| Failure 3 time scale | test_burning_tint 0.5/1/2 | — |
| Failure 4 data texture with source_color | test_materials; mutation 3 | hint experiment |
| Failure 5 normal Y direction | normal_map_check 9/0 | Rui: seams read recessed, subtle |

Quotes in this table are Rui's answers from the playtest (section 2, In play), translated by Claude.

## 4. What no headless run can show

The headless runs prove that both shaders parse, that their uniforms are declared as specified, that
the driver writes the specified value every frame at three frame rates, and that the materials are
wired as audited. A headless run uses a dummy renderer and draws nothing, so none of them shows a
colour on screen, whether the tint reads as "burning", whether the fade looks smooth, whether a normal
map reads as grooves, or whether a material looks like wood. Those rest on the captures and Rui's
checks in section 2.

## 5. Inspect-and-revise cycles

Each started from an observation, not from a failing build:

- **Burning timer, 144 fps** (2026-10-28): the new tint test failed 7 checks at 144 fps; every burn
  lasted 241 ticks because of a float residue. Fixed in the game timer with an epsilon (CHANGE-BRIEF
  boundary-exception revision); no expectation was loosened.
- **Scorch mask** (2026-10-28): the first generated mask was a plain frame, the second had flat
  plateaus; retuned until the noise read as burn patches (FRICTIONAL, Step 3).
- **Normal-map prediction** (2026-10-28): the brief predicted curl near 0 and near 2; measured 0.67 and
  1.33; threshold rule A chosen by Rui (CHANGE-BRIEF revision C).
- **`normal_strength` range** (2026-10-28): the agent audit found 0-1 where the brief said 0-2 (Claude
  had missed it in an earlier check); Rui corrected the shader, and the run in which the audit test
  still expected the old range is kept in `evidence/audit/test_materials_shader_fixed_test_not_yet.txt`.
- **Rui's playtest** (2026-10-29): the two gameplay faults quoted in section 2. A5 forbids changes to
  targeting and game logic, so Rui chose to fix the wall case on a separate branch, `gameplay-fixes`
  (`dbb4806`, not merged into this revision): scarecrows now stop at y 530, where the archer can aim at
  them; Rui chose 530 after playing 500 ("停止线太远了，完全看不出怪在打墙" — *the stop line is too far,
  you can't tell the monsters are attacking the wall; translated by Claude*). The long-range miss is
  deferred by Rui to a later change with homing and fixed-trajectory arrows.

## 6. Uncertain or open

- The OS-screenshot differences at the archer and gate edges are unexplained.
- The normal direction looks right to Rui but "the difference is subtle".
- Both gameplay faults remain in this revision; the wall fix exists only on `gameplay-fixes`.

---

# Assignment 6 — Particle effects

| | |
|---|---|
| Godot | 4.7.2.stable.official.ed1daf0bf, portable, Windows 11 |
| Machine checks | `./scripts/run-test.sh <test> <fps>`, headless (dummy renderer: draws nothing) |
| Windowed runs | Forward+, Vulkan 1.4.303, NVIDIA GeForce RTX 3070 Laptop GPU; preview captures are fixture captures |

## A6.1 Effect A configuration test and its mutations (2026-11-08)

`godot/tests/test_impact_burst_config.gd` at 60, on `godot/effects/impact_burst.tscn` as built in
`2f5a871`: **128 passed, 0 failed, exit 0**, before and after the mutations
(`evidence/a6-mutations/restored_test_impact_burst_config_60fps.log`).

| Mutation (one line of the scene file; the brief untouched) | Test | Result | What caught it |
|---|---|---|---|
| 1. Godot 3 name: Flash `initial_velocity_min = 80.0` → `initial_velocity = 80.0` (scene line 30) | test_impact_burst_config @60 | exit 1, 127/1 | `FAIL A1 Flash initial_velocity_min = 80.0  got 0.0` |
| 2. Value drift: Straw `spread = 40.0` → `55.0` (scene line 64) | test_impact_burst_config @60 | exit 1, 127/1 | `FAIL A2 Straw spread = 40.0  got 55.0` |

Diffs and logs: `evidence/a6-mutations/m1_godot3_name.*`, `m2_value_drift.*`. After each run the
scene was restored with `git checkout` and its md5 checked (`58389545…`, the committed file).

**Mutation 1 is a silent failure in the engine, as the assignment predicts.** Godot 4.7.2 loads the
scene with no warning and no error, headless or windowed. `initial_velocity` still exists in 4.7.2
as an editor-only Vector2 range (not stored), so the old line is accepted and ignored: after loading,
`initial_velocity` reads `(0.0, 140.0)`, `initial_velocity_min` 0.0 and `initial_velocity_max` 140.0.
Godot does not translate the old name to `_min`. The effect still fires: the preview printed both
bursts headless, and a windowed Movie Maker run of the mutated scene (run by Claude to a scratch
folder, `--no-retrigger`, same seed 7270) still shows the flash at frame 12, slightly tighter
because the slowest particles now start at 0 instead of 80
(`evidence/a6-mutations/m1_still_fires_frame12.png`: r0 frame 12 left, mutated frame 12 right,
fixture captures cropped to 120×120 around the scarecrow and enlarged 3×). Effect A is not wired
into gameplay until Step 3, so the preview stands in for "the game" here. Only the read-back of
`initial_velocity_min` against the brief's value catches this mutation.

**Mutation 2** shows the test compares the scene with the brief, not with itself: one value changed
in the scene and left alone in the brief fails exactly one check.

## A6.2 Effect A visibility rects, editor check (2026-11-08, Rui)

Rui opened `impact_burst.tscn` in the Godot 4.7.2 editor (Chinese UI), ran GPUParticles2D →
Generate Visibility Rect (生成可见性矩形) on each emitter with a 1.0 s generation time, read the
result, then undid it without saving (the scene's md5 is unchanged, `58389545…`). The first attempt
showed the scene's own values because the generation had been undone before the screenshot; the
second attempt is the one recorded. Crops of the inspector: `evidence/a6-visibility-rect/`.

| Emitter | Generated (x, y, w, h) | In the scene | Margin left / right / top / bottom |
|---|---|---|---|
| Flash | (-51.1, -47.1, 94.8, 97.4) | (-64, -64, 128, 128) | 12.9 / 20.3 / 16.9 / 13.6 px |
| Straw | (-57.1, -40.5, 97.3, 81.4) | (-96, -96, 192, 192) | 38.9 / 55.7 / 55.5 / 55.0 px |

Both scene rects contain the generated ones, so neither emitter is culled while its particles are on
screen. Limits: the effect scene has no fixed seed, so each generation is one random draw; the rect
is generated from the r0 settings and must be checked again if Step 4 changes velocity, gravity,
spread or lifetime. The generated rects cover the particles' whole life, faded ends included, so they
are wider than what the r0 strip shows (largest measured Straw spread about 50 × 44 px).

## A6.3 Effect A wired: state test and Rui's playtest (2026-11-08)

`godot/tests/test_impact_burst_state.gd` (agent, `7296a1d`), rerun by Claude at 60:
**29 passed, 0 failed, exit 0**. Every hit is a real auto-fired arrow; the archer moves only
through real key events; the test never calls `hit()`, `ignite()` or the spawner and never writes
`hp` or `burn_time_left`. Its setup spawns scarecrows with `spawn_scarecrow()`, and the miss case
removes its target in flight as `test_wall_targeting.gd` does. All existing suites still pass:
rules 23/0, input 14/0, materials 132/0, normal_map 9/0, impact_burst_config 128/0 at 60;
burning_tint 49/0 and wall_targeting 10/0 at 30/60/144 (`logs/`).

| Rule | Measured (60, physics frames) |
|---|---|
| A1 | 7 hits = 7 `hit_taken` = 7 bursts = 7 arrows ending on a hit; 0 on load, on the miss, during a 239-frame burn-out and in its `burning_ended` frame, and on R |
| A2 | every burst at the signal position within 1 px; signal position = scarecrow centre; every parent `World/Effects` |
| A3 | hits at 0.567, 0.633, 1.233 s (4 frames between the first two); **3 live bursts at the third impact**, 3 distinct instances; no earlier burst freed or stopped |
| A4 | both lethal hits: scarecrow out of the tree in the hit frame, its burst freed 47 frames later |
| A5 | every burst freed after 47 frames (expected 48 ± 3); 1 burst live at the loss, still there 30 frames later with World disabled; `World/Effects` empty 22 frames after R |

The test relies on the spawner's `hit_taken` connection (made in `_ready`) running before its own.

**Rui's playtest** (running game, windowed, 1280×720), in Rui's words:

> Each hit has a burst, two bursts can be played at the same time, after death, grass will normally
> float out, lose the screen immediately stop, you can see not finished grass.

| Check | Result |
|---|---|
| A1 every hit shows a burst | seen |
| A3 two bursts play at once | seen |
| A4 straw keeps floating after the scarecrow dies | seen |
| Game over freezes a live burst rather than removing it | seen: it stops at once and the unfinished straw stays on screen |
| The frozen burst finishes after R | not reported; the state test measures it (22 frames), the look is unchecked |

## A6.4 Effect B configuration test and its mutations (2026-11-08)

`godot/tests/test_burning_embers_config.gd` at 60, on `godot/effects/burning_embers.tscn` as built
in `df6937c`: **154 passed, 0 failed, exit 0**, before and after the mutations
(`evidence/a6-mutations/b_restored_test_burning_embers_config_60fps.log`). It includes the brief's
process feature, smoke turbulence (enabled, influence 0.15–0.30), and `amount_ratio = 0.0` as the
stored initial state, as Step 5 requires.

| Mutation (one line of the scene file; the brief untouched) | Test | Result | What caught it |
|---|---|---|---|
| 1. Godot 3 name: Embers `initial_velocity_min = 25.0` → `initial_velocity = 25.0` (scene line 29) | test_burning_embers_config @60 | exit 1, 153/1 | `FAIL B1 Embers initial_velocity_min = 25.0  got 0.0` |
| 2. Value drift: Smoke `turbulence_influence_max = 0.3` → `0.5` (scene line 74) | test_burning_embers_config @60 | exit 1, 153/1 | `FAIL B2 Smoke turbulence_influence_max = 0.3  got 0.5` |

Diffs and logs: `evidence/a6-mutations/b_m1_godot3_name.*`, `b_m2_value_drift.*`. The scene was
restored with `git checkout` after each run and its md5 checked (`3389136b…`).

Mutation 1 behaves as it did for Effect A: no warning on load, the old line is ignored and
`initial_velocity_min` stays 0. The effect still runs: the preview ignited at frame 10 headless, and
a windowed Movie Maker run of the mutated scene by Claude (scratch folder, same seeds) still shows
embers at frame 40, some lower because the slowest now start at 0
(`evidence/a6-mutations/b_m1_still_fires_frame40.png`: r0 frame 40 left, mutated right; fixture
captures cropped to 160×180 and enlarged 2×). Effect B is not wired into gameplay yet, so the preview
stands in for the game. Mutation 2 changes the brief's named process feature; only the read-back
against the brief's value catches it.

## A6.5 Effect B visibility rects, editor check (2026-11-08, Rui)

Rui opened `burning_embers.tscn` in the editor, set each emitter's Amount Ratio to 1 (the scene
stores 0, so nothing would be emitted), ran GPUParticles2D → Generate Visibility Rect, read the
result, then closed without saving (scene md5 unchanged, `3389136b…`). No generation-time dialog
appeared in this 4.7.2 editor, so the default time was used. Rui first labelled the two screenshots
the other way round and corrected it; the sizes agree with the correction (Smoke's 32 px texture
gives the larger rect). A third screenshot, taken with Amount Ratio left at 0, matched the earlier
Smoke result to three decimals, so it was most likely the earlier value still showing, not a new
generation; it is not used. Crops: `evidence/a6-visibility-rect/embers_generated.png`,
`smoke_generated.png`.

| Emitter | Generated (x, y, w, h) | In the scene | Margin left / right / top / bottom |
|---|---|---|---|
| Embers | (-33.2, -40.5, 66.8, 81.5) | (-48, -80, 96, 120) | 14.8 / 14.4 / 39.5 / **-1.0** px |
| Smoke | (-48.0, -57.4, 92.6, 109.4) | (-64, -100, 128, 150) | 16.0 / 19.4 / 42.6 / **-2.1** px |

Both generated rects reach 1–2 px below the scene's rect; the other sides have room. Culling happens
only when the whole rect is off screen, and a scarecrow stops at y = 530, so the bottom edge never
leaves the 720 px screen. Rui chose to keep both rects as the brief gives them ("保持原样"). Limits: one
unseeded draw each with the default time; recheck if Effect B tuning changes motion or size.

## A6.6 Effect B wired: state test and Rui's playtest (2026-11-08)

`godot/tests/test_burning_embers_state.gd` (agent, `e3fd90f`), rerun by Claude at 60:
**54 passed, 0 failed, exit 0**. Every ignition and hit is a real arrow; movement, pause and restart
are real keys. The test writes only `burn_time_left` (allowed by the brief for a feedback test) and
Embers' `visible` (the hidden-node scenario). All other suites still pass at their committed counts
(rules 23, input 14, materials 132, normal_map 9, impact_burst_config 128, impact_burst_state 29,
burning_embers_config 154 at 60; burning_tint 49 and wall_targeting 10 at 30/60/144).

| Rule | Measured (60, physics frames) |
|---|---|
| B1 | after spawn: emitting false, ratio 0, amount 18/8; in `burning_started`: emitting true, ratio 1.0; in `burning_ended` and 30 frames after: emitting false, ratio 0, scarecrow alive |
| B2 | burn 4/3/2/1 s → ratio 0.9958/0.7458/0.4958/0.2458 one tick later (within one frame of 1.00/0.75/0.50/0.25); `amount` unchanged at every sample |
| B3 | ratio lowered to 0.4958; a real arrow re-ignites; next frame burn 4.0, ratio 1.0, no second `burning_started`, same nodes, emitting throughout |
| B4 | killed while burning (burn 4.0, no `burning_ended`): in `died` the emitters are already under `World/Effects` at the scarecrow's position, emitting false, ratio 0; freed 71 frames later (72 ± 2) |
| B5 | paused 30 frames: burn, ratio and emitting frozen, `can_process()` false; resumes from the same state. Game over: T's values frozen for 30 frames with World disabled; after R `World/Effects` empty in 3 frames |
| B6 | node state only: hidden 30 frames, still emitting, ratio follows the timer, same node when shown. Whether hidden particles keep ageing is still a prediction (windowed test) |
| B7 | two scarecrows at 4.0 and 1.0 s: ratios 0.9958 and 0.2458, then swapped; four distinct emitters |

**Effect A's state test after wiring B.** Still 29/0, but `World/Effects` now also holds B tails:
hit 6's INFO line counts N's tail (`live_bursts` 1 → 2) and later frames shift by 24. No assertion
changed. Claude ran a scratch copy that prints `World/Effects` at the loss: its only child was an
`ImpactBurst`, so "the run is lost with a live burst" still holds on a real burst. `_live_bursts()`
counts every child, so that check could pass on a B tail in some other run; noted, not changed.

**Rui's playtest** (running game, windowed, 1280×720), in Rui's words:

> 稻草人被火箭射中后，开始冒余烬和烟，随时间越来越稀，最后停止,重新射中后余烬变密，打死后余烬会慢慢散掉，停止是余烬会冻结在画面中

(English, translated by Claude: after a fire arrow hits a scarecrow it starts giving off embers and
smoke, which get sparser over time and finally stop; hit again, the embers get denser; after it is
killed the embers slowly disperse; when paused [Rui wrote 停止, "stopped"], the embers freeze on
screen.)

| Check | Result |
|---|---|
| B1 start on ignition, stop at burn-out | seen |
| B2 density falls with the remaining burn time | seen ("越来越稀") |
| B3 re-ignition makes the embers denser | seen |
| B4 embers fade after death instead of vanishing | seen |
| B5 pause freezes the embers | seen |
| B5 game-over freeze; B6 hidden emitter | not checked in play |

## A6.7 Use It — results (2026-11-08)

| | |
|---|---|
| Source revision tested | `34d1e1d` (main; both effects wired, Effect A r1 and Effect B r1 kept) |
| Godot | 4.7.2.stable.official.ed1daf0bf, portable, Windows 11 |
| Renderer / GPU | Forward+, Vulkan 1.4.303, NVIDIA GeForce RTX 3070 Laptop GPU |
| Window | 1280×720 |
| Human checks | Rui, in the editor's windowed run, 2026-11-08 |

| Check | Result |
|---|---|
| Baseline | Before (`056bcc0`, `evidence/a6-baseline/`) and after (`logs/`, rerun by Claude after every agent session): test_rules 23/0, test_input 14/0, test_materials 132/0, normal_map_check 9/0 at 60; test_burning_tint 49/0 and test_wall_targeting 10/0 at 30/60/144. Unchanged. |
| Configuration | test_impact_burst_config 128/0, test_burning_embers_config 156/0 (after B r1) at 60. All four mutations exit 1 (A6.1, A6.4). |
| State | test_impact_burst_state 29/0 and test_burning_embers_state 54/0, fixed 60 (no audio, so no realtime). Effect A's two events in one lifetime: hits 4 frames apart, three live bursts at the third impact (A6.3). |
| Frame strips (fixture) | `captures/impact_burst/r0`, `r0-tinted`, `r1`; `captures/burning_embers/r0`, `r1`: all fixture captures from the preview scenes, run by Rui in windowed Movie Maker. |
| Claude against Rui | Effect A r1: the strip comparison found the straw no easier to see on the body; Rui, in the game, found the straw flying out more noticeable. **Disagreement**; Rui's verdict decided (TUNING.md). Effect B r1: both saw a small change. Earlier the agent described r0-tinted frame 12 as "nearly white"; its own comparison corrected that to saturated yellow. |
| Headless CPU price | `godot/tests/cost_effects.gd` (Step 7), frame-time means: empty control 5.8 / 6.2 µs, game with both effects off 56.9 / 64.2, Effect A at 2–3 live bursts 76.8 / 89.0, Effect B at 260 particles 105.6 / 106.8 (agent run / Claude rerun, `evidence/a6-cost/`). A adds about 20–25 µs and B about 43–49 µs over "off": the CPU share only (driver scripts, burst instancing, extra nodes). The brief predicted "close to the empty-scene control"; it is not, because the game scene itself costs about 50 µs more than the empty one. `Performance.TIME_PROCESS` read 0.0000 in every case and prices nothing. |

### In play, background, edge, scene load (HUMAN CHECKS, Rui's words)

> **b. Repeated hits.** I observed several consecutive hits. A new flash and straw burst appeared for
> every visible hit, and I did not notice a missing burst. New hits did not remove fragments that were
> still present from an earlier hit.
>
> **c. Effect size.** The impact burst stayed close to the point of impact and did not cover the whole
> scarecrow. The embers and smoke remained close to the scarecrow's body, although some particles rose
> above its head. Both effects were appropriately sized relative to the character.
>
> **d. Background readability.** The yellow flash and bright embers were easy to see against the
> grass, dark gate and lighter stone areas. The orange-brown straw fragments remained visible against
> the gray wall and pale walkway. Smoke was the least noticeable part of the effect, especially against
> darker areas, but the embers still made the Burning state clear.
>
> **e. Screen edges.** I did not observe the embers suddenly disappearing when a burning scarecrow
> approached the left or right side of the screen. The configured visibility rectangle appeared large
> enough for the tested positions.
>
> **f. First frames after loading.** No unwanted embers or smoke appeared during the first frames
> after the scene loaded. The continuous emitters only became visible after a scarecrow started
> Burning.

Effect B starting, stopping and pausing in play: A6.6. Boundaries: no file outside the brief's
boundary changed (`git diff` per session; `godot/shaders/` untouched by every agent session).

### Rule B6 — hidden emitter, measured (HUMAN CHECK, windowed)

> **g. Hidden emitter — Rule B6.** I hid the Embers emitter during Burning and showed it again after
> a controlled interval. No embers were drawn while it was hidden. The GPU particle simulation paused
> while hidden, and the existing particles resumed from their previous state when the emitter was shown
> again. They did not restart from the beginning, but their ages also did not continue advancing while
> hidden. The driver continued updating amount_ratio from the burn timer during the hidden interval.
> Therefore, the resumed effect used the current, lower emission ratio. This result differs from the
> original prediction that particle ages would continue advancing while hidden.

Method: during a windowed run from the editor, Rui toggled `Visible` on a burning scarecrow's
`BurningEmbers/Embers` in the Remote scene tree. **Rui's brief predicted the simulation would continue
while hidden; in Godot 4.7.2 it paused**, recorded here as Rule B6 asks. This is a visual judgment,
not an instrumented age measurement. The headless state test confirms the node-state half (still
emitting, ratio following the timer, same node when shown).

### GPU price (HUMAN CHECK)

> **a. GPU time.** I used an NVIDIA GeForce RTX 3070 Laptop GPU. The Visual Profiler reported
> approximately 0.06–0.07 ms before any visible particle effects appeared. With several burning
> scarecrows and impact bursts active, it still reported approximately 0.06–0.07 ms. Any difference
> was smaller than the profiler's displayed precision, and the result remained well below the GPU
> budget in the brief.

| Effect | Brief prediction | Brief budget (GPU) | Measured (Visual Profiler, windowed, RTX 3070 Laptop) |
|---|---|---|---|
| A | below 0.15 ms | 0.25 ms | frame GPU time 0.06–0.07 ms with and without effects; the effect's share is below the display precision |
| B | below 0.35 ms | 0.60 ms | the same reading, with several scarecrows burning |
| Combined | below 0.50 ms | 0.85 ms | well under budget |

Limits: one whole-frame reading with effects off and on, not a per-effect isolation at the brief's
exact peak (66 / 260 particles). No FPS comparison was made, so the game has no vsync debug key.

### The process shader

`godot/shaders/particles_generated.gdshader` (384 lines), generated by Rui from Effect A Flash's
ParticleProcessMaterial (`34d1e1d`). The line references are Rui's; Claude printed each line and
confirmed it says what Rui wrote.

| Item | Line | Code at that line |
|---|---|---|
| `shader_type particles;` | 3 | `shader_type particles;` |
| `start()` | 230 | `void start() {` |
| `process()` | 282 | `void process() {` |
| initial velocity from min/max | 140 | `params.initial_velocity_multiplier = mix(initial_linear_velocity_min, initial_linear_velocity_max, rand_from_seed(alt_seed));` |
| initial velocity applied | 269 | `USERDATA1.xyz = get_random_direction_from_spread(alt_seed, spread) * dynamic_params.initial_velocity_multiplier;` |
| gravity read | 316 | `force = gravity;` |
| gravity changes velocity | 329 | `USERDATA1.xyz += force * DELTA;` |
| scale over life | 161 | `parameters.scale *= texture(scale_curve, vec2(lifetime)).rgb;` |
| colour over life | 162 | `parameters.color *= texture(color_ramp, vec2(lifetime));` |
| tied to a brief setting | 140 | Flash `initial_velocity_min = 80`, `initial_velocity_max = 140` px/s (brief §3, A1) |

Rui's answer, in their words:

> The generated shader contains the behaviour that originally belonged to the
> ParticleProcessMaterial, including direction, spread, initial velocity, gravity, the colour ramp and
> the scale curve. Settings belonging to the GPUParticles2D node—such as amount, lifetime, one-shot
> mode, explosiveness, preprocess and the visibility rectangle—are not part of this shader. The particle
> texture and additive blend mode belong to the drawing stage, so they are also not implemented in the
> generated particle-processing shader.

# Assignment 7 — Animation

The scarecrow walk (Sprite2D + AnimationPlayer frame track) and the archer shot (keyed cutout rig driven by
an AnimationTree). Brief: `CHANGE-BRIEF.md` with revisions 1–3. Every count below was run by Claude
through `./scripts/run-test.sh` at `520f72d`; every run exited 0 and no log contains `SHADER ERROR`,
`SCRIPT ERROR` or `Failed loading resource`.

## A7.1 Suites after Step 6

| Suite | Fps | Result | Baseline (`292fe05`) | What it covers |
|---|---|---|---|---|
| `test_rules.gd` | 60 | 23/0 | 23/0 | game rules |
| `test_input.gd` | 60 | 14/0 | 14/0 | keys, pause, restart |
| `test_materials.gd` | 60 | 132/0 | 132/0 | A5 materials |
| `normal_map_check.gd` | 60 | 9/0 | 9/0 | A5 normal maps |
| `test_impact_burst_config.gd` / `_state.gd` | 60 | 128/0, 29/0 | 128/0, 29/0 | A6 effect A |
| `test_burning_embers_config.gd` / `_state.gd` | 60 | 156/0, 54/0 | 156/0, 54/0 | A6 effect B |
| `test_burning_tint.gd` | 30, 60, 144 | 49/0 each | 49/0 each | input script changed, revision 3 |
| `test_wall_targeting.gd` | 30, 60, 144 | 10/0 each | 10/0 each | wall targeting |
| `test_pins_a7.gd` | 60 | 38/0 | 38/0 at `d6d8596` | re-pinned, revision 2 |
| `test_scarecrow_sheet.gd` | 60 | 36 PASS, 0 failures | new | sheet pixels, registration |
| `test_scarecrow_walk_readback.gd` | 60 | 68 PASS, 0 failures | new | walk/hold read-back |
| `test_archer_parts.gd` | 60 | 13/0 | new | rig part images |
| `test_archer_shot_readback.gd` | 60 | 165/0 | new | idle/shoot read-back |
| `test_archer_state_machine.gd` | 60 | 107/0 | new | structure + wiring |
| `test_archer_edges.gd` | 60 | 325/0 | new | every boundary × every interrupt |

## A7.2 Pins: what changed after wiring, and why

Before the change: 38/0 (`d6d8596`). After Step 5: 26/12. After the re-pin (`7eb30c5`): 38/0.

| Pin | Before | After | Predicted? |
|---|---|---|---|
| (a)(b)(c)(f) first fired frame | 1 | 19 | Yes, brief §5.2 (18 ticks from travel to release) |
| (c) fired − re-entry | 0 | 18 | Yes, §5.2 |
| (a) death | 118 | 136 | Yes, follows from §5.2 |
| (c) cooldown at 0 | 37 | 55 | Yes, follows from §5.2 |
| (d) pause scenario | pause at f 15, shots 1/67 | pause at f 28, shots 19/85, shift 30 | No: the f 15 pause fell mid-draw; the scenario's intent was kept (revision 2.2) |
| (f) loss | 104 | 103 | No: kills come later, so the gate takes more damage (revision 2.3) |
| Cadence (36 ticks), every INVARIANT | — | unchanged | — |

The other unpredicted change was `test_burning_tint` (28/15 after Step 5, with only 43 checks run). Its
steering helper assumed an instant release. Claude's first fix (revision 2.4) fired no arrow at all
(11/6, `evidence/a7-repin/`). The fix in revision 3 restores 49/0 at all three rates, and every expected
value is unchanged.

## A7.3 Edges (`test_archer_edges.gd`, 325/0)

The boundaries were measured on a back-to-back shot, relative to the travel tick T:
- startup T;
- active T+18;
- recovery T+19;
- end T+31.

Each interrupt was sent at B−1, B and B+1 of every boundary, and every one landed on its exact tick
("NOT AT THE EXACT TICK: none"):
- the locked target leaves the cone;
- a move key is held;
- a 10-tick pause;
- the gate falls, then R;
- the target dies, timed by scanning its start height.

Results:
- Startup cancels as §5.5 says, with the cooldown untouched and no new target on the cancel tick.
- Active and recovery ignore target loss; a target lost on the release tick still gets its arrow.
- A pause shifts every later boundary by exactly 10.

INFO: a target present on the very first tick after a mid-shot restart is drawn on R+2. Real play cannot
produce this, because `reset()` clears every scarecrow.

## A7.4 Mutations (`../a7-mutate` worktree, removed after; `evidence/a7-mutations/`)

| # | Mutation | Test | Exit | What caught it |
|---|---|---|---|---|
| 1a | walk track `Sprite:frame` → `Sprite:frames` | walk read-back | 1 | property `frames` does not exist on Sprite2D (2 failures) |
| 1b | shoot track `String:scale` → `String:scal` (shoot only) | shot read-back | 1 | property missing; idle and shoot no longer key the same properties (153/2) |
| 2 | walk `loop_mode` 1 → 0 | walk read-back | 1 | `walk loop_mode == 1 (got 0)` |
| 3 | walk key 3: frame 3 → 4 (= hframes × vframes) | walk read-back | 1 | frame 4 outside the sheet (0..3) |
| 4 | `godot/.godot` deleted, `--import`, four read-backs | all four | **0** | nothing to catch: the clips and rig are keyed in `.tscn` text, not imported, so a re-import cannot change their loop mode. It does confirm that the scenes load from an empty cache and the sheet and part images re-import cleanly |

Mutation 1b's first attempt also renamed the idle clip's track. It was redone on the shoot clip only, as the
assignment specifies.

## A7.5 What no headless run can show

- Whether startup, active and recovery read as distinct motions, and whether the agent's pose amounts are
  right (Step 7 frame strip and play).
- Whether the walk loops without a visible catch. The jagged eyes in the leaning cells were accepted for now.
- The §11 strip frame numbers. They are filled in after the windowed capture. (Done 2026-11-22: strip frames
  10/18/19/25, CHANGE-BRIEF Revision 4.)
- `--debug-collisions` draws nothing in this project: hits are by distance (`arrow.gd:21`).

## A7.6 Use It — results (2026-11-22)

| | |
|---|---|
| Source revision tested | `4d2e0a8` (main; game files as of `0726ae3`, shot tuned to r1). Later commits add evidence only |
| Godot | 4.7.2.stable.official.ed1daf0bf, portable, Windows 11 |
| Renderer / GPU | Forward+, Vulkan 1.4.303, NVIDIA GeForce RTX 3070 Laptop GPU |
| Window | 1280×720 |
| Human checks | Rui, in the editor's windowed run (F5), 2026-11-22 |

| Check | Result |
|---|---|
| Baseline | Before: A6 baseline `292fe05` (A7.1). After: all 21 runs rerun by Claude at `4d2e0a8`, every exit 0. test_rules 23/0, test_input 14/0, test_materials 132/0, normal_map_check 9/0, impact_burst config/state 128/0 and 29/0, burning_embers config/state 156/0 and 54/0 at 60; test_burning_tint 49/0 and test_wall_targeting 10/0 at 30/60/144. Every log is byte-identical to the committed one, and none contains SCRIPT ERROR, SHADER ERROR or Failed loading resource. |
| Pins | `test_pins_a7.gd` 38/0 before the change (`d6d8596`) and after the re-pin (`7eb30c5`). It was still 38/0 at `4d2e0a8`. What changed and why: A7.2. |
| Read-back | `test_scarecrow_walk_readback.gd` (68 checks, all pass) and `test_archer_shot_readback.gd` (166/0). Named assertions: every track `resolves`; `length` (walk 0.5 s, shoot 15 frames); `step` (walk 1/8, shoot 1/30); `loop_mode` (walk LOOP_LINEAR, hold/idle/shoot LOOP_NONE); walk track 0 `update mode is UPDATE_DISCRETE`; `release_window` discrete; key times at every phase boundary (frames 0, 8, 9, 15); `hframes == 4` and every keyed frame inside the sheet (0..3); the seam (last key → length gap equals the key interval). The shoot read-back gained one check after the kept tuning: frame 8 bow = `deg_to_rad(-16.0)` (`0726ae3`, TUNING.md r1). |
| Mutations | 1a, 1b, 2 and 3 exit 1, each in `../a7-mutate`. 4 (fresh cache) exits 0, as expected for a keyed rig (A7.4). Extra mutation m5 (bow key back to −8°) fails only the new pin, 165/1. |
| Fresh cache | Mutation 4: `godot/.godot` deleted, `--import`, all four read-backs pass. The rig and clips are keyed `.tscn` text, not an imported rig, so there is no imported loop mode to lose (A7.4). |
| State machine | `test_archer_state_machine.gd` 107/0. It checks the structure against the saved resource (Start→idle Auto; idle→shoot Enabled; shoot→idle Auto + At End; xfade 0; callback PHYSICS). It drives real input through `Input.parse_input_event` and never calls `travel()`, `start()`, `cancel_shot()` or `play()`. |
| Edges | `test_archer_edges.gd` 325/0. Every boundary (T, T+18, T+19, T+31) × every interrupt at B−1, B and B+1 (A7.3). |
| Frame strips (fixture) | `captures/shoot/r0/` and `captures/shoot/r1/`: fixture captures from `godot/previews/shoot_preview.tscn`, run by Rui in windowed Movie Maker at `--fixed-fps 30`. Their logs are `logs/shoot_preview_r0.log` and `_r1.log`, and the enlarged crops are in `captures/shoot/sheets/`. The walk-cycle strip is `captures/walk/r0/`, a fixture capture from `godot/previews/walk_preview.tscn`, run by Rui the same way (log `logs/walk_preview_r0.log`, sheet `captures/walk/sheets/r0_cycle_x4.png`). |
| Two clocks | Walk: `AnimationPlayer` on IDLE (process); no gameplay reads it. Shot: `AnimationTree` on PHYSICS, read by `archer.gd` in `_physics_process`. Measured in the preview log: `release_window` true from tick 37 (strip 18), `fired@tick38` (strip 19). **Largest disagreement: 1 physics tick = 1/60 s ≈ 0.0167 s**, from tick order (the parent archer runs before its child tree). It is the same in r0 and r1, and the 0.3 s draw lead already includes it. |

### Human checks (Rui's words, 2026-11-22)

**The cycle seam.**
> a没问题

("No problem": the walk was watched for at least five wraps at normal speed, as the checklist asked.)

**The action in play.**
> b走开，让目标离开射击扇区。按设计，拉弓会被取消，不出箭，这点没看到，箭还是会打空，没有取消射箭，暂停和恢复后动画接得上，能明显看出拉弓和射箭后回正还有弓不动三个阶段

Translation: "b: walk away so the target leaves the cone. By design the draw should be cancelled with no
arrow. I didn't see that: the arrow still flew and missed, and the shot wasn't cancelled. After pause and
resume the animation continues correctly. The draw, the return to upright after the shot, and the still bow
are clearly three separate phases." The first two sentences repeat Claude's checklist instruction. The
observation starts at "这点没看到".

What Claude found (`evidence/a7-probes/probe_walkaway.*`, `56cff4e`):
- **Why it didn't cancel.** In the 0.3 s draw the archer can move at most 126 px. A target leaves the 120°
  cone only if its height above the archer is under 126 / tan 60° ≈ 73 px, so only a scarecrow at or near
  the wall can be walked out of the cone. Far targets stay in the cone and the shot goes ahead, as §5.5
  says.
- **Why the arrow missed.** A far target near the cone's edge is missed with or without walking. Standing
  still at x 766, the arrow misses the same target, because arrows fly straight at the target's position at
  release and do not lead. This predates A7.
- **The checklist was wrong.** Claude's instruction should have said this cancel only works on a target near
  the wall.

Rui's retry in play:
> 试不出来，稻草人走到墙的时候别的稻草人已经出来了，射箭不会取消

Translation: "Couldn't reproduce it. By the time a scarecrow reaches the wall, other scarecrows have already
come out, so the shot isn't cancelled." After a cancel the archer draws on the next target in the cone, so
in normal play the cancel is hidden by the next draw.

Rui watched Claude's windowed fixture (`evidence/a7-probes/probe_cancel_windowed.gd`, one scarecrow at the
wall; the probe only presses move_right). It was run at `--time-scale 0.25` and again at `0.1`, and the log
shows CANCELLED with 0 arrows both times:
> 什么都没看到，感觉弓根本就没动，不管这个了，进行下一步吧

Translation: "I saw nothing at all. It felt like the bow didn't move. Leave it, let's go on." This agrees
with the measurements: the run starts at a −4° lean and the cancel comes at about −7°, while the archer's
pixels match idle for clip frames 0–2 (CHANGE-BRIEF Revision 4).

**Result:**
- A startup cancel was **not seen by a human**, in play or in the fixture. It is established only by
  `test_archer_edges.gd` and the probes' logs.
- Pause and resume were seen to continue the animation correctly. The first report did not say which phase
  P was pressed in.
- **Pause in startup and in recovery, retried in play.** This was a gap found in the pre-film audit, so Rui
  pressed P once in each phase. Rui's words, which follow the wording of Claude's request:
  > 暂停时弓停在半倾的位置，再按 P 恢复后接着拉完、射出箭，弓往回摆的那约 0.2 s 内按 P，看恢复后弓接着回正。

  Translation: "When paused, the bow stopped half-leaned; after P again it finished the draw and fired. When
  I pressed P during the roughly 0.2 s swing back, after resuming the bow continued back to upright."
- The active frame (one frame, 1/30 s) cannot be hit by hand.
- On distinct phases, Rui's in-game words ("能明显看出…三个阶段") differ from Rui's note on the r1 preview
  ("如果不调整攻速的话很难完全区分三个阶段了"). Both are recorded as said.

**Registration.** Strip: `captures/walk/r0/`, a fixture capture from `godot/previews/walk_preview.tscn`
(agent-built, `fb1c943`), run by Rui in windowed Movie Maker at `--fixed-fps 30`.
- **How the strip holds the scarecrow still.** A real scarecrow walks by its own script, and a camera owned
  by the preview keeps its node origin on one screen pixel. The log `logs/walk_preview_r0.log` shows (640,
  360) on all 100 lines.
- **What was kept.** Frames 17, 20, 24 and 28 (cells 0–3), and 32 (cell 0 of the next cycle). The sheet is
  `captures/walk/sheets/r0_cycle_x4.png`.
- **Claude's measurement** (`evidence/a7-probes/walk_foot_position.*`). The pole foot spans x 638–641 on
  every frame from 17 to 32, and on 47, 62 and 77. Its bottom edge is at y 394 / 391 / 395 / 391, which is
  0 / −3 / +1 / −3 as brief §3 specifies. Cell 0 lands at the same place in every cycle.
- The sheet itself also passes `test_scarecrow_sheet.gd`, which checks the same foot x and y offsets in the
  PNG.

Rui's verdict on the strip:
> 没有漂移

("No drift.")

**Against the background.**
> c背景对比没问题

("No problem.") The checklist asked for:
- the archer over the dark gate (centre) and over the light stone and walkway (sides);
- the scarecrow on the meadow and tufts, and stopped on the pale walkway.

**The walk sheet's jagged eyes** (left open in Step 3).
> d眼睛的锯齿不仔细注意的话看不出来，可以接受

("Unless you look closely you can't see the jagged eyes; acceptable.")

### Claude against Rui

| Reading (whose, when) | Rui's verdict | Agree? |
|---|---|---|
| Agent, Step 4: the shot's pose amounts (bow −8°, pivot 1 px left / 3 px down, string +3 px / 110 %, +2° kick) would read in the strip | r0: "拉弓的幅度有点小，在正常状态下难以看清三个阶段" | **No**, the amount was too small. Changed to −16° in r1 |
| Agent, Step 7 (r0 reading): at normal speed the shot reads as a faint draw, a lean, a snap, then idle; recovery is indistinguishable from idle | r0 note agreed; in play (above): "能明显看出拉弓和射箭后回正还有弓不动三个阶段" | Agreed on the preview; **not** in play |
| Agent, Step 7 prediction for r1: the stave top overlaps the hood's right edge by 2–3 px at full draw | "压到边缘我认为可以接受" | Yes, with Rui's judgement that it is acceptable |
| Agent, Step 7 prediction for r1: frame 25 pixel-identical to r0 | Not Rui's call; Claude measured 220 px different (unseeded particles) | The prediction was **wrong** (TUNING.md) |
| Claude, Step 3: the walk sheet's leaning cells have jagged eyes and brim from nearest rotation, to be judged in play | "不仔细注意的话看不出来，可以接受" | Yes |
| Claude, Use It checklist: walking away cancels the draw | Rui did not see it in play | **No**: Claude's checklist was wrong for far targets (above) |

# Assignment 9 — Steering behaviours, taught

Steering (seek + hybrid separation, a limited steering force, decide-then-move) for the scarecrows,
pack spawns, an F3 debug view, and the teaching projects `teach/solution/` and `teach/starter/`.
Brief: `CHANGE-BRIEF.md` with revisions 1–2.

| | |
|---|---|
| Source revision tested | `55ce072` (main). Game source unchanged since `a71661a`; later commits change `teach/`, tests' printed text and documents |
| Godot | 4.7.2.stable.official.ed1daf0bf, portable, Windows 11 |
| Renderer | Forward+ (project default), same machine as A7.6 |
| CPU (cost runs) | AMD Ryzen 7 5800H, 16 threads |
| Machine checks | `./scripts/run-test.sh <test> <fps>` (game), `GODOT_PROJECT=teach/<p> ./scripts/run-test.sh <check>.gd 60` (teaching projects), headless; all rerun by Claude at `55ce072` on 2026-12-12 (`evidence/a9-final/run-all.sh`, `summary.txt`) |
| Human checks | Rui, 2026-12-12: in-play check (`evidence/a9-human/checklist-zh.md`), fresh-clone walkthrough (`fresh-clone-walkthrough-zh.md`) |
| Tryout | one participant (a classmate of Rui's), 2026-12-12 (`evidence/a9-human/tryout-A-returned.md`) |

Every run exited as stated below. No log contains `SCRIPT ERROR`, `SHADER ERROR`, `Failed loading resource`
or a line starting `ERROR`. After the final run, every log in `logs/` was byte-identical to the committed one.

## A9.1 Baseline, before and after

| Suite | Fps | Before (`f782585`, 2026-12-11) | After (`55ce072`) |
|---|---|---|---|
| `test_rules.gd` | 60 | 23/0 | 23/0 |
| `test_input.gd` | 60 | 14/0 | 14/0 |
| `test_materials.gd` / `normal_map_check.gd` | 60 | 132/0, 9/0 | 132/0, 9/0 |
| `test_burning_tint.gd` | 30, 60, 144 | 49/0 each | 49/0 each |
| `test_wall_targeting.gd` | 30, 60, 144 | 10/0 each | 10/0 each |
| `test_impact_burst_config.gd` / `_state.gd` | 60 | 128/0, 29/0 | 128/0, 29/0 |
| `test_burning_embers_config.gd` / `_state.gd` | 60 | 156/0, 54/0 | 156/0, 54/0 |
| `test_pins_a7.gd` | 60 | 38/0 | 38/0 |
| `test_scarecrow_sheet.gd` / `_walk_readback.gd` | 60 | 36, 68 PASS | 36, 68 PASS |
| `test_archer_parts.gd` / `_shot_readback.gd` | 60 | 13/0, 166/0 | 13/0, 166/0 |
| `test_archer_state_machine.gd` / `_edges.gd` | 60 | 107/0, 325/0 | 107/0, 325/0 |

All 21 runs keep their counts. Every log is identical to its baseline except one. In
`test_scarecrow_walk_readback`, two lines print a different `Sprite2D#` instance id since the F3 input
action was added (`585ada6`). With the old `project.godot`, the log is identical again. No assertion or
value changed (`teach/DEBUGGING.md` entry 7).

**Pins of today's behaviour** (`test_pins_a9.gd`):
- 17/0 before any change (`11d0076`).
- After the change, the 10 INVARIANT rows still passed. The CHANGES rows failed as the brief predicts:
  12/5 after steering, 11/6 after packs.
- The CHANGES rows were re-pinned in their own commit (`a8ce57f`), giving 17/0 at 30/60/144.
- A mutation (`STEER_SEP_WEIGHT` 2.0 → 2.1) fails four re-pinned rows, so the re-pin is not
  self-confirming.

## A9.2 Technique behaviour (headless, 60 Hz physics, seeded where randomness exists)

| Rule | Test, fps | Result | Measured |
|---|---|---|---|
| R1 lone identity | `test_steering_rules`, 30/60/144 | PASS | wall at tick 574, x 200 throughout, Δv 0 |
| R2 separation in one tick | `test_steering_rules`, 60 | PASS | pair 20 px: v.x −1.7966 / +1.7966 after tick 1; coincident pair: the later spawn goes right, gap at the wall 55.999 px, positions finite |
| R3 crowd fans out | `test_steering_scenarios`, 60 | PASS | closest walking pair from 3 s on 44.02 px (≥ 40), all at the wall at 14.37 s (≤ 16), 0 upward steps. Exact mirror layout (known limit, Revision 2): 21.97 px, and 44.71 px while above y 474 (asserted ≥ 40) |
| R4 limits | `test_steering_rules`, 60 | PASS | over 69,632 scarecrow-ticks in 9 scenarios, max speed 45.0000038 px/s, max Δv 2.0000019 px/s per tick (limit 2, tolerance 1e-3) |
| R5 the wall | `test_steering_scenarios`, 60 | PASS | walkers dropped onto standers land 38.04 px aside (≥ 35) and never move up; standers never move; gate falls 8 × 5 / 60 per tick on the real path (error 3.8e-14) |
| R6 decide, then move | `test_steering_rules`, 60 | PASS | S2 in spawn order vs reversed child order, 600 ticks: largest difference 0.000000000 px |
| R7 determinism | `test_steering_game`, 60 | PASS | two seed-7 runs with scripted A/D input: 13,817 scarecrow-ticks, 0 differ |
| R8 edges | `test_steering_rules`, 30/60/144 | PASS | crowd at x 40 / 1240: x in [40, 198.6] and [1081.4, 1240]. Crowd from outside the brake zone: entered at up to 32.94 px/s outward, stopped by x 38.91 / 1241.09, Δv ≤ 2.0000019 |
| R9 pack spawns | `test_steering_game`, 60 | PASS | the 11 spawns before 30 s unchanged; packs at events 12, 15, …, 27; members 20 px apart at y −40; next wait 3 intervals (±1 tick) |
| R10 packs fan out | `test_steering_game`, 60 | PASS | steering on: every pair ≥ 40 px by tick +45 (6 of 6 packs measured); off: 20.000 px for the whole second |
| R11 debug view | `test_steering_game`, 60 | PASS | F3 shows and hides the view in play and after game over; run with the view on from tick 0: 0 of 13,817 ticks differ from run A |

No test calls a `Steering` or `CrowdSteering` function. Each test spawns through `Game.spawn_scarecrow()`
or the real spawner, drives the archer with `Input.parse_input_event`, and lets the physics loop run.
`--fixed-fps` only changes render frames; physics stays at 1/60 s, so the 30/60/144 logs are identical.

## A9.3 Price

`godot/tests/cost_steering.gd` follows the A6 method:
- an empty-scene baseline;
- 60 warm-up frames, then 300 timed frames;
- steering off vs on, with the same spawn points;
- the debug view hidden;
- no scarecrow reaching the wall during timing.

It ran in six fresh processes: three by the agent (`evidence/a9-cost/run1-3.log`) and three by Claude
(`claude-rerun1-3.log`).

| At 41 scarecrows (the most alive at once) | Price per scarecrow per frame | Budget |
|---|---|---|
| dense (every scarecrow has a neighbour within 56 px) | 7.27, 7.27, 7.00, 7.18, 7.79, 7.31 µs | ≤ 10 µs: **PASS** in all six |
| spread (no neighbour in range) | 5.45, 5.62, 5.62, 5.47, 5.53, 5.54 µs | |

- The worst case, 7.79 µs × 41 ≈ 0.32 ms, is 1.9 % of a 16.7 ms frame.
- With no neighbour in range the price is still about 5.5 µs. Most of the cost is the pair loop, the
  snapshot and the sort, not the separation terms.
- At 8 scarecrows the price varied from 3.5 to 7.5 µs between runs, so only 41 is judged against the
  budget.
- Headless prices the CPU only; drawing, including the debug view, is not measured.

## A9.4 Exercise checks (`GODOT_PROJECT=teach/<p> ./scripts/run-test.sh <check>.gd 60`)

| Check | Solution | Starter | Starter fails on (first FAIL line) |
|---|---|---|---|
| `check_ex1_seek.gd` | 9/0, exit 0 | 2/3, exit 1 | `agent did not move on the first tick; ... seek may still return Vector2.ZERO.` |
| `check_ex2_separation.gd` | 6/0, exit 0 | 1/5, exit 1 | `after the first decision the left agent's velocity.x is 0.000 and the right one's 0.000; ...` |
| `check_ex3_steer.gd` | 3/0, exit 0 | 1/2, exit 1 | `speed reached 0.0 px/s and velocity changed 45.0 px/s in one tick (tick 1); limits are 45 and 2. ...` |
| `check_ex4_order.gd` | 3/0, exit 0 | 1/2, exit 1 | `spawn #4 differs by 0.01 px at tick 52 after child order was reversed. ...` |
| `check_challenge_wall.gd` (optional) | 8/0, exit 0 | 2/3, exit 1 | `walker #5 stopped 450.0 px above the wall, ...` |
| `smoke_scenes.gd` (not an exercise) | 6 scenes load, exit 0 | 6 scenes load, exit 0 | — |

- Every starter failure is an assertion; no starter log has a script error.
- Logs: `logs/solution_check_*_60fps.log` and `logs/starter_check_*_60fps.log`.
- The two `tests/` folders are identical.

**Each check depends only on its own exercise and earlier ones.** Claude built partial projects: the
starter with the solution's code for some exercises only (`evidence/a9-teach-partials/`).
- P1 (exercise 1 done) passes check 1 and fails check 2.
- P2 passes checks 1–2 and fails check 3.
- P3 passes checks 1–3 and fails check 4.
- The coordinator alone passes check 4.
- With textbook 2-D separation, all four exercise checks pass and the challenge fails: walkers stop
  28 px above the wall.

## A9.5 Debug visualization (HUMAN CHECK, Rui, 2026-12-12)

Rui's answers are verbatim, with translations by Claude.

| Scene | Question (Claude's checklist) | Rui |
|---|---|---|
| S1 `main.tscn` | F3 shows, a second F3 hides? | 可以 ("yes") |
| | A lone scarecrow: one cyan line straight down, no orange line? | 对 ("right") |
| | Packs after 30 s: outer members' orange lines point outward; three separate enemies within about 1 s? | 是的 ("yes") |
| | F3 after game over; R restarts normally? | 可以，正常 ("yes, normal") |
| S2 `crowd_preview.tscn` | Orange lines point outward from the block's centre at the start? | 是的 ("yes") |
| | A fan within 3 s, circles no longer overlapping? | 是 ("yes") |
| | Any cyan line pointing up near the wall? | 没有 ("none") |
| S3 `wall_arrival_preview.tscn` | A rightward orange line once a walker reaches the grey circle below? | 是的 ("yes") |
| | Lands about 38 px to the right, looks natural? | 自然 ("natural") |

So the view shows the decisions the tests assert: the push direction (R2/R10), the never-upward
velocity (R3/R5) and the sideways landing (R5).

The optional S2-mirror item was not answered.

## A9.6 In play (HUMAN CHECK, Rui, 2026-12-12)

| Question | Rui |
|---|---|
| Any scarecrow walking back up, or out of the screen? | 没有 ("none") |
| Difficulty with packs | 难度相比之前没有明显变化 ("no obvious change in difficulty") |
| Any hitch with the debug view on? | 没有 ("none") |
| Any change to A/D movement, shooting, hit effects, burning, archer animation, pause? | 没有任何变化 ("no change at all") |

The checklist asked for at least three runs past 30 s, but the number of runs Rui played was not
recorded. Two things are missing: the date and revision, which Claude added and labelled, and the run
count (`ed38852`).

## A9.7 Fresh-clone walkthrough (HUMAN CHECK, Rui, 2026-12-12, `063d258`)

Rui cloned to a new folder at `a544643`, then followed `teach/TUTORIAL.md` exactly as written until
exercise 1 passed, in about 20 minutes (17 plus an F3 retest). Claude checked the record against the clone: only `seek()`
changed, and its log is 9/0.

| Where | What broke | Change Rui made to the tutorial |
|---|---|---|
| Start (requirements) | `godot --version` in PowerShell: `The term 'godot' is not recognized ...`. Git Bash finds it through a shim | run the check in the same Git Bash session; how to make `godot` available there |
| §1, the wrapper | A full path in the outer command does not reach the bare `godot` inside `run-test.sh` | says so, with an exported Bash function as a fallback |
| §1, the import | Skipping `--import`: `SCRIPT ERROR: Parse Error: Could not find base class "Scenario".` and missing class names | the import is "required once" in a fresh clone, with the error to expect |
| §1, F3 | Worked with the physical F3 key | names the physical key and what a successful toggle looks like |

The starter's exercise 1 failure matched the tutorial word for word. The seek scene went up-left first,
then right.

## A9.8 Tryout (HUMAN CHECK, one participant, 2026-12-12)

| | |
|---|---|
| Who | a classmate of Rui's: a software-engineering undergraduate with basic programming experience and "a little" Godot. That is a partial match for the brief's learner, who writes Godot 4 / GDScript |
| Material | the tryout package (`scripts/make-tryout-package.sh`: starter, tutorial, debugging guide, wrapper; no solution), and a form the participant filled in. The participant returned free text, transcribed verbatim |
| Exercise | 1 (seek). Before: `RESULT check_ex1_seek: 2 passed, 3 failed`. After: `9 passed, 0 failed` |
| Stuck | nowhere. The environment set-up went smoothly, and the participant credited the tutorial's note that `godot` must be found in the same Git Bash session |
| Objective 5 (cause before code) | 2 of 2 right: "seek() still returns the zero vector" before opening the file; the "did not reach the target" failure was judged a consequence of the first, not a second problem |
| Debug view | not used |
| Not recorded | start and end times, the participant's system, whether anyone helped |
| Consent | anonymous quotes allowed, reported by Rui from their chat (`a65b5e3`) |

The participant's words (verbatim; translation by Claude):

> 失败信息对定位问题很有帮助。其中最有用的是：agent did not move on the first tick … seek may still return Vector2.ZERO
> ("The failure messages helped a lot in locating the problem. The most useful was: …")

> 帮助最小的是：the later targets are not tested。它只是说明第一个目标没有到达所造成的后果，对定位根本原因帮助不大。
> ("The least helpful was 'the later targets are not tested'. It only describes the consequence of the first
> target not being reached; it does little to locate the root cause.")

> 教程第 2 节在 Exercise 1 之前一次介绍了后续所有练习会使用的概念。对于只完成短试用的人来说，这一部分稍长。
> ("Section 2 introduces, before Exercise 1, every concept the later exercises use. For someone doing only
> a short tryout, it is a bit long.")

**Changes made in response:**
- Claude changed the INFO line in `check_ex1_seek.gd` to name the cause and say to fix the first FAIL
  (`924530e`, Rui's OK). Solution 9/0, starter 2/3, both rerun.
- Rui added a "Short path for Exercise 1" and a first-run checklist to the tutorial (`55ce072`). Claude's
  review of that edit found an unclosed code fence, which Rui fixed.

## A9.9 Inspect-and-revise cycles

1. **The edge rule broke the force limit (headless observation).**
   - Step A's R4 failed: the edge rule zeroed v.x, a change of 44.05 px/s in one tick (`7a03c7e`).
   - Revision 1 brakes in a 44.875 px zone instead. R4 passes at 2.0000019 (`0d69c23`).
2. **The 40 px rule failed on a mirror-symmetric crowd (headless observation).**
   - R3 measured 21.97 px (`e2af44c`). The diagnosis (`e036414`) showed the cause was symmetry, not
     the code.
   - Revision 2 adds a seeded jitter and keeps the mirror as a named known limit (`e6ef4d4`).
3. **A test that could not fail.**
   - R8's crowd started inside the brake zone.
   - A brake case starting outside the zone was added, with a "not vacuous" assertion.
4. **The walkthrough.** Three breaks led to three tutorial changes (A9.7).
5. **The tryout.** A check message the learner found least helpful was rewritten. A reading path was
   added (A9.8).

No assertion was deleted and no expected value was weakened to get a green result. The two brief
revisions changed rules with evidence and Rui's decision, and each says why.

## A9.10 What no headless run shows, and what is open

- Headless draws nothing. Whether the debug view's lines are readable, and whether packs read as three
  threats, rests on A9.5 and A9.6.
- The difficulty judgement is one person's: Rui's "no obvious change", plus the scripted stand-ins' 8/8
  wins. Packs were not played by anyone else.
- The tryout had one participant, who did exercise 1 only. That participant made none of the six
  predicted mistakes (brief §6), so those predictions are still unobserved, and challenge 6 (the
  wall) can only be observed by someone who attempts the challenge.
- The exact mirror-symmetric crowd still funnels two walkers to 22 px just above the wall. It is a known
  limit, covered by a test.
- The cost excludes rendering.
