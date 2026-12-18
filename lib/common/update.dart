import 'dart:async';
import 'dart:ffi';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:dio/dio.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/desktop/privilege.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:path/path.dart' as p;

enum UpdatePlatform { android, windows, macos, linux }

class UpdateAsset {
  const UpdateAsset({required this.name, required this.url, this.size = 0});

  final String name;
  final String url;
  final int size;
}

class UpdateChecksumException implements Exception {
  const UpdateChecksumException(this.name);

  final String name;

  @override
  String toString() => 'Checksum not verified for $name';
}

const _checksumAssetName = 'SHA256SUMS';
const _updateDirName = 'updates';

List<UpdateAsset> parseUpdateAssets(List<dynamic> raw) {
  return [
    for (final entry in raw.whereType<Map>())
      if ((entry['name'] as String?)?.isNotEmpty == true &&
          (entry['browser_download_url'] as String?)?.isNotEmpty == true)
        UpdateAsset(
          name: entry['name'] as String,
          url: entry['browser_download_url'] as String,
          size: (entry['size'] as num?)?.toInt() ?? 0,
        ),
  ];
}

UpdateAsset? selectUpdateAsset(
  List<UpdateAsset> assets, {
  required UpdatePlatform platform,
  required String arch,
  List<String> androidAbis = const [],
  List<String> linuxPackages = const ['.AppImage', '.deb', '.rpm'],
}) {
  UpdateAsset? firstWhere(bool Function(String name) test) {
    for (final asset in assets) {
      if (test(asset.name)) return asset;
    }
    return null;
  }

  switch (platform) {
    case UpdatePlatform.android:
      for (final abi in androidAbis) {
        final match = firstWhere((name) => name.endsWith('-android-$abi.apk'));
        if (match != null) return match;
      }
      return null;
    case UpdatePlatform.windows:
      return firstWhere((name) => name.endsWith('-windows-$arch-setup.exe'));
    case UpdatePlatform.macos:
      return firstWhere((name) => name.endsWith('-macos-$arch.dmg'));
    case UpdatePlatform.linux:
      for (final extension in linuxPackages) {
        final match = firstWhere(
          (name) => name.contains('-linux-$arch') && name.endsWith(extension),
        );
        if (match != null) return match;
      }
      return null;
  }
}

final _minimumMacosMarker = RegExp(r'<!--\s*minimum-macos:\s*([\d.]+)\s*-->');
final _versionNumber = RegExp(r'\d+(\.\d+)*');

/// The `minimum-macos` marker is written by `.github/release_template.md`.
bool meetsMinimumMacos(String? releaseBody, String osVersion) {
  final minimum = _minimumMacosMarker.firstMatch(releaseBody ?? '')?.group(1);
  final current = _versionNumber.firstMatch(osVersion)?.group(0);
  if (minimum == null || current == null) return true;
  final required = minimum.split('.').map(int.parse).toList();
  final actual = current.split('.').map(int.parse).toList();
  for (var i = 0; i < required.length; i++) {
    final part = i < actual.length ? actual[i] : 0;
    if (part != required[i]) return part > required[i];
  }
  return true;
}

// inno_setup.iss waits for `updatefrom` to exit, then relaunches the app.
String windowsUpdateArguments(int pid) {
  return '/SILENT /SUPPRESSMSGBOXES /NORESTART /SP- /updatefrom=$pid';
}

String? findChecksum(String sums, String name) {
  for (final line in sums.split('\n')) {
    final parts = line.trim().split(RegExp(r'\s+'));
    if (parts.length < 2) continue;
    if (parts.last.replaceFirst(RegExp(r'^\*?(\./)?'), '') == name) {
      return parts.first.toLowerCase();
    }
  }
  return null;
}

class Updater {
  const Updater._();

  static String get _desktopArch {
    return switch (Abi.current()) {
      Abi.windowsArm64 || Abi.linuxArm64 || Abi.macosArm64 => 'arm64',
      _ => 'amd64',
    };
  }

  static UpdatePlatform? get _platform {
    if (system.isAndroid) return UpdatePlatform.android;
    if (system.isWindows) return UpdatePlatform.windows;
    if (system.isMacOS) return UpdatePlatform.macos;
    if (system.isLinux) return UpdatePlatform.linux;
    return null;
  }

  static Future<List<String>> _androidAbis() async {
    try {
      final abis = (await DeviceInfoPlugin().androidInfo).supportedAbis;
      if (abis.isNotEmpty) return abis;
    } catch (_) {}
    return const ['arm64-v8a', 'armeabi-v7a', 'x86_64'];
  }

  // A package manager cannot be handed an AppImage, nor an AppImage a package.
  static List<String> _linuxPackages() {
    if (Platform.environment['APPIMAGE']?.isNotEmpty == true) {
      return const ['.AppImage'];
    }
    if (File('/usr/bin/dpkg').existsSync()) return const ['.deb'];
    if (File('/usr/bin/rpm').existsSync()) return const ['.rpm'];
    return const ['.AppImage'];
  }

  static Future<UpdateAsset?> pickAsset(
    List<UpdateAsset> assets, {
    String? releaseBody,
  }) async {
    final platform = _platform;
    if (platform == null) return null;
    if (platform == UpdatePlatform.macos &&
        !meetsMinimumMacos(releaseBody, Platform.operatingSystemVersion)) {
      return null;
    }
    return selectUpdateAsset(
      assets,
      platform: platform,
      arch: _desktopArch,
      androidAbis: platform == UpdatePlatform.android
          ? await _androidAbis()
          : const [],
      linuxPackages: platform == UpdatePlatform.linux
          ? _linuxPackages()
          : const [],
    );
  }

  /// Throws when the release publishes no checksum for [asset]: an installer
  /// that cannot be checked is not run.
  static Future<String> expectedChecksum(
    List<UpdateAsset> assets,
    UpdateAsset asset,
  ) async {
    for (final candidate in assets) {
      if (candidate.name != _checksumAssetName) continue;
      final sums = await request.getReleaseText(candidate.url);
      final checksum = findChecksum(sums, asset.name);
      if (checksum != null) return checksum;
    }
    throw UpdateChecksumException(asset.name);
  }

  static Future<String> _sha256(File file) async {
    return (await sha256.bind(file.openRead()).first).toString();
  }

  static Future<Directory> _updateDir() async {
    final base = await appPath.tempDirPath;
    return Directory(p.join(base, _updateDirName)).create(recursive: true);
  }

  /// Downloads [asset] and returns the verified file. An earlier download of the
  /// same asset is reused when its checksum still matches.
  static Future<File> download(
    UpdateAsset asset, {
    String? sha256,
    CancelToken? cancelToken,
    void Function(int received, int total)? onProgress,
    void Function()? onVerifying,
  }) async {
    final directory = await _updateDir();
    final target = File(p.join(directory.path, asset.name));
    final partial = File('${target.path}.part');
    await for (final entity in directory.list()) {
      if (entity.path != target.path && entity.path != partial.path) {
        await entity.delete(recursive: true);
      }
    }
    if (await target.exists()) {
      if (sha256 != null && await _sha256(target) == sha256) return target;
      await target.delete();
    }
    await request.downloadRelease(
      asset.url,
      partial.path,
      cancelToken: cancelToken,
      onProgress: onProgress,
    );
    if (sha256 != null) {
      onVerifying?.call();
      if (await _sha256(partial) != sha256) {
        await partial.delete();
        throw UpdateChecksumException(asset.name);
      }
    }
    return partial.rename(target.path);
  }

  static Future<bool> install(File file) async {
    if (system.isWindows) {
      return await windows?.runas(file.path, windowsUpdateArguments(pid)) !=
          null;
    }
    if (system.isMacOS) {
      return (await Process.run('open', [file.path])).exitCode == 0;
    }
    if (system.isLinux) {
      // xdg-open has no handler that runs an AppImage, so its folder opens;
      // an rpm-ostree system layers the package from a terminal command.
      final isAppImage = file.path.endsWith('.AppImage');
      if (isAppImage) {
        await Process.run('chmod', ['+x', file.path]);
      }
      final target = isAppImage || system.isOstree
          ? file.parent.path
          : file.path;
      return (await Process.run('xdg-open', [target])).exitCode == 0;
    }
    if (system.isAndroid) {
      return await app?.openFile(file.path) ?? false;
    }
    return false;
  }
}
