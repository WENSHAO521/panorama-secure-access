part of '../action.dart';

@Riverpod(keepAlive: true)
class CommonAction extends _$CommonAction {
  CoreController get _core => ref.read(coreHandlerProvider);
  StreamSubscription<TrafficSample>? _trafficSubscription;
  var _trafficFeed = TrafficFeed.off;

  @override
  void build() {
    ref.onDispose(() => _trafficSubscription?.cancel());
    ref.listen(coreStatusProvider, (_, _) => _syncTrafficFeed());
    ref.listen(
      appSettingProvider.select((state) => state.onlyStatisticsProxy),
      (_, _) => _syncTrafficFeed(),
    );
  }

  void toggleRunning() {
    unawaited(setRunning(!ref.read(isStartProvider)));
  }

  /// Whether the request went through; a failure has already shown its
  /// banner.
  Future<bool> setRunning(bool running) async {
    if (!ref.read(isDeveloperBuildProvider) && _core.androidService != null) {
      final view = ref.read(androidServiceViewProvider);
      if (running && (!view.known || view.animation == true)) return false;
      ref.read(androidServiceViewProvider.notifier).animate(running);
    }
    if (running && ref.read(coreStatusProvider) == CoreStatus.disconnected) {
      ref.read(setupActionProvider.notifier).resumeOnRestart();
      final restarted = await globalState.safeRun(
        ref.read(coreActionProvider.notifier).restartCore,
      );
      return restarted ?? false;
    }
    final applied = await globalState.safeRun(
      () => ref
          .read(setupActionProvider.notifier)
          .setRunning(running, initialize: running && !ref.read(initProvider)),
    );
    return applied ?? false;
  }

  void updateSpeedStatistics() {
    ref
        .read(appSettingProvider.notifier)
        .update((state) => state.copyWith(showTrayTitle: !state.showTrayTitle));
  }

  void updateMonochromeTrayIcon() {
    ref
        .read(appSettingProvider.notifier)
        .update(
          (state) =>
              state.copyWith(monochromeTrayIcon: !state.monochromeTrayIcon),
        );
  }

  void updateMode() {
    ref.read(patchClashConfigProvider.notifier).update((state) {
      final index = Mode.values.indexWhere((item) => item == state.mode);
      if (index == -1) return state;
      final nextIndex = index + 1 > Mode.values.length - 1 ? 0 : index + 1;
      return state.copyWith(mode: Mode.values[nextIndex]);
    });
  }

  /// The subscription ends with [TrafficFeed.off], so a feed nobody shows
  /// costs the Core nothing.
  void setTrafficFeed(TrafficFeed feed) {
    if (_trafficFeed == feed) {
      return;
    }
    _trafficFeed = feed;
    _syncTrafficFeed();
  }

  Future<bool> autoCheckUpdate() async {
    final settings = ref.read(appSettingProvider);
    if (!settings.autoCheckUpdate) return false;
    final Map<String, dynamic>? res;
    try {
      res = await request.checkForUpdate(beta: settings.betaUpdates);
    } catch (error) {
      commonPrint.log(
        'checkForUpdate failed: ${compactError(error)}',
        logLevel: LogLevel.warning,
      );
      return false;
    }
    // The channel was switched while GitHub answered; the next check asks again.
    if (ref.read(appSettingProvider).betaUpdates != settings.betaUpdates) {
      return false;
    }
    await checkUpdateResultHandle(data: res);
    return res != null;
  }

  TextSpan _releaseSpan(BuildContext context, String tagName, String? body) {
    final version = parseReleaseChangelog(body);
    return TextSpan(
      text: '$tagName \n',
      style: AppTextStyle.title2.of(context),
      children: version == null
          ? [
              TextSpan(text: '\n', style: AppTextStyle.subheadline.of(context)),
              for (final submit in parseReleaseBody(body))
                TextSpan(
                  text: '- $submit \n',
                  style: AppTextStyle.subheadline.of(context),
                ),
            ]
          : _changelogSpans(context, version),
    );
  }

  List<TextSpan> _changelogSpans(
    BuildContext context,
    ChangelogVersion version,
  ) {
    return [
      for (final group in version.visibleGroups) ...[
        TextSpan(
          text:
              '\n${changelogGroupTitle(currentAppLocalizations, group.type)}\n',
          style: AppTextStyle.subheadline
              .of(context, emphasized: true)
              .copyWith(
                color: group.type == ChangelogType.breaking
                    ? context.colorScheme.error
                    : context.colorScheme.primary,
              ),
        ),
        for (final entry in group.entries)
          TextSpan(
            text: '• ${entry.text}\n',
            style: AppTextStyle.subheadline.of(context),
          ),
      ],
    ];
  }

  void showReleaseNotes(String tag, String? body) {
    final context = globalState.navigatorKey.currentContext;
    if (context == null) return;
    unawaited(
      dialogs.showAlert(
        title: currentAppLocalizations.discoverNewVersion,
        message: _releaseSpan(context, tag, body),
      ),
    );
  }

  Future<void> checkUpdateResultHandle({
    Map<String, dynamic>? data,
    bool isUser = false,
  }) async {
    if (data == null) {
      if (isUser) {
        unawaited(
          dialogs.showAlert(
            title: currentAppLocalizations.checkUpdate,
            message: TextSpan(text: currentAppLocalizations.checkUpdateError),
          ),
        );
      }
      return;
    }
    final updates = ref.read(updateControllerProvider.notifier);
    if (isUser) {
      final confirmed = await dialogs.showMessage(
        title: currentAppLocalizations.discoverNewVersion,
        message: _releaseSpan(
          globalState.navigatorKey.currentContext!,
          data['tag_name'] as String,
          data['body'] as String?,
        ),
        confirmText: currentAppLocalizations.updateNow,
      );
      if (confirmed != true) return;
    }
    final download = isUser || await updates.canDownloadInBackground();
    final offered = await updates.offer(data, download: download);
    if (!offered && isUser) {
      unawaited(
        launchUrl(
          Uri.parse(
            data['html_url'] as String? ??
                'https://github.com/$repository/releases/latest',
          ),
        ),
      );
    }
  }

  void _syncTrafficFeed() {
    unawaited(_trafficSubscription?.cancel());
    _trafficSubscription = null;
    if (_trafficFeed == TrafficFeed.off ||
        ref.read(coreStatusProvider) != CoreStatus.connected) {
      return;
    }
    final onlyProxy = ref.read(
      appSettingProvider.select((state) => state.onlyStatisticsProxy),
    );
    _trafficSubscription = _core.api
        .watchTraffic(
          intervalMs: 1000,
          onlyProxy: onlyProxy,
          changesOnly: _trafficFeed == TrafficFeed.changesOnly,
        )
        .listen(
          (sample) {
            ref
                .read(trafficsProvider.notifier)
                .addTraffic(trafficOf(sample.up, sample.down));
            ref.read(totalTrafficProvider.notifier).value = trafficOf(
              sample.totalUp,
              sample.totalDown,
            );
          },
          onError: (Object error) => commonPrint.log(
            'traffic feed error: ${compactError(error)}',
            logLevel: coreFailureLogLevel(error),
          ),
        );
  }
}
