import 'package:flutter/material.dart';

/// Skylearn tokens adapted to a health app, in two palettes.
///
/// Sun yellow (#FBBF24) is intentionally absent: this app has no
/// rewards, badges, streaks or achievements, so there is nothing for it to signal.
///
/// The instance palette [AppThemeTokens] is the single source of truth and
/// rides inside [ThemeData.extensions], so switching [isDarkMode] recolors
/// every widget that reads `context.tokens`. [AppColors] remains only as a
/// deprecated dark alias for tests that pin the original palette.
class AppThemeTokens extends ThemeExtension<AppThemeTokens> {
  const AppThemeTokens({
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.surfaceSunken,
    required this.outline,
    required this.outlineStrong,
    required this.text,
    required this.textMuted,
    required this.textSubtle,
    required this.disabled,
    required this.primary,
    required this.primaryPressed,
    required this.primarySoft,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.danger,
    required this.dangerSoft,
    required this.error,
    required this.errorSoft,
    required this.berry,
    required this.berrySoft,
    required this.scrim,
  });

  // Surfaces
  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color surfaceSunken;

  // Lines
  final Color outline;
  final Color outlineStrong;

  // Text
  final Color text;
  final Color textMuted;
  final Color textSubtle;
  final Color disabled;

  // Primary (Sky)
  final Color primary;
  final Color primaryPressed;
  final Color primarySoft;

  // Success (Leaf)
  final Color success;
  final Color successSoft;

  // Warning (Amber) — clinical caution band on health gauges.
  final Color warning;
  final Color warningSoft;

  // Danger (clinical danger band on health gauges).
  final Color danger;
  final Color dangerSoft;

  // Gentle error (Coral, never a harsh red)
  final Color error;
  final Color errorSoft;

  // AI / extra (Berry)
  final Color berry;
  final Color berrySoft;

  /// Scrim behind modals and sheets.
  final Color scrim;

  @override
  AppThemeTokens copyWith({
    Color? background,
    Color? surface,
    Color? surfaceElevated,
    Color? surfaceSunken,
    Color? outline,
    Color? outlineStrong,
    Color? text,
    Color? textMuted,
    Color? textSubtle,
    Color? disabled,
    Color? primary,
    Color? primaryPressed,
    Color? primarySoft,
    Color? success,
    Color? successSoft,
    Color? warning,
    Color? warningSoft,
    Color? danger,
    Color? dangerSoft,
    Color? error,
    Color? errorSoft,
    Color? berry,
    Color? berrySoft,
    Color? scrim,
  }) {
    return AppThemeTokens(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      surfaceSunken: surfaceSunken ?? this.surfaceSunken,
      outline: outline ?? this.outline,
      outlineStrong: outlineStrong ?? this.outlineStrong,
      text: text ?? this.text,
      textMuted: textMuted ?? this.textMuted,
      textSubtle: textSubtle ?? this.textSubtle,
      disabled: disabled ?? this.disabled,
      primary: primary ?? this.primary,
      primaryPressed: primaryPressed ?? this.primaryPressed,
      primarySoft: primarySoft ?? this.primarySoft,
      success: success ?? this.success,
      successSoft: successSoft ?? this.successSoft,
      warning: warning ?? this.warning,
      warningSoft: warningSoft ?? this.warningSoft,
      danger: danger ?? this.danger,
      dangerSoft: dangerSoft ?? this.dangerSoft,
      error: error ?? this.error,
      errorSoft: errorSoft ?? this.errorSoft,
      berry: berry ?? this.berry,
      berrySoft: berrySoft ?? this.berrySoft,
      scrim: scrim ?? this.scrim,
    );
  }

  @override
  AppThemeTokens lerp(ThemeExtension<AppThemeTokens>? other, double t) {
    if (other is! AppThemeTokens) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t) ?? a;
    return AppThemeTokens(
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      surfaceElevated: mix(surfaceElevated, other.surfaceElevated),
      surfaceSunken: mix(surfaceSunken, other.surfaceSunken),
      outline: mix(outline, other.outline),
      outlineStrong: mix(outlineStrong, other.outlineStrong),
      text: mix(text, other.text),
      textMuted: mix(textMuted, other.textMuted),
      textSubtle: mix(textSubtle, other.textSubtle),
      disabled: mix(disabled, other.disabled),
      primary: mix(primary, other.primary),
      primaryPressed: mix(primaryPressed, other.primaryPressed),
      primarySoft: mix(primarySoft, other.primarySoft),
      success: mix(success, other.success),
      successSoft: mix(successSoft, other.successSoft),
      warning: mix(warning, other.warning),
      warningSoft: mix(warningSoft, other.warningSoft),
      danger: mix(danger, other.danger),
      dangerSoft: mix(dangerSoft, other.dangerSoft),
      error: mix(error, other.error),
      errorSoft: mix(errorSoft, other.errorSoft),
      berry: mix(berry, other.berry),
      berrySoft: mix(berrySoft, other.berrySoft),
      scrim: mix(scrim, other.scrim),
    );
  }
}

/// Dark palette: the original Skylearn-on-dark values.
AppThemeTokens darkThemeTokens() {
  return const AppThemeTokens(
    background: Color(0xFF0B1220),
    surface: Color(0xFF111A2E),
    surfaceElevated: Color(0xFF1A2540),
    surfaceSunken: Color(0xFF0F172A),
    outline: Color(0xFF243049),
    outlineStrong: Color(0xFF475569),
    text: Color(0xFFF1F5F9),
    textMuted: Color(0xFFCBD5E1),
    textSubtle: Color(0xFF94A3B8),
    disabled: Color(0xFF475569),
    primary: Color(0xFF60A5FA),
    primaryPressed: Color(0xFF3B82F6),
    primarySoft: Color(0xFF1E3A5F),
    success: Color(0xFF22C55E),
    successSoft: Color(0xFF123524),
    warning: Color(0xFFFBBF24),
    warningSoft: Color(0xFF3A2A10),
    danger: Color(0xFFEF4444),
    dangerSoft: Color(0xFF3B1D22),
    error: Color(0xFFF87171),
    errorSoft: Color(0xFF3B1D22),
    berry: Color(0xFFA855F7),
    berrySoft: Color(0xFF2E1A47),
    scrim: Color(0xCC05080F),
  );
}

/// Light palette (Skylearn hues kept, tints lightened).
AppThemeTokens lightThemeTokens() {
  return const AppThemeTokens(
    background: Color(0xFFFFFFFF),
    surface: Color(0xFFF8FAFC),
    surfaceElevated: Color(0xFFFFFFFF),
    surfaceSunken: Color(0xFFF1F5F9),
    outline: Color(0xFFE2E8F0),
    outlineStrong: Color(0xFF94A3B8),
    text: Color(0xFF0F172A),
    textMuted: Color(0xFF475569),
    textSubtle: Color(0xFF94A3B8),
    disabled: Color(0xFFCBD5E1),
    primary: Color(0xFF3B82F6),
    primaryPressed: Color(0xFF1D4ED8),
    primarySoft: Color(0xFFDBEAFE),
    success: Color(0xFF22C55E),
    successSoft: Color(0xFFDCFCE7),
    warning: Color(0xFFF59E0B),
    warningSoft: Color(0xFFFEF3C7),
    danger: Color(0xFFDC2626),
    dangerSoft: Color(0xFFFEE2E2),
    error: Color(0xFFF87171),
    errorSoft: Color(0xFFFEE2E2),
    berry: Color(0xFFA855F7),
    berrySoft: Color(0xFFF3E8FF),
    scrim: Color(0xCC05080F),
  );
}

/// Reads the active palette from extensions.
extension ThemeTokensX on BuildContext {
  AppThemeTokens get tokens {
    return Theme.of(this).extension<AppThemeTokens>() ?? darkThemeTokens();
  }
}

/// Deprecated dark-only aliases. Prefer context.tokens.
@Deprecated('Use context.tokens instead.')
class AppColors {
  const AppColors._();

  static const Color background = Color(0xFF0B1220);
  static const Color surface = Color(0xFF111A2E);
  static const Color surfaceElevated = Color(0xFF1A2540);
  static const Color surfaceSunken = Color(0xFF0F172A);
  static const Color outline = Color(0xFF243049);
  static const Color outlineStrong = Color(0xFF475569);
  static const Color text = Color(0xFFF1F5F9);
  static const Color textMuted = Color(0xFFCBD5E1);
  static const Color textSubtle = Color(0xFF94A3B8);
  static const Color disabled = Color(0xFF475569);
  static const Color primary = Color(0xFF60A5FA);
  static const Color primaryPressed = Color(0xFF3B82F6);
  static const Color primarySoft = Color(0xFF1E3A5F);
  static const Color success = Color(0xFF22C55E);
  static const Color successSoft = Color(0xFF123524);
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningSoft = Color(0xFF3A2A10);
  static const Color danger = Color(0xFFEF4444);
  static const Color dangerSoft = Color(0xFF3B1D22);
  static const Color error = Color(0xFFF87171);
  static const Color errorSoft = Color(0xFF3B1D22);
  static const Color berry = Color(0xFFA855F7);
  static const Color berrySoft = Color(0xFF2E1A47);
  static const Color scrim = Color(0xCC05080F);
}

/// Corner radii. Soft corners are part of the visual voice.
class AppRadii {
  const AppRadii._();

  static const double input = 8;
  static const double chip = 8;
  static const double textField = 12;
  static const double button = 16;
  static const double card = 20;
  static const double modal = 28;
  static const double pill = 999;
}

/// Spacing scale, base unit 4.
class AppSpacing {
  const AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double section = 48;
  static const double huge = 64;

  /// Horizontal page padding on mobile.
  static const double pageHorizontal = 20;
}

/// Motion. 240 ms ease-out, shortened to 120 ms when the OS asks
/// for reduced motion.
class AppMotion {
  const AppMotion._();

  static const Duration standard = Duration(milliseconds: 240);
  static const Duration reduced = Duration(milliseconds: 120);

  /// The duration to use for the current platform accessibility setting.
  static Duration durationOf(BuildContext context) {
    final bool reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return reduce ? reduced : standard;
  }
}

/// Type scale. The app uses one family: Vazirmatn, because Skylearn's
/// Atkinson Hyperlegible carries no Farsi glyphs.
class AppTypeScale {
  const AppTypeScale._();

  static const String fontFamily = 'Vazirmatn';

  static const TextStyle h1 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 40,
    height: 48 / 40,
    fontWeight: FontWeight.w700,
  );

  static const TextStyle h2 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 32,
    height: 40 / 32,
    fontWeight: FontWeight.w700,
  );

  static const TextStyle h3 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 24,
    height: 32 / 24,
    fontWeight: FontWeight.w500,
  );

  static const TextStyle h4 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 19,
    height: 28 / 19,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 18,
    height: 28 / 18,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.18,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 18,
    height: 28 / 18,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.18,
  );

  static const TextStyle small = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w400,
  );

  static const TextStyle smallMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w500,
  );

  /// 14 px is the floor and is reserved for captions the user does not
  /// have to read to proceed.
  static const TextStyle caption = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w400,
  );
}

/// Sizes that are not part of a scale.
class AppSizes {
  const AppSizes._();

  /// Minimum tap target, from rules.md.
  static const double minTapTarget = 56;

  /// Minimum height of a primary button.
  static const double buttonMinHeight = 64;

  /// Progress bar thickness.
  static const double progressBarHeight = 8;

  /// Hairline border width.
  static const double borderWidth = 1;
}
