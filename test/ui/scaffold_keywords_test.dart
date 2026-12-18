import 'package:fl_clash/ui/ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';

void main() {
  testWidgets('keywords stand under the bar with their caption and come '
      'off one by one', (tester) async {
    final keywords = ValueNotifier<List<ScaffoldKeyword>>([]);
    addTearDown(keywords.dispose);
    void remove(Object key) => keywords.value = [
      for (final keyword in keywords.value)
        if (keyword.key != key) keyword,
    ];
    keywords.value = [
      for (final word in ['alpha', 'beta'])
        ScaffoldKeyword(key: word, label: word, onDeleted: () => remove(word)),
    ];
    await tester.pumpWidget(
      TestApp(
        wrapInProviderScope: true,
        child: Scaffold(
          title: 'Page',
          keywords: keywords,
          keywordsCaption: const Text('two words'),
          body: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('alpha'), findsOneWidget);
    expect(find.text('beta'), findsOneWidget);
    expect(find.text('two words'), findsOneWidget);

    keywords.value.first.onDeleted();
    await tester.pumpAndSettle();
    expect(find.text('alpha'), findsNothing);
    expect(find.text('beta'), findsOneWidget);

    keywords.value = [];
    await tester.pumpAndSettle();
    expect(find.text('beta'), findsNothing);
    expect(find.text('two words'), findsNothing);
  });
}
