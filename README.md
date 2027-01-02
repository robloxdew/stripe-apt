# robloxdew Stripe Mirror

OwnGoal Stripe（`iphoneos-arm64e`）基础包 + 常用工具的加速镜像，供 iDroid 客体环境添加为越狱源。

## 源地址（主用）

```
https://gh-proxy.com/https://raw.githubusercontent.com/robloxdew/stripe-apt/main/
```

备用：

```
https://robloxdew.github.io/stripe-apt/
```

> 不要用 github.io 当主源：GitHub Pages 有限流，高频下载会返回 503 文本，Sileo 就会报「无法解码原始数据」。

添加时若提示「未签名 / 不信任的源」，选择仍然添加即可。

## 先装这一个

**基础命令行环境**（`com.robloxdew.bootstrap`）：apt 2.9.4、dpkg 1.22.6、sudo 1.9.15p5、bash / zsh / dash、coreutils、openssh-server、curl / wget、git、vim / nano、htop、fastfetch、uikittools、launchctl，一次装齐 34 个依赖。

## 其它包

- `wiki.qaq.ighostvt` 终端（Ghostty 内核）
- `wiki.qaq.irisin` 包管理器本体
- `wiki.qaq.xrash` / `wiki.qaq.inspector` 崩溃日志 / 界面检查
- `wiki.qaq.uutils` / `wiki.qaq.fish` / `com.icli.icli` / `wiki.qaq.fastfetch`

## 注意

- 架构 `iphoneos-arm64e`（RootHide 命名，二进制是 arm64），与普通 Procursus 包不可混装。
- rootless 环境没有 uid 0，`sudo` 能装但执行会报 `effective uid is not 0`，正常。
- 装完立刻改默认密码 `alpine`（iDroid：设备 → 更改密码）。
- 索引由 `.github/workflows/build-apt.yml` + `build.sh` 自动重建。

---

## rootless 源（iphoneos-arm64）

同一仓库里另有一份 **rootless** 源，给 iDroid 的 iOS 客体（`/var/jb`，架构名 `iphoneos-arm64`）用，与上面 arm64e 那套互不影响、不可混装。

加源（Sileo / Irisin / Zebra → 软件源 → 添加）：

```
https://gh-proxy.com/https://raw.githubusercontent.com/robloxdew/stripe-apt/main/rootless/
```

备用：`https://robloxdew.github.io/stripe-apt/rootless/`

先装这一个：

- `com.robloxdew.bootstrap` — apt 2.9.4、dpkg 1.22.6、bash/dash、coreutils、curl、wget、ca-certificates、launchctl…（约 22 MB）
- `com.robloxdew.bootstrap-full` — 再加 zsh、sudo、openssh-server、git、vim、nano、htop、make、zip/unzip（约 45 MB）
- `com.robloxdew.filza` — Filza 文件管理器（TIGI Software 的 `iphoneos-arm64` rootless 版，装在 `/var/jb`，需正版授权激活）+ 它要调的 zip/unzip/gzip/p7zip/unrar/xz-utils

索引由 `.github/workflows/rootless-repo.yml` 每周一自动重建（也可手动 Run workflow），包来自 `apt.procurs.us` 的 `binary-iphoneos-arm64`。
会 `fork()` 的维护脚本（`add-shell`、`update-alternatives`、`uicache`、`launchctl`）已统一置空或加保护，版本号带 `+rb2`。
