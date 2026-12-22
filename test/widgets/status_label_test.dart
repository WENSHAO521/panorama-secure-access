import 'package:clock/clock.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';

void main() {
  final scheme = seededColorScheme(
    seedColor: const Color(0xFF9A6F1E),
    brightness: Brightness.light,
  );

  test('a subscription warns when its traffic is nearly used', () {
    expect(scheme.usageColor(0.89), scheme.primary);
    expect(scheme.usageColor(0.9), scheme.warning);
    expect(scheme.usageColor(1), scheme.error);
  });

  test('a subscription warns in its last week', () {
    final now = DateTime(2026, 12, 22);
    withClock(Clock.fixed(now), () {
      Color at(Duration left) => scheme.expiryColor(now.add(left));
      expect(at(const Duration(days: 8)), scheme.primary);
      expect(at(const Duration(days: 7)), scheme.warning);
      expect(at(const Duration(hours: -1)), scheme.error);
    });
  });

  testWidgets('a group type reads in words and a protocol as it is', (
    tester,
  ) async {
    late BuildContext context;
    await tester.pumpWidget(
      TestApp(
        locale: const Locale('zh', 'CN'),
        child: Builder(
          builder: (value) {
            context = value;
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    final l10n = context.appLocalizations;
    expect(outboundTypeLabel(l10n, 'Selector'), '手动选择');
    expect(outboundTypeLabel(l10n, 'URLTest'), '自动选择');
    expect(outboundTypeLabel(l10n, 'Hysteria2'), 'Hysteria2');
  });
}
