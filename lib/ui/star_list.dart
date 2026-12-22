import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart'
    hide
        DecorationListItem,
        InfoHeader,
        ListFooter,
        ListHeader,
        SelectedDecorationListItem,
        generateAnimatedSection,
        generateGroup,
        generateSection,
        generateSliverSection;
import 'package:prism_ui/prism_ui.dart'
    as prism
    show
        DecorationListItem,
        InfoHeader,
        ListFooter,
        ListHeader,
        SelectedDecorationListItem,
        generateGroup;

import 'star_card.dart';
import 'star_chart.dart';

/// prism_ui's section title; under the star-chart look a serif title in gilt
/// with a ruled line running from it, as a letter paper's heading.
class ListHeader extends StatelessWidget {
  const ListHeader({
    super.key,
    required this.title,
    this.caption,
    this.padding,
    this.actions = const [],
    this.trailing,
  });

  static const _actionSize = TonalButtonSize.section;
  static const _actionsGap = 6.0;

  final String title;

  /// Sits under [title], and the actions center against the two together.
  final String? caption;
  final List<IconButtonData> actions;
  final Widget? trailing;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    // TODO(star-chart): draw the caption in the ruled heading too.
    if (!StarChartScope.of(context) || caption != null) {
      return prism.ListHeader(
        title: title,
        caption: caption,
        padding: padding,
        actions: actions,
        trailing: trailing,
      );
    }
    final inset = padding ?? listHeaderPaddingOf(context);
    final style = AppTextStyle.headline.of(context);
    final lineHeight = MeasureScope.of(
      context,
    ).textHeight(AppTextStyle.headline);
    final overhang = (_actionSize.button - lineHeight) / 2;
    final brightness = context.colorScheme.brightness;
    final grouped = actions.length > 1 ? actions.take(2) : null;
    final gap = math.max(0.0, inset.top - overhang);
    final header = Padding(
      padding: EdgeInsets.fromLTRB(
        inset.left,
        0,
        inset.right,
        math.max(_actionsGap, inset.bottom - overhang),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: _actionSize.button),
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => Row(
                  spacing: 12,
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: constraints.maxWidth * 0.8,
                      ),
                      child: Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: StarChartScope.titleOf(
                          context,
                          style,
                        ).copyWith(color: StarChartColors.giltOf(brightness)),
                      ),
                    ),
                    Expanded(
                      child: Container(
                        height: 0.8,
                        color: StarChartColors.hairlineOf(brightness),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            ?trailing,
            if (actions.isNotEmpty)
              TonalButtonTheme(
                size: _actionSize,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: appBarActionSpace,
                  children: [
                    if (grouped != null)
                      TonalButtonGroup(
                        size: _actionSize,
                        children: [
                          for (final data in grouped)
                            AppBarActionButton(data: data),
                        ],
                      ),
                    for (final data in actions.skip(grouped?.length ?? 0))
                      ElasticPress(
                        enabled: !data.isLoading && data.onPressed != null,
                        child: AppBarActionButton(data: data),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
    final room = inset.top;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // prism_ui collapses this gap for a container's first section.
        if (room > 0)
          ClipRect(
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: gap / room,
              child: const ListSectionGap(),
            ),
          ),
        header,
      ],
    );
  }
}

/// prism_ui's header over a page's block; under the star-chart look the same
/// ruled heading as [ListHeader], so one page never mixes the two.
class InfoHeader extends StatelessWidget {
  const InfoHeader({
    super.key,
    required this.info,
    this.padding,
    this.actions = const [],
  });

  final Info info;
  final EdgeInsets? padding;
  final List<IconButtonData> actions;

  @override
  Widget build(BuildContext context) {
    if (!StarChartScope.of(context)) {
      return prism.InfoHeader(info: info, padding: padding, actions: actions);
    }
    final inset = listHeaderPaddingOf(context);
    final margin = context.listInsets.margin;
    return ListHeader(
      title: info.label,
      actions: actions,
      padding:
          padding ??
          inset.copyWith(
            left: inset.left + margin,
            right: inset.right + margin,
            bottom: 0,
          ),
    );
  }
}

/// prism_ui's footnote; under the star-chart look the next section keeps its
/// whole gap, or its ruled heading reads as part of the footnote.
class ListFooter extends StatelessWidget {
  const ListFooter({super.key, required this.text, this.last = false});

  final String text;
  final bool last;

  @override
  Widget build(BuildContext context) =>
      prism.ListFooter(text: text, last: last || StarChartScope.of(context));
}

StarFrameDecoration _groupFrameOf(BuildContext context) => StarFrameDecoration(
  radius: AppRadius.all(AppCorner.xl),
  color: StarChartColors.hairlineOf(context.colorScheme.brightness),
);

/// prism_ui's grouped rows, framed under the star-chart look.
Widget generateGroup(Iterable<Widget> items) =>
    _StarGroup(child: prism.generateGroup(items));

class _StarGroup extends StatelessWidget {
  const _StarGroup({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!StarChartScope.of(context)) {
      return child;
    }
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: _groupFrameOf(context),
      child: _FramedGroup(child: child),
    );
  }
}

Widget generateSection({
  String? title,
  required Iterable<Widget> items,
  List<IconButtonData> actions = const [],
  String? footer,
  bool last = false,
}) {
  return Column(
    children: [
      if (items.isNotEmpty)
        if (title != null)
          ListHeader(title: title, actions: actions)
        else
          const ListSectionGap(),
      if (items.isNotEmpty) generateGroup(items),
      if (items.isNotEmpty && footer != null)
        ListFooter(text: footer, last: last),
    ],
  );
}

Widget generateAnimatedSection({
  String? title,
  required List<Widget> items,
  String? footer,
  bool last = false,
}) {
  return Column(
    children: [
      if (items.isNotEmpty)
        title != null ? ListHeader(title: title) : const ListSectionGap(),
      _StarGroup(child: AnimatedEntries(grouped: true, children: items)),
      if (items.isNotEmpty && footer != null)
        ListFooter(text: footer, last: last),
    ],
  );
}

Widget generateSliverSection<T>({
  String? title,
  required List<T> items,
  required Widget Function(T item) itemBuilder,
  Widget? trailing,
  List<IconButtonData> actions = const [],
  String? footer,
  bool last = false,
  bool addAutomaticKeepAlives = true,
}) {
  if (items.isEmpty) {
    return const SliverToBoxAdapter();
  }
  return SliverMainAxisGroup(
    slivers: [
      if (title != null)
        SliverToBoxAdapter(
          child: ListHeader(title: title, actions: actions, trailing: trailing),
        )
      else
        const SliverToBoxAdapter(child: ListSectionGap()),
      _StarSliverGroup(
        sliver: SliverPrismList(
          itemCount: items.length,
          addAutomaticKeepAlives: addAutomaticKeepAlives,
          itemBuilder: (_, index) => ItemPositionProvider(
            position: ItemPosition.get(index, items.length),
            child: itemBuilder(items[index]),
          ),
        ),
      ),
      if (footer != null)
        SliverToBoxAdapter(
          child: ListFooter(text: footer, last: last),
        ),
    ],
  );
}

class _StarSliverGroup extends StatelessWidget {
  const _StarSliverGroup({required this.sliver});

  final Widget sliver;

  @override
  Widget build(BuildContext context) {
    if (!StarChartScope.of(context)) {
      return sliver;
    }
    return DecoratedSliver(
      position: DecorationPosition.foreground,
      decoration: _groupFrameOf(context),
      sliver: _FramedGroup(child: sliver),
    );
  }
}

/// Marks rows whose group already carries the frame.
class _FramedGroup extends InheritedWidget {
  const _FramedGroup({required super.child});

  static bool of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_FramedGroup>() != null;

  @override
  bool updateShouldNotify(_FramedGroup oldWidget) => false;
}

/// Frames a grouped row by its place in the group, so the rows of a list
/// built outside [generateGroup] still join into one framed card.
class _RowFrame extends StatelessWidget {
  const _RowFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final position = ItemPositionProvider.of(context)?.position;
    if (position == null ||
        !StarChartScope.of(context) ||
        _FramedGroup.of(context)) {
      return child;
    }
    return StarFramed(
      radius: listItemRadiusOf(position),
      openTop: position == ItemPosition.middle || position == ItemPosition.end,
      openBottom:
          position == ItemPosition.middle || position == ItemPosition.start,
      child: child,
    );
  }
}

class DecorationListItem extends StatelessWidget {
  const DecorationListItem({
    super.key,
    this.contentPadding,
    required this.title,
    this.leading,
    this.useItemIcon = false,
    this.trailing,
    this.subtitle,
    this.isSelected,
    this.onPressed,
    this.horizontalTitleGap,
    this.minVerticalPadding,
    this.alignment = ListRowAlignment.center,
    this.minHeight,
    this.invalid = false,
    this.separated = true,
  });

  final Widget title;
  final Widget? subtitle;
  final Widget? leading;
  final bool useItemIcon;
  final Widget? trailing;
  final bool? isSelected;
  final double? horizontalTitleGap;
  final EdgeInsetsGeometry? contentPadding;
  final VoidCallback? onPressed;
  final double? minVerticalPadding;
  final ListRowAlignment alignment;
  final double? minHeight;
  final bool invalid;
  final bool separated;

  @override
  Widget build(BuildContext context) => _RowFrame(
    child: prism.DecorationListItem(
      contentPadding: contentPadding,
      title: title,
      leading: leading,
      useItemIcon: useItemIcon,
      trailing: trailing,
      subtitle: subtitle,
      isSelected: isSelected,
      onPressed: onPressed,
      horizontalTitleGap: horizontalTitleGap,
      minVerticalPadding: minVerticalPadding,
      alignment: alignment,
      minHeight: minHeight,
      invalid: invalid,
      separated: separated,
    ),
  );
}

class SelectedDecorationListItem extends StatelessWidget {
  const SelectedDecorationListItem({
    super.key,
    required this.isSelected,
    required this.onSelected,
    this.horizontalTitleGap,
    this.isEditing = false,
    this.invalid = false,
    required this.title,
    required this.onPressed,
    this.minVerticalPadding,
    this.subtitle,
    this.leading,
  });

  final bool isSelected;
  final bool isEditing;
  final Widget title;
  final Widget? subtitle;
  final VoidCallback onSelected;
  final VoidCallback onPressed;
  final double? horizontalTitleGap;
  final Widget? leading;
  final bool invalid;
  final double? minVerticalPadding;

  @override
  Widget build(BuildContext context) => _RowFrame(
    child: prism.SelectedDecorationListItem(
      isSelected: isSelected,
      onSelected: onSelected,
      horizontalTitleGap: horizontalTitleGap,
      isEditing: isEditing,
      invalid: invalid,
      title: title,
      onPressed: onPressed,
      minVerticalPadding: minVerticalPadding,
      subtitle: subtitle,
      leading: leading,
    ),
  );
}
