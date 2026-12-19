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
| 2026-12-18 | run 7, `b0e1c9e` (front/app.tscn, normal launch) | "有地方要改"; then: "嗯，燃烧特效就用之前的，嗯，然后找火火箭，我看了一下，上面不要火焰，不要做成这种形状，我希望，就是它是火苗的形状，而不是这种一滴的形状，啊，然后还有，呃，冰和电的标记都没问题。呃，但我认为就是被冻结减速和这个被电击打之后的这个特效不太好。这这两个特效太丑了。" (voice input, transcribed as given) | run 7b: see brief Revision 11 |
| 2026-12-18 | run 7, `b0e1c9e` | (follow-up, same session) "轮盘上的火苗标记也要改" | run 7b: see brief Revision 11 |
| 2026-12-18 | run 7b, `eca215e` (normal launch) | "可以，继续 Run 8"; then, before run 8 started: "先不要做任务八，先把盾牌燃烧的特效做一下吧，要跟普通的燃烧有区别，我希望是盾牌的部分燃烧，同时我还想改一下游戏的基础画面，城墙和宝箱在2d平面的呈现太蠢了" | run 7b accepted; run 8 postponed; shield-burn look and wall/chest presentation come first |
| 2026-12-18 | `eca215e` (Claude's questions, with the current-look capture `evidence/a10-look/before/01_full.png`) | shield burn: "盾面烧焦 + 边缘火苗"; wall and gate: "Blender 建模再渲染成图"; Mimi: "城墙后的院子里" | brief Revision 12 |
| 2026-12-18 | Revision 12, `dd8df01` (normal launch) | "可以，继续 Run 8" | shield burn look and Blender wall, gate, Mimi accepted; run 8 starts |
| 2026-12-18 | `dd8df01` (Claude's questions) | card thresholds: "10/25/45/70/100"; element cards: "烈火：燃烧更久, 寒霜：冻得更久, 高压：导电更痛, 连锁闪电（第二级）"; general cards: "快射：射得更快, 利箭：物理伤害更高, 修墙 + 修墙 II, 厚门：城门减伤"; teaching levels: "按建议" | brief Revision 13; run 8 |
| 2026-12-18 | `2714cb4` (during the run-8 plan session) | "卡牌像是穿透剑，还有多重剑，也都可以做。呃，比如说有一个追踪的，然后还有呃定期的这个其他小人，就是可以把门的那个加厚或者回血换成，就是呃可以召唤一个小人小人，然后来一直帮忙修城墙，给城墙回血。嗯，然后连锁闪电不一定要在这个呃，就是这个高压之后，你可以做成平行的，然后出现那个关卡强化的选择是随机的。然后那个火也可以加，就是呃比较贴近的稻草人，呃他们之间会这个火会就是燃烧效果会传播，嗯，嗯，我希望这个强化卡池大一些。" (voice input, transcribed as given) | brief Revision 14: a larger pool |
| 2026-12-18 | `2714cb4` (follow-up, same message thread) | "嗯，然后连锁闪电可以，就是比如说一级是可以跳多远，然后二级是可以跳多远，呃，然后三级就是可以是升级的这种，然后这个比如说高压电就不一定要是加伤害，就也可以说就是我选了高压电之后，我的电剑就能对稻草人造也造成电击伤害，呃，然后当然也可以加伤害。呃，然后就比如后期就是如果呃高压电呃就是就是选择这这个电的强化比较多之后，就是可以呃相当于比如说就是满屏放电那种，就是我我认为这个游戏的主模式就应该是这个无尽模式。" (voice input, transcribed as given) | brief Revision 14: cards with levels 1-3, a lightning capstone, Endless as the main mode |
| 2026-12-18 | `1e54b67` (during the run-8 re-plan) | "呃，关于卡牌，我还有一点想法，就是呃，可以就是这个融化的反应不是就是已经预装了吗？就是呃，可以把电跟火的反应，还有冰跟火的反应，呃，加入也加入到这个选项卡中来。呃，我认为目前的这个强化数值给的是有一点保守了，呃。当然，这个跟呃无尽模式后期出怪的强度也有关。呃，你先做出来，玩完了再调吧。" (voice input, transcribed as given) | brief Revision 14 item 5: Melt and Overload reaction cards; numbers kept for the first build, tuned after Rui plays |
| 2026-12-18 | `a06c2b2` (during the run-8 build) | "爆炸伤害按反应伤害的规则算：立着的木盾会被炸掉吧，铁怪的护甲对爆炸可以有抗性，但不应该有物抗那么高，百分之五十吧" | brief Revision 14 item 7: Overload knocks a standing shield off; iron takes 50 % of the burst |
| 2026-12-18 | run 8, `c7f3961` (normal launch, Endless) | "嗯，目前我玩了一下，呃，两个问题，一个是就是呃木盾稻草人必须等这个灼烧五秒，呃盾才会掉，然后这五秒打它是无效的，这个交互性我认为非常的差，嗯，尤其是呃我这这个游戏目前只能就是它它会自动打最近的敌人，然后。你的剑打到稻草人，打到这个木盾稻草人上就会吞剑，呃，这点我认为交互性非常差。是虽然我已经加了这个就是爆炸掉盾的这个机制，但这个机制需要选到。呃，就比如我刚才玩了一把，呃，在连续出这种木盾稻草人的情况下，嗯，就是挂的非常快，我连第二张卡都没有选到。呃，然后还有就是，呃，我希望 UI 改一下，就是你做成那种经验条类似的，就是比如说我一旦杀够怪了，呃，我就可以，就是应该是比如宝箱怪可以吐给我这个三个加强，然后再在那个屏幕下方做一个类似于经验条的这种东西，就是不要呃直接就是文字打在屏幕上。呃，目前想到的改动就这么多。" | shield 5 s wait swallows arrows (bad); died before the 2nd card under repeated shields; wants an XP bar at the bottom and Mimi spitting out the three cards |
| 2026-12-18 | `6d66636` (Claude's question) | shield fact line: "箭会削盾，火烧得更快 (Recommended)" | Revision 15.4 |
