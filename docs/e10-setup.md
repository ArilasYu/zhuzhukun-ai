# Windows 和 macOS 新电脑配置泛微 E10 与 Codex

仅查阅知识库无需安装。下载并解压或克隆仓库，在含 START_HERE.md 的目录打开终端。下列安装脚本使用 npm 公共源，不代办企业登录。如果单位要求使用内网源或离线包，请按单位规定安装。

## macOS

先审阅 [Mac 脚本](../scripts/setup-e10.sh)，在终端运行 `sh scripts/setup-e10.sh Check`。无需设置执行权限。脚本检查 CPU、Node.js、npm、E10 CLI 和三个技能。只检查本机，不修改 shell 配置。

1. 缺少 Node.js 时，从 [Node.js 官网](https://nodejs.org/) 安装带 npm 的 LTS，推荐 24。Apple Silicon 选 arm64，Intel 选 x64。若提示 Rosetta 或架构不一致，先确认 `uname -m` 和 `node -p process.arch`，优先使用原生架构。重开终端检查 `node -v` 和 `npm -v`。
2. 检查 `npm prefix -g` 对应目录可写，其 bin 目录在 PATH 中。若无写权限且未使用 Node 版本管理器，可在当前终端使用下方两条命令切到个人目录。重开终端后需要再次设置，或由本人确认后写入自己的 shell 配置。若已有 e10-cli，先用 `type -a e10-cli` 排查冲突，避免重复安装。无需 sudo。
3. 工具缺失时运行 `sh scripts/setup-e10.sh Install`。新装默认 1.8.27，已安装时沿用现有版本。脚本跳过 npm 安装钩子，复制随包技能，保留已有个人技能。技能位于 `$CODEX_HOME/skills`，默认 `~/.codex/skills`。
4. 看到 `[READY]` 后重开 Codex。要保存本机报告可用 `sh scripts/setup-e10.sh Check > "$HOME/e10-health.txt" 2>&1`。按下方登录步骤操作，命令中的 `e10-cli.cmd` 换为 `e10-cli`。
5. 确认升级前先记录当前版本。运行 `sh scripts/setup-e10.sh Upgrade` 升至 npm 最新版，替换的泛微技能备份到 Codex 用户目录的 e10-backups。备份不包含 CLI，脚本拒绝降级。

仅在需要使用个人 npm 目录时执行以下命令。

```sh
export npm_config_prefix="$HOME/.local"
export PATH="$npm_config_prefix/bin:$PATH"
```

## Windows

请在 PowerShell 中审阅 [启动入口](../scripts/setup-e10.cmd) 和 [初始化脚本](../scripts/setup-e10.ps1)。

### 先检查本机

```powershell
.\scripts\setup-e10.cmd Check
```

默认只检查本机。入口优先使用 PowerShell 7，也支持 Windows PowerShell 5.1。它在加载脚本前检查执行策略，不修改策略或自动安装依赖。

| 报告 | 处理方式 |
|---|---|
| [BLOCKED] | 入口检查失败，退出码 2。检查 PowerShell 版本、策略或下载标记。 |
| [NEED] | 检查未通过。按提示补齐依赖或修复路径、版本冲突，再复查。检查未就绪时退出码 1。 |
| [OK] | 对应单项已通过。 |
| [READY] | 本地检查通过，退出码 0。无需重复安装。 |
| [MANUAL] | 登录与实际业务权限需单独验证。 |

- **Node.js 或 npm 缺失**。从 [Node.js 官网](https://nodejs.org/) 安装受支持的 LTS，保留 npm 和 PATH 选项。脚本要求 Node.js 至少 18。重开终端，用 `node -v`、`npm.cmd -v` 确认，再执行检查。
- **执行策略限制**。Restricted 禁止脚本，AllSigned 要求签名，RemoteSigned 可能拦截带互联网标记的下载文件。可用 `Get-ExecutionPolicy -List` 查看当前终端策略，以入口实际选用的版本和策略为准。请让管理员提供获准的运行环境或签名版本，不要绕过组织策略。
- **保留报告**。在 PowerShell 中执行 `.\scripts\setup-e10.cmd Check *> "$env:TEMP\e10-health.txt"`。报告保存在本机，分享前检查其中的路径和错误信息。

### 第一次安装

仅在基础环境就绪且缺少 E10 工具时运行。完成后脚本会自动复查。

```powershell
.\scripts\setup-e10.cmd Install
```

脚本通过 npm 全局安装 [weaver-e10-builder](https://www.npmjs.com/package/weaver-e10-builder)，自动部署随包提供的搭建技能及其动作流文档，再安装本仓库的个人技能。空环境默认使用已经测试的 1.8.27，有全局安装时优先沿用已装版本。不会自动登录、读取企业数据或提交业务表单。

- 在 Codex 用户目录下检查 skills/weaver-e10-builder/SKILL.md、其 actionflows/SKILL.md 以及 skills/zhuzhukun-e10/SKILL.md。默认用户目录是 ~/.codex，支持 CODEX_HOME。
- 动作流技能名为 generating-actionflows，位于主技能的 actionflows 子目录。若客户端未单独列出该技能，按主技能指引读取该文件。
- 保留已安装的个人技能。有不同版本的泛微技能时，普通安装会停止并提示先比较差异。安装后重新打开 Codex 会话。
- 脚本限定使用 npm 公共源。若单位要求内网源或离线包，勿直接执行安装模式。请从发布方取得匹配的 CLI 和技能包，按随包 INSTALL.md 安装，再做本地检查。

### 检查与升级

带参数的 .ps1 命令需在允许执行该脚本的 PowerShell 中使用。

| 目的 | 在 PowerShell 运行 |
|---|---|
| 本地检查，不访问 E10 | `.\scripts\setup-e10.cmd Check` |
| 同时查询 npm 最新版本 | `.\scripts\setup-e10.ps1 -CheckLatest` |
| 只校验是否为指定版本 | `.\scripts\setup-e10.ps1 -Mode Check -Version 1.8.27` |
| 升至已确认的版本 | `.\scripts\setup-e10.ps1 -Mode Upgrade -Version 1.8.27` |
| 升到执行时 npm 的 latest | `.\scripts\setup-e10.cmd Upgrade` |

升级前记录原版本，检查软件来源、兼容性和个人改动。脚本通过 npm 的 --ignore-scripts 跳过安装钩子，从 skill-docs 复制技能，排除快捷方式。替换的原技能备份在 Codex 用户目录中的 e10-backups。此备份不包含原 CLI 或登录状态。升级中断时先核对 npm 全局版本与技能版本，不能仅恢复技能就认定回退完成。脚本不自动降级或强制卸载。

## 登录并验证（两个平台）

1. 在本人电脑上通过单位认可的方式登录目标 E10 站点。网页、GitHub 和 E10 CLI 的登录状态相互独立。
2. 执行 `e10-cli.cmd auth profile list` 和 `e10-cli.cmd auth profile current`。多环境时用 `e10-cli.cmd auth profile use 环境名` 选择正确环境。不存在的名称可能创建空环境。
3. 若本机有 E10 CLI 登录管理页，在该页更新目标环境。若没有，查看 `e10-cli.cmd auth set --help` 和本机安装包的 INSTALL.md，按单位规定在本机完成授权。1.8.27 随包文档说明浏览器自动登录命令暂不可用。不要把会话值写入脚本、聊天、截图或提交记录。避免在共享终端用明文命令参数传递凭据。
4. 运行 `e10-cli.cmd auth status`，核对目标环境和过期提示。即使显示已登录，也要检查是否同时提示过期。仅在需要时用获准的只读查询验证访问，不用提交申请测试登录。不要把状态原文贴到公开仓库。
5. 文档缺失时先确认版本和路径。已安装的泛微技能可通过 `e10-cli.cmd skill sync` 刷新，运行前核对其他 AI 客户端的同名技能及本地修改。

## 常见问题与验证范围

- 找不到命令时，用 `npm.cmd prefix -g` 和 `Get-Command e10-cli.cmd -All` 检查 PATH，重新打开终端。出现权限或组织策略限制时使用获准的安装方式。
- 在 Windows、PowerShell 7、Node.js 24 的隔离目录实测了新装 1.8.27、从 1.8.26 升级、重复安装与旧技能备份。测试不涉及真实登录。安装时 npm 对间接依赖 inflight 和 glob 报弃用警告，升级前留意发布方修复情况。
- CLI 帮助中的默认地址可能来自发布包。必须核对实际目标，不能直接沿用默认值。未来版本需重新验证。
