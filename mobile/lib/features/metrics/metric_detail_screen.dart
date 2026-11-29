import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_p1/core/features/analytics/analytics_dtos.dart';
import 'package:test_p1/core/utils/jalali_dates.dart';
import 'package:test_p1/core/utils/persian_numbers.dart';
import 'package:test_p1/design_system/components/app_card.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/components/empty_state.dart';
import 'package:test_p1/design_system/components/friendly_error.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/insights/insight_trend_controller.dart';
import 'package:test_p1/features/insights/insights_trend_chart.dart';
import 'package:test_p1/features/profile/profile_controller.dart';
import 'package:test_p1/features/records/data/health_record_local.dart';
import 'package:test_p1/features/records/data/health_record_repository.dart';
import 'package:test_p1/features/records/data/records_owner.dart';
import 'package:test_p1/features/records/data/records_providers.dart';
import 'package:test_p1/l10n/l10n.dart';

/// Detail screen for one metric, reached at /metrics/:metricType.
/// Range selector and trend card on top, full history of this metric below.
class MetricDetailScreen extends ConsumerStatefulWidget {
  const MetricDetailScreen({super.key, required this.metricType});

  final String metricType;

  @override
  ConsumerState<MetricDetailScreen> createState() => _MetricDetailScreenState();
}

class _MetricDetailScreenState extends ConsumerState<MetricDetailScreen> {
  InsightRange _range = InsightRange.days30;
  late Future<List<HealthRecordLocal>> _history;

  @override
  void initState() {
    super.initState();
    _history = _loadHistory();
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

  /// All records of this metric for the signed-in owner, newest first.
  /// Owner resolution mirrors RecordsListController._ownerKey exactly, so
  /// both screens always read the same rows.
  Future<List<HealthRecordLocal>> _loadHistory() async {
    final HealthRecordRepository repo =
        await ref.read(healthRecordRepositoryProvider);
    final String owner = await _resolveOwnerKey();
    final RecordsPage page = await repo.list(
      ownerKey: owner,
      filter: RecordsFilter(metricType: widget.metricType),
      limit: 1000,
    );
    final List<HealthRecordLocal> items = <HealthRecordLocal>[...page.items];
    items.sort(
      (HealthRecordLocal a, HealthRecordLocal b) =>
          b.measuredAtUtc.compareTo(a.measuredAtUtc),
    );
    return items;
  }

  Future<String> _resolveOwnerKey() async {
    final RecordsOwnerStore store = ref.read(recordsOwnerStoreProvider);
    final String? stored = await store.readOwner();
    if (stored != null && stored.isNotEmpty) return stored;
    final profile = ref.read(profileControllerProvider).profile;
    final String fallback = profile == null ? 'local' : 'user-${profile.userId}';
    await store.setOwner(fallback);
    return fallback;
  }

  void _retryHistory() {
    setState(() {
      _history = _loadHistory();
    });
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
          FutureBuilder<List<HealthRecordLocal>>(
            future: _history,
            builder: (BuildContext context,
                AsyncSnapshot<List<HealthRecordLocal>> snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snapshot.hasError) {
                return FriendlyError(
                  title: l.errorTitle,
                  message: l.errorBody,
                  onRetry: _retryHistory,
                  retryLabel: l.errorRetry,
                );
              }
              final List<HealthRecordLocal> items =
                  snapshot.data ?? const <HealthRecordLocal>[];
              if (items.isEmpty) {
                return EmptyState(
                  icon: Icons.favorite_outline,
                  title: l.metricsHistoryTitle,
                  message: l.metricsHistoryEmpty,
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  for (final HealthRecordLocal record in items)
                    _HistoryRow(record: record),
                ],
              );
            },
          ),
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

/// Value with unit, in Persian digits. Blood pressure shows systolic/diastolic.
String _valueText(HealthRecordLocal r) {
  final double? primary = r.valueNum;
  if (primary == null) return r.valueText ?? '';
  String fmt(double x) =>
      PersianNumbers.format(x, fractionDigits: x % 1 == 0 ? 0 : 1);
  final double? secondary = r.valueNumSecondary;
  final String body = (r.metricType == 'blood_pressure' && secondary != null)
      ? '${fmt(primary)}/${fmt(secondary)}'
      : fmt(primary);
  final String unit = r.unit ?? '';
  return unit.isEmpty ? body : '$body $unit';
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
    final MetricSeries? s =
        state.metricType == metricType ? state.series : null;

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

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.record});

  final HealthRecordLocal record;

  @override
  Widget build(BuildContext context) {
    final AppThemeTokens t = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              _valueText(record),
              style: AppTypeScale.bodyMedium.copyWith(
                color: t.text,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              PersianNumbers.toPersian(
                JalaliDates.dateTime(record.measuredAtUtc),
              ),
              style: AppTypeScale.caption.copyWith(color: t.textSubtle),
            ),
          ],
        ),
      ),
    );
  }
}