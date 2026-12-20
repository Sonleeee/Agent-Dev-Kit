param(
    [string]$KitRoot = (Split-Path -Parent $PSScriptRoot)
)

$ErrorActionPreference = 'Stop'
$failures = [System.Collections.Generic.List[string]]::new()
$warnings = [System.Collections.Generic.List[string]]::new()

function Require-Path([string]$RelativePath) {
    if (-not (Test-Path (Join-Path $KitRoot $RelativePath))) {
        $failures.Add("Missing required file: $RelativePath")
    }
}

@(
    'AGENTS.md', 'SYSTEM.md', 'README.md', 'rules/global.md',
    'templates/execution-contract.md.template',
    'skills/core/adk-execution-contract/SKILL.md',
    'agents/scout/AGENT.md', 'agents/worker/AGENT.md',
    'agents/verifier/AGENT.md', 'agents/critic/AGENT.md'
) | ForEach-Object { Require-Path $_ }

# 1. Validate Skills (Frontmatter, Portable YAML Keys, Description Budget)
$allowedFrontmatterKeys = @('name', 'description', 'license', 'compatibility', 'metadata', 'allowed-tools')
$skillRoots = @(
    (Join-Path $KitRoot 'skills'),
    (Join-Path $KitRoot 'addons')
) | Where-Object { Test-Path $_ }
$skillDocs = Get-ChildItem -Path $skillRoots -Recurse -File -Filter 'SKILL.md' |
    Where-Object { $_.Directory.Name -like 'adk-*' }
$skillNames = @{}

foreach ($skillDoc in $skillDocs) {
    $content = Get-Content -Path $skillDoc.FullName -Raw
    $frontmatterMatch = [regex]::Match($content, '(?s)^---\r?\n(?<frontmatter>.*?)\r?\n---(?:\r?\n|$)')
    if (-not $frontmatterMatch.Success) {
        $failures.Add("Invalid skill frontmatter: $($skillDoc.FullName)")
        continue
    }

    $frontmatter = $frontmatterMatch.Groups['frontmatter'].Value
    $nameMatch = [regex]::Match($frontmatter, '(?m)^name:\s*([a-z0-9]+(?:-[a-z0-9]+)*)\s*$')
    if (-not $nameMatch.Success) {
        $failures.Add("Missing or invalid skill name: $($skillDoc.FullName)")
        continue
    }

    $skillName = $nameMatch.Groups[1].Value
    if ($skillName -ne $skillDoc.Directory.Name) {
        $failures.Add("Skill name '$skillName' does not match folder '$($skillDoc.Directory.Name)'")
    }
    if ($frontmatter -notmatch '(?m)^description:\s*\S') {
        $failures.Add("Missing skill description: $($skillDoc.FullName)")
    }

    # Check top-level frontmatter keys for Agent Skills portability
    $topKeys = [regex]::Matches($frontmatter, '(?m)^([a-zA-Z0-9_-]+):')
    foreach ($tk in $topKeys) {
        $keyName = $tk.Groups[1].Value
        if ($keyName -notin $allowedFrontmatterKeys) {
            $failures.Add("Non-portable frontmatter key '$keyName' in $($skillDoc.FullName)")
        }
    }

    # Check description length budget (warn if > 360 chars to prevent discovery context bloat)
    $descExtract = ($frontmatter -replace '(?m)^name:.*$', '').Trim()
    if ($descExtract.Length -gt 380) {
        $warnings.Add("Long skill description ($($descExtract.Length) chars) in '$skillName' - consider trimming to save discovery tokens.")
    }

    if ($skillNames.ContainsKey($skillName)) {
        $failures.Add("Duplicate skill name '$skillName': $($skillNames[$skillName]) and $($skillDoc.FullName)")
    } else {
        $skillNames[$skillName] = $skillDoc.FullName
    }
}

# 2. Verify that core skills are exposed either in the workspace or by the global checkout.
$agentsSkillsDir = Join-Path $KitRoot '.agents/skills'
$globalKit = [Environment]::GetEnvironmentVariable('ADK_HOME', 'User')
$usesGlobalSkills = $globalKit -and (Test-Path -LiteralPath $globalKit) -and
    ((Get-Item -LiteralPath $globalKit).FullName -eq (Get-Item -LiteralPath $KitRoot).FullName)
$userSkillsDir = Join-Path ([Environment]::GetFolderPath('UserProfile')) '.agents/skills'
if ((Test-Path $agentsSkillsDir) -or $usesGlobalSkills) {
    $coreSkills = Get-ChildItem -Path (Join-Path $KitRoot 'skills') -Recurse -Directory |
        Where-Object { Test-Path (Join-Path $_.FullName 'SKILL.md') }
    foreach ($cs in $coreSkills) {
        if (Test-Path (Join-Path $agentsSkillsDir "$($cs.Name)/SKILL.md")) { continue }
        if ($usesGlobalSkills) {
            $globalSkill = Get-Item -LiteralPath (Join-Path $userSkillsDir $cs.Name) -ErrorAction SilentlyContinue
            if ($globalSkill -and $cs.FullName -in $globalSkill.Target) { continue }
        }
        $failures.Add("Core skill '$($cs.Name)' is missing from workspace and global discovery.")
    }
}

# 3. Check for leftover __pycache__ or .pyc files in working tree
$pycFiles = Get-ChildItem -Path $KitRoot -Recurse -File -Include '*.pyc' -ErrorAction SilentlyContinue |
    Where-Object { $_.FullName -notmatch '\\\.git\\' }
if ($pycFiles.Count -gt 0) {
    $failures.Add("Found $($pycFiles.Count) .pyc bytecode file(s) in working tree. Clean up __pycache__.")
}

# 4. Check relative markdown links in core entrypoints (README.md, SYSTEM.md, rules/global.md)
foreach ($entryRel in @('README.md', 'SYSTEM.md', 'rules/global.md')) {
    $entryFull = Join-Path $KitRoot $entryRel
    if (-not (Test-Path $entryFull)) { continue }
    $entryDir = Split-Path -Parent $entryFull
    $text = Get-Content -Path $entryFull -Raw
    $links = [regex]::Matches($text, '\[[^\]]+\]\((?!https?:|mailto:|file:|conversation:|#)(?<target>[^)#\s]+)')
    foreach ($m in $links) {
        $relTarget = $m.Groups['target'].Value
        $resolved = Join-Path $entryDir $relTarget
        if (-not (Test-Path $resolved)) {
            $failures.Add("Broken relative link '$relTarget' in $entryRel")
        }
    }
}

# 5. Check UTF-8 BOM on PowerShell scripts with non-ASCII characters (Windows PowerShell 5.1 compatibility)
$ps1Files = Get-ChildItem -Path $KitRoot -Recurse -File -Include '*.ps1' -ErrorAction SilentlyContinue |
    Where-Object { $_.FullName -notmatch '\\\.git\\' -and $_.FullName -notmatch '\\\.agents\\' }
foreach ($psFile in $ps1Files) {
    $bytes = [System.IO.File]::ReadAllBytes($psFile.FullName)
    $hasNonAscii = $false
    for ($i = 0; $i -lt $bytes.Length; $i++) {
        if ($bytes[$i] -gt 127) {
            $hasNonAscii = $true
            break
        }
    }
    if ($hasNonAscii) {
        $hasBom = ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)
        if (-not $hasBom) {
            $rel = $psFile.FullName.Substring($KitRoot.Length).TrimStart('\', '/')
            $failures.Add("PowerShell script '$rel' contains non-ASCII characters but is missing UTF-8 BOM (causes parser errors in Windows PowerShell 5.1).")
        }
    }
}

if ($warnings.Count -gt 0) {
    $warnings | ForEach-Object { Write-Warning $_ }
}

if ($failures.Count -gt 0) {
    $failures | ForEach-Object { Write-Error $_ }
    exit 1
}

$coreCount = (Get-ChildItem -Path (Join-Path $KitRoot 'skills') -Recurse -File -Filter 'SKILL.md').Count
$addonCount = $skillDocs.Count - $coreCount
Write-Output "Agent-Dev-Kit validation passed: $($skillDocs.Count) skills checked ($coreCount core, $addonCount addon)."
