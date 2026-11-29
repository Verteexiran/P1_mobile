import 'package:flutter/widgets.dart';

/// Application-wide constants.
///
/// The app name lives here only, so a rename is a one-line change.
class AppConfig {
  const AppConfig._();

  /// Product name. The single source of truth for the display name.
  static const String appName = 'Tempo';

  /// The app ships Farsi only and is always right-to-left.
  static const Locale locale = Locale('fa', 'IR');

  /// Text direction of the whole app.
  static const TextDirection textDirection = TextDirection.rtl;
}

/// Absolute route locations.
class AppRoutes {
  const AppRoutes._();

  static const String home = '/home';
  static const String insights = '/insights';
  static const String ai = '/ai';
  static const String profile = '/profile';
  static const String reports = '/reports';

  /// Metrics tab (F0x): `/metrics` branch root, with `/metrics/:metricType`
  /// child route inside the Metrics branch so the bottom bar stays visible.
  static const String metrics = '/metrics';

  /// F04: the one-time onboarding flow, reached right after a first
  /// login and before the tabs.
  static const String onboarding = '/onboarding';

  /// F05: local health records, reachable from Home, fully offline.
  static const String records = '/home/records';

  /// F05: manual entry screen above the records list.
  static const String recordsNew = '/home/records/new';

  /// Debug-only component gallery. Never present in release builds.
  static const String devGallery = '/dev/gallery';

  /// Debug-only server check. Never present in release builds.
  static const String devServerCheck = '/dev/server-check';

  /// Auth (F03): every auth route, reachable only before the session gate.
  static const String authWelcome = '/auth/welcome';
  static const String authSignUp = '/auth/signup';
  static const String authVerify = '/auth/verify';
  static const String authLogin = '/auth/login';

  /// Profile fetch failed after sign-in; shows a calm error with retry.
  static const String profileLoadError = '/auth/profile-load-error';
}
