param(
    [switch]$Force,
    [switch]$Latest     # 跟随上游 main（默认按 upstream.lock 的已知可用提交）
)

# 检出 / 更新上游接收器仓库
#   $CC\SlimeVR-Tracker-nRF-Receiver   打补丁用的工作副本
#   $CC\official_firmware              pristine 参考副本
$ErrorActionPreference = 'Stop'

$CC   = Split-Path $PSScriptRoot -Parent
$URL  = ''
$COMMIT = ''
$lock = Join-Path $CC 'upstream.lock'
if (Test-Path -LiteralPath $lock) {
    foreach ($line in Get-Content -LiteralPath $lock -Encoding UTF8) {
        $t = $line.Trim()
        if ($t -match '^UPSTREAM_URL=(.+)$') { $URL = $Matches[1].Trim() }
        if ($t -match '^UPSTREAM_COMMIT=(.+)$') { $COMMIT = $Matches[1].Trim() }
    }
}
if (-not $URL -or -not $COMMIT) { throw 'upstream.lock 不完整（需要 UPSTREAM_URL 与 UPSTREAM_COMMIT）' }
$APP = Join-Path $CC 'SlimeVR-Tracker-nRF-Receiver'
$OFF = Join-Path $CC 'official_firmware'

if ($Force -and (Test-Path $APP)) { Remove-Item $APP -Recurse -Force }
if ($Force -and (Test-Path $OFF)) { Remove-Item $OFF -Recurse -Force }

function Sync-Repo([string]$Path, [string]$Url) {
    if (Test-Path (Join-Path $Path '.git')) {
        Write-Host "[repo] 更新 $Path" -ForegroundColor Cyan
        & git -C $Path fetch origin --tags --prune | Out-Null
    } else {
        Write-Host "[repo] 克隆 $Url -> $Path" -ForegroundColor Cyan
        & git clone $Url $Path
        if ($LASTEXITCODE -ne 0) { throw "克隆失败: $Url" }
    }
    if ($Latest) {
        & git -C $Path reset --hard origin/main
        if ($LASTEXITCODE -ne 0) { throw "切换上游最新失败: $Path" }
    } else {
        & git -C $Path cat-file -e "$COMMIT^{commit}"
        if ($LASTEXITCODE -ne 0) { & git -C $Path fetch origin $COMMIT | Out-Null }
        & git -C $Path reset --hard $COMMIT
        if ($LASTEXITCODE -ne 0) { throw "无法切换到 $COMMIT" }
        & git -C $Path clean -fd | Out-Null
    }
}

Sync-Repo $APP $URL
if (-not (Test-Path (Join-Path $OFF '.git'))) {
    Sync-Repo $OFF $URL
    Write-Host '[repo] 已创建 official_firmware 参考副本' -ForegroundColor Green
} else {
    Write-Host '[repo] official_firmware 已存在（-Force 可重建）' -ForegroundColor DarkGray
}

Write-Host ''
& git -C $APP log -1 --format='当前上游版本: %h %ad %s' --date=short
exit 0
