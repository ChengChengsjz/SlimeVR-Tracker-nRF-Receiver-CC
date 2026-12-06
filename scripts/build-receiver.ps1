param(
    [string]$Board = 'promicro_uf2',
    [switch]$Pristine,
    [string]$Workspace = '',
    [string]$AppDir = '',
    [string]$OutDir = ''
)

# 编译 SlimeVR Receiver（上游代码 + patches\receiver 补丁）
# SDK 复用：默认借用同级 SlimeVR-Tracker-nRF-CC 的 west 工作区，不重复克隆 NCS。
$ErrorActionPreference = 'Stop'

$CC        = Split-Path $PSScriptRoot -Parent
$APP       = if ($AppDir) { $AppDir } else { Join-Path $CC 'SlimeVR-Tracker-nRF-Receiver' }
$PATCH_DIR = Join-Path $CC 'patches\receiver'
$OUT_DIR   = if ($OutDir) { $OutDir } else { Join-Path $CC 'build' }
$WORK_DIR  = Join-Path $OUT_DIR '.work'
$TOOLCHAIN = 'C:\ncs\toolchains\c1a76fddb2'
$WS        = if ($Workspace) { $Workspace } else { Join-Path (Split-Path $CC -Parent) 'SlimeVR-Tracker-nRF-CC' }

$NRFUTIL = 'C:\Users\ChengCheng\AppData\Local\Programs\nrfconnect\resources\app.asar.unpacked\resources\nrfutil-sandboxes\8.1.1\93-series\0.1.2\bin\nrfutil.exe'
if (-not (Test-Path $NRFUTIL)) {
    $hit = Get-ChildItem "$env:LOCALAPPDATA\Programs\nrfconnect" -Recurse -Filter nrfutil.exe -ErrorAction SilentlyContinue |
           Select-Object -First 1
    if (-not $hit) { throw '找不到 nrfutil.exe，请检查 nRF Connect for VS Code 安装' }
    $NRFUTIL = $hit.FullName
}

if (-not (Test-Path $APP)) { throw "找不到接收器应用仓库: $APP`n先运行 scripts\update-official.ps1" }
if (-not (Test-Path (Join-Path $WS '.west'))) { throw "找不到 west 工作区: $WS`n用 -Workspace 指定 SDK 工作区根目录" }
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

& $NRFUTIL toolchain-manager launch --toolchain-path $TOOLCHAIN --chdir $WS -- west @westArgs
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
