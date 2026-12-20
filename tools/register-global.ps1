$ErrorActionPreference = 'Stop'

$kitRoot = Split-Path -Parent $PSScriptRoot
$userRoot = [Environment]::GetFolderPath('UserProfile')
$codexRoot = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $userRoot '.codex' }
$geminiRoot = Join-Path $userRoot '.gemini'
$geminiConfigDir = Join-Path $geminiRoot 'config'
$geminiMcpPath = Join-Path $geminiConfigDir 'mcp_config.json'
$utf8 = [System.Text.UTF8Encoding]::new($false)

$skills = @{}
$sourceDirs = @((Join-Path $kitRoot 'skills'), (Join-Path $kitRoot 'addons'))
foreach ($sourceDir in $sourceDirs) {
    foreach ($skillFile in Get-ChildItem -LiteralPath $sourceDir -Recurse -File -Filter 'SKILL.md') {
        $skill = $skillFile.Directory
        if ($skills.ContainsKey($skill.Name)) {
            throw "Trùng tên skill '$($skill.Name)' tại $($skills[$skill.Name]) và $($skill.FullName)."
        }
        $skills[$skill.Name] = $skill.FullName
    }
}

$skillDirs = @((Join-Path $userRoot '.agents/skills'), (Join-Path $geminiConfigDir 'skills'))
# Reconcile Codex's legacy directory when this checkout already has links there.
$legacySkills = Join-Path $codexRoot 'skills'
$sourcePrefixes = $sourceDirs | ForEach-Object { $_ + [IO.Path]::DirectorySeparatorChar }
if (Test-Path -LiteralPath $legacySkills) {
    foreach ($link in Get-ChildItem -LiteralPath $legacySkills -Directory -Force) {
        $target = [string]($link.Target | Select-Object -First 1)
        if ($target -and ($sourcePrefixes | Where-Object { $target.StartsWith($_, [StringComparison]::OrdinalIgnoreCase) })) {
            $skillDirs += $legacySkills
            break
        }
    }
}

foreach ($skillDir in $skillDirs) {
    New-Item -ItemType Directory -Path $skillDir -Force | Out-Null
    $existing = @{}
    foreach ($item in Get-ChildItem -LiteralPath $skillDir -Force) {
        $target = [string]($item.Target | Select-Object -First 1)
        if ($item.LinkType -eq 'Junction' -and $target -and
            ($sourcePrefixes | Where-Object { $target.StartsWith($_, [StringComparison]::OrdinalIgnoreCase) }) -and
            $target -ne $skills[$item.Name]) {
            # Nonrecursive deletion of the junction entry leaves the target directory intact.
            [IO.Directory]::Delete($item.FullName)
            continue
        }
        $existing[$item.Name] = $item
    }
    foreach ($name in ($skills.Keys | Sort-Object)) {
        if ($existing.ContainsKey($name)) {
            $target = [string]($existing[$name].Target | Select-Object -First 1)
            if ($target -ne $skills[$name]) {
                Write-Warning "Giữ nguyên mục có sẵn: $($existing[$name].FullName)"
            }
            continue
        }
        New-Item -ItemType Junction -Path (Join-Path $skillDir $name) -Target $skills[$name] | Out-Null
    }
}

foreach ($rulesFile in @((Join-Path $codexRoot 'AGENTS.md'), (Join-Path $geminiRoot 'GEMINI.md'))) {
    New-Item -ItemType Directory -Path (Split-Path -Parent $rulesFile) -Force | Out-Null
    $current = if (Test-Path -LiteralPath $rulesFile) { [IO.File]::ReadAllText($rulesFile) } else { '' }
    $eol = if ($current.Contains("`r`n")) { "`r`n" } else { "`n" }
    $block = @(
        "<!-- ADK-GLOBAL:${kitRoot} -->"
        '## Agent-Dev-Kit global'
        "- Before project work, read `"$kitRoot/SYSTEM.md`" and `"$kitRoot/rules/global.md`"."
        "- Resolve ADK tools, templates and addons from `"$kitRoot`". Resolve skill resources from the directory of the loaded SKILL.md."
        '- Read project instructions and run project commands in the active workspace. Create local runtime artifacts only when the workflow calls for them.'
        '<!-- /ADK-GLOBAL -->'
    ) -join $eol
    $marker = [regex]::new('(?ms)^<!-- ADK-GLOBAL:[^\r\n]* -->\r?\n.*?^<!-- /ADK-GLOBAL -->')
    if ($marker.IsMatch($current)) {
        $next = $marker.Replace($current, [System.Text.RegularExpressions.MatchEvaluator]{ param($match) $block }, 1)
    } else {
        $separator = if ($current.Length -and !$current.EndsWith("`n")) { $eol } else { '' }
        $next = $current + $separator + $block + $eol
    }
    if ($next -cne $current) { [IO.File]::WriteAllText($rulesFile, $next, $utf8) }
}

$geminiConfig = if (Test-Path -LiteralPath $geminiMcpPath) {
    Get-Content -LiteralPath $geminiMcpPath -Raw -Encoding UTF8 | ConvertFrom-Json -ErrorAction Stop
} else {
    [pscustomobject]@{}
}
if (!$geminiConfig.mcpServers) {
    $geminiConfig | Add-Member -NotePropertyName mcpServers -NotePropertyValue ([pscustomobject]@{}) -Force
}
$geminiChanged = $false
$hasCodex = [bool](Get-Command codex -ErrorAction SilentlyContinue)
$codexServers = @()
if ($hasCodex) {
    $configured = codex mcp list --json
    if ($LASTEXITCODE -ne 0) { throw 'Không thể đọc cấu hình MCP của Codex.' }
    $codexServers = $configured | ConvertFrom-Json
}
foreach ($name in @('system-design', 'ui-design')) {
    $entrypoint = Join-Path $kitRoot "addons/$name/mcp-server/index.js"
    $server = $geminiConfig.mcpServers.$name
    if (!$server) {
        $server = [pscustomobject]@{}
        $geminiConfig.mcpServers | Add-Member -NotePropertyName $name -NotePropertyValue $server
    }
    if ($server.command -ne 'node' -or @($server.args).Count -ne 1 -or $server.args[0] -ne $entrypoint) {
        $server | Add-Member -NotePropertyName command -NotePropertyValue 'node' -Force
        $server | Add-Member -NotePropertyName args -NotePropertyValue @($entrypoint) -Force
        $geminiChanged = $true
    }
    if ($hasCodex) {
        $transport = ($codexServers | Where-Object name -eq $name | Select-Object -First 1).transport
        if ($transport.command -ne 'node' -or @($transport.args).Count -ne 1 -or $transport.args[0] -ne $entrypoint) {
            codex mcp add $name -- node $entrypoint
            if ($LASTEXITCODE -ne 0) { throw "Không thể đăng ký $name trong Codex." }
        }
    }
}
if ($geminiChanged) {
    [IO.File]::WriteAllText($geminiMcpPath, ($geminiConfig | ConvertTo-Json -Depth 100) + "`n", $utf8)
}
if (!$hasCodex) { Write-Warning 'Chưa tìm thấy Codex CLI. Cài Codex CLI rồi chạy lại để đăng ký MCP.' }

$codexHasCodeGraph = !$hasCodex -or 'codegraph' -in $codexServers.name
if (!$geminiConfig.mcpServers.codegraph -or !$codexHasCodeGraph) {
    $targets = if ($hasCodex) { 'antigravity,codex' } else { 'antigravity' }
    if (Get-Command codegraph -ErrorAction SilentlyContinue) {
        codegraph install --yes --location=global "--target=$targets"
        if ($LASTEXITCODE -ne 0) { throw 'Không thể đăng ký CodeGraph MCP.' }
    } else {
        Write-Warning 'Chưa có CodeGraph CLI. Dùng adk addon add codegraph khi muốn cài.'
    }
}

$curator = (Join-Path $kitRoot 'tools/session_curator.py').Replace('\', '/')
$hookStatus = 'Ghi runtime ADK'
$codexHookPath = Join-Path $codexRoot 'hooks.json'
$codexHookConfig = if (Test-Path -LiteralPath $codexHookPath) {
    [IO.File]::ReadAllText($codexHookPath) | ConvertFrom-Json -ErrorAction Stop
} else {
    [pscustomobject]@{}
}
$codexHookBefore = $codexHookConfig | ConvertTo-Json -Depth 100
if (!$codexHookConfig.hooks) {
    $codexHookConfig | Add-Member -NotePropertyName hooks -NotePropertyValue ([pscustomobject]@{}) -Force
}
$stopGroups = @(foreach ($group in $codexHookConfig.hooks.Stop) {
    if (!$group) { continue }
    $handlers = @($group.hooks | Where-Object { $_.statusMessage -ne $hookStatus })
    if ($handlers.Count -gt 0) {
        $group.hooks = $handlers
        $group
    }
})
$codexHandler = [pscustomobject]@{
    type = 'command'
    command = "python3 `"$curator`" --hook"
    commandWindows = "py -3 `"$curator`" --hook"
    timeout = 30
    statusMessage = $hookStatus
}
$stopGroups += [pscustomobject]@{ hooks = @($codexHandler) }
$codexHookConfig.hooks | Add-Member -NotePropertyName Stop -NotePropertyValue $stopGroups -Force
$codexHookAfter = $codexHookConfig | ConvertTo-Json -Depth 100
if ($codexHookAfter -cne $codexHookBefore) {
    [IO.File]::WriteAllText($codexHookPath, $codexHookAfter + "`n", $utf8)
}

$geminiHookPath = Join-Path $geminiConfigDir 'hooks.json'
$geminiHookConfig = if (Test-Path -LiteralPath $geminiHookPath) {
    [IO.File]::ReadAllText($geminiHookPath) | ConvertFrom-Json -ErrorAction Stop
} else {
    [pscustomobject]@{}
}
$geminiHookBefore = $geminiHookConfig | ConvertTo-Json -Depth 100
$geminiCurator = $geminiHookConfig.'evolution-session-curator'
if (!$geminiCurator) {
    $geminiCurator = [pscustomobject]@{}
    $geminiHookConfig | Add-Member -NotePropertyName 'evolution-session-curator' -NotePropertyValue $geminiCurator
}
$geminiHandler = [pscustomobject]@{ type = 'command'; command = $codexHandler.commandWindows; timeout = 30 }
$geminiCurator | Add-Member -NotePropertyName Stop -NotePropertyValue @($geminiHandler) -Force
$geminiHookAfter = $geminiHookConfig | ConvertTo-Json -Depth 100
if ($geminiHookAfter -cne $geminiHookBefore) {
    [IO.File]::WriteAllText($geminiHookPath, $geminiHookAfter + "`n", $utf8)
}

[Environment]::SetEnvironmentVariable('ADK_HOME', $kitRoot, 'User')
$env:ADK_HOME = $kitRoot
Write-Host "ADK global: $kitRoot ($($skills.Count) skill)"
