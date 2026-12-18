import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/models/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

Future<YamlMap> _configOf(Map<String, dynamic> rawConfig) async {
  final result = await makeRealProfileTask(
    MakeRealProfileState(
      profilesPath: '/profiles',
      profileId: 1,
      rawConfig: rawConfig,
      realPatchConfig: const PatchClashConfig(),
      overrides: const ProfileOverrides(),
      appendSystemDns: false,
      proxyGroups: const [],
      rules: const [],
      addedRules: const [],
      defaultUA: 'FlClash-Test',
    ),
  );
  return loadYaml(result.yaml) as YamlMap;
}

void main() {
  test('every group checks at the fixed interval, whatever it set', () async {
    final config = await _configOf({
      'proxy-groups': [
        {'name': 'auto', 'type': 'url-test', 'interval': 60},
        {'name': 'pick', 'type': 'select'},
      ],
    });

    final groups = config['proxy-groups'] as YamlList;
    expect(
      [for (final group in groups) group['interval']],
      [testInterval, testInterval],
    );
  });

  test('every provider checks its health at the fixed interval', () async {
    final config = await _configOf({
      'proxy-providers': {
        'sub': {
          'type': 'http',
          'url': 'https://a.test/sub',
          'health-check': {
            'enable': false,
            'url': 'https://a.test/check',
            'interval': 30,
          },
        },
        'bare': {'type': 'http', 'url': 'https://a.test/bare'},
      },
    });

    final providers = config['proxy-providers'] as YamlMap;
    expect(providers['sub']['health-check'], {
      'enable': true,
      'url': 'https://a.test/check',
      'interval': testInterval,
    });
    expect(providers['bare']['health-check'], {
      'enable': true,
      'interval': testInterval,
    });
  });
}
