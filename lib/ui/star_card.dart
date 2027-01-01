import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart' hide Card;
import 'package:prism_ui/prism_ui.dart' as prism show Card;

import 'star_chart.dart';

/// prism_ui's card, framed under the star-chart look; a selected card's frame
/// takes the accent. Inside another frame only a selected card draws one.
class Card extends StatelessWidget {
  const Card({
    super.key,
    bool? isSelected,
    this.onPressed,
    this.radius,
    this.padding,
    this.enterAnimated = false,
    this.shape,
    this.isError = false,
    this.enterActionsOnRight = false,
    this.statesController,
    this.inert = false,
    this.fillsSelection = false,
    this.fill,
    this.framed = true,
    this.frameInner = true,
    required this.child,
  }) : isSelected = isSelected ?? false;

  final bool inert;
  final bool enterAnimated;
  final bool enterActionsOnRight;
  final bool isSelected;
  final bool fillsSelection;

  /// The resting fill in place of the card's level.
  final Color? fill;
  final bool isError;
  final void Function()? onPressed;
  final Widget child;
  final EdgeInsets? padding;
  final double? radius;
  final OutlinedBorder? shape;
  final WidgetStatesController? statesController;

  /// Whether the card carries its own frame; one nested in a framed box
  /// leaves it to that box.
  final bool framed;

  /// Whether the frame keeps its fine inner line; small tiles in a grid
  /// draw the edge alone.
  final bool frameInner;

  static const minimumSize = prism.Card.minimumSize;

  @override
  Widget build(BuildContext context) {
    final card = prism.Card(
      isSelected: isSelected,
      onPressed: onPressed,
      radius: radius,
      padding: padding,
      enterAnimated: enterAnimated,
      shape: shape,
      isError: isError,
      enterActionsOnRight: enterActionsOnRight,
      statesController: statesController,
      inert: inert,
      fillsSelection: fillsSelection,
      fill: fill,
      child: child,
    );
    final selected = isSelected && !fillsSelection;
    final nested = StarFrameScope.of(context);
    if (!framed ||
        isError ||
        (nested && !selected) ||
        !StarChartScope.of(context)) {
      return card;
    }
    final borderRadius = switch (shape) {
      final RoundedSuperellipseBorder shape => shape.borderRadius.resolve(
        Directionality.maybeOf(context),
      ),
      _ => AppRadius.all(radius ?? AppCorner.md),
    };
    final colorScheme = context.colorScheme;
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: StarFrameDecoration(
        radius: borderRadius,
        inner: frameInner && !fillsSelection && !nested,
        color: selected
            ? StarChartColors.chosenHairlineOf(colorScheme)
            : StarChartColors.hairlineOf(colorScheme),
      ),
      child: StarFrameScope(child: card),
    );
  }
}

/// Marks what lies inside a frame, so a card or row there adds none of its own.
class StarFrameScope extends InheritedWidget {
  const StarFrameScope({super.key, required super.child});

  static bool of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<StarFrameScope>() != null;

  @override
  bool updateShouldNotify(StarFrameScope oldWidget) => false;
}

/// Frames a hand-made card surface under the star-chart look.
class StarFramed extends StatelessWidget {
  const StarFramed({
    super.key,
    required this.radius,
    this.chosen = false,
    this.inner = true,
    this.openTop = false,
    this.openBottom = false,
    required this.child,
  });

  final BorderRadius radius;
  final bool chosen;
  final bool inner;
  final bool openTop;
  final bool openBottom;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!StarChartScope.of(context)) {
      return child;
    }
    final colorScheme = context.colorScheme;
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: StarFrameDecoration(
        radius: radius,
        inner: inner,
        openTop: openTop,
        openBottom: openBottom,
        color: chosen
            ? StarChartColors.chosenHairlineOf(colorScheme)
            : StarChartColors.hairlineOf(colorScheme),
      ),
      child: StarFrameScope(child: child),
    );
  }
}
