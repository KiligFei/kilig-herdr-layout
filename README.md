# Kilig for Herdr

我为 [Herdr](https://github.com/herdrdev/herdr-app) 整理的个人 Windows 布局。这个仓库保存可迁移配置和固定上游版本，不保存 Herdr 的个人状态、工作区、终端历史或凭据。

## 界面组成

| 区域 | 使用的项目 | Kilig 中的用途 |
| --- | --- | --- |
| 顶部标签栏、面板工具栏 | [munza/herdr-mods · better-tabs](https://github.com/munza/herdr-mods/tree/main/better-tabs) | 42px 标签栏，右上角 New chat 按钮与 ⋮ 溢出菜单，右侧是面板开关 |
| 整体框架、Activity、Context、主题 | [dissimulate/bettr](https://github.com/dissimulate/bettr) | pane 圆角、活动与上下文面板、CPU/GPU/RAM、Bettr 主题 |
| 右侧内容面板、pane 头、Deck Chat | [AlphaNoxLuna/herdr-deck](https://github.com/AlphaNoxLuna/herdr-deck)（`deck` / `deck-git` / `deck-chat`） | 右侧 480px 栏的 01 FILES / 02 GIT / 03 AGENT 页面与 Activity/Context/Skillshare 标签；中间区域 32px pane 头；New chat 打开的聊天界面 |
| 侧栏 | [munza/herdr-mods · better-sidebar](https://github.com/munza/herdr-mods/tree/main/better-sidebar) + Herdr 自带 `workspace-chrome` | Spaces/Agents 双标签、分支与 PR 状态、底部设置栏、44px 紧凑轨道 |
| Mod 设置、全局搜索 | [munza/herdr-mods · better-config](https://github.com/munza/herdr-mods/tree/main/better-config) / [better-search](https://github.com/munza/herdr-mods/tree/main/better-search) | 侧栏底栏的 Mod settings 对话框；`Ctrl+Shift+S` 搜索标签、agent、空间、文件、命令、PR/issue |
| 底部状态栏 | [cybertron288/herdr-mods](https://github.com/cybertron288/herdr-mods/tree/main/session-bar) | 分支、模型、effort、上下文与用量信息 |
| Skillshare | [runkids/skillshare](https://github.com/runkids/skillshare/tree/main/herdr/skillshare-mod) | 右侧面板里的 Skillshare 标签页 |
| Auto Title | [kryptamine/herdr-auto-title](https://github.com/kryptamine/herdr-auto-title/tree/main/mod) | 自动生成标签标题，`Ctrl+Shift+A` 打开设置 |

Kilig 的本地定制：

- 侧栏改用 Estro 的结构：`workspace-chrome` 品牌行（46px）+ `better-sidebar` `lists`（Spaces/Agents 双标签）+ `better-sidebar` `footer`（37px）。
- 顶部改用 Estro 的 `better-tabs`（42px），只保留一个 New chat 按钮；右侧是 `better-sidebar` 的 `panel-toggle`（36px），通过 `target: deck-right` 收起或展开 480px 右栏。
- 右侧栏 `deck-right`（480px，可调范围 340–1000px）来自 herdr-deck：顶部是 `deck-rtabs` 标签栏（40px 高度，`deck` mod 的 `rtabs` 部分），下面 `deck-panel` stack 依次是 Files（`deck` 的 `files` 部分）、Git（`deck-git`）、Agent（`deck` 的 `agent` 部分）、Activity、Context（+ cache）、Skillshare；每个空间通过 `rememberPanels` 记住上次打开的标签，收起状态由布局的 `hidden` 控制。
- Files / Git / Agent 三个页面和 Activity / Context / Skillshare 统一显示在同一栏中，不再使用 `better-files` / `better-changes` 的侧栏面板；Activity 与 Context 仍使用 Bettr 的 mod。
- 中间区域的 pane 头改用 `deck` mod 的 `pane` 部分（32px），工作区背景为 `canvas`，主块 padding 8、圆角 8、veil 0.12。
- 顶栏的 New chat 按钮执行 `tab.new`，以 `deck-chat` 的 `start` 属性新建标签页：默认用当前焦点面板或空间目录启动一个 Claude Code 对话，通过 `bridge.mjs` 和 `claude -p --output-format stream-json` 进程把事件画成聊天气泡（支持审批卡片、附件、模型切换等）。其他 `+` 按钮和终端里手动运行的 `claude` 仍是终端界面，不会自动变成聊天界面。关闭聊天标签页会结束对应的 bridge 与 agent 进程。
- herdr-deck 在 Windows 上的适配由 `patches/herdr-deck-windows.patch` 提供：`deck` 增加 `shell.js` POSIX shell 适配器和 `shExec` 临时脚本调用、路径与盘符处理、账户卡片隐藏；`deck-git` 的 reveal 改用 `explorer`；`deck-chat` 跳过 POSIX `sh` 探测直接以 Node 启动 bridge，并用内置 UTF-8 解码绕过 `Buffer.from(Uint8Array).toString` 为空的问题。依赖 POSIX shell 的功能（刷新历史会话、@ 文件菜单、粘贴图片等）在 Windows 上仍可能不可用。
- `better-config` 和 `better-search` 不占布局位置：前者是侧栏底栏的 Mod settings 对话框（`Ctrl+Shift+I`），后者是全局搜索弹窗（`Ctrl+Shift+S`）。安装脚本会把这两个快捷键和 Auto Title 的 `Ctrl+Shift+A` 一起写进 `keys.json`。上游默认的 `Cmd+Alt+…` 不用：`cmd` 在 Windows 上就是 Ctrl，而 Ctrl+Alt 会被系统当成 AltGr，按键根本到不了 Herdr。
- session-bar 带 Windows 无 `sh` 环境回退，并允许 Magpie 等代理缺少 Anthropic 用量字段。
- 布局状态默认不迁移；右栏宽度、展开项等会在新电脑上重新生成。
- 使用 Herdr 0.1.19+ 的布局选项：Settings › Look 的布局卡片里可调 **Pane gaps**（Off / 4 / 8 / 12）和 **Focus veil**（Off / Light / Strong）。
- 使用新的 pane `corners` 圆角卡片：全屏程序、终端底色和未聚焦 pane 的 veil 会跟随圆角裁切，而不是旧版 `radius` 的方角背景。
- 侧栏折叠使用新版侧栏自带的能力：品牌行右侧的侧栏按钮把侧栏折成 44px 轨道，`better-sidebar` 自动切换为紧凑模式；再点一次恢复原宽度。标签栏不再有单独的折叠按钮。
- 折叠后的 44px 轨道用本地补丁重画：空间是展开列表里同一个彩色字母方块（右下角小圆点表示状态），agent 用程序图标或编号，两块内容在同一个滚动区里从上往下排；底栏只留设置和 Mod settings 两个 20px 图标。`patches/better-sidebar-rail.patch` 覆盖了上游的数字行、50/50 分栏和铺满整行的底栏。
- 右侧面板标签栏和 New chat 使用 herdr-deck 自带的图标（`mods/deck/icons` 等），不再需要 `kilig-icons` 作为顶部按钮图标；该 mod 仍由安装脚本安装。
- Auto Title 没有设置界面（弹窗只负责安装/更新服务），配置在 `~/.config/herdr-auto-title/config.env`：开启 Nerd Font 图标、agent 状态符号，并且标签不显示分支名。服务只在启动时读一次该文件，改完用 `herdr-auto-title.exe desktop install` 重启。图标要求 `settings.json` 的 `ui_font` 是 Nerd Font（本机用 `JetBrainsMono NF`，否则图标显示成方框）。

## 新电脑安装

要求：

- Windows 10/11
- [Herdr](https://github.com/herdrdev/herdr-app) 已安装并至少启动过一次
- Git for Windows
- Python 3.9+
- PowerShell 7+
- Claude Code（若要使用 session-bar 的模型/上下文信息）

在 PowerShell 中运行：

```powershell
git clone https://github.com/KiligFei/kilig-herdr-layout.git
cd kilig-herdr-layout
pwsh -File .\scripts\install.ps1
```

脚本会：

1. 从 `versions.json` 中的固定 commit 下载六个上游仓库。
2. 备份即将覆盖的同名布局、主题、mods、`keys.json` 和 session-bar hook。
3. 安装 Kilig 及依赖，并应用四处本地补丁（Bettr reporter 的 Windows 支持、session-bar 的 Windows/Magpie 回退、better-sidebar 的折叠轨道、herdr-deck 的 Windows 适配）。
4. 把 reporter 的 hook 命令改成本机的 `python -I <绝对路径>`，然后运行 reporter 自带的 `setup.py install`，把 Subagents / Activity / Context（以及用量条）的 hook 合并进 `~/.claude/settings.json`。
5. 使用 Auto Title 自带的校验安装流程安装服务程序，并把 `config/auto-title.env` 复制成 `~/.config/herdr-auto-title/config.env`（已存在则不覆盖）。
6. 安装 Claude Code session-bar 插件并应用 Windows/Magpie 补丁。
7. 运行 `herdr-app check`，然后切换到 Kilig。

安装后重启 Claude Code 会话。session-bar 要等新会话产生下一次回复后才会出现模型和 context 数据；Activity/Context 面板要等新会话产生事件后才有内容。

### Windows 上为什么需要那处 reporter 补丁

Bettr 上游的 reporter 只支持 macOS/Linux：`report.py` 直接 `import fcntl`（Windows 没有），读不到就退出，于是 `bettr.activity` / `bettr.context` 这些 label 永远不会被写入，Activity 和 Context 面板一直是空的。`patches/bettr-reporter-windows.patch` 做了两件事：

- `report.py`：没有 `fcntl` 时改用 `msvcrt.locking` 做文件锁。
- `activity.py`：Windows 上把单个 label 的字节上限从 100 KB 降到 24 KB——label 值要作为一条 `hc label` 命令行参数传过去，而 Windows 整条命令行只有 32,767 个字符。

另外，hook 命令原本是 `python3 -I ~/.config/...`：这台机器只有 `python`，而且 hook 的 shell 不展开 `~`，所以安装脚本会把命令改写成绝对路径。**升级 Bettr、在 Herdr 的 Layout 对话框里重装 reporter，或手动重新拷贝 mods 都会把这些改动覆盖掉**，重新跑一次 `pwsh -File .\scripts\install.ps1` 即可恢复。


可选参数：

```powershell
# 不安装 Auto Title 服务
pwsh -File .\scripts\install.ps1 -SkipAutoTitle

# 不安装或修改 Claude Code session-bar 插件
pwsh -File .\scripts\install.ps1 -SkipSessionBarPlugin
```

每次运行都会把被替换的内容保存到：

```text
~/.config/herdr-app/backups/kilig-YYYYMMDD-HHMMSS/
```

## 可选功能

`better-sidebar` 的分支与 PR 状态需要本机 Git 和已 `gh auth login` 的 GitHub CLI；没有 `gh` 时分支仍显示，PR 显示为不可用。

Bettr 的 Activity/Context 数据依赖其 reporter hooks。Bettr 上游说明 Windows 不正式支持 hooks；布局和面板仍可使用，但数据是否完整取决于代理及本机 Python 环境。

代理模型通常只提供 context 百分比，不一定提供 Anthropic 订阅的 `5h` / `7d` meters。这属于 API 数据差异，不是布局故障。

## 固定版本与更新

`versions.json` 记录了当前机器上验证过的准确 commit。需要升级依赖时，应逐个更新 commit、运行安装器、验证界面后再提交，避免直接跟随上游 `main` 造成不可复现的迁移。

session-bar 插件升级后可能覆盖本仓库补丁。重新运行安装器即可重新应用；如果上游代码已经变化导致补丁失败，应先人工复核差异。

## 仓库内容

- `layout/kilig.json`：布局定义
- `theme/bettr.json`：当前使用的主题快照
- `mods/kilig-icons/`：本地图标 mod（布局已改用 herdr-deck 的图标，保留供安装脚本兼容）
- `patches/bettr-reporter-windows.patch`：Windows 下的 reporter 文件锁与 label 上限
- `patches/session-bar-windows-magpie.patch`：Windows 与代理兼容修复
- `patches/better-sidebar-rail.patch`：折叠侧栏的 44px 轨道（彩色空间标记、agent 图标、单列滚动、紧凑底栏）
- `patches/herdr-deck-windows.patch`：herdr-deck（`deck` / `deck-git` / `deck-chat`）的 Windows 路径、shell 与聊天 bridge 适配
- `scripts/install.ps1`：备份、安装、验证和切换脚本
- `config/auto-title.env`：Auto Title 的 `config.env` 模板（首次安装时复制到 `~/.config/herdr-auto-title/`）
- `versions.json`：固定上游版本

## 上游与许可

Herdr 使用 Apache-2.0。herdr-mods、Skillshare、Auto Title 和 herdr-deck 使用 MIT，版权归各自作者所有。与 herdr-deck 一样，安装器从上游官方仓库拉取固定 commit，并在本地应用 Kilig 补丁，不在本仓库重复分发其完整源码。Bettr 当前仓库未提供顶层 LICENSE，因此本仓库不复制或再分发其完整源码；安装器从 Bettr 官方仓库拉取固定 commit，并只在本地应用 Kilig 补丁。

本仓库自身只包含个人布局配置、安装脚本和补丁；第三方项目仍受各自许可与条款约束。
