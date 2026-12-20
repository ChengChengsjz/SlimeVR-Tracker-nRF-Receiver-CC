# SlimeVR-Tracker-nRF-Receiver-CC

非官方（CC = ChengChengsjz）的 **SlimeNRF 接收器（Dongle）固件构建仓库**。

与 Tracker 仓库一样，本仓库只放**补丁 + 脚本 + 文档**；上游应用代码和 NCS SDK
不进仓库，由 `scripts/bootstrap.ps1` 检出、由 west 管理。

## 从零开始

**前置**：Windows + PowerShell 5.1+、Git、nRF Connect for VS Code（自带 `nrfutil`），并在 nRF Connect 里安装 **nRF Connect SDK v3.1.1** 工具链。

推荐与 Tracker 仓库放同级（SDK 只留一份）：

```
<workspace>\
├─ SlimeVR-Tracker-nRF-CC\            Tracker 仓库（含 west 工作区与 SDK）
├─ SlimeVR-Tracker-nRF-Receiver-CC\   ← 本仓库
└─ SlimeVR-nRF-Tool\                  图形化刷写 / 调试工具（可选）
```

```powershell
# 1) 克隆本仓库
git clone https://github.com/ChengChengsjz/SlimeVR-Tracker-nRF-Receiver-CC.git
cd SlimeVR-Tracker-nRF-Receiver-CC

# 2) 首次准备（幂等）
powershell -ExecutionPolicy Bypass -File scripts\bootstrap.ps1

# 3) 编译（默认 promicro_uf2）-> build\receiver.uf2
powershell -ExecutionPolicy Bypass -File scripts\build-receiver.ps1
```

- 若同级 `SlimeVR-Tracker-nRF-CC\.west` 存在，bootstrap 直接复用那份 SDK；
- 否则在本仓库根目录自建 west 工作区（首次下载 SDK 较慢）；
- 也可给编译脚本传 `-Workspace <west 工作区根>` 指定 SDK 工作区。
- 需要下载依赖的代理时先设 `$env:HTTPS_PROXY` / `$env:HTTP_PROXY`（脚本不会改代理设置）。
- 找不到工具链 / `nrfutil` 时用 `-ToolchainPath` / `-NrfUtil` 参数或环境变量
  `SLIMEVR_TOOLCHAIN` / `SLIMEVR_NRFUTIL` / `SLIMEVR_NCS_VERSION`。

刷写：用 [SlimeVR-nRF-Tool](https://github.com/ChengChengsjz/SlimeVR-nRF-Tool)（GUI/CLI），或手动刷 UF2。

## 仓库结构

| 路径 | 来源 | 说明 |
|---|---|---|
| `scripts/` | **入库** | `bootstrap` / `apply-patches` / `build-receiver` / `update-official` / `make-patch` |
| `patches/receiver/` | **入库** | 补丁，编号即应用顺序；编译前自动 apply |
| `docs/` | **入库** | 文档 |
| `upstream.lock` | **入库** | 补丁对应的上游提交（URL + commit） |
| `SlimeVR-Tracker-nRF-Receiver/` | bootstrap 克隆 | 上游应用仓库（源码在这里） |
| `official_firmware/` | bootstrap 克隆 | 上游原始副本（只读对照） |
| `.west/`、`nrf/`、`zephyr/`、`modules/` 等 | west | NCS SDK 依赖（本仓库自建工作区时存在） |
| `build/` | 编译生成 | 产物 `receiver.uf2` / `receiver.hex` / 构建缓存 |

## 常用命令

| 命令 | 作用 |
|---|---|
| `scripts\bootstrap.ps1` | 首次准备 / 修复环境（幂等） |
| `scripts\build-receiver.ps1` | 编译 → `build\receiver.uf2` |
| `scripts\build-receiver.ps1 -Pristine` | 全量重编 |
| `scripts\build-receiver.ps1 -Board <板型>` | 换板型（见下表） |
| `scripts\build-receiver.ps1 -Workspace <ws>` | 指定 SDK 的 west 工作区根目录 |
| `scripts\update-official.ps1` | 按 `upstream.lock` 检出上游 |
| `scripts\update-official.ps1 -Latest` | 跟随上游 main |
| `scripts\make-patch.ps1 -Name <名> -Files <文件...>` | 把应用仓库改动导出为下一个编号的补丁 |

## 怎么改代码

1. 改 `SlimeVR-Tracker-nRF-Receiver\src\...`
2. `scripts\build-receiver.ps1` 验证
3. 生成 / 更新补丁：`scripts\make-patch.ps1 -Name <名字> -Files src/xxx.c`
4. 提交 `patches\receiver\` 的变化

补丁的编号 = 应用顺序；补丁是针对 `upstream.lock` 提交的 `git diff`。
完整规则见 [docs/开发流程.md](docs/开发流程.md)。

## 支持的板型

编译脚本的 `-Board` 参数对应上游 `boards/` 下的目标：

| `-Board` | 硬件 |
|---|---|
| `promicro_uf2` | ProMicro nRF52840（默认，和 Tracker 同款板子当接收器用） |
| `holyiot_21017/nrf52840` | Holyiot 21017 dongle |
| `etee_dongle_uf2` | ETEE dongle |
| `kounolab_dongle_uf2` | Kounolab dongle |
| `butterfly_dg1_uf2` / `_p1` / `_p2` / `_p5` | SlimeVR Butterfly 系列 |
| `butterfly_p3` | Butterfly P3 |

## 与 Tracker 仓库的关系

- **SDK 复用**：默认使用同级 `..\SlimeVR-Tracker-nRF-CC` 的 west 工作区
  （`zephyr/`、`nrf/`、`modules/`），只把接收器应用作为 `-s` 源码目录传进去。
- 若同级没有 Tracker 仓库，`scripts\bootstrap.ps1` 会在本仓库根目录自建 west 工作区；
  也可以把 `-Workspace` 指向任意已有的 west 工作区。
- 图形化刷写 / 调试工具在独立仓库
  [SlimeVR-nRF-Tool](https://github.com/ChengChengsjz/SlimeVR-nRF-Tool)。

## 接收器控制台命令

连上 `SlimeVRTool.exe` 后可直接使用：

| 命令 | 作用 |
|---|---|
| `info` | 固件版本、设备地址、已存 tracker 数 |
| `list` | 列出已配对的 tracker 地址 |
| `add <12位小写十六进制>` | 手动把 tracker 写进配对表 |
| `clear` | 清空配对表 |
| `uptime` | 运行时长 |
| `reboot` | 重启 |
| `dfu` | 进入 UF2 引导 |

> 注意：上游 `help` 文本里还写着 `pair` / `exit`，但当前版本代码里**没有这两个命令**，
> 实际配对靠 `add`（手动）或 dongle 自动接受配对请求。

## 许可证

上游代码为 MIT / Apache-2.0 双许可，见 `LICENSE-MIT` 与 `LICENSE-APACHE`。

## 上游与相关仓库

- **上游（本仓库是其 fork）**：[SlimeVR/SlimeVR-Tracker-nRF-Receiver](https://github.com/SlimeVR/SlimeVR-Tracker-nRF-Receiver)
- **本仓库**：[ChengChengsjz/SlimeVR-Tracker-nRF-Receiver-CC](https://github.com/ChengChengsjz/SlimeVR-Tracker-nRF-Receiver-CC)
- **Tracker 固件**：[ChengChengsjz/SlimeVR-Tracker-nRF-CC](https://github.com/ChengChengsjz/SlimeVR-Tracker-nRF-CC)（fork 自官方 Tracker）
- **刷写 / 调试工具**：[ChengChengsjz/SlimeVR-nRF-Tool](https://github.com/ChengChengsjz/SlimeVR-nRF-Tool)

> 本仓库是上游的 fork，但内容是**包装层**（补丁 + 脚本 + 文档）；上游应用代码不入库，
> 由 `scripts/bootstrap.ps1` 按 `upstream.lock` 检出。
> `main` 是我们自己的提交；`upstream-snapshot` 分支保留上游快照，便于对照。
