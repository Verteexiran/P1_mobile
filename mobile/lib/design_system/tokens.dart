import 'package:flutter/material.dart';

/// Warm, minimal, premium health-app tokens in two palettes.
/// The light palette is the default. Dark remains
/// available for the theme toggle but is no longer the ship default.
/// The instance palette [AppThemeTokens] is the single source of truth and
/// rides inside [ThemeData.extensions], so switching [isDarkMode] recolors
/// every widget that reads context.tokens. [AppColors] remains only as a
/// deprecated alias.
class AppThemeTokens extends ThemeExtension<AppThemeTokens> {
  const AppThemeTokens({
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.surfaceSunken,
    this.surfaceSecondary = const Color(0xFFE2EFEB),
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
    this.berry = const Color(0xFF8172D2),
    this.berrySoft = const Color(0xFFE9E5FA),
    this.accentGold = const Color(0xFFD2AD69),
    required this.scrim,
  });

  // Surfaces
  final Color background; // warm ivory #F5F2EB
  final Color surface; // white cards #FFFFFF
  final Color surfaceElevated; // warm gray #EFE9DC
  final Color surfaceSunken; // subtle #F5F2EB
  final Color surfaceSecondary; // sage #E2EFEB

  // Lines
  final Color outline; // #E5DDCE
  final Color outlineStrong; // muted #D2C8B4

  // Text
  final Color text; // #172923
  final Color textMuted; // #71817C
  final Color textSubtle; // #A6ADA8
  final Color disabled; // #A6ADA8

  // Primary (forest green)
  final Color primary; // #104D43
  final Color primaryPressed; // #0B4038
  final Color primarySoft; // #E2EFEB (sage)

  // Success
  final Color success; // #16865F
  final Color successSoft; // #DCEFE4

  // Warning
  final Color warning; // #D88A36
  final Color warningSoft; // #F7EBD8

  // Danger / error
  final Color danger; // #C65353
  final Color dangerSoft; // #F7E2E0
  final Color error; // #C65353
  final Color errorSoft; // #F7E2E0

  // AI accent (purple)
  final Color berry; // #8172D2
  final Color berrySoft; // #E9E5FA

  // Muted gold highlight
  final Color accentGold; // #D2AD69

  /// Scrim behind modals and sheets.
  final Color scrim;

  @override
  AppThemeTokens copyWith({
    Color? background,
    Color? surface,
    Color? surfaceElevated,
    Color? surfaceSunken,
    Color? surfaceSecondary,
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
    Color? accentGold,
    Color? scrim,
  }) {
    return AppThemeTokens(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      surfaceSunken: surfaceSunken ?? this.surfaceSunken,
      surfaceSecondary: surfaceSecondary ?? this.surfaceSecondary,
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
      accentGold: accentGold ?? this.accentGold,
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
      surfaceSecondary: mix(surfaceSecondary, other.surfaceSecondary),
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
      accentGold: mix(accentGold, other.accentGold),
      scrim: mix(scrim, other.scrim),
    );
  }
}

/// Dark palette (kept for the theme toggle).
AppThemeTokens darkThemeTokens() {
  return const AppThemeTokens(
    background: Color(0xFF0B1220),
    surface: Color(0xFF111A2E),
    surfaceElevated: Color(0xFF1A2540),
    surfaceSunken: Color(0xFF0F172A),
    surfaceSecondary: Color(0xFF1A2540),
    outline: Color(0xFF243049),
    outlineStrong: Color(0xFF475569),
    text: Color(0xFFF1F5F9),
    textMuted: Color(0xFFCBD5E1),
    textSubtle: Color(0xFF94A3B8),
    disabled: Color(0xFF475569),
    primary: Color(0xFF1E40AF),
    primaryPressed: Color(0xFF1E40AF),
    primarySoft: Color(0xFFBFDBFE),
    success: Color(0xFF16A34A),
    successSoft: Color(0xFF84CC16),
    warning: Color(0xFFD97706),
    warningSoft: Color(0xFFFBBF24),
    danger: Color(0xFFEF4444),
    dangerSoft: Color(0xFF0F8717),
    error: Color(0xFF0F8717),
    errorSoft: Color(0xFFFEF3C7),
    berry: Color(0xFF9333EA),
    scrim: Color(0xAA000000),
    berrySoft: Color(0x0fe9d8fd),
    accentGold: Color(0xFFD2AD69),
  );
}

/// Light palette: warm ivory, forest green, sage, purple AI accent, gold.
AppThemeTokens lightThemeTokens() {
  return const AppThemeTokens(
    background: Color(0xFFF5F2EB),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFFFFFFF),
    surfaceSunken: Color(0xFFF5F2EB),
    surfaceSecondary: Color(0xFFE2EFEB),
    outline: Color(0xFFE5DDCE),
    outlineStrong: Color(0xFFA6ADA8),
    text: Color(0xFF172923),
    textMuted: Color(0xFF71817C),
    textSubtle: Color(0xFFA6ADA8),
    disabled: Color(0xFFCBD1CD),
    primary: Color(0xFF104D43),
    primaryPressed: Color(0xFF0B4038),
    primarySoft: Color(0xFFE2EFEB),
    success: Color(0xFF16865F),
    successSoft: Color(0xFFDDF1E8),
    warning: Color(0xFFD88A36),
    warningSoft: Color(0xFFF8EBD9),
    danger: Color(0xFFC65353),
    dangerSoft: Color(0xFFF7E2E0),
    error: Color(0xFFC65353),
    errorSoft: Color(0xFFF7E2E0),
    berry: Color(0xFF8172D2),
    berrySoft: Color(0xFFE9E5FA),
    accentGold: Color(0xFFD2AD69),
    scrim: Color(0xCC05080F),
  );
}

/// Reads the active palette from ThemeData extensions.
extension ThemeTokensX on BuildContext {
  AppThemeTokens get tokens {
    return Theme.of(this).extension<AppThemeTokens>() ?? lightThemeTokens();
  }
}

/// Spacing scale, base unit 4.
/// Deprecated: Use [context.tokens] instead.
/// This class remains only for backward compatibility.
class AppColors {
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
}

class AppSpacing {
  const AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 32;
  static const double xxxl = 40;
  static const double section = 48;
  static const double huge = 64;

  /// Horizontal page padding on mobile, matched to the Reports screen
  /// (the layout reference): 20 logical pixels on each side.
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

/// Radius values for controls and components.
class AppRadii {
  static const double chip = 12;
  static const double modal = 28;
  static const double sm = 8;
  static const double md = 12;

  const AppRadii._();

  /// Small control radius: 8 dp.
  static const double smallControl = 8;

  /// Input radius: 14-16 dp.
  static const double textField = 12;

  /// Standard card radius: 18-20 dp.
  static const double card = 20;

  /// Large feature card radius: 24 dp.
  static const double largeCard = 24;

  /// Pill radius: fully rounded.
  static const double pill = 999;

  /// Standard button radius: 8 dp.
  static const double button = 8;

  /// Standard button height: 52-56 dp.
  static const double buttonMinHeight = 64;

  /// Input height: 56-64 dp.
  static const double inputHeight = 60;
}

/// Type scale. The app uses one family: Vazirmatn, because Skylearn's
/// Atkinson Hyperlegible carries no Farsi glyphs.
class AppTypeScale {
  static const TextStyle bodySmall = small;
  static const TextStyle headlineMedium = h3;
  static const TextStyle headlineSmall = h4;

  const AppTypeScale._();

  static const String fontFamily = 'Vazirmatn';

  /// Display: 32 sp, bold.
  static const TextStyle h1 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 32,
    height: 40 / 32,
    fontWeight: FontWeight.w700,
  );

  /// Main heading: 28 sp, bold.
  static const TextStyle h2 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 28,
    height: 36 / 28,
    fontWeight: FontWeight.w700,
  );

  /// Section heading: 22 sp, bold.
  static const TextStyle h3 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 22,
    height: 28 / 22,
    fontWeight: FontWeight.w700,
  );

  /// Card heading: 18 sp, semibold.
  static const TextStyle h4 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 18,
    height: 26 / 18,
    fontWeight: FontWeight.w600,
  );

  /// Body: 16 sp, regular.
  static const TextStyle body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.18,
  );

  /// Secondary body: 14 sp, regular.
  static const TextStyle bodyMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.18,
  );

  /// Caption: 12 sp, regular.
  static const TextStyle small = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    height: 16 / 14,
    fontWeight: FontWeight.w400,
  );

  /// Caption: 12 sp, regular.
  /// Alias for [small], provided for backward compatibility.
  static const TextStyle caption = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    height: 16 / 14,
    fontWeight: FontWeight.w400,
  );

  static const TextStyle smallMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    height: 20 / 16,
    fontWeight: FontWeight.w500,
  );

  /// Metric value: 28-32 sp, bold.
  static const TextStyle metricValue = TextStyle(
    fontFamily: fontFamily,
    fontSize: 32,
    height: 40 / 32,
    fontWeight: FontWeight.w700,
  );

  /// Button text: 16-18 sp, semibold.
  static const TextStyle buttonText = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    height: 22 / 16,
    fontWeight: FontWeight.w600,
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

  /// Maximum width for page content. Content centers within this width
  /// on tablets and wide windows. Set to 360px to match the mobile line
  /// length convention while allowing room for side pads.
  static const double contentMaxWidth = 360;
}
