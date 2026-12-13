# Tryout A — the participant's returned record (verbatim transcription)

- **What this is.** The participant (a classmate of Rui's) filled in the record by hand and sent it
  back to Rui as a Word file over WeChat. Rui received it on 2026-12-12 and passed it to Claude as
  `新建 DOC 文档(4).doc` (16,384 bytes, SHA-256 `98e0a469cb100feae0c676a186d4ff38c4338fdac3386ddbdaad963ff72659d8`).
- **Why the original is not committed.** The `.doc` carries account metadata ("Author", "Last Saved
  By"). Rui keeps the file.
- **How it was transcribed.** Claude opened it read-only in Word and saved it as UTF-8 text. The text
  below is that output, unedited.
- **What was not filled in.** The participant wrote free text instead of the form's tables. These are
  missing: the date and times, the consent choice, the system and Godot version, and whether anyone
  helped. Until the participant's consent is recorded, the report summarises this record and does not
  quote it.
- **Added by Rui afterwards (Rui's report, not the participant's text):**
  - the tryout was on **2026-12-12**;
  - in their chat, the participant **agreed to be quoted anonymously** in the report and the film.

  Still not recorded: the start and end times, the participant's system, and whether anyone helped.

---

﻿我是孙锐本科软件工程专业的同学，具备基础编程经验，对godot有一点了解

过程记录：
首先阅读了教程开头和第 1 节，并在 Git Bash 中运行 godot --version。命令成功输出：
4.7.2.stable.official.ed1daf0bf
随后按教程执行首次 --import，导入成功。环境配置过程比较顺利。教程明确指出包装脚本必须能在同一个 Git Bash 会话中找到 godot，这个说明很有帮助。
接着在没有修改 starter 的情况下运行练习 1 检查，得到以下失败信息：
FAIL: agent did not move on the first tick; expected movement toward the target (520.0, 280.0). seek may still return Vector2.ZERO.
FAIL: agent has not moved after 60 ticks (still 169.7 px from the target); expected movement toward the target. seek may still return Vector2.ZERO.
FAIL: agent did not reach the target (520.0, 280.0) within 4.77 s (169.7 px left). It should travel straight there at 45 px/s.
RESULT check_ex1_seek: 2 passed, 3 failed
因为代理完全没有移动，而且第一条提示直接提到 Vector2.ZERO，所以在查看代码之前，我猜测 seek() 仍然是 starter 的零向量实现。
查看 steering.gd 后，确认 seek() 确实只有：
return Vector2.ZERO
随后按照教程计算 target - position。如果结果是零向量就返回零，否则将方向归一化并乘以 max_speed。
重新运行检查后，所有检查通过：
RESULT check_ex1_seek: 9 passed, 0 failed
测试确认代理能够朝两个目标移动，速度不超过限制，并且站在目标上时速度为零、坐标保持有限。
最后运行了 seek_scene.tscn。场景能够正常运行，并观察到代理最终停在右侧目标处。自动检查同时验证了两个目标的移动顺序。
对失败原因的判断
第一条失败信息是：
FAIL: agent did not move on the first tick; expected movement toward the target (520.0, 280.0). seek may still return Vector2.ZERO.
查看代码之前，我猜测 seek() 仍然返回 Vector2.ZERO，所以代理没有速度。查看代码后确认猜测正确。
另一条失败信息是：
FAIL: agent did not reach the target (520.0, 280.0) within 4.77 s (169.7 px left). It should travel straight there at 45 px/s.
我认为这是"代理完全没有移动"所导致的后续失败，而不是另一个独立问题。实现 seek() 后，这条失败也随之消失，说明判断正确。
调试视图
本次没有使用 F3 调试视图。练习 1 的失败信息已经明确指出零向量问题，只运行了 seek 场景进行视觉确认，因此无法评价调试视图是否有帮助。
最后问题
最可能让初学者困惑的是环境准备，因为需要同时理解直接运行 Godot 命令和通过 Git Bash 包装脚本运行检查的区别。本机配置正确，所以没有实际卡住。
失败信息对定位问题很有帮助。其中最有用的是：
agent did not move on the first tick
后面还直接提示：
seek may still return Vector2.ZERO
帮助最小的是：
the later targets are not tested
它只是说明第一个目标没有到达所造成的后果，对定位根本原因帮助不大。
教程第 2 节在 Exercise 1 之前一次介绍了后续所有练习会使用的概念。对于只完成短试用的人来说，这一部分稍长。可以在 Exercise 1 前增加一条"短试用最低阅读路线"，说明先阅读 Desired velocity 和 starter 功能表，其余内容可以在进行后续练习时再看。
给下一位练习者的建议是：先在未修改 starter 的情况下运行一次检查，优先阅读第一条 FAIL:。实现时记住方向应该是 target - position，并单独处理零距离情况。

