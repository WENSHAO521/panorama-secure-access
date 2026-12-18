import 'package:fl_clash/ui/ui.dart';
import 'package:fl_clash/views/dashboard/widgets/live_status.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/test_app.dart';

void main() {
  Future<BuildContext> pump(WidgetTester tester, {required bool star}) async {
    late BuildContext captured;
    await tester.pumpWidget(
      TestApp(
        child: StarChartScope(
          enabled: star,
          child: Builder(
            builder: (context) {
              captured = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
    return captured;
  }

  testWidgets('the star-chart look mutes a status fill to its container', (
    tester,
  ) async {
    final context = await pump(tester, star: true);
    final scheme = context.colorScheme;
    expect(starStatusTone(context, scheme.errorFill, scheme.onErrorFill), (
      scheme.errorContainer,
      scheme.onErrorContainer,
    ));
    expect(starStatusTone(context, scheme.warningFill, scheme.onWarningFill), (
      scheme.warningContainer,
      scheme.onWarningContainer,
    ));
    expect(starStatusTone(context, scheme.successFill, scheme.onSuccessFill), (
      scheme.successContainer,
      scheme.onSuccessContainer,
    ));
    expect(starStatusTone(context, scheme.primary, scheme.onPrimary), (
      scheme.primary,
      scheme.onPrimary,
    ));
  });

  testWidgets('off the star-chart look a status keeps its fill', (
    tester,
  ) async {
    final context = await pump(tester, star: false);
    final scheme = context.colorScheme;
    expect(starStatusTone(context, scheme.errorFill, scheme.onErrorFill), (
      scheme.errorFill,
      scheme.onErrorFill,
    ));
  });
}
