import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_ui/prism_ui.dart' as prism show ListHeader, Switch;

import '../helpers/test_app.dart';

IconButtonData _action(String tooltip) =>
    IconButtonData(glyph: Glyphs.sort, tooltip: tooltip, onPressed: () {});

class _Page extends StatefulWidget {
  const _Page();

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  var _on = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      title: 'Page',
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: generateSection(
              title: 'Switches',
              actions: [_action('a'), _action('b'), _action('c')],
              footer: 'Footer',
              items: [
                ListItem.toggle(
                  leading: const GlyphIcon(Glyphs.sort),
                  title: const Text('Toggle'),
                  value: _on,
                  onChanged: (value) => setState(() => _on = value),
                ),
                const ListItem(
                  leading: GlyphIcon(Glyphs.sort),
                  title: Text('Plain'),
                ),
              ],
            ),
          ),
          SliverToBoxAdapter(
            child: generateSection(items: [const ListItem(title: Text('Gap'))]),
          ),
          SliverToBoxAdapter(
            child: generateAnimatedSection(
              title: 'Animated',
              footer: 'Animated footer',
              items: [const ListItem(key: ValueKey(1), title: Text('A'))],
            ),
          ),
          generateSliverSection<int>(
            title: 'Sliver',
            footer: 'Sliver footer',
            items: const [1, 2],
            itemBuilder: (item) => ListItem(title: Text('Row $item')),
          ),
          generateSliverSection<int>(
            items: const [3],
            itemBuilder: (item) => ListItem(title: Text('Row $item')),
          ),
          generateSliverSection<int>(
            items: const [],
            itemBuilder: (item) => ListItem(title: Text('Row $item')),
          ),
          const SliverToBoxAdapter(
            child: ListHeader(title: 'Trailing', trailing: Text('T')),
          ),
          const SliverToBoxAdapter(
            child: Switch(value: true, onChanged: null, semanticLabel: 'Off'),
          ),
        ],
      ),
    );
  }
}

Future<void> _pump(
  WidgetTester tester, {
  required bool enabled,
  bool lit = false,
  Brightness brightness = Brightness.dark,
}) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final theme = ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: StarChartColors.gold,
      brightness: brightness,
    ).toStarChart(),
  );
  final container = ProviderContainer();
  addTearDown(container.dispose);
  globalState.container = container;
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: TestApp(
        theme: theme,
        darkTheme: theme,
        themeMode: brightness == Brightness.dark
            ? ThemeMode.dark
            : ThemeMode.light,
        child: StarChartScope(enabled: enabled, lit: lit, child: const _Page()),
      ),
    ),
  );
  await tester.pump(const Duration(seconds: 2));
}

double _contrast(Color a, Color b) {
  final first = a.computeLuminance();
  final second = b.computeLuminance();
  return (math.max(first, second) + 0.05) / (math.min(first, second) + 0.05);
}

bool _framed(Decoration decoration) => decoration is StarFrameDecoration;

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('dresses a page in the star chart look, $brightness', (
      tester,
    ) async {
      await _pump(tester, enabled: true, lit: true, brightness: brightness);

      expect(find.byType(StarChartBackdrop), findsOneWidget);
      expect(
        tester.widget<StarChartBackdrop>(find.byType(StarChartBackdrop)).lit,
        isTrue,
      );
      expect(find.byType(prism.ListHeader), findsNothing);
      expect(find.byType(prism.Switch), findsNothing);
      expect(find.byType(YaoSwitch), findsNWidgets(2));
      expect(
        find.byWidgetPredicate(
          (widget) => widget is DecoratedBox && _framed(widget.decoration),
        ),
        findsNWidgets(3),
      );
      expect(
        find.byWidgetPredicate(
          (widget) => widget is DecoratedSliver && _framed(widget.decoration),
        ),
        findsNWidgets(2),
      );
      for (final text in ['Footer', 'Animated footer', 'Sliver footer']) {
        expect(find.text(text), findsOneWidget);
      }
      final title = tester.widget<Text>(find.text('Switches'));
      expect(title.style?.fontFamily, starChartSerifOf(null).first);
      expect(
        title.style?.color,
        tester.element(find.text('Switches')).colorScheme.primary,
      );

      final toggle = find.byType(YaoSwitch).first;
      expect(tester.widget<YaoSwitch>(toggle).value, isFalse);
      await tester.tap(toggle);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.widget<YaoSwitch>(toggle).value, isTrue);

      expect(tester.takeException(), isNull);
    });
  }

  test('a title takes serif faces of one Han variant', () {
    const variants = ['SC', 'TC', 'JP', 'KR'];
    for (final (locale, variant) in const [
      (null, 'SC'),
      (Locale('en'), 'SC'),
      (Locale('zh'), 'SC'),
      (Locale('zh', 'CN'), 'SC'),
      (Locale('zh', 'TW'), 'TC'),
      (
        Locale.fromSubtags(
          languageCode: 'zh',
          scriptCode: 'Hans',
          countryCode: 'HK',
        ),
        'SC',
      ),
      (Locale('ja'), 'JP'),
      (Locale('ko'), 'KR'),
    ]) {
      final faces = starChartSerifOf(locale);
      expect(faces, contains('Noto Serif $variant'), reason: '$locale');
      for (final other in variants.where((other) => other != variant)) {
        expect(faces.where((face) => face.endsWith(' $other')), isEmpty);
      }
    }
  });

  test('only Android and Linux end in a generic serif', () {
    for (final platform in TargetPlatform.values) {
      debugDefaultTargetPlatformOverride = platform;
      final faces = starChartSerifOf(const Locale('zh'));
      debugDefaultTargetPlatformOverride = null;
      expect(
        faces.contains('serif'),
        platform == TargetPlatform.android || platform == TargetPlatform.linux,
      );
    }
  });

  for (final brightness in Brightness.values) {
    test('text keeps 4.5:1 on the $brightness palette', () {
      final scheme = appColorScheme(
        seedColor: StarChartColors.goldInk,
        brightness: brightness,
        style: AppColorStyle.xingGuan,
      );
      final dark = brightness == Brightness.dark;
      final page = dark ? scheme.surface : scheme.surfaceContainer;
      final card = dark ? scheme.surfaceContainer : scheme.surfaceBright;
      final pairs = {
        'primary on page': (scheme.primary, page),
        'primary on card': (scheme.primary, card),
        'text on primary': (scheme.onPrimary, scheme.primary),
        'label on page': (scheme.onSurfaceVariant, page),
        'label on card': (scheme.onSurfaceVariant, card),
        'error on page': (scheme.error, page),
        'error on card': (scheme.error, card),
      };
      for (final MapEntry(key: name, value: (text, ground)) in pairs.entries) {
        expect(
          _contrast(text, ground),
          greaterThanOrEqualTo(4.5),
          reason: name,
        );
      }
    });
  }

  for (final brightness in Brightness.values) {
    test('text keeps 4.5:1 over the $brightness backdrop', () async {
      final scheme = appColorScheme(
        seedColor: StarChartColors.goldInk,
        brightness: brightness,
        style: AppColorStyle.xingGuan,
      );
      const size = Size(390, 844);
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)
        ..drawColor(
          brightness == Brightness.dark
              ? scheme.surface
              : scheme.surfaceContainer,
          BlendMode.src,
        );
      StarChartBackdropPainter(
        brightness: brightness,
        lit: 1,
      ).paint(canvas, size);
      final image = await recorder.endRecording().toImage(390, 844);
      final pixels = (await image.toByteData())!;
      image.dispose();
      for (final (name, text) in [
        ('primary', scheme.primary),
        ('label', scheme.onSurfaceVariant),
      ]) {
        var low = 0;
        for (var i = 0; i < pixels.lengthInBytes; i += 4) {
          final ground = Color.fromARGB(
            255,
            pixels.getUint8(i),
            pixels.getUint8(i + 1),
            pixels.getUint8(i + 2),
          );
          if (_contrast(text, ground) < 4.5) low++;
        }
        // Stars and ridge lines are thin; a mountain's fill is not.
        expect(low / (size.width * size.height), lessThan(0.02), reason: name);
      }
    });
  }

  testWidgets('keeps prism_ui widgets with the look off', (tester) async {
    await _pump(tester, enabled: false);

    expect(find.byType(StarChartBackdrop), findsNothing);
    expect(find.byType(YaoSwitch), findsNothing);
    expect(find.byType(prism.Switch), findsNWidgets(2));
    expect(find.byType(prism.ListHeader), findsNWidgets(4));
    expect(
      find.byWidgetPredicate(
        (widget) =>
            (widget is DecoratedBox && _framed(widget.decoration)) ||
            (widget is DecoratedSliver && _framed(widget.decoration)),
      ),
      findsNothing,
    );
  });

  testWidgets('a widget that reads only enabled ignores lit', (tester) async {
    var builds = 0;
    final child = Builder(
      builder: (context) {
        builds++;
        return Text(
          '${StarChartScope.of(context)}',
          textDirection: TextDirection.ltr,
        );
      },
    );
    Widget scope({required bool lit}) =>
        StarChartScope(enabled: true, lit: lit, child: child);
    await tester.pumpWidget(scope(lit: false));
    await tester.pumpWidget(scope(lit: true));
    expect(builds, 1);
  });

  test('frames compare by radius and color', () {
    final a = StarFrameDecoration(
      radius: AppRadius.all(AppCorner.xl),
      color: StarChartColors.gold,
    );
    final b = StarFrameDecoration(
      radius: AppRadius.all(AppCorner.xl),
      color: StarChartColors.gold,
    );
    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(
      a,
      isNot(
        StarFrameDecoration(
          radius: AppRadius.all(AppCorner.md),
          color: StarChartColors.gold,
        ),
      ),
    );
  });

  test('the backdrop painter repaints on what it draws from', () {
    const painter = StarChartBackdropPainter(
      brightness: Brightness.dark,
      lit: 0,
    );
    expect(painter.shouldRepaint(painter), isFalse);
    expect(
      painter.shouldRepaint(
        const StarChartBackdropPainter(brightness: Brightness.dark, lit: 1),
      ),
      isTrue,
    );
  });

  group('backdrop at rest', () {
    setUp(StarChartBackdropRasterPainter.clearCache);
    tearDown(StarChartBackdropRasterPainter.clearCache);

    CustomPainter? backdropPainter(WidgetTester tester) => tester
        .widget<CustomPaint>(
          find.descendant(
            of: find.byType(StarChartBackdrop),
            matching: find.byType(CustomPaint),
          ),
        )
        .painter;

    testWidgets('draws one shared image, and live while it lights', (
      tester,
    ) async {
      await _pump(tester, enabled: true, lit: false);
      expect(backdropPainter(tester), isA<StarChartBackdropRasterPainter>());
      expect(StarChartBackdropRasterPainter.cachedCount, 1);

      await _pump(tester, enabled: true, lit: true);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: globalState.container,
          child: const TestApp(
            child: StarChartScope(enabled: true, child: _Page()),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(backdropPainter(tester), isA<StarChartBackdropPainter>());

      await tester.pump(const Duration(seconds: 2));
      expect(backdropPainter(tester), isA<StarChartBackdropRasterPainter>());
      expect(
        StarChartBackdropRasterPainter.cachedCount,
        lessThanOrEqualTo(StarChartBackdropRasterPainter.cacheSize),
      );
    });

    test('holds at most two images and reuses the one it has', () {
      void paintAt(Size size, {double lit = 1, double ratio = 3}) {
        final recorder = ui.PictureRecorder();
        StarChartBackdropRasterPainter(
          brightness: Brightness.dark,
          lit: lit,
          pixelRatio: ratio,
        ).paint(Canvas(recorder), size);
        recorder.endRecording().dispose();
      }

      paintAt(Size.zero);
      expect(StarChartBackdropRasterPainter.cachedCount, 0);

      paintAt(const Size(40, 80));
      paintAt(const Size(40, 80));
      expect(StarChartBackdropRasterPainter.cachedCount, 1);

      paintAt(const Size(40, 80), lit: 0);
      paintAt(const Size(60, 80), ratio: 1);
      expect(StarChartBackdropRasterPainter.cachedCount, 2);
    });

    test('repaints on what it draws from', () {
      const painter = StarChartBackdropRasterPainter(
        brightness: Brightness.dark,
        lit: 1,
        pixelRatio: 2,
      );
      expect(painter.shouldRepaint(painter), isFalse);
      for (final other in const [
        StarChartBackdropRasterPainter(
          brightness: Brightness.light,
          lit: 1,
          pixelRatio: 2,
        ),
        StarChartBackdropRasterPainter(
          brightness: Brightness.dark,
          lit: 0,
          pixelRatio: 2,
        ),
        StarChartBackdropRasterPainter(
          brightness: Brightness.dark,
          lit: 1,
          pixelRatio: 3,
        ),
      ]) {
        expect(painter.shouldRepaint(other), isTrue);
      }
    });
  });
}
