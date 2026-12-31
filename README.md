# robloxdew Stripe Mirror — iOS (arm64e) 加速源

OwnGoal Stripe 源（`https://stripe.owngoal.dev`，suite 1900 / `iphoneos-arm64e`）的国内可加速镜像。
包内容与官方一致（同版本、同架构、同二进制），只是换了个更快、更稳的通道。

## 添加源

Sileo / Irisin / Zebra 里 **软件源 → 添加**，填：

```
https://cdn.jsdelivr.net/gh/robloxdew/stripe-apt@main/
```

备用地址（同内容，任选其一）：

```
https://robloxdew.github.io/stripe-apt/
https://fastly.jsdelivr.net/gh/robloxdew/stripe-apt@main/
https://gcore.jsdelivr.net/gh/robloxdew/stripe-apt@main/
https://testingcf.jsdelivr.net/gh/robloxdew/stripe-apt@main/
```

## 先装这一个

**「基础命令行环境（Stripe 源镜像）」**（`com.robloxdew.bootstrap`）
点一次安装，会自动把 34 个依赖全拉下来：apt 2.9.4、dpkg 1.22.6、sudo 1.9.15p5、
bash / zsh / dash、coreutils、openssh-server、curl / wget、git、vim / nano、htop、
fastfetch、uikittools、launchctl……

装完后 `apt`、`dpkg`、`ssh`、`sudo`、`git` 这一整套就都在 `/var/jb/usr/bin/` 里了。

## 其它包

- `wiki.qaq.ighostvt` 1.7.8-483 — Ghostty 内核的终端（没终端的话先装这个）
- `wiki.qaq.irisin` 5.3.2 — 包管理器本体（升级用）
- `wiki.qaq.xrash` 0.5.13 / `wiki.qaq.inspector` 0.6.12 — 崩溃日志 / 界面检查
- `wiki.qaq.uutils` 0.13.0 — Rust 版 coreutils（`ls`、`cp` 换成 uutils）
- `wiki.qaq.fish` 4.10.0 — fish shell
- `com.icli.icli` 1.2.1 — iCLI
- `wiki.qaq.fastfetch` 2.74.0 — 系统信息

## 注意

- 架构是 **iphoneos-arm64e**（RootHide 命名，二进制仍是 arm64）。和普通 Procursus（`apt.procurs.us`）的包 **不可混装**，二选一。
- `sudo` 装得上，但 rootless 环境没有 uid 0，执行时必然报 `effective uid is not 0` —— 这是正常的，你有 root 权限就直接跑命令。
- 装完第一件事：iDroid「设备 → 更改密码」，默认密码 `alpine` 必须改。
- 想回到官方源：删掉本镜像源，改回 `https://stripe.owngoal.dev`（suite `1900`）。
