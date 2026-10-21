import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:test_p1/app/constants.dart';
import 'package:test_p1/core/utils/persian_numbers.dart';
import 'package:test_p1/design_system/components/app_button.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/components/friendly_error.dart';
import 'package:test_p1/design_system/components/status_pill.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/home/dashboard_controller.dart';
import 'package:test_p1/features/home/latest_values_card.dart';
import 'package:test_p1/features/home/readiness_card.dart';
import 'package:test_p1/features/home/sync_status_card.dart';
import 'package:test_p1/features/insights/insight_trend_controller.dart';
import 'package:test_p1/l10n/l10n.dart';

/// Home tab: the F07 dashboard (readiness + latest local values) above the
/// F06 sync card, then the F05 record entry points.
///
/// The surface is offline-first: local values always render, the backend
/// cards keep stale data on screen and an offline pill says so. The sync
/// card stays visible and rebuilds off [syncControllerProvider].
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = context.l10n;
    final DashboardState st = ref.watch(dashboardControllerProvider);

    return AppScaffold(
      title: l.homeTitle,
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.pageHorizontal,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (st.offline) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: StatusPill(
                  label: l.dashOffline,
                  icon: Icons.cloud_off_outlined,
                  tone: StatusTone.gentleError,
                ),
              ),
            ],
            if (st.errorCode != null && st.readiness == null) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              FriendlyError(
                title: l.errorTitle,
                message: l.errorBody,
                onRetry: () =>
                    ref.read(dashboardControllerProvider.notifier).refresh(),
                retryLabel: l.errorRetry,
              ),
            ],
            if (st.summary != null) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              Text(
                l.dashSummary7(
                  PersianNumbers.toPersian(st.summary!.recordCount.toString()),
                ),
                style: AppTypeScale.caption,
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            ReadinessCard(state: st),
            const SizedBox(height: AppSpacing.sm),
            LatestValuesCard(
              values: st.latestValues,
              onMetricTap: (String metricKey) =>
                  _openMetricInsights(context, ref, metricKey),
            ),
            const SizedBox(height: AppSpacing.sm),
            const SyncStatusCard(),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: l.syncDevice,
              icon: Icons.devices_outlined,
              variant: AppButtonVariant.secondary,
              onPressed: () => context.push(AppRoutes.devices),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: l.recordsAddNew,
              icon: Icons.add,
              onPressed: () => context.push(AppRoutes.recordsNew),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: l.recordsViewAll,
              icon: Icons.list_outlined,
              variant: AppButtonVariant.secondary,
              onPressed: () => context.push(AppRoutes.records),
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
        ),
      ),
    );
  }

  /// Opens Insights pre-selected to [metricKey]'s history: the controller
  /// loads that metric first, then the shell switches to the Insights tab.
  void _openMetricInsights(
    BuildContext context,
    WidgetRef ref,
    String metricKey,
  ) {
    final InsightTrendState current = ref.read(insightTrendControllerProvider);
    ref
        .read(insightTrendControllerProvider.notifier)
        .load(metricType: metricKey, range: current.range);
    context.go(AppRoutes.insights);
  }
}
