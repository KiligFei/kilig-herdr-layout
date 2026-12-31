# Runs the same installation as install.ps1, but reads the four upstreams from
# pre-fetched checkouts instead of cloning them. Use it when a granular fetch of
# herdr-deck cannot finish on the network at hand: for each entry in
# versions.json, run `git init`, `git fetch --depth 1 origin <commit>` and
# `git checkout FETCH_HEAD` into
# <SourceRoot>\<bettr|herdr-auto-title|munza-herdr-mods|herdr-deck>, then pass
# that folder as -SourceRoot.
param(
    [switch]$SkipAutoTitle,
    [string]$SourceRoot
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$RepoRoot = Split-Path -Parent $PSScriptRoot
$ConfigRoot = Join-Path $HOME '.config\herdr-app'
$ModsRoot = Join-Path $ConfigRoot 'mods'
$Versions = Get-Content (Join-Path $RepoRoot 'versions.json') -Raw | ConvertFrom-Json
$Stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$BackupRoot = Join-Path $ConfigRoot "backups\deck-$Stamp"
$TempRoot = Join-Path ([IO.Path]::GetTempPath()) "deck-herdr-$Stamp"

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
    # Keep LF line endings so the patches generated against LF sources apply.
    git -c core.autocrlf=false clone --filter=blob:none --no-checkout $Spec.url $target
    if ($LASTEXITCODE -ne 0) { throw "Could not clone $($Spec.url)." }
    git -C $target -c core.autocrlf=false checkout --detach $Spec.commit
    if ($LASTEXITCODE -ne 0) { throw "Could not check out $Name at $($Spec.commit)." }
    return $target
}

function Set-HookCommand {
    # Upstream fragments call `python3 -I ~/.config/herdr-app/...`. Windows has no
    # python3, and a hook's shell does not expand `~`, so point at this machine's
    # config folder by absolute path and call `python`.
    param([Parameter(Mandatory)][string]$ConfigRoot)

    $prefix = $ConfigRoot -replace '\\', '/'
    $fragment = Join-Path $ConfigRoot 'mods\bettr-reporter\hooks\claude.json'
    if (Test-Path -LiteralPath $fragment) {
        $text = Get-Content -LiteralPath $fragment -Raw
        $rewritten = $text -replace 'python3 -I ~/\.config/herdr-app', "python -I $prefix"
        if ($rewritten -ne $text) {
            Set-Content -LiteralPath $fragment -Value $rewritten -Encoding utf8NoBOM -NoNewline
        }
    }
    $fragment = Join-Path $ConfigRoot 'mods\bettr-reporter\hooks\codex.json'
    if (Test-Path -LiteralPath $fragment) {
        $text = Get-Content -LiteralPath $fragment -Raw
        $rewritten = $text -replace 'python3 -I ~/\.config/herdr-app', "python -I $prefix"
        if ($rewritten -ne $text) {
            Set-Content -LiteralPath $fragment -Value $rewritten -Encoding utf8NoBOM -NoNewline
        }
    }
}

function Set-DeckKeys {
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
    $keys['layout:deck'] = [ordered]@{
        'alt-b'       = 'deck2.left'
        'alt-g'       = 'deck2.right'
        'alt-shift-1' = 'deck2.files'
        'alt-shift-2' = 'deck2.git'
        'alt-shift-3' = 'deck2.agent'
        'alt-shift-4' = 'deck2.activity'
        'alt-shift-5' = 'deck2.context'
    }
    $keys | ConvertTo-Json -Depth 100 | Set-Content -LiteralPath $path -Encoding utf8NoBOM
}

try {
    foreach ($command in @('git', 'python', 'herdr-app')) {
        if (-not (Get-Command $command -ErrorAction SilentlyContinue)) {
            throw "Required command '$command' is not available."
        }
    }

    New-Item -ItemType Directory -Force -Path $TempRoot, $ModsRoot | Out-Null
    # Local-source variant: reuse pre-fetched checkouts instead of cloning, because
    # granular fetches of herdr-deck keep dying on this network.
    $srcRoot = if ($SourceRoot) { $SourceRoot } else { Join-Path ([IO.Path]::GetTempPath()) 'deck-src' }
    $bettr = Join-Path $srcRoot 'bettr'
    $autoTitle = Join-Path $srcRoot 'herdr-auto-title'
    $munzaMods = Join-Path $srcRoot 'munza-herdr-mods'
    $herdrDeck = Join-Path $srcRoot 'herdr-deck'
    $pinned = [ordered]@{
        $bettr     = $Versions.upstreams.bettr.commit
        $autoTitle = $Versions.upstreams.autoTitle.commit
        $munzaMods = $Versions.upstreams.munzaMods.commit
        $herdrDeck = $Versions.upstreams.herdrDeck.commit
    }
    foreach ($entry in $pinned.GetEnumerator()) {
        if (-not (Test-Path -LiteralPath $entry.Key)) { throw "Missing pre-fetched upstream: $($entry.Key)" }
        $have = (git -C $entry.Key rev-parse HEAD)
        if ($have -ne $entry.Value) { throw "$($entry.Key) is at $have, expected $($entry.Value)." }
    }

    git -C $bettr apply (Join-Path $RepoRoot 'patches\bettr-reporter-windows.patch')
    if ($LASTEXITCODE -ne 0) { throw 'Could not apply the Windows reporter patch to Bettr.' }

    $bettrMods = @(
        'bettr-reporter', 'bettr-activity', 'bettr-context'
    )
    foreach ($name in $bettrMods) {
        Copy-WithBackup (Join-Path $bettr "mods\$name") (Join-Path $ModsRoot $name) "mods\$name"
    }
    Set-HookCommand -ConfigRoot $ConfigRoot

    foreach ($name in @('better-files', 'better-changes', 'better-icons', 'better-config', 'better-search')) {
        Copy-WithBackup (Join-Path $munzaMods "$name\mods\$name") (Join-Path $ModsRoot $name) "mods\$name"
    }
    Copy-WithBackup (Join-Path $autoTitle 'mod\mods\auto-title') (Join-Path $ModsRoot 'auto-title') 'mods\auto-title'

    # The deck mods are forked from herdr-deck (MIT) and renamed to *2 so they can
    # live next to the old layout's mods during migration.
    $deckMods = @(
        @{ Source = 'herdr\mods\deck'; Name = 'deck2' },
        @{ Source = 'packages\deck-git\mods\deck-git'; Name = 'deck-git2' },
        @{ Source = 'packages\deck-browser\mods\deck-browser'; Name = 'deck-browser' },
        @{ Source = 'packages\deck-chat\mods\deck-chat'; Name = 'deck-chat2' }
    )
    foreach ($mod in $deckMods) {
        Copy-WithBackup (Join-Path $herdrDeck $mod.Source) (Join-Path $ModsRoot $mod.Name) "mods\$($mod.Name)"
    }
    $deckPatch = Join-Path $RepoRoot 'patches\herdr-deck-deck2.patch'
    git -C $ConfigRoot apply --check $deckPatch
    if ($LASTEXITCODE -ne 0) { throw 'Could not check the Deck patch against the copied herdr-deck mods.' }
    git -C $ConfigRoot apply $deckPatch
    if ($LASTEXITCODE -ne 0) { throw 'Could not apply the Deck patch to the copied herdr-deck mods.' }

    Copy-WithBackup (Join-Path $RepoRoot 'layout\deck.json') (Join-Path $ConfigRoot 'layouts\deck.json') 'layouts\deck.json'
    Copy-WithBackup (Join-Path $RepoRoot 'layout\deck.svg') (Join-Path $ConfigRoot 'layouts\deck.svg') 'layouts\deck.svg'
    Copy-WithBackup (Join-Path $RepoRoot 'theme\deck.json') (Join-Path $ConfigRoot 'themes\deck.json') 'themes\deck.json'
    Copy-WithBackup (Join-Path $RepoRoot 'theme\deck-light.json') (Join-Path $ConfigRoot 'themes\deck-light.json') 'themes\deck-light.json'
    Set-DeckKeys

    # bettr-reporter is Python scripts for the agent hooks, not a UI mod, so it
    # has no main.js and must not go through `herdr-app check`.
    $modChecks = @(
        'bettr-activity', 'bettr-context',
        'better-files', 'better-changes', 'better-icons', 'better-config', 'better-search',
        'auto-title',
        'deck2', 'deck-git2', 'deck-browser', 'deck-chat2'
    )
    foreach ($name in $modChecks) {
        herdr-app check (Join-Path $ModsRoot $name)
        if ($LASTEXITCODE -ne 0) { throw "Herdr validation failed for $name." }
    }

    # The reporter mod only publishes labels when its hooks are merged into the agent
    # settings; without this step Activity, Context and sub-agent rows stay empty.
    $hooked = python -I (Join-Path $ModsRoot 'bettr-reporter\setup.py') install
    if ($LASTEXITCODE -ne 0) { throw 'Could not register the Bettr agent hooks.' }
    Write-Host "Bettr hooks: $hooked"

    if (-not $SkipAutoTitle) {
        & (Join-Path $autoTitle 'scripts\install.cmd')
        if ($LASTEXITCODE -ne 0) { throw 'Auto Title service installation failed.' }

        # The service reads its settings once at startup from ~/.config/herdr-auto-title/
        # config.env; seed it from the repository template, but never overwrite edits.
        $titleConfig = Join-Path $HOME '.config\herdr-auto-title\config.env'
        if (-not (Test-Path -LiteralPath $titleConfig)) {
            $template = Join-Path $RepoRoot 'config\auto-title.env'
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $titleConfig) | Out-Null
            Copy-Item -LiteralPath $template -Destination $titleConfig
        }
    }

    herdr-app do layout.switch '{"name":"deck"}'
    if ($LASTEXITCODE -ne 0) { throw 'Deck was installed but could not be selected.' }

    Write-Host "Deck installed. Backup: $BackupRoot"
    Write-Host 'Restart Herdr (and open new Claude Code sessions) so the new mods, labels and hooks are picked up.'
} finally {
    if (Test-Path -LiteralPath $TempRoot) {
        Remove-Item -LiteralPath $TempRoot -Recurse -Force -Confirm:$false
    }
}
