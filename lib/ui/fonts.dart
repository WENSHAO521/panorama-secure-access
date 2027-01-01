import 'package:flutter/widgets.dart';

/// The fonts FlClash bundles, declared in its `pubspec.yaml`.
enum FontFamily {
  twEmoji('Twemoji'),
  jetBrainsMono('JetBrainsMono'),

  /// The app's text unless the user picks a system font, so every platform
  /// draws the same letters instead of whatever the system falls back to.
  notoSansSC('NotoSansSC'),

  /// The star-chart titles. Without it Windows fell back to PMingLiU.
  notoSerifSC('NotoSerifSC');

  final String value;

  const FontFamily(this.value);
}

extension FontFamilyTextStyle on TextStyle {
  TextStyle get toJetBrainsMono =>
      copyWith(fontFamily: FontFamily.jetBrainsMono.value);
}
