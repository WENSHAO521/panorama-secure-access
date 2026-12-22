import 'dart:async';
import 'dart:io';

import 'package:fl_clash/plugins/app.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:launch_at_startup/launch_at_startup.dart';

import 'constant.dart';
import 'system.dart';

abstract interface class AutostartEntry {
  Future<bool> isEnabled();

  Future<bool> setEnabled(bool enabled);
}

class _SystemAutostartEntry implements AutostartEntry {
  _SystemAutostartEntry() {
    AutoLaunch.launcher.setup(
      appName: appName,
      appPath: Platform.resolvedExecutable,
    );
  }

  @override
  Future<bool> isEnabled() => AutoLaunch.launcher.isEnabled();

  @override
  Future<bool> setEnabled(bool enabled) =>
      enabled ? AutoLaunch.launcher.enable() : AutoLaunch.launcher.disable();
}

class AndroidAutostartEntry implements AutostartEntry {
  const AndroidAutostartEntry();

  @override
  Future<bool> isEnabled() => _guarded(() => App().isBootRestoreEnabled());

  @override
  Future<bool> setEnabled(bool enabled) =>
      _guarded(() => App().setBootRestore(enabled));

  Future<bool> _guarded(Future<bool> Function() call) async {
    try {
      return await call();
    } on PlatformException {
      return false;
    }
  }
}

class AutoLaunch {
  static AutoLaunch? _instance;

  AutoLaunch._internal();

  factory AutoLaunch() {
    _instance ??= AutoLaunch._internal();
    return _instance!;
  }

  @visibleForTesting
  static LaunchAtStartup launcher = launchAtStartup;

  @visibleForTesting
  static AutostartEntry entry = system.isAndroid
      ? const AndroidAutostartEntry()
      : _SystemAutostartEntry();

  Future<bool> get isEnable => entry.isEnabled();

  Future<bool> enable() => entry.setEnabled(true);

  Future<bool> disable() => entry.setEnabled(false);

  Future<void> _update = Future.value();

  /// Each update waits for the write of the one before it rather than
  /// reading the entry around it.
  Future<void> updateStatus(bool isAutoLaunch) {
    if (kDebugMode) {
      return Future.value();
    }
    final update = _update.then((_) => _apply(isAutoLaunch));
    _update = update.then<void>((_) {}, onError: (Object _) {});
    return update;
  }

  Future<void> _apply(bool isAutoLaunch) async {
    if (await isEnable == isAutoLaunch) return;
    await entry.setEnabled(isAutoLaunch);
  }
}

final autoLaunch = (system.isDesktop || system.isAndroid) && !developerBuild
    ? AutoLaunch()
    : null;
