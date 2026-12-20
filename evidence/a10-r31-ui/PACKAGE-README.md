# Mimic Keep · R31 美术整合版

## 本机试玩

- 在 `play` 中启动 `MimicKeep-UI.exe`。若要转发，使用 `Mimic-Keep-UI-Windows.zip`。请将 .exe 和 .pck 放在一起。无需安装 Godot 或 Blender。
- 完整 Godot 4.7.2 工程在 `Polish/godot/project.godot`。继续使用之前两版美术试玩的独立存档目录，主工程和原版存档保持原样。
- 14 秒演示在 `preview/Mimic-Keep-UI.mp4`。开头是标题和引导页，约 3 秒开始切换元素，6 秒开始选卡，9 秒起展示三个 Boss 和城门濒危效果。视频使用 Godot 实际游戏场景，外部脚本安排敌人、卡牌与按键，便于在短片里集中查看效果。正式对局保持原有规则。
- `preview/` 中的原始截图可用于比较轮盘三个状态、选卡前后、城门受损和两个教学关。测试结果在 `preview/checks.txt`。

## 本次变化

| 画面 | 改动 |
|---|---|
| Mimi | 重新建模木箱、铜包边、宝石锁、牙齿和眼睛。正常、眨眼、张嘴、担心四种表情共享底座。城门血量低于原有三分之一阈值时显示担心表情。 |
| 属性轮盘 | 搪瓷表盘、金属外圈及三枚独立元素徽章。上方选中位放大并高亮，转动时图案始终正立。保留原有顺序、空格键、0.2 秒转动时间和快速连按处理。 |
| 战斗界面 | 给城门血量、关卡计时和击杀数分区。Boss 头像、分段血条和半血分裂标记使用同一套框饰。木盾耐久显示剩余厚度。经验条与底部操作区分开。 |
| 选卡 | 压暗背景，让卡牌从可见的宝箱嘴里飞出。新卡和已持有卡保留原描述及数值。每张卡上点亮的菱形数量代表此次选择后的等级，总数代表等级上限。 |
| 标题 | 使用同一只 Mimi 和城墙模型，辅以落日、金币与星光。保留原按钮、键盘焦点和记录栏。 |

## 交给 Claude

只需本次的 `Mimic-Keep-UI-for-Claude.zip`，其中已包含前两轮的弓手、城墙、普通敌人、Boss、技能、攻城动作和本轮界面。包内 `godot/` 是相对于现有项目的更新文件，不是可以在空目录直接打开的完整工程。

1. 对照 `manifest.json` 中的 SHA-256。before 为主项目基线，field 为第一版美术，siege 为上一轮 Boss 版，after 为本版。空值表示该版本无此文件。若本地已等于 after，可跳过。若等于任一较早版本，可应用新版。其他情况请按差异合并，保留主线已有修改。
2. 添加 `godot/art/regalia/` 中的图集、绘制脚本、UID 和导入文件。合并 `front/twilight.gd`、`front/card_icon.gd` 与 `game/` 中的 keep_view、element_disk、hud、boss_bar、card_bar、run_menus、status_view。保留 `art/siege/impact.gd` 中对过小星光的保护。若未合并前两轮，使用包内其余美术文件和弓手场景。
3. 继续使用主项目的 project.godot、战斗逻辑、数值表、音频、设置与存档路径。包内未附试玩专用的 project.godot。保留原版素材供原始场景和历史脚本引用，运行时 Mimi 读取新图集。
4. 用 Godot 4.7.2 重新导入。在主菜单进入无尽模式，连续按空格检查元素切换。检查选卡飞入、键盘焦点、暂停、低血量、城门破损、Boss 护盾与分裂提示。检查原有两关的计时和通关流程。重新导出游戏。
5. 将 `source/` 放在 Godot 资源目录之外，按仓库惯例保留资源来源及 AI 协作记录。此前两个美术包无需再覆盖本版。

## 源文件

美术包内有九个可编辑的 Blender 5.1.2 工程。前七个在 `source/archer/`、`source/creatures/`、`source/wall/` 和 `source/bosses/`。本轮新增 `source/regalia/mimi/mimi.blend` 和 `source/regalia/dial/dial.blend`。后者包含轮盘与徽章的两套场景。在各自目录执行对应脚本会重建模型和图片，手动修改过的模型请先另存。

```text
blender -b -t 5 --factory-startup --python-exit-code 1 -P build_mimi.py
blender -b -t 5 --factory-startup --python-exit-code 1 -P build_dial.py
```

Mimi 图集按行排列，每格 480 × 440，游戏内以 1/4 大小显示。每格底座位于 y=412，开口中心位于 (240,232)。`tokens.png` 按火、电、冰排列，每格 256 × 256。请保留贴图的 mipmaps 导入选项。

Rui Sun 提出美术方向，OpenAI Codex 使用 Blender 和 Godot 在本地制作模型、材质、渲染脚本、动画与界面。沿用原作的设定、玩法、音效及 Fredoka 字体，没有引入其他模型或外部贴图。
