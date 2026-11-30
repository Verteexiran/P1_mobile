import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/app/constants.dart';
import 'package:test_p1/design_system/components/app_page_body.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/components/friendly_error.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/home/dashboard_controller.dart';
import 'package:test_p1/features/home/latest_values_card.dart';
import 'package:test_p1/features/home/sync_status_card.dart';
import 'package:test_p1/features/home/today_at_glance_card.dart';
import 'package:test_p1/features/profile/profile_controller.dart';
import 'package:test_p1/l10n/l10n.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> with WidgetsBindingObserver {
  late DateTime _now;
  Timer? _clockTimer;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    WidgetsBinding.instance.addObserver(this);
    _clockTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => _refreshClock(),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ProfileState profile = ref.read(profileControllerProvider);
      if (profile.profile == null && profile.status != ProfileStatus.loading) {
        unawaited(ref.read(profileControllerProvider.notifier).load());
      }
    });
    // Dashboard refresh is handled via lifecycle events; no need to watch here.
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clockTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    setState(() => _now = DateTime.now());
    unawaited(ref.read(dashboardControllerProvider.notifier).refresh());
    final ProfileState profile = ref.read(profileControllerProvider);
    if (profile.profile == null) {
      unawaited(ref.read(profileControllerProvider.notifier).load());
    }
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    _refreshClock();
  }

  void _refreshClock() {
    if (!mounted) return;
    final DateTime previous = _now;
    final DateTime current = DateTime.now();
    setState(() => _now = current);
    if (previous.year != current.year ||
        previous.month != current.month ||
        previous.day != current.day) {
      unawaited(ref.read(dashboardControllerProvider.notifier).refresh());
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final ProfileState profileState = ref.watch(profileControllerProvider);
    final DashboardState dashboard = ref.watch(dashboardControllerProvider);
    final String? name = profileState.profile?.name?.trim();
    final String greeting = homeGreeting(l, _now.hour);

    // Always render something visible: loading, empty, error, or content.
    if (dashboard.loading &&
        dashboard.latestValues.isEmpty &&
        dashboard.todayRecords.isEmpty) {
      return AppScaffold(
        showAppBar: false,
        padded: false,
        body: AppPageBody(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const CircularProgressIndicator(),
                const SizedBox(height: AppSpacing.md),
                Text(l.dashLoading, style: AppTypeScale.bodyMedium),
              ],
            ),
          ),
        ),
      );
    }

    if (dashboard.errorCode != null &&
        dashboard.latestValues.isEmpty &&
        dashboard.todayRecords.isEmpty) {
      return AppScaffold(
        showAppBar: false,
        padded: false,
        body: AppPageBody(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                FriendlyError(
                  title: l.homeEmptyTitle,
                  message: l.homeEmptyBody,
                  retryLabel: l.errorRetry,
                  onRetry: () => unawaited(
                    ref.read(dashboardControllerProvider.notifier).refresh(),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return AppScaffold(
      showAppBar: false,
      padded: false,
      body: AppPageBody(
        child: SingleChildScrollView(
          padding: const EdgeInsetsDirectional.fromSTEB(0, 0, 0, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const SizedBox(height: 48),
              Image.asset(
                'assets/branding/logo-foreground.png',
                  color: context.tokens.primary,
                   colorBlendMode: BlendMode.srcIn,
                width: 120,
                height: 120,
              ),
              const Text(
                AppConfig.appName,
                textAlign: TextAlign.center,
                style: AppTypeScale.h2,
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                l.homeTitle,
                textAlign: TextAlign.center,
                style: AppTypeScale.h3,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                l.homeSubtitle,
                textAlign: TextAlign.center,
                style: AppTypeScale.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(
                '${_now.day}/${_now.month}/${_now.year}',
                textAlign: TextAlign.end,
                style: AppTypeScale.bodyMedium.copyWith(
                  color: context.tokens.textMuted,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                name == null || name.isEmpty ? greeting : '$greeting، $name',
                style: AppTypeScale.h1.copyWith(
                  fontSize: 32,
                  color: context.tokens.text,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              TodayAtGlanceCard(
                records: dashboard.todayRecords,
                loading: dashboard.loading && dashboard.todayRecords.isEmpty,
                error: dashboard.todayRecordsError,
                onRetry: () => unawaited(
                  ref.read(dashboardControllerProvider.notifier).refresh(),
                ),
                onAdd: () {},
              ),
              const SizedBox(height: AppSpacing.xl),
              LatestValuesCard(
                values: dashboard.latestValues,
              ),
              const SizedBox(height: AppSpacing.xl),
              const _AiSection(),
              const SizedBox(height: AppSpacing.xl),
              const SyncStatusCard(),
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }
}

/// A simple AI entry point section on the Home screen.
class _AiSection extends StatelessWidget {
  const _AiSection();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          l.homeAskAi,
          style: AppTypeScale.h4.copyWith(color: context.tokens.text),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l.homeAiQuestion,
          style: AppTypeScale.bodyMedium.copyWith(
            color: context.tokens.textMuted,
          ),
        ),
      ],
    );
  }
}

String homeGreeting(AppLocalizations l, int hour) {
  if (hour < 6) return l.homeGreetingNight;
  if (hour < 13) return l.homeGreetingMorning;
  if (hour < 19) return l.homeGreetingAfternoon;
  return l.homeGreetingEvening;
}