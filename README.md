# 猪猪坤的 E10 工作知识库

这里保存从项目对话中提炼的业务决策和可复用操作。没有收录聊天原文、业务导出或登录信息。本文档记录当时的约定，线上状态以操作前的查询为准。

**首次使用请先读 [新 AI 上手指南](START_HERE.md)。**

## 从哪里开始

- [项目规范](AGENTS.md) 用于在本仓库内协作，也可按需合并进其他项目已有规范。
- [个人增强技能](skills/zhuzhukun-e10/SKILL.md) 与原有 E10 搭建技能配合使用。
- [供应商管理](skills/zhuzhukun-e10/references/supplier.md) 涵盖准入、分类变更、评分、暂停和清退。
- [资产与采购](skills/zhuzhukun-e10/references/assets-procurement.md) 涵盖摄影棚固资、采购看板和返修。
- [决策记录](memory/decisions.md) 解释哪些旧方案已废弃。
- [排查手册](troubleshooting/e10.md) 和 [验收模板](templates/acceptance.md) 用于复核上线结果。

## 换电脑后使用

Windows 用户下载并解压或克隆仓库，在根目录打开 PowerShell。审阅 [检查入口](scripts/setup-e10.cmd) 和 [初始化脚本](scripts/setup-e10.ps1) 后，先运行本地检查。

```powershell
.\scripts\setup-e10.cmd Check
```

看到 `[READY]` 就可以跳过安装。若缺少 Node.js 或 npm，按提示安装后重新打开终端。新电脑缺少 E10 工具时运行 `.\scripts\setup-e10.cmd Install`，这会安装 E10 CLI、搭建技能、动作流技能和个人增强技能。重新打开 Codex 会话后再使用。企业账号需要本人单独登录。具体步骤、版本检查、升级和故障处理见 [新电脑安装与登录指南](docs/e10-setup.md)。

## 持续维护

每次只记录用户确认的规则、可复现的原因和验证结果。变更规则时更新对应参考页和决策记录。发布前检查 git diff --cached，按文件选择提交，排除账户凭据、业务数据、日志、真实姓名、组织标识和内部网址。

## 工作资料与示例

| 要做什么 | 资料 |
|---|---|
| 熟悉协作方式 | [工作画像](memory/working-style.md) · [开发禁忌](DO_NOT.md) |
| 查表单关系与流程 | [业务数据字典](memory/data-dictionary.md) · [四张流程图](memory/flows.md) |
| 调整表单和看板 | [双列布局规范](templates/layout.md) · [明细布局样例](examples/layout.json) · [采购看板规范](templates/dashboard.md) |
| 设计归档与校验 | [动作流案例库](templates/actionflows.md) · [配置样例](examples/actionflow.json) |
| 复用逻辑与测试 | [JS 规则](examples/rules.mjs) · [SQL 差异查询](examples/delta.sql) · [验收用例](tests/cases.md) · [本地测试](tests/run.mjs) |

示例只用虚构数据。JSON 说明配置意图，不是平台导入文件。在仓库根目录使用 Node.js 24 执行 `node tests/run.mjs`，仅使用本地内存数据库。
