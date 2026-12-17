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
