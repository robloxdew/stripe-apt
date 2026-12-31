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
