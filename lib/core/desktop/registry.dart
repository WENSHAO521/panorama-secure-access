import 'dart:io';

import 'package:win32_registry/win32_registry.dart';

/// A DWORD under HKEY_LOCAL_MACHINE, or null when it or its key is missing.
int? readLocalMachineDword({required String key, required String value}) {
  if (!Platform.isWindows) return null;
  try {
    final opened = LOCAL_MACHINE.open(key);
    try {
      return opened.getInt(value);
    } finally {
      opened.close();
    }
  } catch (_) {
    return null;
  }
}

/// The machine's Program Files folder, read from HKLM (which only an
/// administrator can change) rather than from the spoofable environment.
String? programFilesDir() {
  if (!Platform.isWindows) return null;
  try {
    final opened = LOCAL_MACHINE.open(
      r'SOFTWARE\Microsoft\Windows\CurrentVersion',
    );
    try {
      final value = opened.getString('ProgramFilesDir');
      return value == null || value.isEmpty ? null : value;
    } finally {
      opened.close();
    }
  } catch (_) {
    return null;
  }
}
