# Windows 新电脑配置泛微 E10 与 Codex

仅查阅知识库无需安装。需要在 Windows 上搭建 E10 时，先从 [Node.js](https://nodejs.org/) 安装带 npm 的 LTS 版本，再下载并解压本仓库，或用 Git 克隆。请在含 START_HERE.md 的仓库根目录打开 PowerShell，审阅 [初始化脚本](../scripts/setup-e10.ps1) 后再执行。

## 第一次安装

```powershell
.\scripts\setup-e10.ps1 -Mode Install
```

脚本通过 npm 全局安装 [weaver-e10-builder](https://www.npmjs.com/package/weaver-e10-builder)，自动部署随包提供的搭建技能及其动作流文档，再安装本仓库的个人技能。空环境默认使用已经测试的 1.8.27，有全局安装时优先沿用已装版本。不会自动登录、读取企业数据或提交业务表单。

- 在 Codex 用户目录下检查 skills/weaver-e10-builder/SKILL.md、其 actionflows/SKILL.md 以及 skills/zhuzhukun-e10/SKILL.md。默认用户目录是 ~/.codex，支持 CODEX_HOME。
- 动作流技能名为 generating-actionflows，位于主技能的 actionflows 子目录。若客户端未单独列出该技能，按主技能指引读取该文件。
- 保留已安装的个人技能。有不同版本的泛微技能时，普通安装会停止并提示先比较差异。安装后重新打开 Codex 会话。
- 脚本限定使用 npm 公共源。若单位要求内网源或离线包，勿直接执行安装模式。请从发布方取得匹配的 CLI 和技能包，按随包 INSTALL.md 安装，再做本地检查。

## 检查与升级

| 目的 | 在 PowerShell 运行 |
|---|---|
| 本地检查，不访问 E10 | `.\scripts\setup-e10.ps1` |
| 同时查询 npm 最新版本 | `.\scripts\setup-e10.ps1 -CheckLatest` |
| 只校验是否为指定版本 | `.\scripts\setup-e10.ps1 -Mode Check -Version 1.8.27` |
| 升至已确认的版本 | `.\scripts\setup-e10.ps1 -Mode Upgrade -Version 1.8.27` |
| 升到执行时 npm 的 latest | `.\scripts\setup-e10.ps1 -Mode Upgrade` |

升级前记录原版本，检查软件来源、兼容性和个人改动。脚本通过 npm 的 --ignore-scripts 跳过安装钩子，从 skill-docs 复制技能，排除快捷方式。替换的原技能备份在 Codex 用户目录中的 e10-backups。此备份不包含原 CLI 或登录状态。升级中断时先核对 npm 全局版本与技能版本，不能仅恢复技能就认定回退完成。脚本不自动降级或强制卸载。

## 登录并验证

1. 在本人电脑上通过单位认可的方式登录目标 E10 站点。网页、GitHub 和 E10 CLI 的登录状态相互独立。
2. 执行 `e10-cli.cmd auth profile list` 和 `e10-cli.cmd auth profile current`。多环境时用 `e10-cli.cmd auth profile use 环境名` 选择正确环境。不存在的名称可能创建空环境。
3. 若本机有 E10 CLI 登录管理页，在该页更新目标环境。若没有，查看 `e10-cli.cmd auth set --help` 和本机安装包的 INSTALL.md，按单位规定在本机完成授权。1.8.27 随包文档说明浏览器自动登录命令暂不可用。不要把会话值写入脚本、聊天、截图或提交记录。避免在共享终端用明文命令参数传递凭据。
4. 运行 `e10-cli.cmd auth status`，核对目标环境和过期提示。即使显示已登录，也要检查是否同时提示过期。仅在需要时用获准的只读查询验证访问，不用提交申请测试登录。不要把状态原文贴到公开仓库。
5. 文档缺失时先确认版本和路径。已安装的泛微技能可通过 `e10-cli.cmd skill sync` 刷新，运行前核对其他 AI 客户端的同名技能及本地修改。

## 常见问题与验证范围

- 找不到命令时，用 `npm.cmd prefix -g` 和 `Get-Command e10-cli.cmd -All` 检查 PATH，重新打开终端。出现权限或组织策略限制时使用获准的安装方式。
- 在 Windows、PowerShell 7、Node.js 24 的隔离目录实测了新装 1.8.27、从 1.8.26 升级、重复安装与旧技能备份。测试不涉及真实登录。安装时 npm 对间接依赖 inflight 和 glob 报弃用警告，升级前留意发布方修复情况。
- CLI 帮助中的默认地址可能来自发布包。必须核对实际目标，不能直接沿用默认值。其他操作系统及未来版本尚未验证。
