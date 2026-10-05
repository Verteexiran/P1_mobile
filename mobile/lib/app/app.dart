import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:test_p1/app/constants.dart';
import 'package:test_p1/app/router.dart';
import 'package:test_p1/design_system/theme.dart';
import 'package:test_p1/l10n/l10n.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Lock the app to Farsi and right-to-left, whatever the device is set to.
  runApp(const ProviderScope(child: TestP1App()));
}

/// The router is a single mutable object, so it is created once per
/// container rather than on every rebuild.
final Provider<GoRouter> routerProvider = Provider<GoRouter>((Ref ref) {
  final GoRouter router = createRouter(includeDevRoutes: kDebugMode);
  ref.onDispose(router.dispose);
  return router;
});

/// Root widget. Exposed so widget tests can pump the whole app.
class TestP1App extends ConsumerWidget {
  const TestP1App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      onGenerateTitle: (BuildContext context) => AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      themeMode: ThemeMode.dark,
      locale: AppConfig.locale,
      // The generated delegate accepts any 'fa' locale; declaring the
      // full fa_IR here keeps Localizations.localeOf() reporting the
      // region the app is built for.
      supportedLocales: const <Locale>[AppConfig.locale],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: ref.watch(routerProvider),
      builder: (BuildContext context, Widget? child) {
        // Farsi only: the whole app is right-to-left, including any
        // direction-agnostic platform widget.
        return Directionality(
          textDirection: AppConfig.textDirection,
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
