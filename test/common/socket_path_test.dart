import 'dart:convert';

import 'package:fl_clash/common/constant.dart';
import 'package:flutter_test/flutter_test.dart';

const _id = '0123456789abcdef0123456789abcdef';

void main() {
  group('privateSocketPath on macOS', () {
    String mac(Map<String, String> environment, String temp) =>
        privateSocketPath(
          isLinux: false,
          environment: environment,
          systemTemp: temp,
          id: _id,
        );

    test('fits sun_path under a long per-user TMPDIR', () {
      const temp = '/var/folders/zz/zyxvpxvq6csfxvn_n0000000000000/T/';
      final path = mac(const {'USER': 'huayang'}, temp);
      expect(
        path,
        '/var/folders/zz/zyxvpxvq6csfxvn_n0000000000000/T/psa/$_id.sock',
      );
      expect(
        utf8.encode(path).length,
        lessThanOrEqualTo(maxUnixSocketPathBytes),
      );
    });

    test('falls back to a per-user folder in /tmp when TMPDIR is too long', () {
      final temp = '/Users/someone/Library/Containers/${'x' * 60}/Data/tmp';
      final path = mac(const {'USER': 'some one'}, temp);
      expect(path, '/tmp/psa-someone/$_id.sock');
      expect(
        utf8.encode(path).length,
        lessThanOrEqualTo(maxUnixSocketPathBytes),
      );
    });

    test('keeps a long user name within bounds', () {
      final path = mac({'USER': 'u' * 200}, '/${'y' * 120}');
      expect(
        utf8.encode(path).length,
        lessThanOrEqualTo(maxUnixSocketPathBytes),
      );
    });
  });

  test('Linux keeps the directories the Helper accepts', () {
    expect(
      privateSocketPath(
        isLinux: true,
        environment: const {'XDG_RUNTIME_DIR': '/run/user/1000'},
        systemTemp: '/tmp',
        id: _id,
      ),
      '/run/user/1000/panorama-secure-access/$_id.sock',
    );
    expect(
      privateSocketPath(
        isLinux: true,
        environment: const {},
        systemTemp: '/tmp',
        id: _id,
      ),
      '/tmp/panorama-secure-access/$_id.sock',
    );
  });
}
