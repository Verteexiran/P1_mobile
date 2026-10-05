import 'package:flutter/widgets.dart';

import 'gen/app_localizations.dart';

export 'gen/app_localizations.dart';

/// Convenience accessor so widgets read `context.l10n.buttonPrimary`
/// instead of repeating `AppLocalizations.of(context)`.
extension AppLocalizationsX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
