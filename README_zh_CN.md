<div align="center">

<img src="assets/images/icon.png" alt="Panorama Secure Access" width="88">

# Panorama Secure Access

基于 ClashMeta 的多平台代理客户端，上观紫微、北斗为引，下承山河、阴阳相应。
代码开源，软件将转为邀请制。

[English](README.md) · **简体中文**

[![Release](https://img.shields.io/github/v/release/WENSHAO521/panorama-secure-access?style=flat-square&label=release)](https://github.com/WENSHAO521/panorama-secure-access/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/WENSHAO521/panorama-secure-access/total?style=flat-square&logo=github)](https://github.com/WENSHAO521/panorama-secure-access/releases)
[![License](https://img.shields.io/github/license/WENSHAO521/panorama-secure-access?style=flat-square)](LICENSE)

[官网](https://wenshao521.github.io/panorama-secure-access/zh/) · [下载](#下载) · [邀请制](#代码开源软件转为邀请制) · [更新日志](CHANGELOG.md) · [从源码构建](#从源码构建)

</div>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="snapshots/preview-dark.png">
    <img alt="Panorama Secure Access 星官箋仪表盘在笔记本与手机上的界面" src="snapshots/preview.png" width="92%">
  </picture>
</p>

## 功能

- **一个应用覆盖 Android、Windows、macOS 和 Linux**，桌面端同时提供 x64 与 ARM64 版本。
- **Concord 内核**（Rust，来自上游 FlClash）：规则分流、代理组、延迟测试、系统代理与 TUN 模式。
- **配置管理**：通过订阅链接或文件导入配置，内置编辑器，支持覆写脚本以及自定义规则、代理和代理组。
- **实时查看**连接、请求、DNS 查询和日志。
- **星官箋星图界面**：北斗七星按真实星位排列，连接时逐颗点亮、停止时归于静；启动按钮坐落在六壬式盘上，每一页底下都有水墨山河。白天是宣纸，夜里是玄青星空，另有道家配色预设。
- **Apple 式交互**：连续曲率圆角，弹出面板可在几档高度间吸附，布局随屏幕从手机到桌面自适应。
- **备份与恢复**：通过 WebDAV 或本地文件。
- **平台细节**：Android 上有快捷设置磁贴、分应用代理和 Android TV 支持；桌面端有托盘菜单和全局快捷键。
- **开源无广告**，以 GPL-3.0 协议发布。

## 代码开源，软件转为邀请制

Panorama Secure Access 的代码以 GPL-3.0 协议开源，并会一直保持开源：任何人都可以阅读、审计和自行构建。
软件本身将转为邀请制：后续版本会在首次启动时要求输入邀请码。在此之前发布的版本照常可用，目前还不需要邀请码。

## 下载

从 [GitHub Releases](https://github.com/WENSHAO521/panorama-secure-access/releases/latest) 获取最新版本。


| 平台 | 安装包 | 说明 |
| --- | --- | --- |
| Android | `arm64-v8a`、`armeabi-v7a`、`x86_64` 三种 APK | 绝大多数手机选 `arm64-v8a`。 |
| Windows 10 及以上 | 安装版（`.exe`）或便携版（`.zip`），分 x64 与 ARM64 | 骁龙等 ARM 架构笔记本选 ARM64。 |
| macOS 13 及以上 | Apple Silicon 与 Intel 两种 DMG |  |
| Linux | `.deb`、`.rpm` 和 AppImage，分 x64 与 ARM64 | 托盘依赖见下方说明。 |

<p>
  <a href="https://github.com/WENSHAO521/panorama-secure-access/releases/latest"><img alt="Get it on GitHub" src="snapshots/get-it-on-github.svg" height="56"></a>
</p>

**Linux 托盘图标**

`.deb` 安装包会自动安装所需依赖。使用 AppImage 或 `.rpm` 时，需要先安装 AyatanaAppIndicator 库，托盘图标才能显示：

```bash
sudo apt-get install libayatana-appindicator3-1   # Debian 与 Ubuntu
sudo dnf install libayatana-appindicator-gtk3     # Fedora
```

**Linux TUN 授权**

`.deb` 或 `.rpm` 安装后首次启动时，应用会请求一次管理员授权（polkit），安装并启用 `panorama-secure-access-helper` 系统服务。之后启动应用、
开启 TUN 和重启电脑都不会再要求密码，升级时安装包会自动更新该服务；应用界面始终以普通用户身份运行。卸载软件包会一并移除服务。
AppImage 无法使用 TUN。

在 Fedora Silverblue、Kinoite 等 rpm-ostree 系统上，请用 `rpm-ostree install ./<文件>.rpm` 安装，并在重启后使用；
应用内更新会给出对应的 `rpm-ostree` 命令，新版本同样在重启后生效。

**无人值守的桌面环境**

Panorama Secure Access 要在免责声明被接受后才会启动核心。在容器等无人点击的环境里，可在应用的环境变量中设置
`FLCLASH_ACCEPT_DISCLAIMER=1`，首次启动时即视为接受。

## 使用

**通过链接导入配置。** 打开下面格式的链接，即可把订阅导入 Panorama Secure Access。`clashmeta://` 和 `flclash://` 开头的链接同样可用。

```text
clash://install-config?url=<经过 URL 编码的订阅链接>
```

**Android 自动化。** Tasker、MacroDroid 等应用可以用下面的 Action 启动 Activity，从而启动、停止或切换代理：

```text
com.panoramasg.secureaccess.action.START
com.panoramasg.secureaccess.action.STOP
com.panoramasg.secureaccess.action.TOGGLE
```

在电脑上也可以通过 adb 触发：

```bash
adb shell am start -a com.panoramasg.secureaccess.action.TOGGLE
```

## 从源码构建

需要 [Flutter](https://docs.flutter.dev/get-started/install) 3.50（正式版构建使用 3.50.1）、[Go](https://go.dev/dl/) 1.27，
以及通过 rustup 安装的 [Rust](https://rustup.rs/)。桌面端需要在对应系统上构建，Android 在任意系统上都能构建。

```bash
git clone --recursive https://github.com/WENSHAO521/panorama-secure-access.git
cd panorama-secure-access
flutter pub get
dart setup.dart android   # 或 windows、macos、linux
```

安装包输出到 `dist/`。Go 内核和 Rust 库会在 Flutter 构建过程中一并编译。

| 平台 | 额外依赖 |
| --- | --- |
| Android | 带 NDK 的 Android SDK。加上 `--arch arm64` 可以只构建单个 ABI。 |
| Windows | 编译内核用的 GCC（MinGW-w64），以及打包安装程序用的 [Inno Setup](https://jrsoftware.org/isinfo.php) 6。 |
| macOS | Xcode 与 Node.js。脚本会通过 npm 安装 `appdmg`。 |
| Linux | Debian 或 Ubuntu。脚本会用 apt 安装构建所需的软件包，并下载 `appimagetool`。 |

其余选项可以运行 `dart setup.dart --help` 查看，例如用 `--targets` 只构建部分安装包格式。

## 支持

给仓库点一个 Star 是支持项目最简单的方式。Bug 与功能建议请提交到 [GitHub Issues](https://github.com/WENSHAO521/panorama-secure-access/issues)。

<a href="https://star-history.com/#WENSHAO521/panorama-secure-access&Date">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=WENSHAO521/panorama-secure-access&type=Date&theme=dark">
    <img alt="Star history" src="https://api.star-history.com/svg?repos=WENSHAO521/panorama-secure-access&type=Date" width="640">
  </picture>
</a>

## 许可证

Panorama Secure Access 以 [GPL-3.0 协议](LICENSE)发布。

基于 [FlClash](https://github.com/chen08209/FlClash)（chen08209，GPL-3.0）。

### 内置字体

| 字体 | 用途 | 许可证 |
| --- | --- | --- |
| [Noto Sans SC / TC / JP / KR](https://github.com/notofonts/noto-cjk) | 界面正文，按语言选用（简体、繁体中文、日文、韩文，也覆盖拉丁、希腊、西里尔字母） | [SIL 开源字体许可证 1.1](assets/fonts/Noto-OFL.txt) |
| [Noto Serif SC / TC / JP / KR](https://github.com/notofonts/noto-cjk) | 星图标题，按语言选用 | [SIL 开源字体许可证 1.1](assets/fonts/Noto-OFL.txt) |
| [JetBrains Mono](https://github.com/JetBrains/JetBrainsMono) | 代码与日志 | SIL 开源字体许可证 1.1 |
| [Twemoji Mozilla](https://github.com/mozilla/twemoji-colr) | 表情与旗帜 | 图形 CC BY 4.0（Twitter），字体 Apache 2.0 |

Noto 字体为 `tool/subset_fonts.py` 生成的常用字子集。
