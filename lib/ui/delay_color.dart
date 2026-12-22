import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';

/// Milliseconds from which a delay is felt, so it no longer reads as good.
const _slowDelay = 200;

extension DelayColorScheme on ColorScheme {
  Color? delayColor(int? delay) {
    if (delay == null) return null;
    if (delay < 0) return error;
    if (delay < _slowDelay) return success;
    return warning;
  }
}
