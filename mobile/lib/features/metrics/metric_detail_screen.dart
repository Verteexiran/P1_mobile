import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_p1/core/features/analytics/analytics_dtos.dart';
import 'package:test_p1/design_system/components/app_card.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/components/friendly_error.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/insights/insight_trend_controller.dart';
import 'package:test_p1/features/insights/insights_trend_chart.dart';
import 'package:test_p1/l10n/l10n.dart';

/// Detail screen for one metric, reached at /metrics/:metricType.
/// The trend card is wired now; the history list is added in the next step.
class MetricDetailScreen extends ConsumerStatefulWidget {
  const MetricDetailScreen({super.key, required this.metricType});

  final String metricType;

  @override
  ConsumerState<MetricDetailScreen> createState() => _MetricDetailScreenState();
}

class _MetricDetailScreenState extends ConsumerState<MetricDetailScreen> {
  InsightRange _range = InsightRange.days30;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _load(_range);
    });
  }

  void _load(InsightRange range) {
    ref
        .read(insightTrendControllerProvider.notifier)
        .load(metricType: widget.metricType, range: range);
  }

  void _onRangeSelected(InsightRange range) {
    if (range == _range) return;
    setState(() => _range = range);
    _load(range);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final InsightTrendState trend = ref.watch(insightTrendControllerProvider);

    return AppScaffold(
      title: _metricLabel(l, widget.metricType),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: <Widget>[
          _RangeSelector(
            selected: _range,
            labelFor: (InsightRange r) => _rangeLabel(l, r),
            onSelected: _onRangeSelected,
          ),
          const SizedBox(height: AppSpacing.md),
          _TrendCard(
            state: trend,
            metricType: widget.metricType,
            l: l,
            onRetry: () =>
                ref.read(insightTrendControllerProvider.notifier).retry(),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(l.metricsHistoryTitle, style: AppTypeScale.bodySmall),
          const SizedBox(height: AppSpacing.sm),
          // History list goes here in the next step.
        ],
      ),
    );
  }
}

String _metricLabel(AppLocalizations l, String key) {
  return switch (key) {
    'heart_rate' => l.metricHeartRate,
    'blood_pressure' => l.metricBloodPressure,
    'glucose' => l.metricGlucose,
    'weight' => l.metricWeight,
    'spo2' => l.metricSpo2,
    'temperature' => l.metricTemperature,
    'steps' => l.metricSteps,
    'sleep' => l.metricSleep,
    _ => l.metricUnknown,
  };
}

String _rangeLabel(AppLocalizations l, InsightRange r) {
  return switch (r) {
    InsightRange.days7 => l.insightsRange7,
    InsightRange.days30 => l.insightsRange30,
    InsightRange.days90 => l.insightsRange90,
  };
}

String _errorMessage(AppLocalizations l, String? code) {
  return switch (code) {
    'network' => l.errorNetwork,
    'timeout' => l.errorTimeout,
    'offline' => l.errorOffline,
    'unauthorized' => l.errorUnauthorized,
    'forbidden' => l.errorForbidden,
    'not_found' => l.errorNotFound,
    'rate_limited' => l.errorRateLimited,
    'internal_error' => l.errorServer,
    _ => l.errorUnknown,
  };
}

String _trendWord(AppLocalizations l, TrendResult t) {
  final double? change = t.change;
  if (t.isInsufficient || change == null) return l.insightsTrendUnknown;
  if (change > 0) return l.insightsTrendUp;
  if (change < 0) return l.insightsTrendDown;
  return l.insightsTrendFlat;
}

class _RangeSelector extends StatelessWidget {
  const _RangeSelector({
    required this.selected,
    required this.labelFor,
    required this.onSelected,
  });

  final InsightRange selected;
  final String Function(InsightRange) labelFor;
  final ValueChanged<InsightRange> onSelected;

  @override
  Widget build(BuildContext context) {
    final List<Widget> children = <Widget>[];
    for (final InsightRange r in InsightRange.values) {
      if (children.isNotEmpty) {
        children.add(const SizedBox(width: AppSpacing.sm));
      }
      children.add(
        Expanded(
          child: _RangeChip(
            label: labelFor(r),
            selected: r == selected,
            onTap: () => onSelected(r),
          ),
        ),
      );
    }
    return Row(children: children);
  }
}

class _RangeChip extends StatelessWidget {
  const _RangeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppThemeTokens t = context.tokens;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.chip),
        child: Container(
          alignment: Alignment.center,
          constraints: const BoxConstraints(minHeight: AppSizes.minTapTarget),
          decoration: BoxDecoration(
            color: selected ? t.primarySoft : t.surfaceElevated,
            borderRadius: BorderRadius.circular(AppRadii.chip),
            border: Border.all(
              color: selected ? t.primary : t.outline,
              width: AppSizes.borderWidth,
            ),
          ),
          child: Text(
            label,
            style: AppTypeScale.smallMedium.copyWith(
              color: selected ? t.primary : t.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _TrendCard extends StatelessWidget {
  const _TrendCard({
    required this.state,
    required this.metricType,
    required this.l,
    required this.onRetry,
  });

  final InsightTrendState state;
  final String metricType;
  final AppLocalizations l;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final AppThemeTokens t = context.tokens;
    // A series from another metric must never be drawn for this one.
    final MetricSeries? s = state.metricType == metricType ? state.series : null;

    final Widget body;
    if (state.loading) {
      body = const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl),
        child: Center(child: CircularProgressIndicator()),
      );
    } else if (state.errorCode != null && s == null) {
      body = FriendlyError(
        title: l.errorTitle,
        message: _errorMessage(l, state.errorCode),
        onRetry: onRetry,
        retryLabel: l.errorRetry,
      );
    } else if (s == null || s.points.isEmpty) {
      body = Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(l.insightsNoDataTitle, style: AppTypeScale.smallMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(l.insightsNoDataBody, style: AppTypeScale.small),
          ],
        ),
      );
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (state.offline)
            Text(
              l.errorOffline,
              style: AppTypeScale.caption.copyWith(color: t.warning),
            ),
          InsightsTrendChart(series: s),
          const SizedBox(height: AppSpacing.sm),
          Text(
            _trendWord(l, s.trend),
            style: AppTypeScale.bodyMedium.copyWith(
              color: t.text,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      );
    }

    return AppCard(child: body);
  }
}