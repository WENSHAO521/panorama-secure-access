import 'dart:convert';
import 'dart:io';

import 'package:fl_clash/common/constant.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the Core socket path fits sun_path', () {
    expect(
      utf8.encode(unixSocketPath).length,
      lessThanOrEqualTo(maxUnixSocketPathBytes),
    );
    expect(unixSocketPath, matches(RegExp(r'/[0-9a-f]{32}\.sock$')));
  });

  test('Linux keeps a directory the Helper accepts', () {
    final directory = File(unixSocketPath).parent.path;
    expect(
      directory,
      anyOf(
        '/tmp/panorama-secure-access',
        matches(RegExp(r'^/run/user/\d{1,10}/panorama-secure-access$')),
      ),
    );
  }, skip: !Platform.isLinux);
}
