# robloxdew rootless 源（iphoneos-arm64）

Procursus rootless 基础环境镜像，给 iDroid 的 iOS 客体（rootless，装在 `/var/jb`）用。
与仓库根目录的 arm64e（RootHide）那套互不影响，也不可混装。

## 加源（Sileo / Irisin / Zebra → 软件源 → 添加）

主用（国内加速）：

```
https://gh-proxy.com/https://raw.githubusercontent.com/robloxdew/stripe-apt/main/rootless/
```

备用：`https://robloxdew.github.io/stripe-apt/rootless/`
`https://raw.githubusercontent.com/robloxdew/stripe-apt/main/rootless/`

## 先装这一个

- `com.robloxdew.bootstrap` — apt、dpkg、bash、dash、coreutils、curl、ca-certificates、launchctl…（约 22 MB）
- `com.robloxdew.bootstrap-full` — 再加 zsh、sudo、openssh-server、git、vim、htop、nano、make（约 45 MB）
- `com.robloxdew.filza` — Filza 文件管理器（TIGI 的 iphoneos-arm64 rootless 版，约 14 MB）+ zip/unzip/gzip/p7zip/unrar/xz-utils
- `com.robloxdew.iauth` — iAuth（iDroid Apple Auth 0.9.0 的 iOS 18 适配重打包）+ 它要的 ElleKit；装完在 iDroid 设置里开「启用插件注入」再完全重启

## 说明

- 架构字段是 `iphoneos-arm64`（rootless），设备侧 ABI 仍为 arm64e。
- 维护脚本里会 `fork()` 的（`add-shell`、`update-alternatives`、`uicache`、`launchctl`）已统一置空或加保护，版本号带 `+rb2`。
- 索引由 `.github/workflows/rootless-repo.yml` 每周自动重建，也可手动 Run workflow。
