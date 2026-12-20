<#
.SYNOPSIS
    Agent-Dev-Kit Installer (adk init)
.DESCRIPTION
    Dùng -Global để đăng ký checkout ADK cho tài khoản hiện tại.
    Chế độ cài theo dự án chuẩn bị .agents/ và AGENTS.md như trước.
#>
[CmdletBinding()]
param(
    [switch]$Force,
    [switch]$Full,
    [switch]$Global
)

$ErrorActionPreference = "Stop"

Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "   🤖 Agent-Dev-Kit Installer (adk)       " -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Cyan

$CurrentDir = (Get-Location).Path
$TargetAgentsDir = Join-Path $CurrentDir ".agents"
$LocalKitPath = if ($env:ADK_HOME -and (Test-Path $env:ADK_HOME)) { $env:ADK_HOME } elseif (Test-Path (Join-Path $PSScriptRoot "templates\AGENTS.md.template")) { $PSScriptRoot } else { "" }
$RepoUrl = "https://github.com/Sonleeee/Agent-Dev-Kit.git"

# Kiểm tra an toàn: Không chạy trong chính thư mục Agent-Dev-Kit gốc
if (!$Global -and (Test-Path $LocalKitPath)) {
    if ((Get-Item $CurrentDir).FullName -eq (Get-Item $LocalKitPath).FullName) {
        Write-Warning "Bạn đang đứng trong chính thư mục Agent-Dev-Kit gốc. Hãy chuyển sang thư mục project cần cài đặt!"
        return
    }
}

$TempDir = if (!$Global) { Join-Path ([System.IO.Path]::GetTempPath()) "adk-install-$(Get-Random)" }
try {
    if ($Global) {
        if (!$PSScriptRoot -or !(Test-Path -LiteralPath (Join-Path $PSScriptRoot 'tools/register-global.ps1'))) {
            throw 'Chạy install.ps1 -Global từ checkout Agent-Dev-Kit trên máy.'
        }
        & (Join-Path $PSScriptRoot 'tools/register-global.ps1')
    } else {
        # 1. Tìm nguồn kit (ưu tiên: chính thư mục .agents/ đã clone > local dev > GitHub)
        if (Test-Path (Join-Path $PSScriptRoot "templates\AGENTS.md.template")) {
            $SourcePath = $PSScriptRoot
        } elseif (Test-Path $LocalKitPath) {
            Write-Host "📦 Sử dụng nguồn Agent-Dev-Kit cục bộ: $LocalKitPath" -ForegroundColor Gray
            $SourcePath = $LocalKitPath
        } else {
            Write-Host "🌐 Đang tải Agent-Dev-Kit mới nhất từ GitHub ($RepoUrl)..." -ForegroundColor Gray
            git clone --depth 1 $RepoUrl $TempDir --quiet 2>$null
            if (-not (Test-Path $TempDir) -or (Get-ChildItem $TempDir -ErrorAction SilentlyContinue).Count -eq 0) {
                git clone --depth 1 "git@github.com:Sonleeee/Agent-Dev-Kit.git" $TempDir --quiet 2>$null
            }
            $SourcePath = $TempDir
        }

        # 2. Tạo thư mục .agents nếu chưa có
        if (-not (Test-Path $TargetAgentsDir)) {
            New-Item -ItemType Directory -Path $TargetAgentsDir -Force | Out-Null
            Write-Host "📁 Đã tạo thư mục .agents/" -ForegroundColor Green
        }

        # 3. Copy các thành phần Core (bỏ qua nếu đã clone trực tiếp vào .agents)
        $CoreItems = @(
            "rules", "agents", "templates",
            "schemas", "addons", "tools",
            "SYSTEM.md", "README.md", "CHANGELOG.md", "VERSION", "addon.ps1"
        )

        $isAlreadyInTarget = $false
        if (Test-Path $TargetAgentsDir) {
            $srcFull = (Get-Item $SourcePath).FullName
            $tgtFull = (Get-Item $TargetAgentsDir).FullName
            if ($srcFull -eq $tgtFull) {
                $isAlreadyInTarget = $true
            }
        }

        if (-not $isAlreadyInTarget) {
            Write-Host "🚀 Đang sao chép các thành phần Core..." -ForegroundColor Gray
            # Dọn dẹp các thư mục rác cũ đã khai tử của Kit (không xóa file riêng của user)
            $ObsoleteItems = @("quality", "registry", "docs", "context")
            if (Test-Path $TargetAgentsDir) {
                foreach ($obs in $ObsoleteItems) {
                    $obsPath = Join-Path $TargetAgentsDir $obs
                    if (Test-Path $obsPath) {
                        Remove-Item -Path $obsPath -Recurse -Force -ErrorAction SilentlyContinue
                    }
                }
            }
            foreach ($item in $CoreItems) {
                $src = Join-Path $SourcePath $item
                if (Test-Path $src) {
                    $dest = Join-Path $TargetAgentsDir $item
                    if (Test-Path -Path $src -PathType Container) {
                        if (Test-Path $dest) {
                            Remove-Item -Path $dest -Recurse -Force -ErrorAction SilentlyContinue
                        }
                        Copy-Item -Path $src -Destination $TargetAgentsDir -Recurse -Force
                    } else {
                        Copy-Item -Path $src -Destination $dest -Force
                    }
                }
            }
        } else {
            Write-Host "📦 Core Kit đã sẵn sàng trong .agents/" -ForegroundColor Gray
        }

        # Agent Skills hosts discover one skill folder directly under .agents/skills.
        # Keep category folders in the source repo; export each skill as a flat folder.
        $SkillSourceRoot = Join-Path $SourcePath "skills"
        $SkillTargetRoot = Join-Path $TargetAgentsDir "skills"
        if (Test-Path $SkillSourceRoot) {
            New-Item -ItemType Directory -Path $SkillTargetRoot -Force | Out-Null
            $SkillDirs = Get-ChildItem -Path $SkillSourceRoot -Directory |
                Where-Object { $_.Name -notlike "adk-*" -and $_.Name -notlike "sk-*" } |
                ForEach-Object { Get-ChildItem -Path $_.FullName -Directory -Recurse } |
                Where-Object { Test-Path (Join-Path $_.FullName "SKILL.md") } |
                Sort-Object FullName
            $ExportedSkillNames = @{}
            $ExportedSkillCount = 0

            foreach ($SkillSourceDir in $SkillDirs) {
                $SkillName = $SkillSourceDir.Name
                if ($ExportedSkillNames.ContainsKey($SkillName)) {
                    Write-Warning "Skill trùng tên '$SkillName'; bỏ qua bản ở $($SkillSourceDir.FullName)."
                    continue
                }
                $ExportedSkillNames[$SkillName] = $true

                $SkillDest = Join-Path $SkillTargetRoot $SkillName
                $ManagedMarker = Join-Path $SkillDest ".adk-managed"
                if ((Test-Path $SkillDest) -and -not (Test-Path $ManagedMarker)) {
                    Write-Warning "Giữ nguyên skill người dùng '$SkillName'; không ghi đè."
                    continue
                }
                New-Item -ItemType Directory -Path $SkillDest -Force | Out-Null
                Get-ChildItem -Path $SkillSourceDir.FullName -Force |
                    ForEach-Object { Copy-Item -Path $_.FullName -Destination $SkillDest -Recurse -Force }
                New-Item -ItemType File -Path $ManagedMarker -Force | Out-Null
                $ExportedSkillCount++
            }
            Write-Host "🧩 Đã export $ExportedSkillCount skill theo layout .agents/skills/<name>/" -ForegroundColor Gray
        }

        # 3.1 Cài đặt Lifecycle Hook tự động bắt Dev Style & Session Summary (.agents/hooks.json)
        $TargetHooks = Join-Path $TargetAgentsDir "hooks.json"
        if (-not (Test-Path $TargetHooks)) {
            $TemplateHooks = Join-Path $SourcePath "templates\hooks.json.template"
            if (Test-Path $TemplateHooks) {
                Copy-Item -Path $TemplateHooks -Destination $TargetHooks -Force
                Write-Host "⚡ Đã kích hoạt Antigravity Lifecycle Hook (.agents/hooks.json)" -ForegroundColor Green
            }
        }

        # 4. Tạo AGENTS.md tại root (nếu chưa có)
        $AgentsFile = Join-Path $CurrentDir "AGENTS.md"
        if (-not (Test-Path $AgentsFile)) {
            $TemplateAgents = Join-Path $SourcePath "templates\AGENTS.md.template"
            if (Test-Path $TemplateAgents) {
                Copy-Item -Path $TemplateAgents -Destination $AgentsFile -Force
                Write-Host "📄 Đã tạo AGENTS.md tại thư mục gốc" -ForegroundColor Green
            }
        } else {
            Write-Host "ℹ️  AGENTS.md đã có sẵn, giữ nguyên an toàn." -ForegroundColor Yellow
            # Gợi ý user nhờ AI thêm section kit nếu chưa có
            $agentsContent = Get-Content $AgentsFile -Raw -ErrorAction SilentlyContinue
            if ($agentsContent -notmatch "Agent-Dev-Kit") {
                Write-Host "💡 Gợi ý: Gõ cho AI: " -ForegroundColor Cyan -NoNewline
                Write-Host '"Đọc .agents/templates/AGENTS.md.template rồi thêm section Agent-Dev-Kit vào AGENTS.md"' -ForegroundColor White
            }
        }

        # 5. Kiểm tra tùy chọn CodeGraph
        $setupCodeGraph = $Full.IsPresent
        if (-not $Full -and -not $Force) {
            try {
                Write-Host ""
                $cgAns = Read-Host "👉 Bạn có muốn cài đặt & lập chỉ mục CodeGraph (AST & Call Graph) luôn không? [Y/n] (Mặc định: Y)"
                if ([string]::IsNullOrWhiteSpace($cgAns) -or $cgAns -match "^[yY]") {
                    $setupCodeGraph = $true
                }
            } catch {
                # Bỏ qua nếu chạy non-interactive
            }
        }

        # 6. Thêm .agents và .codegraph vào .gitignore nếu có git
        $GitIgnoreFile = Join-Path $CurrentDir ".gitignore"
        if (Test-Path $GitIgnoreFile) {
            $giContent = Get-Content $GitIgnoreFile -Raw -ErrorAction SilentlyContinue
            if ($giContent -notmatch "(?m)^\.agents/?$") {
                Add-Content -Path $GitIgnoreFile -Value "`n.agents/"
                Write-Host "🔒 Đã thêm .agents/ vào .gitignore" -ForegroundColor Green
            }
            if ($setupCodeGraph -and ($giContent -notmatch "(?m)^\.codegraph/?$")) {
                Add-Content -Path $GitIgnoreFile -Value ".codegraph/"
                Write-Host "🔒 Đã thêm .codegraph/ vào .gitignore" -ForegroundColor Green
            }
        }

    }

    # 7. Tự động đăng ký lệnh 'adk' vào PowerShell Profile (để gõ được ở mọi nơi)
    try {
        if ($PROFILE) {
            $profileDir = Split-Path -Parent $PROFILE
            if (-not (Test-Path $profileDir)) {
                New-Item -ItemType Directory -Path $profileDir -Force | Out-Null
            }
            if (-not (Test-Path $PROFILE)) {
                New-Item -ItemType File -Path $PROFILE -Force | Out-Null
            }

            $adkSnippet = @'
# --- AGENT-DEV-KIT-CLI-START ---
function global:adk {
    param(
        [string]$cmd = "help",
        [string]$subcmd = "",
        [switch]$Force,
        [switch]$Full
    )
    $localKit = if ($env:ADK_HOME) { $env:ADK_HOME } else { [Environment]::GetEnvironmentVariable('ADK_HOME', 'User') }
    $remoteRepo = "https://raw.githubusercontent.com/Sonleeee/Agent-Dev-Kit/main"
    $runLocal = $localKit -and (Test-Path -LiteralPath (Join-Path $localKit 'install.ps1'))

    switch ($cmd.ToLower()) {
        { $_ -in "i", "init", "install" } {
            if ($subcmd -eq "global") {
                if (!$runLocal) { throw "Chạy install.ps1 -Global từ checkout Agent-Dev-Kit trên máy." }
                & "$localKit\install.ps1" -Global
                break
            }
            $isFull = $Full.IsPresent -or ($subcmd -in "full", "--full", "-full", "all")
            if ($runLocal) { & "$localKit\install.ps1" -Force:$Force -Full:$isFull }
            else { & ([scriptblock]::Create((irm "$remoteRepo/install.ps1"))) -Force:$Force -Full:$isFull }
        }
        { $_ -in "full", "setup", "all" } {
            if ($runLocal) { & "$localKit\install.ps1" -Force:$Force -Full }
            else { & ([scriptblock]::Create((irm "$remoteRepo/install.ps1"))) -Force:$Force -Full }
        }
        { $_ -in "u", "up", "update" } {
            if ($runLocal) { & "$localKit\update.ps1" -Force:$Force }
            else { irm "$remoteRepo/update.ps1" | iex }
        }
        { $_ -in "addon", "addons" } {
            if ($runLocal -and (Test-Path "$localKit\addon.ps1")) {
                & "$localKit\addon.ps1" $subcmd $args
            } elseif (Test-Path ".agents\addon.ps1") {
                & ".\.agents\addon.ps1" $subcmd $args
            } else {
                irm "$remoteRepo/addon.ps1" | iex
            }
        }
        { $_ -in "profile" } {
            if ($runLocal -and (Test-Path "$localKit\tools\init-profile.ps1")) {
                & "$localKit\tools\init-profile.ps1"
            } elseif (Test-Path ".agents\tools\init-profile.ps1") {
                & ".\.agents\tools\init-profile.ps1"
            } else {
                irm "$remoteRepo/tools/init-profile.ps1" | iex
            }
        }
        { $_ -in "v", "ver", "version", "-v", "--version" } {
            $ver = "unknown"
            $globalKit = [Environment]::GetEnvironmentVariable('ADK_HOME', 'User')
            if ($globalKit -and (Test-Path -LiteralPath (Join-Path $globalKit 'tools/register-global.ps1'))) {
                $ver = (Get-Content -LiteralPath (Join-Path $globalKit 'VERSION') -Raw).Trim()
            }
            elseif (Test-Path ".agents\VERSION") { $ver = (Get-Content ".agents\VERSION" -Raw).Trim() }
            elseif ($runLocal -and (Test-Path "$localKit\VERSION")) { $ver = (Get-Content "$localKit\VERSION" -Raw).Trim() }
            Write-Host "🤖 Agent-Dev-Kit v$ver" -ForegroundColor Cyan
        }
        { $_ -in "help", "-h", "--help", "" } {
            Write-Host ""
            Write-Host "========================================================================" -ForegroundColor Cyan
            Write-Host "   🤖 AGENT-DEV-KIT CLI (adk) — Hướng Dẫn Sử Dụng                       " -ForegroundColor Cyan
            Write-Host "========================================================================" -ForegroundColor Cyan
            Write-Host ""
            Write-Host "📌 1. LỆNH CLI CƠ BẢN:" -ForegroundColor Yellow
            Write-Host "  adk, adk help, adk -h     : Hiển thị bảng trợ giúp này" -ForegroundColor White
            Write-Host "  adk i, adk install        : Tải/Khởi tạo kit vào project (.agents/)" -ForegroundColor White
            Write-Host "  adk full, adk setup       : Full Setup 1-chạm (.agents/ + AGENTS.md + CodeGraph + System Design + UI Design MCP + Addon Skills)" -ForegroundColor White
            Write-Host "  adk install global        : Đăng ký checkout ADK dùng chung cho Codex và Antigravity" -ForegroundColor White
            Write-Host "  adk u, adk update         : Đồng bộ đăng ký global hoặc cập nhật kit của dự án" -ForegroundColor White
            Write-Host "  adk profile               : Thiết lập gu code cá nhân (~/.agents/developer.md)" -ForegroundColor White
            Write-Host "  adk addon [tên]           : Quản lý và cài đặt addons (codegraph, system-design...)" -ForegroundColor White
            Write-Host "  adk version, adk -v       : Xem phiên bản hiện tại" -ForegroundColor White
            Write-Host ""
            Write-Host "💬 2. LUỒNG LÀM VIỆC THEO INTENT & SKILLS (SKILL-FIRST):" -ForegroundColor Yellow
            Write-Host "  • Tác vụ code đã rõ     : Chat tự nhiên, Agent code trực tiếp & TDD trong cùng phiên" -ForegroundColor White
            Write-Host "  • Lập kế hoạch         : 'lập plan cho...', 'so sánh cách làm...' (adk-solution-planning)" -ForegroundColor White
            Write-Host "  • Sửa lỗi có hệ thống   : 'tìm nguyên nhân lỗi...', 'debug...' (adk-systematic-debugging)" -ForegroundColor White
            Write-Host "  • Review độc lập       : 'review code...', 'kiểm tra bảo mật...' (adk-code-review, adk-owasp-scan)" -ForegroundColor White
            Write-Host "  • Viết & bổ sung test   : 'viết test cho...', 'tìm coverage gap...' (adk-test-authoring, adk-scenario-generator)" -ForegroundColor White
            Write-Host "  • Tác vụ phức tạp / lớn : Kích hoạt Execution Contract tự động (adk-execution-contract)" -ForegroundColor White
            Write-Host "  • Specialist Subagents  : scout, worker, verifier, critic" -ForegroundColor White
            Write-Host ""
            Write-Host "📦 3. DANH SÁCH 6 ADDONS (Gõ 'adk addon' để chọn và cài đặt):" -ForegroundColor Yellow
            Write-Host "  • ui-design   : Kho Design Tokens, 8 Archetypes, Emil Kowalski Motion & Anti-Slop (MCP)"
            Write-Host "  • system-design: Kho kiến trúc chuẩn & tự động scaffold source base (MCP)" -ForegroundColor Gray
            Write-Host "  • codegraph  : Lập chỉ mục AST, call graph & symbols (giảm 35% token)" -ForegroundColor Gray
            Write-Host "  • database   : Tra cứu schema & query an toàn qua Gridex MCP" -ForegroundColor Gray
            Write-Host "  • obsidian   : Đồng bộ tri thức hai chiều với Second Brain (https://obsidian.md)" -ForegroundColor Gray
            Write-Host "  • notebooklm : Nghiên cứu tài liệu sâu qua Google NotebookLM" -ForegroundColor Gray
            Write-Host ""
            Write-Host "👉 Để xem chi tiết và cài addon, gõ: adk addon (hoặc adk addon add <tên>)" -ForegroundColor Cyan
            Write-Host ""
        }
        default {
            Write-Warning "Lệnh không hợp lệ: '$cmd'. Gõ 'adk' hoặc 'adk help' để xem hướng dẫn."
        }
    }
}
# --- AGENT-DEV-KIT-CLI-END ---
'@

            $profileContent = Get-Content $PROFILE -Raw -ErrorAction SilentlyContinue
            $profileBlock = [regex]::new('(?ms)^# --- (?:AGENT-DEV-KIT-CLI-START|Agent-Dev-Kit CLI \(adk\)) ---[^\r\n]*\r?\n.*?^# --- AGENT-DEV-KIT-CLI-END -{1,3}[^\S\r\n]*')
            if ($profileContent -and $profileBlock.IsMatch($profileContent)) {
                $newProfile = $profileBlock.Replace($profileContent, [System.Text.RegularExpressions.MatchEvaluator]{ param($match) $adkSnippet.Trim() }, 1)
                if ($newProfile -cne $profileContent) {
                    [System.IO.File]::WriteAllText($PROFILE, $newProfile, [System.Text.Encoding]::UTF8)
                    Write-Host "⚡ Đã cập nhật lệnh 'adk' trong PowerShell Profile!" -ForegroundColor Green
                }
            } elseif ($profileContent -notmatch "function\s+global:adk\b") {
                [System.IO.File]::AppendAllText($PROFILE, "`n$adkSnippet`n", [System.Text.Encoding]::UTF8)
                Write-Host "⚡ Đã tự động đăng ký lệnh 'adk' vào PowerShell Profile!" -ForegroundColor Green
            }

            # Nạp ngay function adk vào phiên hiện tại để dùng được luôn
            Invoke-Expression $adkSnippet
        }
    } catch {
        if ($Global) { throw }
        Write-Verbose "Không thể tự động cập nhật profile: $_"
    }

    if ($Global) { return }

    # 7. Cài đặt và lập chỉ mục CodeGraph (nếu chọn)
    if ($setupCodeGraph) {
        Write-Host ""
        Write-Host "🔍 [CodeGraph] Đang tự động kết nối MCP Server và lập chỉ mục mã nguồn..." -ForegroundColor Cyan
        try {
            if ($IsWindows -or ($env:OS -eq "Windows_NT")) {
                cmd.exe /c "npx -y @colbymchenry/codegraph install -y -i --target=antigravity,codex"
            } else {
                npx -y @colbymchenry/codegraph install -y -i --target=antigravity,codex
            }
            Write-Host "✅ [CodeGraph] Đã cài đặt MCP & hoàn tất chỉ mục AST/Call Graph cho dự án!" -ForegroundColor Green
        } catch {
            Write-Warning "Không thể tự động kích hoạt CodeGraph: $_. Bạn có thể thử lại sau bằng lệnh: adk addon codegraph"
        }
    }


    # 8. Cài đặt System Design MCP Server (Kho kiến trúc & Scaffolding Engine)
    if ($setupCodeGraph -or $Full.IsPresent) {
        Write-Host ""
        Write-Host "🏗️  [System Design] Đang tự động kích hoạt MCP Server Kiến Trúc & Scaffolding..." -ForegroundColor Cyan
        try {
            $sysDesignSetupJs = Join-Path $TargetAgentsDir "addons\system-design\setup.js"
            if (-not (Test-Path $sysDesignSetupJs)) {
                $sysDesignSetupJs = Join-Path $SourcePath "addons\system-design\setup.js"
            }
            if (Test-Path $sysDesignSetupJs) {
                node $sysDesignSetupJs
            }
        } catch {
            Write-Warning "Không thể tự động kích hoạt System Design MCP: $_. Bạn có thể thử lại sau bằng lệnh: adk addon add system-design"
        }
    }

    # 9. Cài đặt UI Design MCP Server (Craftsmanship & Anti-Slop Engine)
    if ($setupCodeGraph -or $Full.IsPresent) {
        Write-Host ""
        Write-Host "🎨 [UI Design] Đang tự động kích hoạt MCP Server Thiết Kế UI & Anti-Slop..." -ForegroundColor Cyan
        try {
            $uiDesignSetupJs = Join-Path $TargetAgentsDir "addons\ui-design\setup.js"
            if (-not (Test-Path $uiDesignSetupJs)) {
                $uiDesignSetupJs = Join-Path $SourcePath "addons\ui-design\setup.js"
            }
            if (Test-Path $uiDesignSetupJs) {
                node $uiDesignSetupJs
            }
        } catch {
            Write-Warning "Không thể tự động kích hoạt UI Design MCP: $_. Bạn có thể thử lại sau bằng lệnh: adk addon add ui-design"
        }
    }

    # 10. Kích hoạt toàn bộ Addon Skills khi chạy Full Setup
    if ($Full.IsPresent) {
        Write-Host ""
        Write-Host "📦 [Addon Skills] Đang tự động kích hoạt toàn bộ kỹ năng từ các Addons..." -ForegroundColor Cyan
        $AddonSourceRoot = Join-Path $SourcePath "addons"
        if (-not (Test-Path $AddonSourceRoot)) {
            $AddonSourceRoot = Join-Path $TargetAgentsDir "addons"
        }
        if (Test-Path $AddonSourceRoot) {
            $addonDirs = Get-ChildItem -Path $AddonSourceRoot -Directory
            $totalAddonSkills = 0
            foreach ($ad in $addonDirs) {
                $adSkillRoot = Join-Path $ad.FullName "skills"
                if (Test-Path $adSkillRoot) {
                    $adSkills = Get-ChildItem -Path $adSkillRoot -Directory -Recurse | Where-Object { Test-Path (Join-Path $_.FullName "SKILL.md") }
                    foreach ($sk in $adSkills) {
                        $dest = Join-Path $SkillTargetRoot $sk.Name
                        $marker = Join-Path $dest ".adk-managed"
                        if (-not (Test-Path $dest) -or (Test-Path $marker)) {
                            New-Item -ItemType Directory -Path $dest -Force | Out-Null
                            Get-ChildItem -Path $sk.FullName -Force | ForEach-Object { Copy-Item -Path $_.FullName -Destination $dest -Recurse -Force }
                            New-Item -ItemType File -Path $marker -Force | Out-Null
                            $totalAddonSkills++
                        }
                    }
                }
            }
            Write-Host "✅ [Addon Skills] Đã kích hoạt $totalAddonSkills kỹ năng addon vào .agents/skills/" -ForegroundColor Green
        }
    }

    $InstalledVersion = "unknown"
    $VersionFile = Join-Path $TargetAgentsDir "VERSION"
    if (Test-Path $VersionFile) {
        $InstalledVersion = (Get-Content $VersionFile -Raw).Trim()
    }

    Write-Host ""
    Write-Host "✨ Khởi tạo thành công Agent-Dev-Kit (v$InstalledVersion)!" -ForegroundColor Green
    Write-Host "🚀 Sẵn sàng! Bạn có thể bắt đầu chat ngay với AI mà không cần cấu hình gì thêm." -ForegroundColor Cyan
    Write-Host "💡 Gợi ý: Gõ 'adk up' bất cứ khi nào muốn cập nhật kit lên bản mới nhất." -ForegroundColor DarkGray
}
finally {
    if ($TempDir -and (Test-Path $TempDir)) {
        Remove-Item -Path $TempDir -Recurse -Force -ErrorAction SilentlyContinue
    }
}
