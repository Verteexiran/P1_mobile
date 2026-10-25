import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:test_p1/app/constants.dart';
import 'package:test_p1/app/router.dart';
import 'package:test_p1/core/features/sync/sync_controller.dart';
import 'package:test_p1/core/features/sync/sync_lifecycle.dart';
import 'package:test_p1/core/theme/theme_controller.dart';
import 'package:test_p1/design_system/theme.dart';
import 'package:test_p1/core/network/api_client.dart';
import 'package:test_p1/core/network/profile_dtos.dart';
import 'package:test_p1/features/auth/session_controller.dart';
import 'package:test_p1/features/profile/profile_repository.dart';
import 'package:test_p1/l10n/l10n.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Lock the app to Farsi and right-to-left, whatever the device is set to.
  final ProviderContainer container = ProviderContainer();
  SyncLifecycle.bindContainer(container);
  runApp(
    UncontrolledProviderScope(container: container, child: const TestP1App()),
  );
}

/// The router is a single mutable object, so it is created once per
/// container rather than on every rebuild.
final Provider<GoRouter> routerProvider = Provider<GoRouter>((Ref ref) {
  // The session gate reads this provider on every redirect. The controller
  // starts restoring immediately, so the gate stays closed while the
  // storage read is in flight and settles the moment it completes.
  final GoRouter router = createRouter(
    includeDevRoutes: kDebugMode,
    sessionStatus: () => ref.read(sessionControllerProvider),
  );
  ref.onDispose(router.dispose);

  // React to the session changing. The router's redirect builder only runs
  // before a navigation, so the app needs this extra watch to move the user
  // the instant a sign-in or sign-out lands (for example right after a
  // successful OTP verify lands on this screen).
  ref.listen<SessionStatus>(sessionControllerProvider, (
    SessionStatus? prev,
    SessionStatus status,
  ) {
    if (status == SessionStatus.restoring) return;
    if (status == SessionStatus.signedIn) {
      unawaited(_enterApp(ref, router));
    } else {
      router.go(AppRoutes.authWelcome);
    }
  });

  return router;
});

/// Opens the app after a sign-in: the one-time F04 onboarding flow on a
/// first login, the Home tab otherwise. When the local flag cannot be
/// read at all, the flow is skipped for this session - the same storage
/// carries the tokens, so a device that cannot read the flag could not
/// have opened a session either (this is only a guard).
Future<void> _enterApp(Ref ref, GoRouter router) async {
  // Profile is the source of truth for whether onboarding is done.
  try {
    final ApiResult<ProfileDto> result = await ref
        .read(profileRepositoryProvider)
        .getProfile();
    if (!ref.mounted) return;
    switch (result) {
      case ApiOk<ProfileDto>(:final ProfileDto data):
        router.go(data.isComplete ? AppRoutes.home : AppRoutes.onboarding);
      case ApiErr<ProfileDto>():
        router.go(AppRoutes.profileLoadError);
    }
  } catch (_) {
    if (!ref.mounted) return;
    router.go(AppRoutes.profileLoadError);
  }
}

/// Root widget. Exposed so widget tests can pump the whole app.
class TestP1App extends ConsumerStatefulWidget {
  const TestP1App({super.key});

  @override
  ConsumerState<TestP1App> createState() => _TestP1AppState();
}

class _TestP1AppState extends ConsumerState<TestP1App>
    with WidgetsBindingObserver {
  bool _started = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_started) {
        return;
      }
      _started = true;
      SyncLifecycle.setScope(ref);
      SyncLifecycle.on(SyncRunTrigger.open);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      SyncLifecycle.on(SyncRunTrigger.foreground);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Any transition into `signedIn` (verify, social sign-in, or a stored
    // session finishing its restore) kicks off a background sync run.
    ref.listen(sessionControllerProvider, (
      SessionStatus? previous,
      SessionStatus next,
    ) {
      if (next == SessionStatus.signedIn &&
          previous != SessionStatus.signedIn) {
        SyncLifecycle.on(SyncRunTrigger.signIn);
      }
    });
    final bool isDarkMode = ref.watch(themeControllerProvider);
    return MaterialApp.router(
      onGenerateTitle: (BuildContext context) => AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(isDarkMode: false),
      darkTheme: buildAppTheme(isDarkMode: true),
      themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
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
