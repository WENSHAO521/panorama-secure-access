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
  test('the core is asked to check at the fixed interval and the profile '
      'keeps its own groups and providers', () async {
    final config = await _configOf({
      'proxy-groups': [
        {'name': 'auto', 'type': 'url-test', 'interval': 60},
      ],
      'proxy-providers': {
        'sub': {'type': 'http', 'url': 'https://a.test/sub'},
      },
    });

    expect(config['health-check-interval'], testInterval);
    expect((config['proxy-groups'] as YamlList).single['interval'], 60);
    expect(
      (config['proxy-providers'] as YamlMap)['sub'],
      isNot(contains('health-check')),
    );
  });
}
