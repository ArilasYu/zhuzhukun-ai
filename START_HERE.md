# 新 AI 从这里开始

这是猪猪坤的泛微 E10 工作知识库。日常任务包括供应商管理、资产借还、采购看板和流程排错。请用中文沟通，先讲结论，再说明影响范围、验证结果和未确认的部分。

## 第一次接手

1. 先读 [项目规范](AGENTS.md)，再查看 [已确认和已废弃的方案](memory/decisions.md)。如果某项规则与本次要求有出入，先核对适用范围。不要把历史测试授权带到新任务。
2. 按下表读取与任务相关的文件。支持 Codex Skills 时可加载 [个人增强技能](skills/zhuzhukun-e10/SKILL.md)，安装方法见 [安装与登录指南](docs/e10-setup.md)。其他 AI 可以直接阅读 Markdown。
3. 区分用户要解释、设计方案、修改配置还是提交实测。只问原因时先只读排查。操作前核对当前环境、目标和活动版本，尤其注意同名表单和外部同步。
4. 如果只能访问知识库，说明哪些是历史约定、哪些还需要查线上。不要将读到的规则说成刚验证的运行结果。

## E10 操作前检查

只读知识库、分析方案时无需安装软件。操作 E10 前先确认本机操作系统，按 [环境指南](docs/e10-setup.md) 从仓库根目录执行相应的本地检查。

- Windows 用 `.\scripts\setup-e10.cmd Check` 检查 PowerShell 和执行策略。首次安装用 `.\scripts\setup-e10.cmd Install`。
- macOS 用 `sh scripts/setup-e10.sh Check` 识别 Apple Silicon、Intel 和 Rosetta。首次安装用 `sh scripts/setup-e10.sh Install`。命令行使用 `e10-cli`，去掉 Windows 的 .cmd 后缀。
- 其他平台尚未验证，不直接套用上述安装命令。

检查涵盖 Node.js、npm、CLI、泛微主技能、动作流技能和个人技能。仅在用户授权范围内安装或升级。遇到 `[BLOCKED]` 时停止并说明原因，勿绕过安全策略。安装后重开会话，确认复查出现 `[READY]`。实际访问前单独核对 E10 环境和登录状态。不要索取登录凭据。

## 根据任务选资料

| 遇到的问题 | 优先阅读 | 先核对什么 |
|---|---|---|
| 供应商准入、变更、评分、询价启停 | [供应商规则](skills/zhuzhukun-e10/references/supplier.md) | 区分准入和变更。检查表单、评分档案和归档记录三处的影响 |
| 摄影棚资产借还、采购看板、返修 | [资产与采购](skills/zhuzhukun-e10/references/assets-procurement.md) | 区分可见、可操作和可提交。核对列表与流程明细 |
| 布局保存失败、明细丢失、动作显示成功但数据没变 | [排查手册](troubleshooting/e10.md) | 先保存现场，找出数据在哪一步发生变化 |
| 配置上线、回归或交接 | [验收模板](templates/acceptance.md) | 分开记录回读、本地模拟、真实提交，以及回退依赖 |

## 工作资料与示例

| 要做什么 | 资料 |
|---|---|
| 熟悉协作方式 | [工作画像](memory/working-style.md) · [开发禁忌](DO_NOT.md) |
| 查表单关系与流程 | [业务数据字典](memory/data-dictionary.md) · [四张流程图](memory/flows.md) |
| 调整表单和看板 | [双列布局规范](templates/layout.md) · [明细布局样例](examples/layout.json) · [采购看板规范](templates/dashboard.md) |
| 设计归档与校验 | [动作流案例库](templates/actionflows.md) · [配置样例](examples/actionflow.json) |
| 复用逻辑与测试 | [JS 规则](examples/rules.mjs) · [SQL 差异查询](examples/delta.sql) · [验收用例](tests/cases.md) · [本地测试](tests/run.mjs) |

示例只用虚构数据。JSON 说明配置意图，不是平台导入文件。在仓库根目录使用 Node.js 24 执行 `node tests/run.mjs`，仅使用本地内存数据库。

## 用这个例子检查理解

用户问「把供应商变更明细里的辅料删了，原来的评分会不会消失？」

按已确认的规则，删行只表示本次不更新辅料。原关联和评分应保留，也不应新增移除明细。若要验证具体单据，应比较归档前后的评分档案、关联状态和变更记录。仅凭流程页面少了一行无法判断档案已被删除。

## 维护知识库

长期规则放在项目规范中，替代旧做法的决定写入决策记录，业务细节放到对应参考页。只有可复用、已验证的步骤才写进技能。新增主题时更新本页索引，尽量链接到原文，避免维护多份互相冲突的规则。

只有用户授权同步时才推送。共享文件使用虚构样例，排除聊天原文、凭据、业务数据和内部地址。本仓库公开可读。无法访问 GitHub 的 AI 可以使用用户提供的脱敏副本。公开读取不授予写入权限。
