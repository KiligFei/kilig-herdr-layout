# Kilig for Herdr

我为 [Herdr](https://github.com/herdrdev/herdr-app) 整理的个人 Windows 布局。这个仓库保存可迁移配置和固定上游版本，不保存 Herdr 的个人状态、工作区、终端历史或凭据。

## 界面组成

| 区域 | 使用的项目 | Kilig 中的用途 |
| --- | --- | --- |
| 整体框架、侧栏、顶部标签、pane、Changes、Activity、Context | [dissimulate/bettr](https://github.com/dissimulate/bettr) | 紧凑侧栏、标签栏、Git 变化、活动与上下文面板、CPU/GPU/RAM、Bettr 主题 |
| Files 与文件图标 | [cybertron288/herdr-mods](https://github.com/cybertron288/herdr-mods/tree/main/filetree) | `filetree` + `file-icons` 文件树 |
| 底部状态栏 | [cybertron288/herdr-mods](https://github.com/cybertron288/herdr-mods/tree/main/session-bar) | 分支、模型、effort、上下文与用量信息 |
| Skillshare | [runkids/skillshare](https://github.com/runkids/skillshare/tree/main/herdr/skillshare-mod) | 独立右侧面板 |
| Auto Title | [kryptamine/herdr-auto-title](https://github.com/kryptamine/herdr-auto-title/tree/main/mod) | 自动生成标签标题，`Cmd/Alt+T` 打开设置 |

Kilig 的本地定制：

- 删除常驻 Usage 条，但保留隐藏节点，使 Bettr 设置里的开关仍可工作。
- Files 使用 `filetree`，Changes/Activity/Context 使用 Bettr。
- Skillshare 作为顶部右侧图标按钮，不占用左侧标签空间。
- session-bar 带 Windows 无 `sh` 环境回退，并允许 Magpie 等代理缺少 Anthropic 用量字段。
- 布局状态默认不迁移；右栏宽度、展开项等会在新电脑上重新生成。
- 使用 Herdr 0.1.19+ 的布局选项：Settings › Look 的布局卡片里可调 **Pane gaps**（Off / 4 / 8 / 12）、**Focus veil**（Off / Light / Strong）和 **Space marks**（Color / Letter）。
- 使用新的 pane `corners` 圆角卡片：全屏程序、终端底色和未聚焦 pane 的 veil 会跟随圆角裁切，而不是旧版 `radius` 的方角背景。
- 标签栏左侧有侧栏折叠按钮：折叠成 44px 轨道，空格显示为色点或字母（Space marks），标签仍可直接切换 Space；再点一次展开并恢复品牌行、底栏和原宽度。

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

1. 从 `versions.json` 中的固定 commit 下载四个上游仓库。
2. 备份即将覆盖的同名布局、主题、mods、`keys.json` 和 session-bar hook。
3. 安装 Kilig 及依赖，并应用四处本地补丁（Skillshare 按钮、侧栏折叠轨道、Bettr reporter 的 Windows 支持、session-bar 的 Windows/Magpie 回退）。
4. 把 reporter 的 hook 命令改成本机的 `python -I <绝对路径>`，然后运行 reporter 自带的 `setup.py install`，把 Subagents / Activity / Context（以及用量条）的 hook 合并进 `~/.claude/settings.json`。
5. 使用 Auto Title 自带的校验安装流程安装服务程序。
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

filetree 的 Claude 文件读写高亮需要 [Bun](https://bun.sh/)。它不是布局正常工作的必要条件，安装脚本目前不会自动注册该 bridge。

Bettr 的 Activity/Context 数据依赖其 reporter hooks。Bettr 上游说明 Windows 不正式支持 hooks；布局和面板仍可使用，但数据是否完整取决于代理及本机 Python 环境。

代理模型通常只提供 context 百分比，不一定提供 Anthropic 订阅的 `5h` / `7d` meters。这属于 API 数据差异，不是布局故障。

## 固定版本与更新

`versions.json` 记录了当前机器上验证过的准确 commit。需要升级依赖时，应逐个更新 commit、运行安装器、验证界面后再提交，避免直接跟随上游 `main` 造成不可复现的迁移。

session-bar 插件升级后可能覆盖本仓库补丁。重新运行安装器即可重新应用；如果上游代码已经变化导致补丁失败，应先人工复核差异。

## 仓库内容

- `layout/kilig.json`：布局定义
- `theme/bettr.json`：当前使用的主题快照
- `patches/bettr-skillshare.patch`：顶部 Skillshare 图标按钮
- `patches/bettr-sidebar-rail.patch`：标签栏侧栏折叠按钮与 44px 轨道（色点/字母）
- `patches/bettr-reporter-windows.patch`：Windows 下的 reporter 文件锁与 label 上限
- `patches/session-bar-windows-magpie.patch`：Windows 与代理兼容修复
- `scripts/install.ps1`：备份、安装、验证和切换脚本
- `versions.json`：固定上游版本

## 上游与许可

Herdr 使用 Apache-2.0。herdr-mods、Skillshare 和 Auto Title 使用 MIT，版权归各自作者所有。Bettr 当前仓库未提供顶层 LICENSE，因此本仓库不复制或再分发其完整源码；安装器从 Bettr 官方仓库拉取固定 commit，并只在本地应用 Kilig 补丁。

本仓库自身只包含个人布局配置、安装脚本和补丁；第三方项目仍受各自许可与条款约束。
