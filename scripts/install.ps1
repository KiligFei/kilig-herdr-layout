param(
    [switch]$SkipAutoTitle,
    [switch]$SkipSessionBarPlugin
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$RepoRoot = Split-Path -Parent $PSScriptRoot
$ConfigRoot = Join-Path $HOME '.config\herdr-app'
$ModsRoot = Join-Path $ConfigRoot 'mods'
$Versions = Get-Content (Join-Path $RepoRoot 'versions.json') -Raw | ConvertFrom-Json
$Stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$BackupRoot = Join-Path $ConfigRoot "backups\kilig-$Stamp"
$TempRoot = Join-Path ([IO.Path]::GetTempPath()) "kilig-herdr-$Stamp"

function Copy-WithBackup {
    param(
        [Parameter(Mandatory)][string]$Source,
        [Parameter(Mandatory)][string]$Destination,
        [Parameter(Mandatory)][string]$BackupRelative
    )

    if (Test-Path -LiteralPath $Destination) {
        $backup = Join-Path $BackupRoot $BackupRelative
        $backupParent = Split-Path -Parent $backup
        New-Item -ItemType Directory -Force -Path $backupParent | Out-Null
        Copy-Item -LiteralPath $Destination -Destination $backup -Recurse -Force
    }

    $parent = Split-Path -Parent $Destination
    New-Item -ItemType Directory -Force -Path $parent | Out-Null
    if (Test-Path -LiteralPath $Destination) {
        Remove-Item -LiteralPath $Destination -Recurse -Force -Confirm:$false
    }
    Copy-Item -LiteralPath $Source -Destination $Destination -Recurse -Force
}

function Get-PinnedRepo {
    param(
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)]$Spec
    )

    $target = Join-Path $TempRoot $Name
    git clone --filter=blob:none --no-checkout $Spec.url $target
    if ($LASTEXITCODE -ne 0) { throw "Could not clone $($Spec.url)." }
    git -C $target checkout --detach $Spec.commit
    if ($LASTEXITCODE -ne 0) { throw "Could not check out $Name at $($Spec.commit)." }
    return $target
}

function Set-HookCommand {
    # Upstream fragments call `python3 -I ~/.config/herdr-app/...`. Windows has no
    # python3, and a hook's shell does not expand `~`, so point at this machine's
    # config folder by absolute path and call `python`.
    param([Parameter(Mandatory)][string]$ConfigRoot)

    $prefix = $ConfigRoot -replace '\\', '/'
    foreach ($mod in @('bettr-reporter', 'bettr-usage')) {
        foreach ($agent in @('claude', 'codex')) {
            $fragment = Join-Path $ConfigRoot "mods\$mod\hooks\$agent.json"
            if (-not (Test-Path -LiteralPath $fragment)) { continue }
            $text = Get-Content -LiteralPath $fragment -Raw
            $rewritten = $text -replace 'python3 -I ~/\.config/herdr-app', "python -I $prefix"
            if ($rewritten -ne $text) {
                Set-Content -LiteralPath $fragment -Value $rewritten -Encoding utf8NoBOM -NoNewline
            }
        }
    }
}

function Set-KiligKeys {
    $path = Join-Path $ConfigRoot 'keys.json'
    if (Test-Path -LiteralPath $path) {
        $backup = Join-Path $BackupRoot 'keys.json'
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $backup) | Out-Null
        Copy-Item -LiteralPath $path -Destination $backup -Force
    }
    $keys = if (Test-Path -LiteralPath $path) {
        Get-Content -LiteralPath $path -Raw | ConvertFrom-Json -AsHashtable
    } else {
        @{}
    }
    if (-not $keys.ContainsKey('global')) { $keys.global = @{} }
    # cmd is Ctrl on Windows, and Ctrl+Alt is AltGr there, so upstream's Cmd+Alt+…
    # shortcuts never reach Herdr; use plain Ctrl+Shift chords instead.
    foreach ($stale in @('cmd-alt-t', 'cmd-alt-,', 'cmd-alt-p')) { $keys.global.Remove($stale) }
    $keys.global['ctrl-shift-a'] = 'mod.open:auto-title'
    $keys.global['ctrl-shift-i'] = 'mod.open:better-config'
    $keys.global['ctrl-shift-s'] = 'mod.open:better-search'
    $keys | ConvertTo-Json -Depth 100 | Set-Content -LiteralPath $path -Encoding utf8NoBOM
}

try {
    foreach ($command in @('git', 'python', 'herdr-app')) {
        if (-not (Get-Command $command -ErrorAction SilentlyContinue)) {
            throw "Required command '$command' is not available."
        }
    }

    New-Item -ItemType Directory -Force -Path $TempRoot, $ModsRoot | Out-Null
    $bettr = Get-PinnedRepo 'bettr' $Versions.upstreams.bettr
    $herdrMods = Get-PinnedRepo 'herdr-mods' $Versions.upstreams.herdrMods
    $skillshare = Get-PinnedRepo 'skillshare' $Versions.upstreams.skillshare
    $autoTitle = Get-PinnedRepo 'herdr-auto-title' $Versions.upstreams.autoTitle
    $munzaMods = Get-PinnedRepo 'munza-herdr-mods' $Versions.upstreams.munzaMods
    $herdrDeck = Get-PinnedRepo 'herdr-deck' $Versions.upstreams.herdrDeck

    git -C $bettr apply (Join-Path $RepoRoot 'patches\bettr-reporter-windows.patch')
    if ($LASTEXITCODE -ne 0) { throw 'Could not apply the Windows reporter patch to Bettr.' }

    git -C $munzaMods apply (Join-Path $RepoRoot 'patches\better-sidebar-rail.patch')
    if ($LASTEXITCODE -ne 0) { throw 'Could not apply the folded rail patch to better-sidebar.' }

    git -C $herdrDeck apply (Join-Path $RepoRoot 'patches\herdr-deck-windows.patch')
    if ($LASTEXITCODE -ne 0) { throw 'Could not apply the Windows patch to herdr-deck.' }

    $bettrMods = @(
        'bettr-reporter', 'bettr-activity', 'bettr-context', 'bettr-pane'
    )
    foreach ($name in $bettrMods) {
        Copy-WithBackup (Join-Path $bettr "mods\$name") (Join-Path $ModsRoot $name) "mods\$name"
    }
    Set-HookCommand -ConfigRoot $ConfigRoot

    Copy-WithBackup (Join-Path $herdrMods 'session-bar\mods\session-bar') (Join-Path $ModsRoot 'session-bar') 'mods\session-bar'
    Copy-WithBackup (Join-Path $munzaMods 'better-sidebar\mods\better-sidebar') (Join-Path $ModsRoot 'better-sidebar') 'mods\better-sidebar'
    Copy-WithBackup (Join-Path $munzaMods 'better-tabs\mods\better-tabs') (Join-Path $ModsRoot 'better-tabs') 'mods\better-tabs'
    Copy-WithBackup (Join-Path $munzaMods 'better-files\mods\better-files') (Join-Path $ModsRoot 'better-files') 'mods\better-files'
    Copy-WithBackup (Join-Path $munzaMods 'better-changes\mods\better-changes') (Join-Path $ModsRoot 'better-changes') 'mods\better-changes'
    Copy-WithBackup (Join-Path $munzaMods 'better-icons\mods\better-icons') (Join-Path $ModsRoot 'better-icons') 'mods\better-icons'
    Copy-WithBackup (Join-Path $munzaMods 'better-config\mods\better-config') (Join-Path $ModsRoot 'better-config') 'mods\better-config'
    Copy-WithBackup (Join-Path $munzaMods 'better-search\mods\better-search') (Join-Path $ModsRoot 'better-search') 'mods\better-search'
    Copy-WithBackup (Join-Path $skillshare 'herdr\skillshare-mod\mods\skillshare') (Join-Path $ModsRoot 'skillshare') 'mods\skillshare'
    Copy-WithBackup (Join-Path $autoTitle 'mod\mods\auto-title') (Join-Path $ModsRoot 'auto-title') 'mods\auto-title'
    Copy-WithBackup (Join-Path $herdrDeck 'herdr\mods\deck') (Join-Path $ModsRoot 'deck') 'mods\deck'
    Copy-WithBackup (Join-Path $herdrDeck 'packages\deck-git\mods\deck-git') (Join-Path $ModsRoot 'deck-git') 'mods\deck-git'
    Copy-WithBackup (Join-Path $herdrDeck 'packages\deck-chat\mods\deck-chat') (Join-Path $ModsRoot 'deck-chat') 'mods\deck-chat'
    Copy-WithBackup (Join-Path $RepoRoot 'mods\kilig-icons') (Join-Path $ModsRoot 'kilig-icons') 'mods\kilig-icons'

    Copy-WithBackup (Join-Path $RepoRoot 'layout\kilig.json') (Join-Path $ConfigRoot 'layouts\kilig.json') 'layouts\kilig.json'
    Copy-WithBackup (Join-Path $RepoRoot 'theme\bettr.json') (Join-Path $ConfigRoot 'themes\bettr.json') 'themes\bettr.json'
    Set-KiligKeys

    # bettr-reporter is Python scripts for the agent hooks, not a UI mod, so it
    # has no main.js and must not go through `herdr-app check`.
    $modChecks = @(
        'bettr-activity', 'bettr-context', 'bettr-pane',
        'better-sidebar', 'better-tabs', 'better-files', 'better-changes',
        'better-icons', 'better-config', 'better-search',
        'session-bar', 'skillshare', 'auto-title', 'kilig-icons',
        'deck', 'deck-git', 'deck-chat'
    )
    foreach ($name in $modChecks) {
        herdr-app check (Join-Path $ModsRoot $name)
        if ($LASTEXITCODE -ne 0) { throw "Herdr validation failed for $name." }
    }

    # The reporter mod only publishes labels when its hooks are merged into the agent
    # settings; without this step Activity and Context stay empty.
    $hooked = python -I (Join-Path $ModsRoot 'bettr-reporter\setup.py') install
    if ($LASTEXITCODE -ne 0) { throw 'Could not register the Bettr agent hooks.' }
    Write-Host "Bettr hooks: $hooked"

    if (-not $SkipAutoTitle) {
        & (Join-Path $autoTitle 'scripts\install.cmd')
        if ($LASTEXITCODE -ne 0) { throw 'Auto Title service installation failed.' }

        # The service reads its settings once at startup from ~/.config/herdr-auto-title/
        # config.env; seed it so icons and agent status are on, but never overwrite edits.
        $titleConfig = Join-Path $HOME '.config\herdr-auto-title\config.env'
        if (-not (Test-Path -LiteralPath $titleConfig)) {
            $template = Join-Path $RepoRoot 'config\auto-title.env'
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $titleConfig) | Out-Null
            Copy-Item -LiteralPath $template -Destination $titleConfig
        }
    }

    if (-not $SkipSessionBarPlugin) {
        if (-not (Get-Command claude -ErrorAction SilentlyContinue)) {
            throw "Claude Code is not installed. Re-run with -SkipSessionBarPlugin or install Claude Code first."
        }
        $marketplaces = @(claude plugin marketplace list --json | ConvertFrom-Json)
        if (-not ($marketplaces | Where-Object { $_.name -eq 'herdr-mods' })) {
            claude plugin marketplace add cybertron288/herdr-mods
            if ($LASTEXITCODE -ne 0) { throw 'Could not add the herdr-mods marketplace.' }
        }

        $plugins = @(claude plugin list --json | ConvertFrom-Json)
        $plugin = $plugins | Where-Object { $_.id -eq 'session-bar@herdr-mods' } | Select-Object -First 1
        if (-not $plugin) {
            claude plugin install session-bar@herdr-mods --yes
            if ($LASTEXITCODE -ne 0) { throw 'Could not install the session-bar plugin.' }
            $plugins = @(claude plugin list --json | ConvertFrom-Json)
            $plugin = $plugins | Where-Object { $_.id -eq 'session-bar@herdr-mods' } | Select-Object -First 1
        }
        if (-not $plugin -or -not $plugin.installPath) { throw 'The installed session-bar plugin cache was not found.' }
        $register = Join-Path $plugin.installPath 'hooks\register.tsx'
        $pluginBackup = Join-Path $BackupRoot 'claude\session-bar\register.tsx'
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $pluginBackup) | Out-Null
        Copy-Item -LiteralPath $register -Destination $pluginBackup -Force
        git -C $herdrMods apply (Join-Path $RepoRoot 'patches\session-bar-windows-magpie.patch')
        if ($LASTEXITCODE -ne 0) { throw 'Could not apply the session-bar Windows/Magpie patch.' }
        Copy-Item -LiteralPath (Join-Path $herdrMods 'session-bar\claude-plugin\hooks\register.tsx') -Destination $register -Force
    }

    herdr-app do layout.switch '{"name":"kilig"}'
    if ($LASTEXITCODE -ne 0) { throw 'Kilig was installed but could not be selected.' }

    Write-Host "Kilig installed. Backup: $BackupRoot"
    Write-Host 'Restart Claude Code sessions so session-bar can publish model and context data.'
} finally {
    if (Test-Path -LiteralPath $TempRoot) {
        Remove-Item -LiteralPath $TempRoot -Recurse -Force -Confirm:$false
    }
}
