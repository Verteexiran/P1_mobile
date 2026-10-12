import 'package:flutter/widgets.dart';

/// Skylearn tokens adapted to a dark health app.
///
/// Sun yellow (#FBBF24) is intentionally absent: this app has no
/// rewards, badges, streaks or achievements, so there is nothing for it to signal.
class AppColors {
  const AppColors._();

  // Surfaces
  static const Color background = Color(0xFF0B1220);
  static const Color surface = Color(0xFF111A2E);
  static const Color surfaceElevated = Color(0xFF1A2540);
  static const Color surfaceSunken = Color(0xFF0F172A);

  // Lines
  static const Color outline = Color(0xFF243049);
  static const Color outlineStrong = Color(0xFF475569);

  // Text
  static const Color text = Color(0xFFF1F5F9);
  static const Color textMuted = Color(0xFFCBD5E1);
  static const Color textSubtle = Color(0xFF94A3B8);
  static const Color disabled = Color(0xFF475569);

  // Primary (Sky, brightened for dark backgrounds)
  static const Color primary = Color(0xFF60A5FA);
  static const Color primaryPressed = Color(0xFF3B82F6);
  static const Color primarySoft = Color(0xFF1E3A5F);

  // Success (Leaf)
  static const Color success = Color(0xFF22C55E);
  static const Color successSoft = Color(0xFF123524);

  // Warning (Amber) — clinical caution band on health gauges.
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningSoft = Color(0xFF3A2A10);

  // Danger (clinical danger band on health gauges).
  static const Color danger = Color(0xFFEF4444);
  static const Color dangerSoft = Color(0xFF3B1D22);

  // Gentle error (Coral, never a harsh red)
  static const Color error = Color(0xFFF87171);
  static const Color errorSoft = Color(0xFF3B1D22);

  // AI / extra (Berry)
  static const Color berry = Color(0xFFA855F7);
  static const Color berrySoft = Color(0xFF2E1A47);

  /// Scrim behind modals and sheets.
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
    color: AppColors.text,
  );

  static const TextStyle h2 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 32,
    height: 40 / 32,
    fontWeight: FontWeight.w700,
    color: AppColors.text,
  );

  static const TextStyle h3 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 24,
    height: 32 / 24,
    fontWeight: FontWeight.w500,
    color: AppColors.text,
  );

  static const TextStyle body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 18,
    height: 28 / 18,
    fontWeight: FontWeight.w400,
    color: AppColors.text,
    letterSpacing: 0.18,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 18,
    height: 28 / 18,
    fontWeight: FontWeight.w500,
    color: AppColors.text,
    letterSpacing: 0.18,
  );

  static const TextStyle small = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w400,
    color: AppColors.textMuted,
  );

  static const TextStyle smallMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w500,
    color: AppColors.textMuted,
  );

  /// 14 px is the floor and is reserved for captions the user does not
  /// have to read to proceed.
  static const TextStyle caption = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textSubtle,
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
