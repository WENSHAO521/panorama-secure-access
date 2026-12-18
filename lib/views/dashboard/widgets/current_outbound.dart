import 'dart:math' as math;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/service_probe.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/features.dart';
import 'package:fl_clash/features/ip_quality/labels.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/ip_quality.dart';
import 'package:fl_clash/providers/outbound_ip.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/providers/routed_probe.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/dashboard/layout.dart';
import 'package:fl_clash/views/dashboard/probe_start_hold.dart';
import 'package:fl_clash/views/dashboard/style.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:prism_ui/shapes/shapes.dart';

import 'card.dart';
import 'pole_star.dart';
import 'star_badge.dart';
import 'star_plate.dart';

const _builtinOutbounds = {'DIRECT', 'REJECT', 'REJECT-DROP', 'PASS'};

bool isBuiltinOutbound(String name) => _builtinOutbounds.contains(name);

const _decorationGrowth = 0.12;

/// The address the proxied traffic leaves by, next to the start button.
class CurrentOutboundCard extends ConsumerStatefulWidget {
  const CurrentOutboundCard({super.key});

  @override
  ConsumerState<CurrentOutboundCard> createState() =>
      _CurrentOutboundCardState();
}

class _CurrentOutboundCardState extends ConsumerState<CurrentOutboundCard>
    with ProbeStartHold<CurrentOutboundCard> {
  late final OutboundIpProbe _probe;

  @override
  void initState() {
    super.initState();
    _probe = ref.read(outboundIpProbeProvider.notifier)..watch(routedOutbound);
  }

  @override
  void dispose() {
    _probe.unwatch(routedOutbound);
    super.dispose();
  }

  void _refresh(String? ip) {
    _probe.refresh(const [routedOutbound]);
    if (ip != null && ref.read(ipQualityProvider(ip)).hasError) {
      ref.invalidate(ipQualityProvider(ip));
    }
  }

  @override
  Widget build(BuildContext context) {
    final density = DashboardDensityScope.of(context);
    final hasProfile = ref.watch(
      profilesProvider.select((state) => state.isNotEmpty),
    );
    final isStart = ref.watch(isStartProvider);
    final suspended = isStart && ref.watch(suspendProvider);
    final rootAccess =
        mitmFeature && (ref.watch(rootAccessProvider).value ?? false);
    final entry = ref.watch(
      outboundIpProbeProvider.select((state) => state.entryOf(routedOutbound)),
    );
    final ipInfo = entry.value;
    final phase = shownPhase(entry);
    final failed = phase == ProbePhase.failed && ipInfo == null;
    final qualityState = ipInfo == null
        ? null
        : ref.watch(ipQualityProvider(ipInfo.ip));
    final quality = qualityState?.value;
    final qualityLoading =
        qualityState != null && quality == null && qualityState.isLoading;
    final loading = ipInfo == null ? !failed : qualityLoading;
    final metrics = _OutboundMetrics.of(density);
    final appLocalizations = context.appLocalizations;
    final colorScheme = context.colorScheme;
    final colors = DashboardColors.of(context);
    final starChart = StarChartScope.of(context);
    final (chipLabel, chipTone) = suspended
        ? (appLocalizations.suspended, DashboardChipTone.warn)
        : isStart
        ? (appLocalizations.running, DashboardChipTone.ok)
        : (appLocalizations.notRunning, DashboardChipTone.idle);
    final header = DashboardCardHeader(
      glyph: AppGlyphs.status,
      title: appLocalizations.status,
      leading: [DashboardChip(label: chipLabel, tone: chipTone, dot: isStart)],
    );
    final exitRow = _ExitRow(
      info: ipInfo,
      failed: failed,
      loading: loading,
      checking: phase == ProbePhase.probing || qualityLoading,
      onRefresh: () => _refresh(ipInfo?.ip),
      quality: quality,
      active: isStart,
      metrics: metrics,
      large: !density.isDesktop,
    );
    Widget cellsOf({required bool stacked}) => _Cells(
      quality: quality,
      loading: loading,
      active: isStart && !suspended,
      gap: stacked ? 8 : metrics.cellGap,
      stacked: stacked,
    );
    return TweenAnimationBuilder<double>(
      tween: Tween(end: rootAccess ? 1 : 0),
      duration: context.motionDuration(commonDuration),
      builder: (context, root, child) => DashboardCard(
        padding: EdgeInsets.zero,
        semanticLabel: rootAccess
            ? '${appLocalizations.status} ${appLocalizations.root}'
            : appLocalizations.status,
        side: root == 0
            ? BorderSide.none
            : BorderSide(
                color: context.colorScheme.primary.withValues(alpha: root),
                width: 1.5,
              ),
        child: child!,
      ),
      child: starChart && !density.isDesktop
          ? _PhoneStarLayout(
              metrics: metrics,
              header: header,
              exitRow: exitRow,
              cellsOf: cellsOf,
              plateOf: (size) => StarPlateToggle(
                size: size,
                enabled: hasProfile,
                running: isStart,
                suspended: suspended,
              ),
            )
          : Stack(
              children: [
                if (starChart)
                  PositionedDirectional(
                    end: metrics.paddingEndOf(context),
                    top: 0,
                    bottom: 0,
                    width: metrics.plateSize,
                    child: Center(
                      child: StarPlateToggle(
                        size: metrics.plateSize,
                        enabled: hasProfile,
                        running: isStart,
                        suspended: suspended,
                      ),
                    ),
                  )
                else
                  Positioned.fill(
                    child: ClipPath(
                      clipper: ShapeBorderClipper(
                        shape: AppShape.all(dashboardCardRadius(density)),
                        textDirection: Directionality.of(context),
                      ),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          // The halo is centered on the button, the pole star the
                          // dipper turns round.
                          PositionedDirectional(
                            end:
                                metrics.paddingEndOf(context) +
                                (metrics.buttonSlot - metrics.decorationSize) /
                                    2,
                            top: metrics.paddingOf(context).top,
                            bottom: metrics.paddingOf(context).bottom,
                            width: metrics.decorationSize,
                            child: OverflowBox(
                              minWidth: metrics.decorationSize,
                              maxWidth: metrics.decorationSize,
                              minHeight: metrics.decorationSize,
                              maxHeight: metrics.decorationSize,
                              child: TweenAnimationBuilder<double>(
                                tween: Tween(end: isStart ? 1 : 0),
                                duration: context.motionDuration(
                                  _morphDuration,
                                ),
                                curve: Curves.easeOutBack,
                                builder: (_, progress, _) => Transform.scale(
                                  scale: 1 + _decorationGrowth * progress,
                                  // Only the halo follows the run time's ticks.
                                  child: Consumer(
                                    builder: (_, ref, _) => PoleStarHalo(
                                      size: metrics.decorationSize,
                                      runTime: isStart
                                          ? ref.watch(runTimeProvider)
                                          : null,
                                      lit: suspended
                                          ? progress * 0.4
                                          : progress,
                                      dark:
                                          colorScheme.brightness ==
                                          Brightness.dark,
                                      field: Color.lerp(
                                        colors.tone,
                                        Color.alphaBlend(
                                          colorScheme.primary.withValues(
                                            alpha: 0.1,
                                          ),
                                          colors.card,
                                        ),
                                        progress.clamp(0, 1),
                                      )!,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                Padding(
                  padding: metrics.padding,
                  child: Row(
                    spacing: metrics.gap,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            header,
                            SizedBox(height: metrics.ipTop),
                            exitRow,
                            if (density.isDesktop)
                              const Spacer()
                            else
                              const SizedBox(height: 16),
                            cellsOf(stacked: false),
                          ],
                        ),
                      ),
                      if (starChart)
                        SizedBox(width: metrics.plateSize)
                      else
                        SizedBox(
                          width: metrics.buttonSlot,
                          child: Center(
                            child: _StartToggle(
                              size: metrics.buttonSize,
                              enabled: hasProfile,
                              running: isStart,
                              suspended: suspended,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

/// The plate sits beside the whole column, centered on the card, as long as
/// the column keeps [_minColumn]: first the plate gives up room down to
/// [_minPlate]. Narrower than that, the title and the address take the full
/// width and the two cells stack beside the plate under them.
class _PhoneStarLayout extends StatelessWidget {
  const _PhoneStarLayout({
    required this.metrics,
    required this.header,
    required this.exitRow,
    required this.cellsOf,
    required this.plateOf,
  });

  static const _minPlate = 112.0;
  static const _minColumn = 176.0;

  final _OutboundMetrics metrics;
  final Widget header;
  final Widget exitRow;
  final Widget Function({required bool stacked}) cellsOf;
  final Widget Function(double size) plateOf;

  @override
  Widget build(BuildContext context) {
    final padding = metrics.paddingOf(context);
    final scale = DashboardDensityScope.scaleOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final room = constraints.maxWidth - padding.horizontal;
        final plate = math.min(
          metrics.plateSize,
          room - metrics.gap - _minColumn * scale,
        );
        Widget besidePlate(double size, List<Widget> children) => Row(
          spacing: metrics.gap,
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: children,
              ),
            ),
            SizedBox.square(dimension: size, child: plateOf(size)),
          ],
        );
        if (plate >= _minPlate) {
          return Padding(
            padding: padding,
            child: besidePlate(plate, [
              header,
              SizedBox(height: metrics.ipTop),
              exitRow,
              const SizedBox(height: 16),
              cellsOf(stacked: false),
            ]),
          );
        }
        return Padding(
          padding: padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              header,
              SizedBox(height: metrics.ipTop),
              exitRow,
              const SizedBox(height: 12),
              besidePlate(_minPlate, [cellsOf(stacked: true)]),
            ],
          ),
        );
      },
    );
  }
}

class _OutboundMetrics {
  const _OutboundMetrics({
    required this.padding,
    required this.gap,
    required this.ipTop,
    required this.cellGap,
    required this.badgeSize,
    required this.ip,
    required this.buttonSize,
    required this.buttonSlot,
    required this.decorationSize,
    required this.plateSize,
  });

  factory _OutboundMetrics.of(DashboardDensity density) => switch (density) {
    DashboardDensity.standard => _OutboundMetrics(
      padding: dashboardCardPadding(density),
      gap: 16,
      ipTop: 10,
      cellGap: 28,
      badgeSize: 48,
      ip: AppTextStyle.title1,
      buttonSize: 104,
      buttonSlot: 120,
      decorationSize: 290,
      plateSize: 196,
    ),
    DashboardDensity.compact => _OutboundMetrics(
      padding: dashboardCardPadding(density),
      gap: 16,
      ipTop: 8,
      cellGap: 22,
      badgeSize: 40,
      ip: AppTextStyle.title2,
      buttonSize: 84,
      buttonSlot: 100,
      decorationSize: 250,
      plateSize: 168,
    ),
    DashboardDensity.mobile => const _OutboundMetrics(
      padding: EdgeInsetsDirectional.fromSTEB(20, 18, 16, 18),
      gap: 10,
      ipTop: 12,
      cellGap: 24,
      badgeSize: 48,
      ip: AppTextStyle.title2,
      buttonSize: 88,
      buttonSlot: 88,
      decorationSize: 204,
      plateSize: 150,
    ),
  };

  final EdgeInsetsGeometry padding;
  final double gap;
  final double ipTop;
  final double cellGap;
  final double badgeSize;
  final AppTextStyle ip;
  final double buttonSize;
  final double buttonSlot;
  final double decorationSize;

  /// The star plate in place of the button and its halo.
  final double plateSize;

  EdgeInsets paddingOf(BuildContext context) =>
      padding.resolve(Directionality.of(context));

  /// The padding on the button's side, the end of the row.
  double paddingEndOf(BuildContext context) =>
      Directionality.of(context) == TextDirection.ltr
      ? paddingOf(context).right
      : paddingOf(context).left;
}

class _ExitRow extends StatelessWidget {
  const _ExitRow({
    required this.info,
    required this.failed,
    required this.loading,
    required this.checking,
    required this.onRefresh,
    required this.quality,
    required this.active,
    required this.metrics,
    required this.large,
  });

  final IpInfo? info;
  final bool failed;
  final bool loading;
  final bool checking;
  final VoidCallback onRefresh;
  final IpQuality? quality;
  final bool active;
  final _OutboundMetrics metrics;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final style = DashboardText.figure(
      context,
      metrics.ip,
      color: active ? colorScheme.onSurface : colorScheme.onSurfaceVariant,
    ).copyWith(letterSpacing: 0);
    final info = this.info;
    final appLocalizations = context.appLocalizations;
    final Widget ip = info != null
        ? Tooltip(
            message: appLocalizations.details(appLocalizations.outboundIp),
            child: FocusRing(
              shape: AppShape.xs,
              standsOff: true,
              child: PressRegion(
                onTap: () => showIpQualitySheet(context, ip: info.ip),
                shape: AppShape.xs,
                overlay: PressRegion.focusOverlay,
                child: _IpText(ip: info.ip, style: style),
              ),
            ),
          )
        : failed
        ? Text(
            appLocalizations.serviceFailed,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style.copyWith(color: colorScheme.error),
          )
        : SkeletonText(width: 140, style: style);
    return Row(
      spacing: 12,
      children: [
        _CountryBadge(
          countryCode: info?.countryCode,
          size: metrics.badgeSize,
          active: active,
          checking: checking,
          onRefresh: onRefresh,
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height:
                    metrics.ip.leading * DashboardDensityScope.scaleOf(context),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: ip,
                ),
              ),
              const SizedBox(height: 4),
              if (failed)
                SizedBox(
                  height: _chipHeight(large),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      appLocalizations.tapIconToRetry,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DashboardText.label(context),
                    ),
                  ),
                )
              else
                _IpChips(quality: quality, loading: loading, large: large),
            ],
          ),
        ),
      ],
    );
  }
}

class _IpText extends ConsumerWidget {
  const _IpText({required this.ip, required this.style});

  final String ip;
  final TextStyle style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hideIp = ref.watch(
      appSettingProvider.select((state) => state.hideIp),
    );
    return DashboardFitText(hideIp ? IpQualityText.mask : ip, style: style);
  }
}

double _chipHeight(bool large) => large ? 28 : 24;

const _chipSkeletonWidths = [48.0, 72.0];

class _IpChips extends StatelessWidget {
  const _IpChips({
    required this.quality,
    required this.loading,
    required this.large,
  });

  final IpQuality? quality;
  final bool loading;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final quality = this.quality;
    final height = _chipHeight(large);
    // Chips that do not fit wrap onto a clipped second line; the details
    // sheet still lists them all.
    return SizedBox(
      height: height,
      child: ClipRect(
        child: Wrap(
          spacing: 6,
          runSpacing: height,
          children: switch (quality) {
            final quality? => [
              DashboardChip(label: quality.type.label(context), large: large),
              if (quality.level case final level?)
                DashboardChip(
                  label:
                      '${context.appLocalizations.ipQualityShort} ${level.label(context)}',
                  tone: switch (level) {
                    IpQualityLevel.good => DashboardChipTone.ok,
                    IpQualityLevel.normal => DashboardChipTone.idle,
                    IpQualityLevel.risky => DashboardChipTone.warn,
                  },
                  large: large,
                ),
            ],
            null when loading => [
              for (final width in _chipSkeletonWidths)
                SkeletonPill(width: width, height: height),
            ],
            null => [
              DashboardChip(
                label: context.appLocalizations.ipTypeUnknown,
                large: large,
              ),
            ],
          },
        ),
      ),
    );
  }
}

const _spinPeriod = Duration(milliseconds: 1500);

/// The exit's flag in a violet ring under the Northern Dipper that checks the
/// exit again when tapped; its stars light up in turn while it is checked.
class _CountryBadge extends StatefulWidget {
  const _CountryBadge({
    required this.countryCode,
    required this.size,
    required this.active,
    required this.checking,
    required this.onRefresh,
  });

  final String? countryCode;
  final double size;
  final bool active;
  final bool checking;
  final VoidCallback onRefresh;

  @override
  State<_CountryBadge> createState() => _CountryBadgeState();
}

class _CountryBadgeState extends State<_CountryBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _turns = AnimationController(
    vsync: this,
    duration: _spinPeriod,
  );
  var _hovered = false;
  var _focused = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _spin();
  }

  @override
  void didUpdateWidget(_CountryBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.checking != widget.checking) {
      _spin();
    }
  }

  @override
  void dispose() {
    _turns.dispose();
    super.dispose();
  }

  void _spin() {
    if (context.disableAnimations) {
      _turns.value = 0;
    } else if (widget.checking) {
      _turns.repeat();
    } else {
      // The stars are all at rest every whole turn, so it stops on the
      // next.
      final rest = _turns.value.ceilToDouble();
      _turns.animateTo(rest, duration: _spinPeriod * (rest - _turns.value));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final foreground = widget.active
        ? colorScheme.onSurface
        : colorScheme.onSurfaceVariant;
    final enabled = !widget.checking;
    final size = widget.size;
    final code = widget.countryCode;
    final hasFlag = code != null && code.isNotEmpty;
    final flagSize = size * starFlagExtent;
    final tooltip = context.appLocalizations.retry;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: tooltip,
        child: PressRegion(
          onTap: enabled ? widget.onRefresh : null,
          onHover: (value) => setState(() => _hovered = value),
          onFocusChange: (value) => setState(() => _focused = value),
          child: ElasticPress(
            enabled: enabled,
            child: AnimatedBuilder(
              animation: _turns,
              builder: (_, child) => StarBadge(
                size: size,
                dark: colorScheme.brightness == Brightness.dark,
                flag: hasFlag,
                overlay: enabled && _hovered
                    ? foreground.withValues(alpha: 0.08)
                    : null,
                rotation: _turns.value * 2 * math.pi,
                ring: _focused ? focusRingSide(colorScheme) : null,
                child: child,
              ),
              child: !hasFlag
                  ? GlyphIcon(
                      AppGlyphs.proxies,
                      size: size * 0.42,
                      color: foreground,
                    )
                  : Semantics(
                      label: code.toUpperCase(),
                      excludeSemantics: true,
                      child: _RoundFlag(code: code, size: flagSize),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The flag of [code] laid out for a circle, so that all of it shows on the
/// badge's disc; codes without one fall back to the Twemoji flag, cropped to
/// cover the disc.
class _RoundFlag extends StatelessWidget {
  const _RoundFlag({required this.code, required this.size});

  final String code;
  final double size;

  static final _twoLetters = RegExp(r'^[a-z]{2}$');

  @override
  Widget build(BuildContext context) {
    final lower = code.toLowerCase();
    if (!_twoLetters.hasMatch(lower)) {
      return _emoji(context);
    }
    return SvgPicture.asset(
      'assets/images/flags/$lower.svg',
      width: size,
      height: size,
      excludeFromSemantics: true,
      errorBuilder: (context, _, _) => _emoji(context),
    );
  }

  Widget _emoji(BuildContext context) {
    // Tall enough that the flag covers the disc.
    final glyph = size * 1.22;
    return OverflowBox(
      maxWidth: double.infinity,
      maxHeight: double.infinity,
      // Twemoji draws its flags a little above the middle of the line; the
      // nudge centers it on the disc.
      child: Transform.translate(
        offset: Offset(0, glyph * 0.05),
        child: Text(
          code.countryFlagEmoji,
          maxLines: 1,
          textScaler: TextScaler.noScaling,
          style: AppTextStyle.custom(
            context,
            size: glyph,
            leading: glyph,
          ).copyWith(fontFamily: FontFamily.twEmoji.value),
        ),
      ),
    );
  }
}

class _Cells extends StatelessWidget {
  const _Cells({
    required this.quality,
    required this.loading,
    required this.active,
    required this.gap,
    this.stacked = false,
  });

  final IpQuality? quality;
  final bool loading;
  final bool active;
  final double gap;
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    final organization = switch (quality) {
      IpQuality(organization: final name?) when name.isNotEmpty => name,
      IpQuality(asn: final asn?) => 'AS$asn',
      _ => null,
    };
    final runTime = _Cell(
      label: appLocalizations.runTime,
      value: active ? const _RunTimeValue() : const _Placeholder(),
    );
    final network = _Cell(
      label: appLocalizations.ipOrganization,
      value: organization != null
          ? _CellText(organization)
          : loading
          ? SkeletonText(width: 96, style: _cellStyle(context))
          : const _Placeholder(),
    );
    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: gap,
        children: [runTime, network],
      );
    }
    return Row(
      spacing: gap,
      children: [
        runTime,
        Flexible(child: network),
      ],
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({required this.label, required this.value});

  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: DashboardText.label(context),
        ),
        const SizedBox(height: 2),
        value,
      ],
    );
  }
}

TextStyle _cellStyle(BuildContext context) =>
    AppTextStyle.subheadline.of(context, emphasized: true).toTabular;

class _CellText extends StatelessWidget {
  const _CellText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: _cellStyle(context),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder();

  @override
  Widget build(BuildContext context) {
    return Text('—', maxLines: 1, style: _cellStyle(context));
  }
}

class _RunTimeValue extends ConsumerWidget {
  const _RunTimeValue();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _CellText(getTimeText(ref.watch(runTimeProvider)));
  }
}

const _morphDuration = Duration(milliseconds: 450);
const _stateDuration = Duration(milliseconds: 150);

final _startMorph = Morph(MaterialShapes.circle, MaterialShapes.cookie9Sided);

Path _morphPath(double progress) => _startMorph.toPath(progress: progress);

double _morphTurn(double progress) => progress * 2 * math.pi / 9;

/// A circle with a play glyph while stopped that grows the cookie-9 of a
/// running tunnel, the way the M3 Expressive loader morphs between shapes.
class _StartToggle extends ConsumerStatefulWidget {
  const _StartToggle({
    required this.size,
    required this.enabled,
    required this.running,
    required this.suspended,
  });

  final double size;
  final bool enabled;
  final bool running;
  final bool suspended;

  @override
  ConsumerState<_StartToggle> createState() => _StartToggleState();
}

class _StartToggleState extends ConsumerState<_StartToggle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _morphDuration,
    value: widget.running ? 1 : 0,
  );
  late final CurvedAnimation _progress = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutBack,
    reverseCurve: Curves.easeInCubic,
  );
  var _hovered = false;
  var _pressed = false;
  var _focused = false;

  /// The M3 state layer, painted inside the shape: the card's decoration
  /// covers the button, so ink on the card would never show.
  double get _overlay => !widget.enabled
      ? 0
      : _focused
      ? 0.1
      : _hovered
      ? 0.08
      : 0;

  @override
  void didUpdateWidget(_StartToggle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.running != widget.running) {
      widget.running ? _controller.forward() : _controller.reverse();
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    ref.read(commonActionProvider.notifier).toggleRunning();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final appLocalizations = context.appLocalizations;
    final glass = LiquidGlassScope.of(context);
    final size = widget.size;
    final enabled = widget.enabled;
    final fill = enabled
        ? colorScheme.primary
        : DashboardColors.of(context).tone2;
    final ink = enabled ? colorScheme.onPrimary : colorScheme.onSurfaceVariant;
    final tooltip = widget.suspended
        ? appLocalizations.suspended
        : widget.running
        ? appLocalizations.stop
        : appLocalizations.start;
    final stateDuration = context.motionDuration(_stateDuration);
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: tooltip,
        child: PressRegion(
          onTap: enabled ? _toggle : null,
          onHover: (value) => setState(() => _hovered = value),
          onPressChange: (value) => setState(() => _pressed = value),
          onFocusChange: (value) => setState(() => _focused = value),
          child: ElasticPress(
            enabled: enabled,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: _overlay),
              duration: stateDuration,
              builder: (_, overlay, child) => AnimatedBuilder(
                animation: _progress,
                builder: (_, child) {
                  final progress = _progress.value;
                  final color = Color.alphaBlend(
                    ink.withValues(alpha: overlay),
                    fill,
                  );
                  return CustomPaint(
                    painter: _MorphPainter(
                      progress: progress,
                      color: glass ? null : color,
                      shadow: enabled
                          ? colorScheme.primary.withValues(alpha: 0.3)
                          : Colors.transparent,
                      ring: _focused
                          ? focusRingSide(colorScheme, standsOff: true)
                          : null,
                    ),
                    child: glass
                        ? ClipPath(
                            clipper: _MorphClipper(progress),
                            child: LiquidGlass(
                              style: LiquidGlassStyle.tinted(
                                colorScheme,
                                color,
                              ),
                              pressed: _pressed,
                              child: child,
                            ),
                          )
                        : child,
                  );
                },
                child: child,
              ),
              child: SizedBox.square(
                dimension: size,
                child: Center(
                  child: widget.suspended
                      ? GlyphIcon(
                          AppGlyphs.wifiOff,
                          size: size * 0.34,
                          color: ink,
                          fill: 1,
                        )
                      : TweenAnimationBuilder<double>(
                          tween: Tween(end: widget.running ? 1 : 0),
                          duration: _morphDuration,
                          curve: Curves.easeOutBack,
                          builder: (_, progress, _) => GlyphIcon(
                            AppGlyphs.playPause(progress),
                            size: size * 0.34,
                            color: ink,
                            fill: 1,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Fills the morph, or with no [color] leaves its inside to glass and casts
/// [shadow] only outside it, as one under glass would show through.
class _MorphPainter extends CustomPainter {
  const _MorphPainter({
    required this.progress,
    required this.color,
    required this.shadow,
    required this.ring,
  });

  static const _shadowOffset = Offset(0, 6);
  static const _shadowBlur = 14.0;

  final double progress;
  final Color? color;
  final Color shadow;
  final BorderSide? ring;

  @override
  void paint(Canvas canvas, Size size) {
    final path = _morphPath(progress);
    final color = this.color;
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..rotate(_morphTurn(progress))
      ..scale(size.width, size.height)
      ..translate(-0.5, -0.5);
    if (shadow.a > 0) {
      canvas.save();
      if (color == null) {
        canvas.clipPath(
          Path()
            ..fillType = PathFillType.evenOdd
            ..addRect(const Rect.fromLTRB(-1, -1, 2, 2))
            ..addPath(path, Offset.zero),
        );
      }
      canvas
        ..translate(
          _shadowOffset.dx / size.width,
          _shadowOffset.dy / size.height,
        )
        ..drawPath(
          path,
          Paint()
            ..color = shadow
            ..maskFilter = MaskFilter.blur(
              BlurStyle.normal,
              _shadowBlur / 2 / size.width,
            ),
        )
        ..restore();
    }
    if (color != null) {
      canvas.drawPath(path, Paint()..color = color);
    }
    if (ring case final ring?) {
      strokeUnitShape(canvas, path, size.width, ring);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MorphPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.shadow != shadow ||
      oldDelegate.ring != ring;
}

class _MorphClipper extends CustomClipper<Path> {
  const _MorphClipper(this.progress);

  final double progress;

  @override
  Path getClip(Size size) {
    final transform =
        Matrix4.translationValues(size.width / 2, size.height / 2, 0)
          ..rotateZ(_morphTurn(progress))
          ..scaleByDouble(size.width, size.height, 1, 1)
          ..translateByDouble(-0.5, -0.5, 0, 1);
    return _morphPath(progress).transform(transform.storage);
  }

  @override
  bool shouldReclip(_MorphClipper oldClipper) =>
      oldClipper.progress != progress;
}
