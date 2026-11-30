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
    required this.onPrimary,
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
  final Color onPrimary; // text/icons on the mint accent #081C14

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
    Color? onPrimary,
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
      onPrimary: onPrimary ?? this.onPrimary,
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
      onPrimary: mix(onPrimary, other.onPrimary),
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

/// Single dark palette (Emerald Noir). The app is dark-only; both
/// [lightThemeTokens] and [darkThemeTokens] are aliases for this so existing
/// callers and tests keep compiling.
AppThemeTokens tempoTokens() {
  return const AppThemeTokens(
    background: Color(0xFF081C14),
    surface: Color(0xFF12372C),
    surfaceElevated: Color(0xFF0E2A22),
    surfaceSunken: Color(0xFF0E2A22),
    surfaceSecondary: Color(0xFF0E2A22),
    outline: Color(0xFF1F4A3C),
    outlineStrong: Color(0xFF3A7A64),
    text: Color(0xFFFFFFFF),
    textMuted: Color(0xFFA9C7B8),
    textSubtle: Color(0xFF7FA894),
    disabled: Color(0xFF4F7565),
    primary: Color(0xFFBCEFD3),
    primaryPressed: Color(0xFFA5DFC0),
    primarySoft: Color(0xFF1A4638),
    onPrimary: Color(0xFF081C14),
    success: Color(0xFF7FD6A8),
    successSoft: Color(0xFF123D30),
    warning: Color(0xFFE8C27A),
    warningSoft: Color(0xFF3A3220),
    danger: Color(0xFFE8A090),
    dangerSoft: Color(0xFF3A2A28),
    error: Color(0xFFE8A090),
    errorSoft: Color(0xFF3A2A28),
    berry: Color(0xFF8172D2),
    berrySoft: Color(0xFF2A2750),
    accentGold: Color(0xFFD2AD69),
    scrim: Color(0xCC040E0A),
  );
}

/// Dark palette alias — now returns [tempoTokens] (dark-only app).
AppThemeTokens darkThemeTokens() => tempoTokens();

/// Light palette alias — now returns [tempoTokens] (dark-only app).
AppThemeTokens lightThemeTokens() => tempoTokens();

/// Reads the active palette from ThemeData extensions.
extension ThemeTokensX on BuildContext {
  AppThemeTokens get tokens {
    return Theme.of(this).extension<AppThemeTokens>() ?? lightThemeTokens();
  }
}

/// Legacy palette, kept so existing references compile. Every value now
/// matches the Emerald Noir palette in [tempoTokens]. New code must use
/// context.tokens instead.
class AppColors {
  const AppColors._();

  static const Color background = Color(0xFF081C14);
  static const Color surface = Color(0xFF12372C);
  static const Color surfaceElevated = Color(0xFF0E2A22);
  static const Color surfaceSunken = Color(0xFF0E2A22);
  static const Color outline = Color(0xFF1F4A3C);
  static const Color outlineStrong = Color(0xFF3A7A64);
  static const Color text = Color(0xFFFFFFFF);
  static const Color textMuted = Color(0xFFA9C7B8);
  static const Color textSubtle = Color(0xFF7FA894);
  static const Color disabled = Color(0xFF4F7565);
  static const Color primary = Color(0xFFBCEFD3);
  static const Color primaryPressed = Color(0xFFA5DFC0);
  static const Color primarySoft = Color(0xFF1A4638);
  static const Color success = Color(0xFF7FD6A8);
  static const Color successSoft = Color(0xFF123D30);
  static const Color warning = Color(0xFFE8C27A);
  static const Color warningSoft = Color(0xFF3A3220);
  static const Color danger = Color(0xFFE8A090);
  static const Color dangerSoft = Color(0xFF3A2A28);
  static const Color error = Color(0xFFE8A090);
  static const Color errorSoft = Color(0xFF3A2A28);
  static const Color berry = Color(0xFF8172D2);
  static const Color berrySoft = Color(0xFF2A2750);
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

  /// Display: 40/52 w700 hero number.
  static const TextStyle display = TextStyle(
    fontFamily: fontFamily,
    fontSize: 40,
    height: 52 / 40,
    fontWeight: FontWeight.w700,
  );

  /// Display: 32 sp, bold.
  static const TextStyle h1 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 32,
    height: 40 / 32,
    fontWeight: FontWeight.w700,
  );

  /// Main heading: 28/40 w700 screen title.
  static const TextStyle h2 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 28,
    height: 40 / 28,
    fontWeight: FontWeight.w700,
  );

  /// Section heading: 22/32 w700 greeting, headings.
  static const TextStyle h3 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 22,
    height: 32 / 22,
    fontWeight: FontWeight.w700,
  );

  /// Card heading: 18 sp, semibold.
  static const TextStyle h4 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 18,
    height: 26 / 18,
    fontWeight: FontWeight.w500,
  );

  /// Body: 16/26 w400.
  static const TextStyle body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    height: 26 / 16,
    fontWeight: FontWeight.w400,
  );

  /// Secondary body: 14/22 w400.
  static const TextStyle bodyMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    height: 22 / 14,
    fontWeight: FontWeight.w400,
  );

  /// Caption: 14 sp, regular.
  static const TextStyle small = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    height: 22 / 14,
    fontWeight: FontWeight.w400,
  );

  /// Caption: 13/20 w400 dates, helpers.
  static const TextStyle caption = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    height: 20 / 13,
    fontWeight: FontWeight.w400,
  );

  /// smallMedium: 16/24 w500 row titles, buttons, segments.
  static const TextStyle smallMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    height: 24 / 16,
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
    fontWeight: FontWeight.w500,
  );

  /// Number: 20/28 w700 row values.
  static const TextStyle number = TextStyle(
    fontFamily: fontFamily,
    fontSize: 20,
    height: 28 / 20,
    fontWeight: FontWeight.w700,
  );

  /// Label: 13/20 w500 section labels.
  static const TextStyle label = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    height: 20 / 13,
    fontWeight: FontWeight.w500,
  );

  /// Unit: 13/20 w400 units.
  static const TextStyle unit = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    height: 20 / 13,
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

  /// Maximum width for page content. Content centers within this width
  /// on tablets and wide windows. Set to 360px to match the mobile line
  /// length convention while allowing room for side pads.
  static const double contentMaxWidth = 360;
}
