# A9 fresh-clone 走查记录（Rui 填写）

作业要求：**从一个全新的 clone 开始，完全照着教程做**，记录每一处走不通的地方。这是人工检查，结果写进 TEST-REPORT。走查时不要用你脑子里"知道"的东西去补教程没写的步骤；卡住了就如实记下来，然后再想办法继续。

## 准备
在 PowerShell 或 Git Bash 里，把仓库克隆到一个新文件夹（不要用现在的工作文件夹）：

```bash
git clone "C:/Users/18500/Desktop/7270/Assignment5/walker-mimic-keep-rui-sun" "C:/Users/18500/Desktop/a9-fresh"
cd "C:/Users/18500/Desktop/a9-fresh"
git log --oneline -1
```

- 日期：
- 克隆得到的版本（`git log --oneline -1`）：
- 用的终端（Git Bash / PowerShell）：

## 照着教程做
从 `teach/TUTORIAL.md` 的开头读起，一步一步照做，至少做到**练习 1 的检查通过**。每一步记一行：

| 教程的位置（节/行） | 我照做了什么 | 结果（成功 / 走不通） | 走不通时看到的原话 | 我是怎么继续的 |
|---|---|---|---|---|
| | | | | |
| | | | | |
| | | | | |

需要特别留意的（审阅时还没验证）：
- `godot --version` 在你的终端里能直接运行吗？
- 第一次运行检查前，`--import` 是否必需？**可以先故意不导入、直接跑一次检查**，记下会看到什么，再按教程导入。
- 练习 1 在 starter 上失败时，输出是不是和教程里写的一样？
- 写完 `seek()` 后，检查是否通过？

## 走查后
- 教程哪里需要改（列出来，由你改）：
- 用时大约：

填完告诉我，我会把它整理进 TEST-REPORT，并检查你据此做的教程修改。
