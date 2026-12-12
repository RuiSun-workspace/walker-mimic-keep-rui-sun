# TUTORIAL.md 提纲与提示（Claude 提供，2026-12-12）

**这份文件不是教程正文。** 作业规定教程的讲解要由你用自己的话写（CLAUDE.md 的 Ownership 一节）。这里只有三类东西：结构、每节要回答的问题，以及你写作时会用到的**事实**（文件名、命令、数字），这些事实我都在仓库里核对过。教程用英文写，和其他交付物一致。写完后我帮你审阅；你采纳的修改会记进 SOURCES.md。

作业对教程的要求（Step 4）：
1. 理论基础，深度适合你的学习者；
2. 从 starter 出发的推进顺序；
3. 每个练习一节，写明它对应的学习目标和运行检查的确切命令；
4. 图（图片或 Mermaid 代码块）；
5. 一个超出练习范围的挑战。

你在 brief §2 定的学习者是：会写 Godot 4 / GDScript、但从没写过游戏 AI 的程序员。所以 `Vector2` 加减、`length()`、节点和 `_physics_process` 可以直接用、不必解释；但"转向""权重组合""限力""先算后动"都要从头讲。

---

## 建议的章节结构

### 0. 开头（几句话）
要回答的问题：
- 这篇教程教什么？学完能做到什么？（可以直接列出你在 brief §3 写的 5 条学习目标。）
- 需要什么：Godot 4.7.2、终端；在 Windows 上运行包装脚本需要 Git Bash。
- 这套技术在 Mimic Keep 里用在哪里（稻草人互相散开），想看完整版可以打开游戏按 F3。

可引用的事实：
- 游戏里的完整实现：`godot/game/steering.gd`、`godot/game/crowd_steering.gd`；调试视图：`godot/game/steering_debug.gd`。
- 教学项目和游戏用的是同一组常量：最高速度 45 px/s、分离半径 56 px、分离权重 2、最大转向力 120 px/s²（`teach/*/support/steering_config.gd`）。

### 1. 准备：打开项目、运行一个检查
要回答的问题：
- 怎么在编辑器里打开 starter？怎么运行一个场景？怎么开调试视图？
- 怎么在终端里运行检查？失败时输出长什么样？

可引用的事实（请在 fresh clone 里亲自走一遍再写，作业要求这一步）：
- 编辑器：项目管理器 → Import → 选 `teach/starter/project.godot`。主场景是 `scenes/crowd_scene.tscn`。打开其他场景后按 F6 运行当前场景；运行中按 **F3** 切换调试视图。
- 第一次在终端里运行前，项目可能需要导入一次（脚本用了 `class_name`）：
  `godot --headless --path teach/starter --import`
  （fresh clone 时是否必需，请你走查时确认，结果写进 TEST-REPORT。）
- 从仓库根目录运行检查（Git Bash）：
  `GODOT_PROJECT=teach/starter ./scripts/run-test.sh check_ex1_seek.gd 60`
  日志写到 `logs/starter_check_ex1_seek_60fps.log`。
- 不用包装脚本的写法：
  `godot --headless --fixed-fps 60 --path teach/starter --script res://tests/check_ex1_seek.gd`
- 每个检查对每条断言打印一行 `PASS` 或 `FAIL`，下一行是给学习者的提示；只要有一条失败，就以退出码 1 结束。

### 2. 理论基础
要回答的问题（用你自己的话、按学习者的水平）：
- 什么是"转向行为"？它和"直接把位置设到目标点"有什么不同？
- 三个量分别是什么：**期望速度**（desired velocity）、**当前速度**、**转向力**（steering force = 期望 − 当前）。为什么不直接把速度设成期望速度？
- 为什么要限制两次：每帧速度最多变化 `max_force × delta`，最终速度不超过最高速度？`delta` 在这里起什么作用？（这正对应你预测的学习者难点 3。）
- 多个行为怎么组合：加权相加。seek 的单位是 px/s，分离推力是 0–1 量级的无单位数，所以要乘 `weight × max_speed` 才能相加（对应难点 4）。
- 多个代理为什么要"先算后动"？
- 这套方法的局限：只看局部邻居，不做路径规划；对称情况会出问题（见挑战和 DEBUGGING）。

来源（作业要求，讲概念出处时要引用）：
- Craig W. Reynolds, "Flocks, Herds, and Schools: A Distributed Behavioral Model", SIGGRAPH 1987（群体行为、分离的出处）。
- Craig W. Reynolds, "Steering Behaviors For Autonomous Characters", Game Developers Conference 1999（seek、组合、steering force 的出处；`steering.gd` 的注释里引用的就是这篇）。
- **如果你要说某个商业游戏用了转向行为**：必须给出演讲、postmortem 或访谈作为来源；找不到来源就写明"这是我自己对游戏的理解"。我没有替你找任何商业游戏的例子，也不建议凭印象写。

可以提一句：Godot 4.7 没有内置的 seek 或分离行为；最接近的内置功能是 `NavigationAgent2D` / `NavigationServer2D` 里基于速度的避障（RVO）。本教程是手写转向，不用内置功能。（这是 brief §8 Q1 的说法，请用你自己的话写。）

图的想法：
- **矢量图**：画一个代理、它的当前速度、期望速度，以及两者之差（转向力）。可以用一张手绘或截图（截图只截 Godot 窗口），也可以用 Mermaid 以外的图片。
- **每帧流程图**（适合 Mermaid `flowchart`）：拍快照 → 对每个代理：seek → separation → combine → steer → 全部写回并移动。

Mermaid 语法提醒（只是格式示例，标签请你自己写）：
````
```mermaid
flowchart LR
    A[...] --> B[...]
    B --> C[...]
```
````

### 3. starter 里有什么、你要改哪里
要回答的问题：
- 学习者只改哪两个文件？其他文件是什么、为什么不用改？
- starter 现在运行起来是什么样（几乎什么都不动），为什么？

可引用的事实：
- 学习者只改 `steering.gd`（练习 1–3）和 `coordinator.gd`（练习 4）。`support/` 是代理、快照、调试视图等支撑代码，`scenes/` 是 6 个场景，`tests/` 是检查。
- starter 里各部分的现状（brief §4.5）：

  | 部分 | 练习 | starter 里的样子 |
  |---|---|---|
  | `seek()` | 1 | 返回 `Vector2.ZERO` |
  | `separation()` | 2 | 返回 `Vector2.ZERO` |
  | `combine()` | 2 | 原样返回 seek，忽略分离 |
  | `steer()` | 3 | 直接返回期望速度，没有任何限制 |
  | coordinator | 4 | 一边算一边移动，读到的是已经动过的邻居 |

- 为什么后面几部分不是空的：这样练习 1 写对了就能立刻看到效果，每个检查只依赖它自己和前面的练习。（我用中间版本实测过这一点：`evidence/a9-teach-partials/README.md`。）

### 4. 练习 1 — seek（学习目标 1）
要回答的问题：
- seek 的期望速度怎么从"目标 − 当前位置"得来？为什么要归一化再乘最高速度？
- 已经在目标上时怎么办？（零向量归一化在 Godot 里会**静默**返回 (0, 0)，除以零长度会得到 NaN 且不报错——这是我在 4.7.2 上探针测出来的，`evidence/a9-probes/summary.md` §6。）
- 典型错误是什么样子（你预测的难点 1：方向写反）？在检查输出里会看到什么？

可引用的事实：
- 场景：`scenes/seek_scene.tscn`。代理从 (640, 400) 出发，先去左上的 (520, 280)，到了再去右边的 (760, 280)。
- 检查：`check_ex1_seek.gd`。第一帧必须朝目标方向走（夹角约 8° 以内）；60 帧后要更近；速度不超过 45；在"距离 / 45 + 1 秒"内到达；放在目标上时速度保持为零、坐标有效。
- 命令：`GODOT_PROJECT=teach/starter ./scripts/run-test.sh check_ex1_seek.gd 60`
- starter 上的失败提示是：`FAIL: agent did not move on the first tick; expected movement toward the target (520.0, 280.0). seek may still return Vector2.ZERO.`

### 5. 练习 2 — separation 和加权组合（学习目标 2）
要回答的问题：
- 分离推力的方向怎么定（"自己 − 邻居"）？为什么越近越强？`(radius − d) / radius` 这一类公式的含义？
- 两个代理完全重合时没有方向，怎么处理？为什么用"刷出顺序"（spawn index）而不是节点顺序？
- 为什么组合时要乘 `weight × max_speed`？最后为什么还要限到最高速度？

可引用的事实：
- 场景：`scenes/pair_scene.tscn`（三种布局：相距 20 px 的一对、完全重合的一对、正下方有目标且右边 30 px 有邻居的一个）和 `scenes/crowd_scene.tscn`（4×3 方阵、间距 10 px）。
- 检查：`check_ex2_separation.gd`：一对向两边分开且速度大小相差不到 10%；重合的一对 60 帧后至少分开 10 px，坐标一直有效；12 个的方阵在 3–5 秒之间任意两个都 ≥ 40 px；有目标的那个同时向下和向左走（这一条需要练习 1 已完成，失败提示会提醒）。
- 命令：`GODOT_PROJECT=teach/starter ./scripts/run-test.sh check_ex2_separation.gd 60`
- 提示里的核心句：`Separation may be zero or pointing toward the neighbour—check self_position - neighbour_position and the zero-distance tie-break.`
- `separation()` 的参数 `at_wall` 在练习 2 里用不到，是留给挑战的。

### 6. 练习 3 — 转向力和两个限制（学习目标 3）
要回答的问题：
- 转向力为什么是"期望 − 当前"？
- 先限转向力（每帧最多变 `max_force × delta`），再限最终速度：顺序为什么重要？
- 120 px/s² 在 60 帧/秒时等于每帧 2 px/s；忘乘 `delta` 或乘两次会怎样（难点 3）？

可引用的事实：
- 场景：`scenes/turn_scene.tscn`。代理从 (700, 360) 以 45 px/s **向右**出发，目标在左边 180 px 的 (520, 360)。它必须减速、掉头、再回来。
- 检查：`check_ex3_steer.gd`：每帧速度 ≤ 45、速度变化 ≤ 2 px/s（停在目标上那一帧除外），并在 6 秒内停在目标上。
- 命令：`GODOT_PROJECT=teach/starter ./scripts/run-test.sh check_ex3_steer.gd 60`
- 做完练习 1–2、还没做练习 3 时，学习者会看到：`FAIL: speed reached 45.0 px/s and velocity changed 90.0 px/s in one tick (tick 1); limits are 45 and 2. Subtract current velocity, apply max_force * delta, then cap final speed.`

### 7. 练习 4 — 先算后动（学习目标 4）
要回答的问题：
- 一边算一边移动错在哪？后面的代理读到了什么？
- 两阶段怎么写：拍快照 → 用同一份快照算出所有新速度 → 全部写回并移动。
- 为什么要按 spawn index 排序？

可引用的事实：
- 场景：`scenes/order_scene.tscn`。这里的代理用一个**测试专用**的简单行为（朝其他代理的平均 x 移动），不调用你写的 seek 或 separation，所以这个检查只看练习 4。
- 检查：`check_ex4_order.gd`：同一初始状态按正序和反序各跑 120 帧，位置必须逐帧完全相同；代理确实动了；相距 20 px 的一对第一帧速度大小完全相等。
- 命令：`GODOT_PROJECT=teach/starter ./scripts/run-test.sh check_ex4_order.gd 60`
- starter 上的失败提示：`FAIL: spawn #4 differs by 0.01 px at tick 52 after child order was reversed. An agent may be reading a neighbour that already moved this tick—snapshot first, then apply.`
- 差别只有 0.01 px，肉眼几乎看不出来，但检查能抓到。这一点值得在教程里讲（"看不见不等于没有"）。

### 8. 用调试视图和失败信息定位错误（学习目标 5）
要回答的问题：
- 青色线、橙色线、白圈、灰圈分别代表什么？
- 看到哪种画面、哪种失败信息时，应该先怀疑方向、`delta`、权重还是更新顺序？

可引用的事实：
- 调试视图（F3）：**青色线** = 速度（1 秒长）；**橙色线** = 分离推力（教学项目里画成推力 × 45，没有乘权重，因为乘权重就等于泄露了 `combine` 的公式）；**白圈** = 行走中代理的分离半径 56；**灰圈** = 已到墙的代理。
- 你在游戏里按 F3 时已经亲眼确认过这些颜色的含义（`evidence/a9-human/checklist-zh.md`）。

### 9. 挑战：城墙（超出练习）
要回答的问题（只提出问题，**不要给出答案**）：
- 在 `scenes/wall_scene.tscn` 里，做完 4 个练习后会看到什么？
- 为什么墙上站着的代理会让上方的代理停住？
- 提示学习者去看哪里（F3 下橙色线的方向），但不说怎么改。

可引用的事实（实测，不是预测）：
- 用教科书式二维分离做完全部 4 个练习后，4 个练习检查都通过，但挑战检查失败：3 个代理停在墙上方 28 px 处，正好在墙上同伴的头顶（`evidence/a9-teach-partials/README.md`）。
- 检查：`check_challenge_wall.gd`：墙上的代理不动、行走的代理从不往上走、15 秒内都到墙、每个落在下方同伴旁边至少 35 px。
- 命令：`GODOT_PROJECT=teach/starter ./scripts/run-test.sh check_challenge_wall.gd 60`
- 已知问题：如果学习者还没做练习 1 就跑挑战检查，失败信息会让他去看推力，但其实代理根本没动。你可以在教程里提醒"先完成练习 1–4 再做挑战"。这一条也可能在试用后改进检查本身。
- 游戏里的答案在 `godot/game/steering.gd`（混合分离）。要不要在教程里指向它，由你决定。

### 10. 结尾
- 检查通过能证明什么、不能证明什么（你在 brief Q4 里写过：检查只能证明代码的输出，不能证明理解）。
- 下一步可以去读什么（例如 Reynolds 1999 里的其他行为：flee、arrive、wander）。
- 链接到 `teach/DEBUGGING.md`。

---

## 写作时的提醒
- **写之前先自己做一遍**：在一个 fresh clone 里照着自己的教程，从 starter 开始做练习 1。作业要求你记录"照着教程哪里走不通"。
- **不要在练习小节里贴答案代码**：solution 项目本身就是答案，教程讲道理、给提示即可。
- **你预测的 6 个学习者难点**（brief §6）各自出现在哪个练习里，可以在对应小节写"常见错误"，以后和试用结果对照。
- **数字以检查文件为准**：如果你在教程里写的数字和检查里的不一样，以检查为准；我审阅时会逐个核对。
- 不要写任何未经核实的商业游戏用法。
