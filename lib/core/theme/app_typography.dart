import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// The app's type scale, served through the theme so screens read it with
/// `context.text`. Styles carry no colour or line height, so text keeps
/// inheriting both from where it sits (dark auth screens, light app screens).
@immutable
class AppTypography extends ThemeExtension<AppTypography> {
  const AppTypography({
    required this.caption,
    required this.small,
    required this.body,
    required this.bodyLarge,
    required this.title,
    required this.titleLarge,
    required this.headline,
    required this.display,
  });

  /// 11 — badges and one-line price labels.
  final TextStyle caption;

  /// 12 — secondary text, timestamps.
  final TextStyle small;

  /// 14 — default body text.
  final TextStyle body;

  /// 16 — buttons and emphasised body text.
  final TextStyle bodyLarge;

  /// 18 — section and app bar titles.
  final TextStyle title;

  /// 20 — card headings.
  final TextStyle titleLarge;

  /// 24 — screen headings.
  final TextStyle headline;

  /// 28 — hero numbers and welcome headings.
  final TextStyle display;

  static final AppTypography poppins = AppTypography(
    caption: GoogleFonts.poppins(fontSize: 11),
    small: GoogleFonts.poppins(fontSize: 12),
    body: GoogleFonts.poppins(fontSize: 14),
    bodyLarge: GoogleFonts.poppins(fontSize: 16),
    title: GoogleFonts.poppins(fontSize: 18),
    titleLarge: GoogleFonts.poppins(fontSize: 20),
    headline: GoogleFonts.poppins(fontSize: 24),
    display: GoogleFonts.poppins(fontSize: 28),
  );

  @override
  AppTypography copyWith({
    TextStyle? caption,
    TextStyle? small,
    TextStyle? body,
    TextStyle? bodyLarge,
    TextStyle? title,
    TextStyle? titleLarge,
    TextStyle? headline,
    TextStyle? display,
  }) {
    return AppTypography(
      caption: caption ?? this.caption,
      small: small ?? this.small,
      body: body ?? this.body,
      bodyLarge: bodyLarge ?? this.bodyLarge,
      title: title ?? this.title,
      titleLarge: titleLarge ?? this.titleLarge,
      headline: headline ?? this.headline,
      display: display ?? this.display,
    );
  }

  @override
  AppTypography lerp(ThemeExtension<AppTypography>? other, double t) {
    if (other is! AppTypography) return this;
    return AppTypography(
      caption: TextStyle.lerp(caption, other.caption, t)!,
      small: TextStyle.lerp(small, other.small, t)!,
      body: TextStyle.lerp(body, other.body, t)!,
      bodyLarge: TextStyle.lerp(bodyLarge, other.bodyLarge, t)!,
      title: TextStyle.lerp(title, other.title, t)!,
      titleLarge: TextStyle.lerp(titleLarge, other.titleLarge, t)!,
      headline: TextStyle.lerp(headline, other.headline, t)!,
      display: TextStyle.lerp(display, other.display, t)!,
    );
  }
}

extension AppThemeContext on BuildContext {
  /// The app type scale from the current theme.
  AppTypography get text =>
      Theme.of(this).extension<AppTypography>() ?? AppTypography.poppins;
}
