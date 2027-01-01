// ignore_for_file: constant_identifier_names

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:collection/collection.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:flutter/widgets.dart';

import 'layout.dart';
import 'system.dart';

/// Subscription servers match it in the User-Agent.
const appName = 'Panorama Secure Access';

/// The Helper accepts a Core socket only under a directory of this name.
const appExecutableName = 'panorama-secure-access';
const appCoreName = '$appExecutableName-core';

/// The status card's glow while su is granted stays off until the card shows
/// something that needs root again.
const suAccessGlowShown = false;

const appHelperService = '$appExecutableName-helper';
const coreManifestName = 'manifest.json';
const browserUa =
    'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36';
const packageName = 'com.panoramasg.secureaccess';
final unixSocketPath = _privateSocketPath();
final windowsPipeName = '\\\\.\\pipe\\PanoramaSecureAccessCore_${_randomId()}';
const helperPort = 47890;
const helperServiceKey =
    'SYSTEM\\CurrentControlSet\\Services\\$appHelperService';
const helperPortKey = '$helperServiceKey\\Runtime';
const helperPortValue = 'Port';
const helperSocketPath = '/run/$appExecutableName/helper.sock';
const helperUnitName = '$appHelperService.service';
const helperUnitPath = '/etc/systemd/system/$helperUnitName';
const linuxUrlHandlerDesktopId = '$appExecutableName-url-handler.desktop';
const helperUnitVersionPrefix = '# $appHelperService-unit-version=';

/// Kept in step with `UNIT_VERSION` in `services/helper/src/service/linux.rs`.
const helperUnitVersion = 2;
const helperProtocolVersionHeader = 'x-panorama-helper-protocol';
final helperProtocolVersion = Platform.isWindows ? '10' : '7';
const maxTextScale = 1.4;
const minTextScale = 0.8;

const developerBuild = bool.fromEnvironment('DEVELOPER');

/// The bundled core has no MITM, so this stays off until one that has it ships.
/// Not const so tests can cover both states.
bool mitmFeature = const bool.fromEnvironment('FEATURE_MITM');

const disclaimerVersion = 2;

String _privateSocketPath() => privateSocketPath(
  isLinux: Platform.isLinux,
  environment: Platform.environment,
  systemTemp: Directory.systemTemp.path,
  id: _randomId(),
);

/// macOS limits a Unix socket path to 104 bytes (`sun_path`), the final NUL
/// included. Its per-user `$TMPDIR` under /var/folders already takes about 50,
/// so the app's long executable name and a 32-character id overran it and the
/// Core never started. macOS therefore uses a short folder and, when even that
/// does not fit, a per-user folder under /tmp. Linux keeps its layout: the
/// Helper accepts only those directories.
@visibleForTesting
String privateSocketPath({
  required bool isLinux,
  required Map<String, String> environment,
  required String systemTemp,
  required String id,
}) {
  final runtime = environment['XDG_RUNTIME_DIR'];
  if (isLinux) {
    final base =
        runtime != null && RegExp(r'^/run/user/\d{1,10}$').hasMatch(runtime)
        ? runtime
        : '/tmp';
    return '$base/$appExecutableName/$id.sock';
  }
  final base = _trimSlashes(
    runtime == null || runtime.isEmpty ? systemTemp : runtime,
  );
  final preferred = '$base/$_shortSocketFolder/$id.sock';
  if (utf8.encode(preferred).length <= maxUnixSocketPathBytes) {
    return preferred;
  }
  final user = (environment['USER'] ?? '').replaceAll(
    RegExp(r'[^A-Za-z0-9_.-]'),
    '',
  );
  final owner = user.isEmpty
      ? ''
      : '-${user.length > 16 ? user.substring(0, 16) : user}';
  return '/tmp/$_shortSocketFolder$owner/$id.sock';
}

/// `sun_path` is 104 bytes on macOS and the BSDs; one goes to the final NUL.
const maxUnixSocketPathBytes = 103;
const _shortSocketFolder = 'psa';

String _trimSlashes(String path) {
  var trimmed = path;
  while (trimmed.length > 1 && trimmed.endsWith('/')) {
    trimmed = trimmed.substring(0, trimmed.length - 1);
  }
  return trimmed;
}

String _randomId() {
  final random = Random.secure();
  return List.generate(
    16,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}

/// Depends on [context]'s text scaler, so the caller rebuilds when the system
/// font scale changes.
double systemTextScaleOf(BuildContext context) {
  MediaQuery.textScalerOf(context);
  return WidgetsBinding.instance.platformDispatcher.textScaleFactor;
}

/// Milliseconds one manual delay test may take. The Core uses the longest
/// health-check timeout the config declares for the address instead, so a probe
/// can outlast the guard below.
const delayTestTimeoutOptions = [500, 1000, 2000, 5000, 8000];

const defaultDelayTestTimeout = 8000;

/// In MB; [coreMemoryLimitAuto] leaves the Core's memory watchdog as the
/// profile sets it.
const coreMemoryLimitAuto = -1;
const coreMemoryLimitOptions = [coreMemoryLimitAuto, 0, 64, 128, 256, 512];

const delayTestGuardDuration = Duration(seconds: 30);

const delayTimedOutValue = -1;

const delayDnsFailedValue = -3;

const probeTimeoutDuration = Duration(seconds: 10);

/// Spans a config load, whose providers, rule sets and url-test picks land
/// over a few seconds, so a route moving with each costs one probe more.
const probeThrottleDuration = Duration(seconds: 5);

/// Covers a burst of route changes: a network switch reports more than once,
/// a launch applies the config and starts the listeners back to back, and
/// groups re-pick one after another.
const probeMoveSettleDuration = Duration(milliseconds: 300);

/// How long after a failure that came back early a watched probe target is
/// asked the once more that confirms it.
const probeConfirmDelay = Duration(seconds: 1);

const downloadTimeoutDuration = Duration(seconds: 20);

/// A healthy source answers within a second; past this the outbound is down.
const outboundIpTimeoutDuration = Duration(seconds: 6);

/// Each test in flight holds one of the 200 requests the Core admits at once.
const maxConcurrentDelayTests = 32;
const maxConcurrentImports = 4;
const maxConcurrentIconLoads = 8;

/// The largest well an app's icon fills: a desktop detail header's.
const appIconExtent = 52.0;

const renderThrottleDuration = Duration(milliseconds: 300);
const defaultUpdateDuration = Duration(days: 1);
const MMDB = 'GEOIP.metadb';
const ASN = 'ASN.mmdb';
const GEOSITE = 'GEOSITE.dat';

final double kHeaderHeight = getWindowHeaderHeight(
  isDesktop: system.isDesktop,
  isMacOS: system.isMacOS,
);
const profilesDirectoryName = 'profiles';

/// Under [profilesDirectoryName]: the source FlClash writes for a profile that
/// has no file of its own, named by the profile's id or [emptySourceName].
const profileSourcesDirectoryName = 'sources';
const emptySourceName = 'empty';
const coreTempDirectoryName = 'temp';
const providersDirectoryName = 'providers';
const proxiesProviderDirectoryName = 'proxies';
const rulesProviderDirectoryName = 'rules';

/// The Core reads the CA here, and map-local files only from [mitmResourcesDirectoryName].
const mitmDirectoryName = 'mitm';
const mitmModulesDirectoryName = 'modules';
const mitmResourcesDirectoryName = 'resources';

const localhost = '127.0.0.1';
const clashConfigKey = 'clash_config';
const configKey = 'config';
const systemDnsRecordKey = 'system_dns_record';
const bootRecordKey = 'boot_record';
const appliedConfigMd5Key = 'applied_config_md5';
const defaultSystemDnsFallback = '223.5.5.5';
const sharedStateKey = 'sharedState';
const hostCredentialKey = 'host_credential';
const repository = 'WENSHAO521/panorama-secure-access';
const maxMobileWidth = 600;
const maxLaptopWidth = 840;
const defaultTestUrl = 'http://cp.cloudflare.com/generate_204';
const formerDefaultTestUrl = 'https://www.gstatic.com/generate_204';

const shareLinkSchemes = {
  'hysteria',
  'hysteria2',
  'hy2',
  'hysteria2+realm',
  'hy2+realm',
  'tuic',
  'trojan',
  'vless',
  'vmess',
  'ss',
  'ssr',
  'socks',
  'socks5',
  'socks5h',
  'anytls',
  'mierus',
};

const stringListEquality = ListEquality<String>();
const intListEquality = ListEquality<int>();
const ruleListEquality = ListEquality<Rule>();
const scriptListEquality = ListEquality<Script>();
const mitmModuleListEquality = ListEquality<MitmModule>();
const profileListEquality = ListEquality<Profile>();
const proxyGroupsEquality = ListEquality<ProxyGroup>();
const customProxiesEquality = ListEquality<CustomProxy>();
const clashProviderListEquality = ListEquality<ClashProvider>();
const iconSetListEquality = ListEquality<IconSet>();
const hotKeyActionListEquality = ListEquality<HotKeyAction>();
const stringAndStringMapEntryListEquality =
    ListEquality<MapEntry<String, String>>();
const keyboardModifierListEquality = SetEquality<KeyboardModifier>();

const proxiesListStoreKey = PageStorageKey<String>('proxies_list');
const toolsStoreKey = PageStorageKey<String>('tools');
const profilesStoreKey = PageStorageKey<String>('profiles');

/// 泥金, the gilt of the 星官箋 palette.
const defaultPrimaryColor = 0xFF9C7420;

/// The default before the Taoist colors, which an upgrade moves off.
const formerDefaultPrimaryColor = 0xFF007AFF;

const maxLogsLength = 1024;
const maxRequestsLength = 2000;
const maxDnsQueriesLength = 1024;
const pausedMaxLogsLength = maxLogsLength * 2;
const pausedMaxRequestsLength = maxRequestsLength * 2;
const pausedMaxDnsQueriesLength = maxDnsQueriesLength * 2;

const trafficSampleLength = 30;

// Traditional mineral pigments: 泥金 gilt, 紫微 violet, 石青 azurite, 石綠
// malachite, 赭石 ochre, 月白 moon white, 玄墨 ink.
const taoistPrimaryColors = [
  defaultPrimaryColor,
  0xFF5B3FB8,
  0xFF1F5F8B,
  0xFF3D7A5D,
  0xFF9C5A2E,
  0xFF6E8BA6,
  0xFF3E3D4A,
];

const defaultPrimaryColors = [...taoistPrimaryColors, ...classicPrimaryColors];

// iOS 27's system colors but the deeper blue of earlier iOS, in the order of the
// macOS accent colors.
const classicPrimaryColors = [
  formerDefaultPrimaryColor,
  0xFFCB30E0,
  0xFFFF2D55,
  0xFFFF8D28,
  0xFFFFCC00,
  0xFF34C759,
  0xFF8E8E93,
];

const scriptTemplate = '''
const main = (config) => {
  return config;
}''';

const backupDatabaseName = 'database.sqlite';
const configJsonName = 'config.json';

/// Seconds between the health checks of every testing group and proxy
/// provider, sent to the core as `health-check-interval` so it holds over
/// whatever a profile, its base or its script sets.
const testInterval = 300;
