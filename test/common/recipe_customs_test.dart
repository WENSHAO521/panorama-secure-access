import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

List<Map<String, Object?>> _entries() => [
  for (final entry in recipePatchOf(
    const PatchInputs(
      patchConfig: PatchClashConfig(),
      appendSystemDns: false,
      defaultUA: 'FlClash-Test',
    ),
  ))
    entry.toJson(),
];

void main() {
  test('the core is asked to check every group at the fixed interval', () {
    expect(
      _entries(),
      contains(
        equals({
          'op': 'replace',
          'path': '/health-check-interval',
          'value': testInterval,
        }),
      ),
    );
  });

  test('an unset or zero TUN MTU falls back to the default', () {
    final mtu = _entries().where((entry) => entry['path'] == '/tun/mtu');
    expect(mtu.map((entry) => (entry['if'] as Map)['is']), [null, 0]);
    expect(mtu.map((entry) => entry['value']), everyElement(defaultTunMtu));
  });

  test('a geo URL the profile pins wins over the app one', () {
    final geo = _entries().where(
      (entry) => (entry['path'] as String).startsWith('/geox-url/'),
    );
    expect(geo, isNotEmpty);
    for (final entry in geo) {
      expect((entry['if'] as Map)['path'], entry['path']);
      expect((entry['if'] as Map)['is'], anyOf(isNull, ''));
    }
  });
}
