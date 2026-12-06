param(
    [switch]$Force
)

# 检出 / 更新上游接收器仓库
#   $CC\SlimeVR-Tracker-nRF-Receiver   打补丁用的工作副本
#   $CC\official_firmware              pristine 参考副本
$ErrorActionPreference = 'Stop'

$CC   = Split-Path $PSScriptRoot -Parent
$URL  = 'https://github.com/SlimeVR/SlimeVR-Tracker-nRF-Receiver.git'
$APP  = Join-Path $CC 'SlimeVR-Tracker-nRF-Receiver'
$OFF  = Join-Path $CC 'official_firmware'

function Ensure-Repo([string]$Path, [string]$Url) {
    if (Test-Path (Join-Path $Path '.git')) {
        Write-Host "[repo] 更新 $Path" -ForegroundColor Cyan
        & git -C $Path fetch --all --tags --prune | Out-Null
        & git -C $Path pull --ff-only
        if ($LASTEXITCODE -ne 0) { Write-Host '[repo] pull 失败（可能有本地改动），跳过' -ForegroundColor Yellow }
    } else {
        Write-Host "[repo] 克隆 $Url -> $Path" -ForegroundColor Cyan
        & git clone $Url $Path
        if ($LASTEXITCODE -ne 0) { throw "克隆失败: $Url" }
    }
}

if ($Force -and (Test-Path $APP)) { Remove-Item $APP -Recurse -Force }
if ($Force -and (Test-Path $OFF)) { Remove-Item $OFF -Recurse -Force }

Ensure-Repo $APP $URL
if (-not (Test-Path $OFF)) {
    Copy-Item $APP $OFF -Recurse -Force
    Write-Host '[repo] 已创建 official_firmware 参考副本' -ForegroundColor Green
} else {
    Write-Host '[repo] official_firmware 已存在，保持不变（-Force 可重建）' -ForegroundColor DarkGray
}

Write-Host ''
& git -C $APP log -1 --format='当前上游版本: %h %ad %s' --date=short
exit 0
