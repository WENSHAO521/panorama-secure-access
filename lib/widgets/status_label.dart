import 'package:clock/clock.dart' show clock;
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:flutter/widgets.dart';

/// The share of its traffic from which a subscription counts as nearly used.
const nearlyUsedShare = 0.9;

/// How many days before it ends a subscription counts as ending soon.
const expiresSoonDays = 7;

extension SubscriptionStatusColors on ColorScheme {
  Color usageColor(double usage) => switch (usage) {
    >= 1 => error,
    >= nearlyUsedShare => warning,
    _ => primary,
  };

  Color expiryColor(DateTime expire) => expire.isBefore(clock.now())
      ? error
      : daysLeftIfSoon(expire) != null
      ? warning
      : primary;
}

/// The whole days left until [expire] once it is near, or null while it is far
/// off or already past.
int? daysLeftIfSoon(DateTime expire) {
  final now = clock.now();
  if (expire.isBefore(now)) return null;
  final days = expire.difference(now).inDays;
  return days <= expiresSoonDays ? days : null;
}

extension GroupTypeLabel on GroupType {
  String label(AppLocalizations appLocalizations) => switch (this) {
    GroupType.Selector => appLocalizations.groupTypeSelector,
    GroupType.URLTest => appLocalizations.groupTypeUrlTest,
    GroupType.Fallback => appLocalizations.groupTypeFallback,
    GroupType.LoadBalance => appLocalizations.groupTypeLoadBalance,
    GroupType.Relay => appLocalizations.groupTypeRelay,
    GroupType.Smart => appLocalizations.groupTypeSmart,
  };
}

/// What a card names the type of an outbound: a group's in words, a node's
/// protocol as it is.
String outboundTypeLabel(AppLocalizations appLocalizations, String type) =>
    GroupType.values.asNameMap()[type]?.label(appLocalizations) ?? type;
