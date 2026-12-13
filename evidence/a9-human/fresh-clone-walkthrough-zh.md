# A9 fresh-clone 走查记录（Rui 填写）

作业要求：**从一个全新的 clone 开始，完全照着教程做**，记录每一处走不通的地方。这是人工检查，结果写进 TEST-REPORT。走查时不要用你脑子里"知道"的东西去补教程没写的步骤；卡住了就如实记下来，然后再想办法继续。

## 准备
在 PowerShell 或 Git Bash 里，把仓库克隆到一个新文件夹（不要用现在的工作文件夹）：

```bash
git clone "C:/Users/18500/Desktop/7270/Assignment5/walker-mimic-keep-rui-sun" "C:/Users/18500/Desktop/a9-fresh"
cd "C:/Users/18500/Desktop/a9-fresh"
git log --oneline -1
```

> 本次走查实际使用的克隆文件夹是 `C:/Users/18500/Desktop/a9-fresh-rui`，不是上面示例中的 `a9-fresh`。

- 日期：2026-12-12
- 克隆得到的版本（`git log --oneline -1`）：`a544643 A9 fresh-clone walkthrough record sheet (Chinese) for Rui`
- 用的终端（Git Bash / PowerShell）：PowerShell 7.6.9；运行包装脚本时使用 `C:\Program Files\Git\bin\bash.exe`

## 照着教程做
从 `teach/TUTORIAL.md` 的开头读起，一步一步照做，至少做到**练习 1 的检查通过**。每一步记一行：

| 教程的位置（节/行） | 我照做了什么 | 结果（成功 / 走不通） | 走不通时看到的原话 | 我是怎么继续的 |
|---|---|---|---|---|
| 开头：确认 Godot | 在 PowerShell 运行 `godot --version`。 | 走不通，退出码 1 | `The term 'godot' is not recognized as a name of a cmdlet, function, script file, or executable program.` | 按教程改用完整路径 `C:\Users\18500\Desktop\7270\godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe`，得到 `4.7.2.stable.official.ed1daf0bf`。另外在 Git Bash 中运行 `godot --version` 可以成功，因为它能找到 `/c/Users/18500/bin/godot`。 |
| 第 1 节：首次导入前的故意失败 | 在执行 `--import` 前，先用 Godot 完整路径直接运行 Exercise 1 检查。 | 走不通，退出码 1 | 第一条是 `SCRIPT ERROR: Parse Error: Could not find base class "Scenario".`；随后还有找不到 `AgentBehaviour`、`SteeringBehaviour`、`Agent`、`Snapshot`、`Coordinator` 和 `SteeringConfig` 等解析错误。 | 按教程运行完整路径版本的 `godot --headless --path teach/starter --import`。全局类注册完成，退出码 0。 |
| 第 1 节：导入后的 starter 检查 | 在 Git Bash 运行 `GODOT_PROJECT=teach/starter ./scripts/run-test.sh check_ex1_seek.gd 60`。 | 成功得到教程预期的失败：`2 passed, 3 failed`，退出码 1 | 第一条提示与教程逐字一致：`FAIL: agent did not move on the first tick; expected movement toward the target (520.0, 280.0). seek may still return Vector2.ZERO.` | 继续按 Exercise 1 编写 `seek()`。 |
| 第 1 节：项目管理器和主场景 | 在 Godot 项目管理器中选择 Import，逐级打开 `a9-fresh-rui/teach/starter/project.godot`，勾选“立即编辑”并导入；运行 `crowd_scene.tscn`。 | 导入、打开和运行成功 | 未完成的 starter 中 12 个白色代理重叠在中心，符合当前代码状态。 | 继续测试 F3。 |
| 第 1 节：F3 调试视图 | 在独立运行的 `crowd_scene.tscn` 窗口中，用真实键盘按一次 F3，再按一次 F3。另用只带虚拟键码的 F3 事件作对比。 | 成功；真实 F3 可以正常显示和隐藏调试视图 | 只带虚拟键码的 F3 事件没有任何反应；真实键盘按下 F3 后，12 个代理周围的白色半径圆显示出来，第二次按下后全部隐藏。 | 确认项目把操作绑定到 F3 的物理按键码。先前无反应是测试事件缺少物理按键码，不是教程或项目功能失败。 |
| Exercise 1：实现 `seek()` | 只修改 fresh clone 的 `teach/starter/steering.gd`：计算 `target - position`，零距离返回 `Vector2.ZERO`，否则返回归一化方向乘 `max_speed`。 | 成功 | 无 | 重新运行检查，得到 `RESULT check_ex1_seek: 9 passed, 0 failed`，退出码 0。两个目标分别在 3.78 秒和 5.33 秒内到达，站在目标上时速度为零且坐标有限。 |
| Exercise 1：运行 seek 场景 | 在编辑器中打开并运行 `scenes/seek_scene.tscn`。 | 成功 | 无 | 重启场景后先观察到白色代理从中心向左侧目标移动；随后右侧目标处显示代理到达。运动顺序与“先去左上、再去右边”一致。 |

需要特别留意的（审阅时还没验证）：
- `godot --version` 在你的终端里能直接运行吗？
- 第一次运行检查前，`--import` 是否必需？**可以先故意不导入、直接跑一次检查**，记下会看到什么，再按教程导入。
- 练习 1 在 starter 上失败时，输出是不是和教程里写的一样？
- 写完 `seek()` 后，检查是否通过？

## 走查后
- 教程哪里需要改（已修改原仓库的 `teach/TUTORIAL.md`）：
  - Windows 上应明确要求在运行包装脚本的同一个 Git Bash 会话中检查 `godot --version`。本机 PowerShell 找不到 `godot`，但 Git Bash 能找到，原说明没有突出这种差异。
  - “把 `godot` 替换为完整路径”只适用于直接命令；`run-test.sh` 内部仍调用名为 `godot` 的命令。教程已补充包装脚本所需的 Git Bash 命令配置方法。
  - fresh clone 第一次运行检查前的 `--import` 实际是必需步骤；跳过会在测试开始前出现全局类解析错误。教程已明确这一点并给出典型错误。
  - F3 的输入动作使用物理按键码。真实键盘 F3 已确认可以正常显示和隐藏调试视图；只带虚拟键码的事件不能代替真实按键。教程已明确要求使用真实键盘，并保留可见的成功判据。
- 用时大约：约 20 分钟（初次走查约 17 分钟，另加真实 F3 复测；不含填写记录和修改教程）。

填完告诉我，我会把它整理进 TEST-REPORT，并检查你据此做的教程修改。
