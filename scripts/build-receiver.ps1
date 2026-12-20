param(
    [string]$Board = 'promicro_uf2',
    [switch]$Pristine,
    [string]$Workspace = '',
    [string]$AppDir = '',
    [string]$OutDir = '',
    [string]$ToolchainPath = '',
    [string]$NrfUtil = '',
    [string]$NcsVersion = ''
)

# 编译 SlimeVR Receiver（上游代码 + patches\receiver 补丁）
# SDK 复用：默认使用同级 SlimeVR-Tracker-nRF-CC 的 west 工作区；若不存在则用本仓库根目录的 .west。
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '_common.ps1')

$CC        = Split-Path $PSScriptRoot -Parent
$APP       = if ($AppDir) { $AppDir } else { Join-Path $CC 'SlimeVR-Tracker-nRF-Receiver' }
$PATCH_DIR = Join-Path $CC 'patches\receiver'
$OUT_DIR   = if ($OutDir) { $OutDir } else { Join-Path $CC 'build' }
$WORK_DIR  = Join-Path $OUT_DIR '.work'
$sibling   = Join-Path (Split-Path $CC -Parent) 'SlimeVR-Tracker-nRF-CC'

if ($Workspace) {
    $WS = $Workspace
} elseif (Test-Path (Join-Path $sibling '.west')) {
    $WS = $sibling
} elseif (Test-Path (Join-Path $CC '.west')) {
    $WS = $CC
} else {
    throw "找不到 west 工作区。先运行 scripts\bootstrap.ps1（或 -Workspace 指向已有 west 工作区根目录）"
}

if (-not (Test-Path $APP)) { throw "找不到接收器应用仓库: $APP`n先运行 scripts\bootstrap.ps1" }
if (-not (Test-Path (Join-Path $WS '.west'))) { throw "找不到 west 工作区: $WS`n用 -Workspace 指定 SDK 工作区根目录" }

$NRFUTIL = Find-NrfUtil -Explicit $NrfUtil
$LAUNCH  = Get-ToolchainLaunchArgs -ToolchainPath $ToolchainPath -NcsVersion $NcsVersion

New-Item -ItemType Directory -Force -Path $OUT_DIR, $WORK_DIR | Out-Null

& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'apply-patches.ps1') `
    -RepoDir $APP -PatchDir $PATCH_DIR
if ($LASTEXITCODE -ne 0) { throw '补丁应用失败，构建中止' }

$westArgs = @('build', '-s', $APP, '--board', $Board, '--build-dir', $WORK_DIR)
if ($Pristine) { $westArgs += '--pristine=always' }
$westArgs += '--'
$westArgs += "-DBOARD_ROOT=$APP"
$westArgs += '-DCMAKE_EXPORT_COMPILE_COMMANDS=OFF'

Write-Host "[build] source    = $APP"     -ForegroundColor Cyan
Write-Host "[build] workspace = $WS"      -ForegroundColor DarkGray
Write-Host "[build] work dir  = $WORK_DIR" -ForegroundColor DarkGray
Write-Host "[build] artifacts = $OUT_DIR"  -ForegroundColor Cyan
Write-Host "[build] board     = $Board"    -ForegroundColor Cyan

& $NRFUTIL toolchain-manager launch @LAUNCH --chdir $WS -- west @westArgs
if ($LASTEXITCODE -ne 0) { throw "build failed: $LASTEXITCODE" }

$uf2 = Join-Path $WORK_DIR 'zephyr\zephyr.uf2'
if (-not (Test-Path $uf2)) {
    # west 可能把构建树放在 <work>\<app 名>\zephyr\zephyr.uf2
    $cand = Get-ChildItem $WORK_DIR -Recurse -Filter zephyr.uf2 -ErrorAction SilentlyContinue |
            Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($cand) { $uf2 = $cand.FullName }
}
if (-not (Test-Path $uf2)) { throw "没有找到构建产物（zephyr.uf2）" }

$stamp = (Get-Item $uf2).LastWriteTime.ToString('yyyyMMdd-HHmm')
$named = Join-Path $OUT_DIR ("SlimeNRF-Receiver_{0}_{1}.uf2" -f ($Board -replace '[/\\]','-'), $stamp)
Copy-Item -LiteralPath $uf2 -Destination $named -Force
Copy-Item -LiteralPath $uf2 -Destination (Join-Path $OUT_DIR 'receiver.uf2') -Force
$hex = Join-Path (Split-Path $uf2 -Parent) 'zephyr.hex'
if (Test-Path $hex) { Copy-Item -LiteralPath $hex -Destination (Join-Path $OUT_DIR 'receiver.hex') -Force }

$rev = (& git -C $APP log -1 --format='%h %ad %s' --date=short 2>$null)
@(
    "board : $Board",
    "built : $stamp",
    "source: $rev",
    "uf2   : receiver.uf2 ($([math]::Round((Get-Item $uf2).Length/1KB)) KB)"
) -join "`r`n" | Set-Content -LiteralPath (Join-Path $OUT_DIR 'build-info.txt') -Encoding UTF8

Write-Host ''
Write-Host '[build] 完成：' -ForegroundColor Green
Get-ChildItem $OUT_DIR -File | Where-Object { $_.Extension -in '.uf2', '.hex' } |
    Select-Object Name, @{n='KB';e={[math]::Round($_.Length/1KB)}}, LastWriteTime | Format-Table -AutoSize
exit 0
