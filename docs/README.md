# docs

接收器仓库的文档。

| 文档 | 讲什么 |
|---|---|
| [../README.md](../README.md) | 快速开始、仓库结构、板型、控制台命令 |
| [开发流程.md](开发流程.md) | 改代码 → 生成补丁 → 编译 |

- 接收器控制台命令、配对机制说明见仓库根 `README.md`
- ESB 状态机与信道扫描（`CHANNEL_OCCUPANCY_CHECK` / `CHANNEL_ENERGY_SCAN`）
  的行为可以在上游 `src/connection/esb.c` 里查看
