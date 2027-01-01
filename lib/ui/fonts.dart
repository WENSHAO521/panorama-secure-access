import 'package:flutter/widgets.dart';

/// The fonts FlClash bundles, declared in its `pubspec.yaml`.
enum FontFamily {
  twEmoji('Twemoji'),
  jetBrainsMono('JetBrainsMono');

  final String value;

  const FontFamily(this.value);
}

extension FontFamilyTextStyle on TextStyle {
  TextStyle get toJetBrainsMono =>
      copyWith(fontFamily: FontFamily.jetBrainsMono.value);
}

/// The bundled Noto fonts, one sans and one serif for each form of Han
/// characters, so every platform draws the same letters instead of whatever
/// the system falls back to (Windows drew the star-chart titles in PMingLiU).
enum HanFont {
  sc('NotoSansSC', 'NotoSerifSC'),
  tc('NotoSansTC', 'NotoSerifTC'),
  jp('NotoSansJP', 'NotoSerifJP'),
  kr('NotoSansKR', 'NotoSerifKR');

  final String sans;
  final String serif;

  const HanFont(this.sans, this.serif);

  /// The form the first Chinese, Japanese or Korean locale asks for.
  static HanFont of(Iterable<Locale> locales) {
    for (final locale in locales) {
      switch (locale.languageCode) {
        case 'zh':
          return _isTraditional(locale) ? tc : sc;
        case 'ja':
          return jp;
        case 'ko':
          return kr;
      }
    }
    return sc;
  }

  static bool _isTraditional(Locale locale) => switch (locale.scriptCode) {
    'Hant' => true,
    'Hans' => false,
    _ => const {'TW', 'HK', 'MO'}.contains(locale.countryCode),
  };

  /// This form's sans first, then the others for what its subset lacks.
  static List<String> sansFor(Iterable<Locale> locales) {
    final first = of(locales);
    return [
      first.sans,
      for (final font in values)
        if (font != first) font.sans,
    ];
  }

  static List<String> serifFor(Iterable<Locale> locales) {
    final first = of(locales);
    return [
      first.serif,
      for (final font in values)
        if (font != first) font.serif,
    ];
  }
}
