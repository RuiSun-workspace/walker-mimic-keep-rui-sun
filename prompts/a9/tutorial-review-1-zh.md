# TUTORIAL.md 审阅意见 第 1 轮（Claude，2026-12-12）

审阅的版本：`e194317`（你交来的初稿，原样提交）。

**我核对过的、没问题的**：常量表；导入和运行命令的写法；日志路径；seek 场景的起点和两个目标；练习 1 的 5 条断言（约 8°、60 帧、`距离/45 + 1 秒`、目标上速度为零）；练习 2 的布局（20 px、重合、右边 30 px）和断言（10 px / 60 帧、3–5 秒 ≥ 40 px）；练习 3 的起点、目标、6 秒；练习 4 的 120 帧和三条断言；调试视图四种颜色；挑战题的 28 px、15 秒、35 px；Reynolds 1999 确实讲了 flee、arrive、pursuit、evasion、wander；`NavigationAgent2D` 那句和 brief Q1 一致。你引用的 starter 失败信息（练习 1、4）和真实输出一字不差。

作业要求的 5 项都在：理论、从 starter 出发、每练习一节加命令、Mermaid 图、挑战。

下面按"必须改 → 建议改 → 可选"排列。每条都只指出问题和方向；**改成什么样的英文由你决定**。如果你直接采用了我给的英文措辞，请告诉我，我记进 SOURCES.md（作业要求）。

---

## 必须改（事实或结构错误）

**1. 第 1 行和第 3 行是两个一级标题。** 第 1 行是我放的占位标题没删掉。删掉其中一个。

**2. 开头的学习目标 2、3 和 brief、和你自己的练习小节对不上。**
- 第 12–13 行：目标 2 只写了分离，"用权重组合"放在了目标 3。
- 但 brief §3（审阅后的版本）和你第 279 行练习 2 的目标都把"加权组合"放在**练习 2**；练习 3 只管"转向力和两个限制"。
- 建议：目标 2 加上"与 seek 加权组合"，目标 3 只留"限制转向力和最终速度"。否则学习者会以为 `combine()` 是练习 3 的内容。

**3. 第 404 行引用的失败信息少了一段。** 真实输出是（`evidence/a9-teach-partials/logs/P2_check_ex3_steer.log`）：
```
FAIL: speed reached 45.0 px/s and velocity changed 90.0 px/s in one tick (tick 1); limits are 45 and 2. Subtract current velocity, apply max_force * delta, then cap final speed.
```
你的版本缺了 `(tick 1)`。你写了"similar to"，所以不算错，但练习 1、4 你都是一字不差地引用的，这里最好也一致。

**4. 第 437 行："toward the average x position of the group"。** 实际是**其他代理**的平均 x，不含自己（`support/average_x_behaviour.gd:17`，除以 `n - 1`）。差别不大，但学习者如果自己算会对不上。

## 建议改（可能让学习者误解）

**5. 第 140 行："a dimensionless push around the 0–1 range"。** 每个邻居贡献的那一项在 0–1 之间，但多个邻居的推力是**相加**的，拥挤时总和可以超过 1（`steering.gd:42` 是 `push +=`）。这正是 combine 最后还要限速的原因之一，值得说清楚。

**6. 第 407 行："A speed of 45 px/s is not enough to pass."** 这句容易读成"速度达到 45 还不够快"。你想说的应该是"速度没超过 45 并不够，还要看每帧变化"。下一句"The direction changed by 90 px/s"也建议改成"velocity changed"：变了 90 px/s 的是速度向量，不是方向。

**7. 练习 3 没提到"到达那一帧不算"。** 检查在代理停到目标上的那一帧不检查 2 px/s 的限制，因为到达时速度被直接设为零，这是 `agent.gd` 的移动规则，不是转向（`check_ex3_steer.gd:9`、`:79`）。细心的学习者会问"那最后一帧速度从十几突然变成零，为什么不算违规"。加一句即可。

**8. 第 166–174 行的流程图。** 图上读起来像"先给所有代理算 seek，再给所有代理算分离……"。实际代码是：拍一次快照后，**对每个代理**依次做 seek → separation → combine → steer，存起来；全部算完再统一写回和移动。两种顺序结果一样（因为都只读快照），但学习者照图写可能写成多个循环。可以考虑把图分成"快照 → 每个代理的决策（四步）→ 全部写回 → 全部移动"。

**9. 只有一张图。** 作业写的是"diagrams, as images or Mermaid blocks"（复数）。你的提纲里还有一张"矢量图"：当前速度、期望速度、两者之差（转向力）。这张图对第 2 节"为什么不直接设成期望速度"帮助最大。可以用图片（截图只截 Godot 窗口），也可以用 Mermaid 以外的方式。

**10. 第 1 节没说 `godot` 命令从哪来。** 你的命令都假设终端里能直接输入 `godot`。在 Windows 上，学习者下载的是 `Godot_v4.7.2-stable_win64.exe`，不一定在 PATH 里。建议加一句：如果 `godot` 不能运行，就用 Godot 可执行文件的完整路径代替，或者把它加入 PATH。fresh clone 走查时我们会实际验证这一点。

**11. 第 51–57 行的 `--import` 还没在 fresh clone 里验证过。** 你写的是"Before running checks for the first time, import"。这是我在提纲里给的建议，但还没在全新的 clone 里确认是否必需、不导入会出什么错。走查时确认后，你可能想把"为什么"写得更具体（比如不导入时会看到什么报错）。

## 可选

**12. 参考文献可以补全出处。** 常见的引用格式是：
- Reynolds 1987：*Computer Graphics* 21(4)（SIGGRAPH '87 Proceedings），pp. 25–34。
- Reynolds 1999：*Proceedings of the Game Developers Conference 1999*，San Jose, CA，pp. 763–782。

这两组页码是我凭记忆给的，**请你自己核对后再用**（例如在 Reynolds 的个人网站 red3d.com 上查原文）；核对不了就保持你现在的写法。

**13. 第 312–318 行直接给出了 `(radius − distance) / radius`。** 这基本就是练习 2 的答案公式。你写了"One possible strength model"，作为教学选择是可以的；只是提醒你：这样练习 2 的难点就只剩"方向"和"重合"了。保留还是改成提问（例如"在半径处应为 0、贴近时接近 1，什么式子满足？"），由你决定。

**14. 第 464–471 行"run them together"。** 其实是 4 条命令分别运行。可以改成"run all four checks again"之类，避免学习者找一个"一起运行"的方法。

---

## 下一步
1. 你改完后告诉我，我再核对一遍（第 2 轮）。
2. 然后做 fresh clone 走查：在一个全新的 clone 里**完全照着教程**做练习 1，记录每一处走不通的地方（作业要求，写进 TEST-REPORT）。第 10、11 条会在那时得到答案。
3. 之后是真人试用。
