# Deck for Herdr

我为 [Herdr](https://github.com/herdrdev/herdr-app) 整理的个人 Windows 布局（Deck）。这个仓库用来在其他电脑上快速还原同一套界面，保存可迁移的配置和固定上游版本，不保存 Herdr 的个人状态、工作区、终端历史或凭据。

仓库原名 `kilig-herdr-layout`，原来的 Kilig 布局已被当前 Deck 布局取代。

## 界面组成

| 区域 | 使用的项目 | 用途 |
| --- | --- | --- |
| 左栏（空间与 Agent）、顶部标签栏、中间 pane 头、右栏 | [AlphaNoxLuna/herdr-deck](https://github.com/AlphaNoxLuna/herdr-deck)（`deck`，本地改名为 `deck2`） | 左栏 01 空间/Agent 列表，顶栏标签，中间 pane 头与 Board，右栏 01 Files / 02 Git / 03 Agent 页面与标签栏 |
| 右栏 02 Git | 同上 `deck-git`（本地改名 `deck-git2`） | Git 状态、diff、历史 |
| 浏览器与聊天 | 同上 `deck-browser` / `deck-chat`（本地改名 `deck-chat2`） | 右栏打开的浏览器面板；New chat 的聊天界面 |
| 右栏 04 Activity / 05 Context、主题 | [dissimulate/bettr](https://github.com/dissimulate/bettr) | 活动时间线（含运行中 sub-agent）、上下文与 Cache 面板；reporter 通过 hooks 写入 `bettr.*` labels |
| Mod 设置、全局搜索、旧版文件面板 | [munza/herdr-mods](https://github.com/munza/herdr-mods) | `better-config`（`Ctrl+Shift+I`）、`better-search`（`Ctrl+Shift+S`，依赖 `better-files` / `better-changes` / `better-icons`） |
| Auto Title | [kryptamine/herdr-auto-title](https://github.com/kryptamine/herdr-auto-title) | 自动生成标签标题，`Ctrl+Shift+A` 打开设置 |

## 本地定制

- 布局 `deck`（`layout/deck.json`）：
  - 左栏 `deck-left`（默认 346px）：`deck2` 的 `head`（40px）、`agents`（权重 1）、`foot`（40px）；旧的 `deck-spaces` 列表已移除，空间与 Agent 由 `agents` 部分统一显示。
  - 中间：`deck-tabs`（40px）、`deck-stage` 里的 `main` 终端与 `deck-board`；pane 头用 `deck2` 的 `pane`，圆角 8、outside canvas、veil 0.12、gap 8。
  - 右栏 `deck-right`（默认 1030px，340–1000px）：`deck-rtabs` 标签栏 + `deck-panel` stack，共五个面板：`deck-files`（`deck2` files）、`deck-git`（`deck-git2`）、`deck-agent`（`deck2` agent）、`deck-activity`（`bettr-activity`，`layoutFramed: true`）、`deck-context`（`bettr-context` 主面板 + 底部 `section: cache` 的 Cache 条）。
  - 主题使用 `themes/deck.json` / `themes/deck-light.json`（随仓库保存的主题快照）。
- 左侧 Agent 面板（`mods/deck2/agents.js`）：
  - 顶部为「空间 / 机器」分组切换（默认按空间；旧版的状态分组已去掉），右上角有 Board 按钮、新建空间与折叠侧栏按钮。
  - 按空间分组时：每个空间一行（色块字母标记、名称、分支、非 idle 状态点），空间下的 agent 用 `├` / `└` 连接线缩进显示，右侧显示 context 进度条与耗时；未列出的空间归到「其他空间」，远程机器单独分节。
  - 底部 `hc` 启动的 helper 终端按连接线挂在父 agent 下，第二行优先显示 `hc --label note="..."` 写入的说明，没有说明时显示终端地址；可折叠/展开子 Agent。
  - Claude 原生 sub-agent：读取 bettr-reporter 写入的 `bettr.subagents` label，把 `status === working` 的 sub-agent 以同样的连接线子行显示在父 agent 下（程序图标、标题、说明/模型/effort、运行时长），并做过期检查（label 的 provider 与当前 agent 程序不匹配时忽略）。
  - 选中 agent 行有淡 accent 底色，空间行只有 hover 底色。
- 右栏面板：
  - 01–05 页签对应 Files / Git / Agent / Activity / Context（`mods/deck2/rtabs.js`），快捷键 `Alt+Shift+1…5` 直接切换。
  - 面板记忆：`mods/deck2/nav.js` 的 `syncPanelMemory()` 把每个空间上次打开的面板（以及右栏是否隐藏）存到 `localStorage['deck.panels']`，切换空间时自动恢复；首次进入没有记录的空间时右栏保持隐藏（该空间会记住隐藏状态）。带 1 秒 pending 保护，避免与 `layout.select` / `layout.show` / `layout.hide` 队列冲突。
  - Activity 页显示当前会话的轮次、prompt、耗时、工具步骤与文件编辑，底部列出运行中的 sub-agent；Context 页显示上下文占比明细与 Cache 命中条。
- 快捷键（`keys.json` 的 `layout:deck` 分组）：

  | 按键 | 命令 |
  | --- | --- |
  | `Alt+B` / `Alt+G` | `deck2.left`（折叠/展开左栏） / `deck2.right`（折叠/展开右栏） |
  | `Alt+Shift+1` … `Alt+Shift+5` | `deck2.files` / `deck2.git` / `deck2.agent` / `deck2.activity` / `deck2.context` |

  全局：`Ctrl+Shift+A` 打开 Auto Title，`Ctrl+Shift+I` 打开 better-config，`Ctrl+Shift+S` 打开 better-search。

- Windows 适配：
  - `patches/herdr-deck-deck2.patch`：在 herdr-deck 的 `deck` / `deck-git` / `deck-browser` / `deck-chat` 上做重命名（`deck2` / `deck-git2` / `deck-browser` / `deck-chat2`）、Windows shell 适配（新增 `shell.js`，用临时脚本调用代替 `sh -c`，Git Bash MSYS 路径转 Windows 路径）、内嵌浏览器的 Windows Chrome 启动与关闭清理适配（查找本机 Chrome/Chromium/Edge/Brave 路径，用 `cygpath` 转换 `--user-data-dir`，兼容 Git Bash 的 `ps` 并在关闭标签时前台强制清理进程和临时目录）、`explorer /select` 替代 `open -R`、聊天 bridge 的 UTF-8 与 Node 启动适配等，以及上面列出的左栏、面板记忆等本地改动。
  - `patches/bettr-reporter-windows.patch`：`report.py` 在 Windows 上用 `msvcrt.locking` 替代 `fcntl`；`activity.py` 把单个 label 的字节上限从 100 KB 降到 24 KB（Windows 命令行 32,767 字符上限）。
  - 安装脚本把 reporter hooks 里的 `python3 -I ~/...` 改写成本机绝对路径的 `python -I ...`。
- 与旧 Kilig 布局相比，不再安装/使用：`better-tabs`、`better-sidebar`、`session-bar`、`skillshare`、`kilig-icons`、`bettr-pane`、旧 `deck` / `deck-git` / `deck-chat`、`theme/bettr.json` 以及原 Kilig 布局。

## 新电脑安装

要求：

- Windows 10/11
- [Herdr](https://github.com/herdrdev/herdr-app) 已安装并至少启动过一次
- Git for Windows
- Python 3.9+
- PowerShell 7+

在 PowerShell 中运行：

```powershell
git clone https://github.com/KiligFei/kilig-herdr-layout.git
cd kilig-herdr-layout
pwsh -File .\scripts\install.ps1
```

脚本会：

1. 从 `versions.json` 中的固定 commit 下载四个上游仓库（bettr、herdr-auto-title、munza/herdr-mods、herdr-deck）。
2. 备份即将覆盖的同名布局、主题、mods、`keys.json`。
3. 应用两处补丁（bettr-reporter 的 Windows 支持、herdr-deck 到 `deck2` 系列的本地改动），并安装 mods：`bettr-activity`、`bettr-context`、`bettr-reporter`、`better-files`、`better-changes`、`better-icons`、`better-config`、`better-search`、`auto-title`、`deck2`、`deck-git2`、`deck-browser`、`deck-chat2`。
4. 把 reporter 的 hook 命令改成本机的 `python -I <绝对路径>`，然后运行 reporter 自带的 `setup.py install`，把 Subagents / Activity / Context 的 hook 合并进 `~/.claude/settings.json`。
5. 安装 `layout/deck.json`、`layout/deck.svg` 和 `theme/deck*.json`，并把 `layout:deck` 快捷键、`Ctrl+Shift+A/I/S` 写进 `keys.json`。
6. 运行 `herdr-app check` 检查各 mod。
7. 使用 Auto Title 自带的安装流程安装服务程序，并把 `config/auto-title.env` 复制成 `~/.config/herdr-auto-title/config.env`（已存在则不覆盖）。
8. 运行 `herdr-app do layout.switch '{"name":"deck"}'` 切换到 Deck。

可选参数：

```powershell
# 不安装 Auto Title 服务
pwsh -File .\scripts\install.ps1 -SkipAutoTitle
```

每次运行都会把被替换的内容保存到：

```text
~/.config/herdr-app/backups/deck-YYYYMMDD-HHMMSS/
```

安装后重启 Herdr；Activity / Context 和 sub-agent 行需要新的 Claude Code 会话（或重启现有会话让 hooks 生效）后才有数据。第一次进入没有面板记忆的空间时右栏是隐藏的，按 `Alt+G` 或点击顶栏右侧按钮展开即可。

### Windows 上为什么需要那处 reporter 补丁

Bettr 上游的 reporter 只支持 macOS/Linux：`report.py` 直接 `import fcntl`（Windows 没有），读不到就退出，于是 `bettr.activity` / `bettr.context` 这些 label 永远不会被写入，Activity 和 Context 面板一直是空的。`patches/bettr-reporter-windows.patch` 做了两件事：

- `report.py`：没有 `fcntl` 时改用 `msvcrt.locking` 做文件锁。
- `activity.py`：Windows 上把单个 label 的字节上限从 100 KB 降到 24 KB——label 值要作为一条 `hc label` 命令行参数传过去，而 Windows 整条命令行只有 32,767 个字符。

另外，hook 命令原本是 `python3 -I ~/.config/...`：这台机器只有 `python`，而且 hook 的 shell 不展开 `~`，所以安装脚本会把命令改写成绝对路径。**升级 Bettr、在 Herdr 的 Layout 对话框里重装 reporter，或手动重新拷贝 mods 都会把这些改动覆盖掉**，重新跑一次 `pwsh -File .\scripts\install.ps1` 即可恢复。

## 可选功能与提示

- `better-search` 依赖本机 Git 与已 `gh auth login` 的 GitHub CLI 才能显示 PR/issue 结果；没有 `gh` 时仍可搜索标签、agent、空间、文件和命令。
- Bettr 的 Activity/Context 与 sub-agent 数据依赖其 reporter hooks。Bettr 上游说明 Windows 不正式支持 hooks；布局和面板仍可使用，但数据是否完整取决于代理及本机 Python 环境。
- `hc run --bg --name <name> --label note="<说明>" claude -p "..."` 启动的子任务会自动以当前终端为 parent 出现在左栏连接线里；退出后自动消失。

## 固定版本与更新

`versions.json` 记录了当前机器上验证过的准确 commit。需要升级依赖时，应逐个更新 commit、重新生成/调整补丁、运行安装器、验证界面后再提交，避免直接跟随上游 `main` 造成不可复现的迁移。

## 仓库内容

- `layout/deck.json`：Deck 布局定义；`layout/deck.svg`：布局缩略图
- `theme/deck.json`、`theme/deck-light.json`：当前使用的主题快照
- `patches/herdr-deck-deck2.patch`：herdr-deck 四个 mod 的重命名、Windows 适配与左栏/面板记忆/活动页等本地改动
- `patches/bettr-reporter-windows.patch`：Windows 下的 reporter 文件锁与 label 上限
- `scripts/install.ps1`：备份、安装、验证和切换脚本
- `config/auto-title.env`：Auto Title 的 `config.env` 模板（首次安装时复制到 `~/.config/herdr-auto-title/`）
- `versions.json`：固定上游版本

## 上游与许可

Herdr 使用 Apache-2.0。herdr-deck 使用 MIT（Copyright (c) 2026 AlphaNoxLuna），Auto Title 使用 MIT（Copyright (c) 2026 Alexander Satretdinov），munza/herdr-mods 使用 Apache-2.0。与 herdr-deck 一样，安装器从上游官方仓库拉取固定 commit，并在本地应用本地补丁，不在本仓库重复分发其完整源码；补丁文件中包含的修改片段仍归上游作者所有，并受其许可约束。Bettr 当前仓库未提供顶层 LICENSE，因此本仓库不复制或再分发其完整源码；安装器从 Bettr 官方仓库拉取固定 commit，并只在本地应用本地补丁。

本仓库自身只包含个人布局配置、安装脚本和补丁（MIT，Copyright (c) 2026 KiligFei）；第三方项目仍受各自许可与条款约束。
