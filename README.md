<div align="center">

<img src="assets/images/icon.png" alt="Panorama Secure Access" width="88">

# Panorama Secure Access

A multi-platform proxy client based on ClashMeta, drawn as a star chart over mountains and rivers.
The code is open source; the app will move to invitation-only access.

**English** · [简体中文](README_zh_CN.md)

[![Release](https://img.shields.io/github/v/release/WENSHAO521/panorama-secure-access?style=flat-square&label=release)](https://github.com/WENSHAO521/panorama-secure-access/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/WENSHAO521/panorama-secure-access/total?style=flat-square&logo=github)](https://github.com/WENSHAO521/panorama-secure-access/releases)
[![License](https://img.shields.io/github/license/WENSHAO521/panorama-secure-access?style=flat-square)](LICENSE)

[Website](https://wenshao521.github.io/panorama-secure-access) · [Download](#download) · [Invitations](#open-source-invitation-only-access) · [Changelog](CHANGELOG.md) · [Build from source](#build-from-source)

</div>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="snapshots/preview-dark.png">
    <img alt="The Panorama Secure Access star-chart dashboard on a laptop and a phone" src="snapshots/preview.png" width="92%">
  </picture>
</p>

## Features

- **One app for Android, Windows, macOS and Linux**, with x64 and ARM64 builds on the desktop.
- **Concord core** (Rust, from upstream FlClash) with rule routing, proxy groups, latency tests, system proxy and TUN mode.
- **Profiles** from a subscription link or a file, with a built-in editor, override scripts, and custom rules,
  proxies and proxy groups.
- **Live views** of connections, requests, DNS queries and logs.
- **星官箋, a star-chart interface**: the Northern Dipper in its true positions lights up star by star while you
  connect and rests when you stop, the start button sits on an ancient star plate, and ink-wash mountains and rivers
  run under every page. Rice paper by day, a 玄青 night sky by night, with Taoist color presets.
- **Apple-style interaction**: continuous corners, sheets that snap between heights, and layouts that adapt from
  phones to desktops.
- **Backup and restore** through WebDAV or a local file.
- **Platform touches**: a Quick Settings tile, per-app proxy and Android TV support on Android; a tray menu and
  global hotkeys on the desktop.
- **Open source and ad-free**, licensed under GPL-3.0.

## Open source, invitation-only access

The code of Panorama Secure Access is and stays open source under GPL-3.0: anyone can read it, audit it and build it.
The app itself will move to an invitation system: a coming release asks for an invitation code on first start.
Builds published before then keep working as they are, and no code is needed today.

## Download

Get the latest build from [GitHub Releases](https://github.com/WENSHAO521/panorama-secure-access/releases/latest).

| Platform | Packages | Notes |
| --- | --- | --- |
| Android | APK for `arm64-v8a`, `armeabi-v7a` and `x86_64` | Most phones use `arm64-v8a`. |
| Windows 10 and later | Installer (`.exe`) or portable `.zip`, for x64 and ARM64 | Pick ARM64 on Snapdragon and other ARM laptops. |
| macOS 13 and later | DMG for Apple Silicon and Intel | |
| Linux | `.deb`, `.rpm` and AppImage, for x64 and ARM64 | See the tray note below. |

<p>
  <a href="https://github.com/WENSHAO521/panorama-secure-access/releases/latest"><img alt="Get it on GitHub" src="snapshots/get-it-on-github.svg" height="56"></a>
</p>

**Linux tray icon**

The `.deb` package installs its own dependencies. With the AppImage or the `.rpm`, install the AyatanaAppIndicator
library so the tray icon can show:

```bash
sudo apt-get install libayatana-appindicator3-1   # Debian and Ubuntu
sudo dnf install libayatana-appindicator-gtk3     # Fedora
```

**Linux TUN authorization**

On the first start after installing the `.deb` or `.rpm`, the app asks once for administrator authorization (polkit) to
install and enable the `panorama-secure-access-helper` system service. After that, starting the app, turning on TUN and restarting the
computer no longer ask for a password, and package upgrades update the service themselves; the app window always runs
as your normal user. Removing the package removes the service. The AppImage cannot use TUN.

On Fedora Silverblue, Kinoite and other rpm-ostree systems, install with `rpm-ostree install ./<file>.rpm` and use it
after restarting; the in-app updater shows the matching `rpm-ostree` command, and the new version also starts after a
restart.

**Unattended desktop**

Panorama Secure Access starts the core only after the disclaimer is accepted. Where nobody can click it, such as a container, set
`FLCLASH_ACCEPT_DISCLAIMER=1` in the app's environment to accept it on first launch.

## Usage

**Import a profile from a link.** Opening a link in this form imports the subscription into Panorama Secure Access. The `clashmeta://`
and `flclash://` schemes work the same way.

```text
clash://install-config?url=<URL-encoded subscription link>
```

**Automate on Android.** Tasker, MacroDroid and similar apps can start, stop or toggle the proxy by starting an
activity with one of these actions:

```text
com.panoramasg.secureaccess.action.START
com.panoramasg.secureaccess.action.STOP
com.panoramasg.secureaccess.action.TOGGLE
```

From a computer, the same works over adb:

```bash
adb shell am start -a com.panoramasg.secureaccess.action.TOGGLE
```

## Build from source

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.50 (release builds use 3.50.1),
[Go](https://go.dev/dl/) 1.27 and [Rust](https://rustup.rs/) installed through rustup. Each platform builds on its own
host, except Android, which builds anywhere.

```bash
git clone --recursive https://github.com/WENSHAO521/panorama-secure-access.git
cd panorama-secure-access
flutter pub get
dart setup.dart android   # or windows, macos, linux
```

Packages land in `dist/`. The Go core and the Rust libraries are compiled as part of the Flutter build.

| Platform | Also needed |
| --- | --- |
| Android | Android SDK with the NDK. Add `--arch arm64` to build a single ABI. |
| Windows | GCC (MinGW-w64) for the core and [Inno Setup](https://jrsoftware.org/isinfo.php) 6 for the installer. |
| macOS | Xcode and Node.js. The script installs `appdmg` through npm. |
| Linux | Debian or Ubuntu. The script installs the build packages with apt and downloads `appimagetool`. |

Run `dart setup.dart --help` for the remaining options, such as `--targets` to build only some package formats.

## Support

Starring the repository is the easiest way to support the project. Bugs and feature requests go to
[GitHub Issues](https://github.com/WENSHAO521/panorama-secure-access/issues).

<a href="https://star-history.com/#WENSHAO521/panorama-secure-access&Date">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=WENSHAO521/panorama-secure-access&type=Date&theme=dark">
    <img alt="Star history" src="https://api.star-history.com/svg?repos=WENSHAO521/panorama-secure-access&type=Date" width="640">
  </picture>
</a>

## License

Panorama Secure Access is released under the [GPL-3.0 license](LICENSE).

Based on [FlClash](https://github.com/chen08209/FlClash) by chen08209 (GPL-3.0).

### Bundled fonts

| Font | Use | License |
| --- | --- | --- |
| [Noto Sans SC / TC / JP / KR](https://github.com/notofonts/noto-cjk) | App text, by language (Simplified and Traditional Chinese, Japanese, Korean; Latin, Greek and Cyrillic too) | [SIL Open Font License 1.1](assets/fonts/Noto-OFL.txt) |
| [Noto Serif SC / TC / JP / KR](https://github.com/notofonts/noto-cjk) | Star-chart titles, by language | [SIL Open Font License 1.1](assets/fonts/Noto-OFL.txt) |
| [JetBrains Mono](https://github.com/JetBrains/JetBrainsMono) | Code and logs | SIL Open Font License 1.1 |
| [Twemoji Mozilla](https://github.com/mozilla/twemoji-colr) | Emoji and flags | Graphics CC BY 4.0 (Twitter), font Apache 2.0 |

The Noto fonts are subsets built by `tool/subset_fonts.py`.
