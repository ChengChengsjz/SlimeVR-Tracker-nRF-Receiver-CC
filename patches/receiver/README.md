# patches/receiver

放到这里的是我们对上游 `SlimeVR-Tracker-nRF-Receiver` 的补丁，按文件名顺序应用。

命名沿用 Tracker 仓库的约定：`NNNN-简述.patch`。

编译前 `scripts/build-receiver.ps1` 会自动调用 `scripts/apply-patches.ps1`，
补丁无法应用时会直接失败，避免静默编出未打补丁的固件。

> 当前只有补丁 0001（Windows 上跳过 `compile_commands.json` 符号链接），与新补丁无关的
> 新增请按编号继续排下去（参见 [../docs/开发流程.md](../docs/开发流程.md)）。
