$ErrorActionPreference = 'Stop'

# ADK exports all addon skills. An enabled MCP entry, not an exported skill,
# identifies which independent addon backends are in use.
$servers = @()
if (Get-Command codex -ErrorAction SilentlyContinue) {
    try {
        $config = codex mcp list --json
        if ($LASTEXITCODE -ne 0) { throw 'codex mcp list thất bại.' }
        $servers += @(($config | ConvertFrom-Json) | Where-Object { $_.enabled -ne $false } | ForEach-Object {
            [pscustomobject]@{ Name = $_.name; Command = $_.transport.command }
        })
    } catch {
        Write-Warning 'Không đọc được danh sách addon đang bật trong Codex.'
    }
}
$geminiConfigPath = Join-Path ([Environment]::GetFolderPath('UserProfile')) '.gemini/config/mcp_config.json'
if (Test-Path -LiteralPath $geminiConfigPath -PathType Leaf) {
    try {
        $config = Get-Content -LiteralPath $geminiConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json
        $servers += @($config.mcpServers.PSObject.Properties | Where-Object {
            $_.Value.disabled -ne $true -and $_.Value.enabled -ne $false
        } | ForEach-Object {
            [pscustomobject]@{ Name = $_.Name; Command = $_.Value.command }
        })
    } catch {
        Write-Warning 'Không đọc được danh sách addon đang bật trong Antigravity.'
    }
}

$checks = @(
    @{
        Name = 'CodeGraph'
        Aliases = @('codegraph')
        Check = {
            $commands = @($active.Command | Where-Object { $_ -and [IO.Path]::GetFileNameWithoutExtension($_) -eq 'codegraph' } |
                ForEach-Object { Get-Command -Name $_ -ErrorAction SilentlyContinue } |
                Group-Object { if ($_.Path) { $_.Path } else { $_.Name } } |
                ForEach-Object { $_.Group[0] })
            if ($commands.Count -ne 1) { throw 'Không xác định được một CodeGraph CLI đang chạy.' }
            $cli = $commands[0]
            $output = & $cli upgrade --check
            if ($LASTEXITCODE -ne 0 -or ($output -join "`n") -notmatch 'current\s+v?(\d+\.\d+\.\d+(?:-[\w.-]+)?)\s+latest\s+v?(\d+\.\d+\.\d+)') {
                throw 'CodeGraph CLI không trả về phiên bản hiện tại và phiên bản mới nhất.'
            }
            @{
                Current = $Matches[1]; Latest = $Matches[2]; Command = $cli
                Arguments = @('upgrade', $Matches[2])
                Source = 'https://github.com/colbymchenry/codegraph/releases'
            }
        }
    },
    @{
        Name = 'NotebookLM MCP'
        Aliases = @('notebooklm', 'notebooklm-mcp', 'gemini-notebook-mcp')
        Check = {
            $uv = Get-Command uv -ErrorAction SilentlyContinue
            if (!$uv) { throw 'Không tìm thấy uv để xác minh phiên bản đang dùng.' }
            $bin = & $uv tool dir --bin
            if ($LASTEXITCODE -ne 0 -or !$bin) { throw 'Không tìm được thư mục tool của uv.' }
            $localMcp = Join-Path $bin 'notebooklm-mcp.exe'
            if ($localMcp -notin $active.Command) { throw 'MCP được cấu hình qua một nguồn khác. Kiểm tra tại host quản lý kết nối.' }
            $installed = & $uv tool list
            if ($LASTEXITCODE -ne 0 -or ($installed -join "`n") -notmatch '(?m)^notebooklm-mcp-cli v(\d+\.\d+\.\d+(?:[-.][\w.-]+)?)\s*$') {
                throw 'Không xác minh được bản notebooklm-mcp-cli do uv quản lý.'
            }
            $current = $Matches[1]
            $release = Invoke-RestMethod -Uri 'https://pypi.org/pypi/notebooklm-mcp-cli/json' -TimeoutSec 10
            @{
                Current = $current; Latest = $release.info.version; Command = $uv
                Arguments = @('tool', 'upgrade', "notebooklm-mcp-cli==$($release.info.version)")
                Source = 'https://pypi.org/project/notebooklm-mcp-cli/'
            }
        }
    },
    @{
        Name = 'Gridex'
        Aliases = @('gridex')
        Check = {
            $app = $active.Command | Where-Object { $_ -and [IO.Path]::GetFileName($_) -eq 'Gridex.exe' -and
                [IO.Path]::IsPathRooted($_) -and (Test-Path -LiteralPath $_ -PathType Leaf) } | Select-Object -First 1
            if (!$app) { throw 'Không xác minh được bản Gridex cài trên máy qua cấu hình MCP.' }
            $manifest = Join-Path (Split-Path -Parent $app) 'sq.version'
            $metadata = ([xml][IO.File]::ReadAllText($manifest)).package.metadata
            if ($metadata.id -ne 'Gridex' -or $metadata.channel -ne 'stable') {
                throw 'Không xác minh được kênh stable của Gridex trên Windows.'
            }
            $feed = 'https://cdn.gridex.app/windows/releases.stable.json'
            $release = (Invoke-RestMethod -Uri $feed -TimeoutSec 10).Assets |
                Where-Object { $_.PackageId -eq 'Gridex' -and $_.Type -eq 'Full' -and $_.Version -match '^\d+\.\d+\.\d+$' } |
                Sort-Object { [version]$_.Version } -Descending | Select-Object -First 1
            @{ Current = $metadata.version; Latest = $release.Version; OpenApp = $app; Source = $feed }
        }
    }
)

foreach ($addon in $checks) {
    $active = @($servers | Where-Object { $_.Name -in $addon.Aliases })
    if (!$active.Count) { continue }

    try {
        $update = & $addon.Check
        if ($update.Current -notmatch '^(\d+\.\d+\.\d+)(.*)$') { throw 'Không xác minh được phiên bản hiện tại.' }
        $currentVersion = [version]$Matches[1]
        $currentSuffix = $Matches[2]
        if ($update.Latest -notmatch '^\d+\.\d+\.\d+$') { throw 'Nguồn phát hành không trả về phiên bản ổn định hợp lệ.' }
        $latestVersion = [version]$update.Latest
        if ($latestVersion -lt $currentVersion -or ($latestVersion -eq $currentVersion -and !$currentSuffix)) {
            Write-Host "$($addon.Name) v$($update.Current) đã ở bản hiện hành."
            continue
        }

        Write-Host "$($addon.Name) có bản mới: v$($update.Current) -> v$($update.Latest). Nguồn: $($update.Source)"
        if ([Console]::IsInputRedirected) { continue }
        $question = if ($update.OpenApp) { "Mở $($addon.Name) để cập nhật trong ứng dụng? [y/N]" } else { "Cập nhật $($addon.Name)? [y/N]" }
        try { $answer = Read-Host $question } catch { continue }
        if ($answer -notmatch '^\s*(?:y|yes|có)\s*$') {
            Write-Host "Giữ bản $($addon.Name) hiện tại."
            continue
        }

        if ($update.OpenApp) {
            Start-Process -FilePath $update.OpenApp
            Write-Host 'Hoàn tất cập nhật bằng trình cập nhật trong Gridex.'
        } else {
            $arguments = $update.Arguments
            & $update.Command @arguments
            if ($LASTEXITCODE -ne 0) { throw "Lệnh cập nhật trả mã lỗi $LASTEXITCODE." }
        }
    } catch {
        Write-Warning "$($addon.Name): $($_.Exception.Message)"
    }
}
