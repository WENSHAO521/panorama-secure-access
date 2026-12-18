import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prism_ui/prism_ui.dart';

import 'live_status.dart';

/// The core's own phase. Starting and stopped lead the deck; a running core
/// is only there to reach its restart, so it comes last.
final class CoreLiveStatus extends LiveStatus {
  const CoreLiveStatus(
    this.phase, {
    this.serviceRunning = false,
    super.preview,
  });

  final bool serviceRunning;

  final CoreStatus phase;

  @override
  bool get confirms => phase == CoreStatus.connected;

  @override
  LiveStatusPill pillOf(BuildContext context) {
    final colorScheme = context.colorScheme;
    final appLocalizations = context.appLocalizations;
    return switch (phase) {
      CoreStatus.disconnected => (
        fill: colorScheme.errorFill,
        content: colorScheme.onErrorFill,
        label: serviceRunning
            ? appLocalizations.coreDisconnected
            : appLocalizations.coreStopped,
        glyph: const GlyphIcon(AppGlyphs.error, fill: 1),
      ),
      CoreStatus.connecting => (
        fill: null,
        content: null,
        label: appLocalizations.connecting,
        glyph: _pillSpinner,
      ),
      CoreStatus.connected => (
        fill: colorScheme.successFill,
        content: colorScheme.onSuccessFill,
        label: appLocalizations.liveStatus,
        glyph: const GlyphIcon(AppGlyphs.check, fill: 1),
      ),
    };
  }

  @override
  LiveStatusCard cardOf(
    BuildContext context,
    WidgetRef ref,
    LiveStatusCardScope scope,
  ) {
    final colorScheme = context.colorScheme;
    final appLocalizations = context.appLocalizations;
    final core = ref.read(coreActionProvider.notifier);
    final restart = scope.effect(() => unawaited(_restartCore(core)));
    return switch (phase) {
      CoreStatus.disconnected => (
        tint: colorScheme.errorContainer,
        hero: const _CoreHero(CoreStatus.disconnected),
        title: serviceRunning
            ? appLocalizations.coreDisconnected
            : appLocalizations.coreStopped,
        body: serviceRunning
            ? appLocalizations.serviceStillRunning
            : (preview == null ? ref.watch(coreStopReasonProvider) : null) ??
                  appLocalizations.coreStoppedDesc,
        action: (
          label: appLocalizations.restartCore,
          onPressed: restart,
          background: colorScheme.errorFill,
          foreground: colorScheme.onErrorFill,
        ),
        ask: null,
      ),
      CoreStatus.connecting => (
        tint: colorScheme.primaryContainer,
        hero: const _CoreHero(CoreStatus.connecting),
        title: appLocalizations.coreStarting,
        body: appLocalizations.coreStartingDesc,
        action: null,
        ask: null,
      ),
      CoreStatus.connected => (
        tint: scope.neutral,
        hero: const _CoreHero(CoreStatus.connected),
        title: appLocalizations.coreRunning,
        body: appLocalizations.coreRunningDesc,
        action: (
          label: appLocalizations.forceRestartCore,
          onPressed: scope.ask,
          background: scope.neutral,
          foreground: colorScheme.onSurface,
        ),
        ask: (
          title: appLocalizations.forceRestartCoreAsk,
          body: appLocalizations.forceRestartCoreAskDesc,
          label: appLocalizations.restart,
          run: restart,
        ),
      ),
    };
  }

  static Future<void> _restartCore(CoreAction core) async {
    try {
      await core.restartCore();
    } catch (error) {
      dialogs.showBanner(error.toString(), level: BannerLevel.error);
    }
  }
}

const coreStatusPreviews = <LiveStatus>[
  CoreLiveStatus(CoreStatus.disconnected, preview: 'stopped'),
  CoreLiveStatus(CoreStatus.connecting, preview: 'starting'),
];

final _pillSpinner = Builder(
  builder: (context) => ActivityIndicator(color: IconTheme.of(context).color),
);

/// The app and the core, joined by what lies between them now: a broken line
/// when the core stopped, a spinner while it starts, a line once it runs.
class _CoreHero extends StatelessWidget {
  const _CoreHero(this.phase);

  static const _linkWidth = 32.0;

  final CoreStatus phase;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final appLocalizations = context.appLocalizations;
    final nodeFill = SurfaceLevel.floatingOf(colorScheme).colorOf(colorScheme);
    final (labelColor, fill, content, coreLabel) = switch (phase) {
      CoreStatus.disconnected => (
        colorScheme.onErrorContainer,
        colorScheme.errorFill,
        colorScheme.onErrorFill,
        colorScheme.error,
      ),
      CoreStatus.connecting => (
        colorScheme.onPrimaryContainer,
        nodeFill,
        colorScheme.primary,
        colorScheme.onPrimaryContainer,
      ),
      CoreStatus.connected => (
        colorScheme.onSurfaceVariant,
        colorScheme.successFill,
        colorScheme.onSuccessFill,
        colorScheme.success,
      ),
    };
    final (coreFill, coreColor) = starStatusTone(context, fill, content);
    final link = switch (phase) {
      CoreStatus.disconnected => SizedBox(
        width: _linkWidth,
        height: 2,
        child: CustomPaint(painter: _DashPainter(colorScheme.error)),
      ),
      CoreStatus.connecting => const SizedBox(
        width: _linkWidth,
        child: Center(child: ActivityIndicator(size: 16)),
      ),
      CoreStatus.connected => SizedBox(
        width: _linkWidth,
        height: 2,
        child: ColoredBox(color: colorScheme.success),
      ),
    };
    return Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Node(
            glyph: AppGlyphs.devices,
            label: appLocalizations.app,
            fill: nodeFill,
            color: colorScheme.onSurfaceVariant,
            labelColor: labelColor,
          ),
          Padding(
            padding: EdgeInsets.only(bottom: _Node.labelRoom),
            child: link,
          ),
          _Node(
            glyph: AppGlyphs.cpu,
            label: appLocalizations.core,
            fill: coreFill,
            color: coreColor,
            labelColor: coreLabel,
            emphasized: phase != CoreStatus.connecting,
          ),
        ],
      ),
    );
  }
}

class _Node extends StatelessWidget {
  const _Node({
    required this.glyph,
    required this.label,
    required this.fill,
    required this.color,
    required this.labelColor,
    this.emphasized = false,
  });

  static const size = 44.0;
  static const _labelGap = 6.0;
  static final labelRoom = _labelGap + AppTextStyle.caption1.leading;

  final Glyph glyph;
  final String label;
  final Color fill;
  final Color color;
  final Color labelColor;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 64,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: _labelGap,
        children: [
          SizedBox.square(
            dimension: size,
            child: DecoratedBox(
              decoration: ShapeDecoration(color: fill, shape: AppShape.circle),
              child: Center(child: GlyphIcon(glyph, size: 22, color: color)),
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyle.caption1
                .of(context, emphasized: emphasized)
                .copyWith(color: labelColor),
          ),
        ],
      ),
    );
  }
}

class _DashPainter extends CustomPainter {
  const _DashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const dash = 4.0;
    final paint = Paint()
      ..color = color
      ..strokeWidth = size.height
      ..strokeCap = StrokeCap.round;
    final y = size.height / 2;
    for (var x = dash / 2; x < size.width; x += dash * 2) {
      canvas.drawLine(Offset(x, y), Offset(x + dash / 2, y), paint);
    }
  }

  @override
  bool shouldRepaint(_DashPainter oldDelegate) => oldDelegate.color != color;
}
