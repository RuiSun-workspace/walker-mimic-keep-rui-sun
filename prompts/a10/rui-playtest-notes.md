# Rui's playtest remarks during A10, verbatim

Recorded by Claude from Rui's chat messages, word for word, with the build Rui played. These are Rui's
words; Claude adds only the date, the build and what was done about each. Rui's own observation notes
stay in `my-observations.txt`.

| Date | Build played | Rui's words (verbatim) | What happened next |
|---|---|---|---|
| 2026-12-17 | run 1, `4746105` (`game/main.tscn`) | "能看出来冰灭火，减速也能看清，但是冰和电的命中效果还没有，冰冻过后也需要有状态显示" | ice and lightning hit effects and a status display added in run 2 (brief Revision 2) |
| 2026-12-17 | run 2, `3ab1c74` (`previews/enemy_playground.tscn`) | "能分辨出来，但特效太粗糙了，以后再改，数值也有点问题，继续下一步吧" | effects polish and numbers left for later (brief §13 T3); next step, the §6 audit |
| 2026-12-17 | run 4, `1d0d664` (`previews/play_encounter_1.tscn`, `play_encounter_2.tscn`, `play_endless.tscn`) | "关卡一太难了，小稻草人出的太多了，很难再处理冰史莱姆的同时处理那么多小稻草人，我无法通关，第二关的难度正常，无尽模式我大概能活60秒，考虑到可以选择加成这个强度可以接受" | Encounter 1 scarecrow spacing retuned (brief Revision 5); Encounter 2 and Endless kept |
| 2026-12-17 | Revision 5, `42f3655` (`previews/play_encounter_1.tscn`) | "合适，开始 Run 5" | Encounter 1 at a scarecrow every 6 s accepted; next, run 5 (save) |
| 2026-12-17 | run 6, `566820a` (front/app.tscn, normal launch) | (answers to Claude's questions) save check: "重开后记录还在"; keyboard path and screens: "都顺利、看得清"; card frequency (T1): "越往后越难拿"; font (T5): "给我看一下这两种字体，我没见过" | persistence HUMAN CHECK passed (real save.json: Encounter 1 cleared 99.7, Encounter 2 cleared 35); font samples made for Rui; T1 to be numbered |
| 2026-12-17 | run 6, `566820a` | font: "Fredoka" (reason not yet given); then: "关卡一的出怪还是有些少了，史莱姆出现前经常打完稻草人了，先不要纠结卡了，现在我认为需要先提升一下UI质量，需要区分冰火雷三种箭的显示效果，同时把那个切换元素的轮盘做出来，然后命中特效也需要做的更好"; Encounter 1 spacing: "每 5 秒一个" | Encounter 1 scarecrow every 5 s (Revision 9); cards deferred; run 7 becomes UI: arrow looks per element, element disk, better hit effects, Fredoka |
