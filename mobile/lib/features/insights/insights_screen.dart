import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/features/analytics/analytics_dtos.dart';
import 'package:test_p1/core/utils/persian_numbers.dart';
import 'package:test_p1/design_system/components/app_card.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/components/friendly_error.dart';
import 'package:test_p1/design_system/components/status_pill.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/insights/insight_trend_controller.dart';
import 'package:test_p1/features/insights/insights_trend_chart.dart';
import 'package:test_p1/l10n/l10n.dart';

/// F07 Insights tab: a trend card for one metric over a selectable range.
///
/// The screen only reads [insightTrendControllerProvider] and asks its
/// controller to load (rule 3). It never interprets the numbers medically
/// (rule 7): it shows the server's daily averages as a chart, an honest
/// trend word, coverage and the personal baseline — or "insufficient data"
/// / an error, never a guess.
class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({super.key});

  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen> {
  /// The metrics the picker offers — exactly the app's own recordable
  /// metrics, each with a Farsi label.
  static const List<String> _metrics = <String>[
    'heart_rate',
    'blood_pressure',
    'glucose',
    'weight',
    'spo2',
    'temperature',
    'steps',
    'resting_heart_rate',
    'sleep',
  ];

  @override
  void initState() {
    super.initState();
    // Load the default view once, after the first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final InsightTrendState st = ref.read(insightTrendControllerProvider);
      ref
          .read(insightTrendControllerProvider.notifier)
          .load(metricType: st.metricType, range: st.range);
    });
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
      'resting_heart_rate' => l.metricRestingHeartRate,
      'sleep' => l.metricSleep,
      _ => key,
    };
  }

  String _rangeLabel(AppLocalizations l, InsightRange r) {
    return switch (r) {
      InsightRange.days7 => l.insightsRange7,
      InsightRange.days30 => l.insightsRange30,
      InsightRange.days90 => l.insightsRange90,
    };
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final InsightTrendState st = ref.watch(insightTrendControllerProvider);
    final InsightTrendController ctrl = ref.read(
      insightTrendControllerProvider.notifier,
    );

    return AppScaffold(
      title: l.insightsTitle,
      body: ListView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.pageHorizontal,
          vertical: AppSpacing.md,
        ),
        children: <Widget>[
          _Picker(
            metrics: _metrics,
            metricLabel: (String k) => _metricLabel(l, k),
            rangeLabel: (InsightRange r) => _rangeLabel(l, r),
            metricType: st.metricType,
            range: st.range,
            onMetric: (String k) => ctrl.load(metricType: k, range: st.range),
            onRange: (InsightRange r) =>
                ctrl.load(metricType: st.metricType, range: r),
          ),
          const SizedBox(height: AppSpacing.md),
          _TrendCard(state: st),
          const SizedBox(height: AppSpacing.md),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}

/// Metric + range pickers. Two rows of segmented chips: metrics on top,
/// ranges below. Each chip keeps a 56 px tap target and an icon-free
/// filled/outlined treatment so selection is not signalled by colour
/// alone (rule 9 — the selected chip also reads "check"-like via weight).
class _Picker extends StatelessWidget {
  const _Picker({
    required this.metrics,
    required this.metricLabel,
    required this.rangeLabel,
    required this.metricType,
    required this.range,
    required this.onMetric,
    required this.onRange,
  });

  final List<String> metrics;
  final String Function(String key) metricLabel;
  final String Function(InsightRange range) rangeLabel;
  final String metricType;
  final InsightRange range;
  final ValueChanged<String> onMetric;
  final ValueChanged<InsightRange> onRange;

  /// How many metric chips fit in the visible grid (2 rows of 3).
  static const int _metricSlots = 6;

  /// Columns per grid row. 3 columns keep every chip wide enough for its
  /// Persian label at 360 dp without overflowing.
  static const int _metricColumns = 3;

  String _moreLabel(AppLocalizations l) => l.insightsMore;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(l.insightsMetricLabel, style: AppTypeScale.caption),
          const SizedBox(height: AppSpacing.sm),
          // Metric grid: 3 equal columns per row, 2 rows (6 slots). The last
          // slot is "بیشتر" when there are more metrics than fit; the rest
          // live in a bottom sheet.
          _ChipGrid(
            columns: _metricColumns,
            chips: <Widget>[
              for (final String key in metrics.take(_metricSlots - 1).toList())
                _Chip(
                  label: metricLabel(key),
                  selected: key == metricType,
                  onTap: () => onMetric(key),
                  semanticsLabel:
                      '${l.insightsMetricLabel}: ${metricLabel(key)}',
                ),
              if (metrics.length > _metricSlots - 1)
                _Chip(
                  label: _moreLabel(l),
                  selected: false,
                  onTap: () => _showMoreMetricBottomSheet(context, l),
                  semanticsLabel: l.insightsMore,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(l.insightsRangeLabel, style: AppTypeScale.caption),
          const SizedBox(height: AppSpacing.sm),
          // Range row: 3 equal columns in a single row. Extra ranges go
          // behind "بیشتر" in a bottom sheet.
          _ChipGrid(
            columns: _metricColumns,
            chips: <Widget>[
              for (final InsightRange r in InsightRange.values.take(3).toList())
                _Chip(
                  label: rangeLabel(r),
                  selected: r == range,
                  onTap: () => onRange(r),
                  semanticsLabel: '${l.insightsRangeLabel}: ${rangeLabel(r)}',
                ),
              if (InsightRange.values.length > 3)
                _Chip(
                  label: _moreLabel(l),
                  selected: false,
                  onTap: () => _showMoreRangeBottomSheet(context, l),
                  semanticsLabel: l.insightsMore,
                ),
            ],
          ),
        ],
      ),
    );
  }

  void _showMoreMetricBottomSheet(BuildContext context, AppLocalizations l) {
    _showMoreBottomSheet(
      context,
      title: l.insightsMetricLabel,
      items: metrics.skip(_metricSlots - 1).toList(),
      label: metricLabel,
      onTap: onMetric,
    );
  }

  void _showMoreRangeBottomSheet(BuildContext context, AppLocalizations l) {
    _showMoreBottomSheet(
      context,
      title: l.insightsRangeLabel,
      items: InsightRange.values
          .skip(3)
          .map((InsightRange r) => r.toString())
          .toList(),
      label: (String s) => rangeLabel(
        InsightRange.values.firstWhere((InsightRange e) => e.toString() == s),
      ),
      onTap: (String s) => onRange(
        InsightRange.values.firstWhere((InsightRange e) => e.toString() == s),
      ),
    );
  }

  void _showMoreBottomSheet(
    BuildContext context, {
    required String title,
    required List<String> items,
    required String Function(String) label,
    required ValueChanged<String> onTap,
  }) {
    showModalBottomSheet<void>(
      context: context,
      builder: (BuildContext c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text(title, style: AppTypeScale.smallMedium),
            ),
            const Divider(height: 1),
            ...items.map((String item) {
              return ListTile(
                title: Text(label(item)),
                onTap: () {
                  Navigator.pop(c);
                  onTap(item);
                },
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.semanticsLabel,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final bool sel = selected;
    return Semantics(
      label: semanticsLabel ?? label,
      button: true,
      selected: sel,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.chip),
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSizes.minTapTarget),
          decoration: BoxDecoration(
            color: sel ? context.tokens.primary : context.tokens.surface,
            borderRadius: BorderRadius.circular(AppRadii.chip),
            border: sel
                ? null
                : Border.all(
                    color: context.tokens.outline,
                    width: AppSizes.borderWidth,
                  ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              if (sel) ...<Widget>[
                const Icon(Icons.check, size: 20, color: Colors.white),
                const SizedBox(width: AppSpacing.xs),
              ],
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.center,
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypeScale.smallMedium.copyWith(
                      color: sel ? Colors.white : context.tokens.textMuted,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A grid of equal-width selector chips: [columns] chips per row.
///
/// Rows are built explicitly (not a [GridView]) so every chip keeps the
/// 56 px minimum tap target (rule 4) regardless of the label length, and
/// the labels themselves shrink with [FittedBox] instead of overflowing.
class _ChipGrid extends StatelessWidget {
  const _ChipGrid({required this.chips, this.columns = 3});

  final List<Widget> chips;
  final int columns;

  @override
  Widget build(BuildContext context) {
    if (chips.isEmpty) return const SizedBox.shrink();
    final int cols = columns < 1 ? 1 : columns;
    final List<List<Widget>> rows = <List<Widget>>[];
    for (int i = 0; i < chips.length; i += cols) {
      rows.add(chips.sublist(i, (i + cols).clamp(0, chips.length)));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (int r = 0; r < rows.length; r++) ...<Widget>[
          if (r > 0) const SizedBox(height: AppSpacing.sm),
          Row(
            children: <Widget>[
              for (int c = 0; c < cols; c++) ...<Widget>[
                Expanded(
                  child: Padding(
                    padding: EdgeInsetsDirectional.only(
                      end: c == cols - 1 ? 0 : AppSpacing.sm,
                    ),
                    child: c < rows[r].length ? rows[r][c] : const SizedBox(),
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

/// The trend card: chart + an honest trend word + coverage + baseline,
/// or loading / insufficient-data / error states. Never a diagnosis.
class _TrendCard extends ConsumerWidget {
  const _TrendCard({required this.state});

  final InsightTrendState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = context.l10n;
    final MetricSeries? s = state.series;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.show_chart, color: context.tokens.primary),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  l.insightsLineLegend,
                  style: AppTypeScale.bodyMedium,
                ),
              ),
              if (s != null && s.unit.isNotEmpty)
                Text(s.unit, style: AppTypeScale.caption),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          if (state.loading && s == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (state.errorCode != null && s == null)
            FriendlyError(
              title: l.errorTitle,
              message: _errorMessage(l, state.errorCode),
              onRetry: () =>
                  ref.read(insightTrendControllerProvider.notifier).retry(),
              retryLabel: l.errorRetry,
            )
          else if (s == null || s.points.isEmpty)
            _NoData(l: l)
          else ...<Widget>[
            InsightsTrendChart(series: s),
            const SizedBox(height: AppSpacing.md),
            _TrendSummary(state: state, s: s),
          ],
        ],
      ),
    );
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
}

/// Trend word + coverage + baseline + avg/min/max for the loaded series.
class _TrendSummary extends ConsumerWidget {
  const _TrendSummary({required this.state, required this.s});

  final InsightTrendState state;
  final MetricSeries s;

  String _num(double? v, {int frac = 1}) {
    if (v == null) return '—';
    final String str = v == v.roundToDouble()
        ? v.toInt().toString()
        : v.toStringAsFixed(frac);
    return PersianNumbers.toPersian(str);
  }

  ({String word, IconData icon, StatusTone tone}) _trend(AppLocalizations l) {
    if (s.trend.isInsufficient) {
      return (
        word: l.insightsTrendUnknown,
        icon: Icons.remove,
        tone: StatusTone.neutral,
      );
    }
    return switch (s.trend.direction) {
      'increasing' => (
        word: l.insightsTrendUp,
        icon: Icons.arrow_upward,
        tone: StatusTone.primary,
      ),
      'decreasing' => (
        word: l.insightsTrendDown,
        icon: Icons.arrow_downward,
        tone: StatusTone.primary,
      ),
      'stable' => (
        word: l.insightsTrendFlat,
        icon: Icons.remove,
        tone: StatusTone.neutral,
      ),
      _ => (
        word: l.insightsTrendUnknown,
        icon: Icons.remove,
        tone: StatusTone.neutral,
      ),
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = context.l10n;
    final ({String word, IconData icon, StatusTone tone}) t = _trend(l);

    // Window aggregates over the present buckets (display only; the server
    // already computed the trend — this just re-states what is on screen).
    final List<TrendPoint> present = s.points
        .where((TrendPoint p) => p.avg != null)
        .toList();
    final double? avg = present.isEmpty
        ? null
        : present.map((TrendPoint p) => p.avg!).reduce((a, b) => a + b) /
              present.length;
    final double? min = present.isEmpty
        ? null
        : present.map((TrendPoint p) => p.avg!).reduce((a, b) => a < b ? a : b);
    final double? max = present.isEmpty
        ? null
        : present.map((TrendPoint p) => p.avg!).reduce((a, b) => a > b ? a : b);
    final int count = present.fold<int>(
      0,
      (int a, TrendPoint p) => a + p.count,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        StatusPill(label: t.word, icon: t.icon, tone: t.tone),
        const SizedBox(height: AppSpacing.md),
        _Row(label: l.insightsChange, value: _changeString()),
        _Row(label: l.insightsAvg, value: '${_num(avg)} ${s.unit}'.trim()),
        _Row(label: l.insightsMin, value: '${_num(min)} ${s.unit}'.trim()),
        _Row(label: l.insightsMax, value: '${_num(max)} ${s.unit}'.trim()),
        _Row(
          label: l.insightsCount,
          value: PersianNumbers.toPersian(count.toString()),
        ),
        _Row(
          label: l.insightsCoverage,
          value:
              '${PersianNumbers.toPersian(s.coverage.observed.toString())}'
              ' / '
              '${PersianNumbers.toPersian(s.coverage.expected.toString())}',
        ),
        const SizedBox(height: AppSpacing.sm),
        _Baseline(l: l, baseline: s.baseline),
      ],
    );
  }

  String _changeString() {
    if (s.trend.change == null) return '';
    final double change = s.trend.change!;
    final String sign = change >= 0 ? '+' : '';
    final String formatted = PersianNumbers.toPersian(
      change.abs().toStringAsFixed(1),
    );
    return '$sign$formatted';
  }
}

/// The server's prior-history baseline, or an honest "not enough history".
class _Baseline extends StatelessWidget {
  const _Baseline({required this.l, required this.baseline});

  final AppLocalizations l;
  final BaselineStats? baseline;

  String _num(double? v) {
    if (v == null) return '—';
    final String s = v == v.roundToDouble()
        ? v.toInt().toString()
        : v.toStringAsFixed(1);
    return PersianNumbers.toPersian(s);
  }

  @override
  Widget build(BuildContext context) {
    final BaselineStats? b = baseline;
    if (b == null || !b.sufficient || b.mean == null) {
      return Text(l.insightsNoBaseline, style: AppTypeScale.caption);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(l.insightsBaseline, style: AppTypeScale.caption),
        const SizedBox(height: AppSpacing.xs),
        Text('${_num(b.mean)} ${b.unit}'.trim(), style: AppTypeScale.small),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: <Widget>[
          Expanded(child: Text(label, style: AppTypeScale.small)),
          Text(value, style: AppTypeScale.smallMedium),
        ],
      ),
    );
  }
}

/// Empty series: no buckets in the window. Says so, never invents data.
class _NoData extends StatelessWidget {
  const _NoData({required this.l});

  final AppLocalizations l;

  @override
  Widget build(BuildContext context) {
    return Padding(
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
  }
}
