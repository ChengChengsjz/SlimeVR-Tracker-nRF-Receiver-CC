# patches/receiver

放到这里的是我们对上游 `SlimeVR-Tracker-nRF-Receiver` 的补丁，按文件名顺序应用。

命名沿用 Tracker 仓库的约定：`NNNN-简述.patch`。

编译前 `scripts/build-receiver.ps1` 会自动调用 `scripts/apply-patches.ps1`，
补丁无法应用时会直接失败，避免静默编出未打补丁的固件。

> 当前补丁目录为空：上游 0.1.0 在我们的 dongle 上工作正常。
> 如果以后遇到接收器状态机卡在信道扫描（日志里每秒刷 `Initialized ESB`），
> 补丁应该改在这里。
