# SlimeVR-Tracker-nRF-Receiver-CC

非官方（CC = ChengChengsjz）的 **SlimeNRF 接收器（Dongle）固件构建仓库**。

结构与同级的 [`SlimeVR-Tracker-nRF-CC`](../SlimeVR-Tracker-nRF-CC) 保持一致：

- 本仓库根目录**就是 west 工作区根**
- `SlimeVR-Tracker-nRF-Receiver/` 是上游应用仓库（不纳入版本管理，由脚本检出）
- `patches/receiver/` 放我们对上游的补丁
- `scripts/` 放补丁应用、编译、刷写脚本
- 图形化刷写/调试工具统一用 Tracker 仓库的那一份：
  `..\..\SlimeVR-nRF-Tool\SlimeVRTool.exe`（本仓库不再自带工具与打包脚本）

## 快速开始

```powershell
# 1) 检出/更新上游应用仓库
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\update-official.ps1

# 2) 编译（默认 promicro_uf2，可 -Board 换板）
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\build-receiver.ps1

# 3) 刷写
..\..\SlimeVR-nRF-Tool\SlimeVRTool.exe
```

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

- **SDK 复用**：本仓库不重复克隆 NCS。编译脚本默认借用
  `..\SlimeVR-Tracker-nRF-CC` 的 west 工作区（`zephyr/`、`nrf/`、`modules/`），
  只把接收器应用作为 `-s` 源码目录传进去。
- 如果你的 SDK 在别处，给脚本传 `-Workspace <west 工作区根>` 即可。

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

`main` 是我们自己的提交；`upstream-snapshot` 分支保留上游快照，便于对照。
