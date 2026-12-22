import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';
import '../helpers/host_scaffold.dart';

void main() {
  Rect rowRect(WidgetTester tester, String title) =>
      tester.getRect(find.widgetWithText(DecorationListItem, title));

  testWidgets('a section without a title keeps the space a title stands in', (
    tester,
  ) async {
    await tester.pumpWidget(
      TestApp(
        child: HostScaffold(
          body: ListView(
            padding: EdgeInsets.zero,
            children: [
              generateSection(
                items: [const DecorationListItem(title: Text('first'))],
                footer: 'note',
              ),
              generateSection(
                items: [const DecorationListItem(title: Text('second'))],
              ),
              generateSection(
                items: [const DecorationListItem(title: Text('third'))],
              ),
            ],
          ),
        ),
      ),
    );

    final context = tester.element(find.byType(ListView));
    final gap = listHeaderPaddingOf(context).top;
    expect(rowRect(tester, 'first').top, gap);
    expect(
      rowRect(tester, 'second').top,
      tester.getRect(find.byType(ListFooter)).bottom + gap,
    );
    expect(
      rowRect(tester, 'third').top,
      rowRect(tester, 'second').bottom + gap,
    );
  });

  Future<void> pumpSections(WidgetTester tester, List<Widget> children) =>
      tester.pumpWidget(
        TestApp(
          child: HostScaffold(body: SectionsView(children: children)),
        ),
      );

  Widget section(String row, {String? title}) => generateSection(
    title: title,
    items: [DecorationListItem(title: Text(row))],
  );

  testWidgets('a page starts at its first title or its untitled card', (
    tester,
  ) async {
    await pumpSections(tester, [section('titled', title: 'title')]);
    final context = tester.element(find.byType(ListView));
    final top = context.contentTopPadding;
    expect(tester.getRect(find.text('title')).top, top);

    await pumpSections(tester, [section('bare')]);

    expect(rowRect(tester, 'bare').top, top);
  });

  testWidgets('a nested column only drops its opening gap', (tester) async {
    await pumpSections(tester, [
      SectionColumn(children: [section('first'), section('second')]),
      section('third'),
    ]);
    final context = tester.element(find.byType(ListView));
    final gap = listHeaderPaddingOf(context).top;

    expect(rowRect(tester, 'first').top, context.contentTopPadding);
    expect(
      rowRect(tester, 'second').top,
      rowRect(tester, 'first').bottom + gap,
    );
    expect(
      rowRect(tester, 'third').top,
      rowRect(tester, 'second').bottom + gap,
    );
  });

  testWidgets('a banner sits directly above the opening section', (
    tester,
  ) async {
    const banner = SizedBox(height: 32);
    await tester.pumpWidget(
      TestApp(
        child: HostScaffold(
          body: SectionsView(banner: banner, children: [section('box')]),
        ),
      ),
    );
    final top = tester.element(find.byWidget(banner)).contentTopPadding;
    expect(tester.getTopLeft(find.byWidget(banner)).dy, top);
    expect(rowRect(tester, 'box').top, top + 32);

    await tester.pumpWidget(
      TestApp(
        child: HostScaffold(
          body: CustomScrollView(
            slivers: [
              SliverSections(
                banner: banner,
                slivers: [
                  SliverToBoxAdapter(child: section('first')),
                  SliverList.list(children: [section('next')]),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    expect(rowRect(tester, 'first').top, top + 32);
    final gap = listHeaderPaddingOf(tester.element(find.byWidget(banner))).top;
    expect(rowRect(tester, 'next').top, rowRect(tester, 'first').bottom + gap);
  });

  testWidgets('sections among slivers land where a page of them does', (
    tester,
  ) async {
    await pumpSections(tester, [section('box')]);
    final box = rowRect(tester, 'box').top;

    await tester.pumpWidget(
      TestApp(
        child: HostScaffold(
          body: CustomScrollView(
            slivers: [
              SliverSections(
                slivers: [SliverToBoxAdapter(child: section('sliver'))],
              ),
            ],
          ),
        ),
      ),
    );

    expect(rowRect(tester, 'sliver').top, box);
  });

  testWidgets('a group under its caller\'s header keeps no space of its own', (
    tester,
  ) async {
    await tester.pumpWidget(
      TestApp(
        child: HostScaffold(
          body: Column(
            children: [
              generateGroup([const DecorationListItem(title: Text('row'))]),
            ],
          ),
        ),
      ),
    );

    expect(rowRect(tester, 'row').top, 0);
  });
}
