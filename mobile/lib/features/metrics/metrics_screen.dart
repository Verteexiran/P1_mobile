/// Metrics overview: a two-column grid with the latest local value of every
/// visible metric. Tapping a tile opens that metric's detail route.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:test_p1/app/constants.dart';
import 'package:test_p1/core/constants/visible_metrics.dart';
import 'package:test_p1/core/utils/jalali_dates.dart';
import 'package:test_p1/core/utils/persian_numbers.dart';
import 'package:test_p1/design_system/components/app_card.dart';
import 'package:test_p1/design_system/components/app_page_body.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/components/friendly_error.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/metrics/metrics_controller.dart';
import 'package:test_p1/features/records/data/health_record_local.dart';
import 'package:test_p1/l10n/l10n.dart';

/// Overview screen of the Metrics tab: one tile per visible metric.
class MetricsScreen extends ConsumerWidget {
  const MetricsScreen({super.key});

  /// Icon per metric key; unknown keys fall back to [Icons.show_chart].
  static final Map<String, IconData> _metricIcons = <String, IconData>{
    'heart_rate': Icons.favorite,
    'blood_pressure': Icons.bloodtype,
    'glucose': Icons.local_hospital,
    'weight': Icons.line_weight,
    'spo2': Icons.air,
    'temperature': Icons.thermostat,
    'steps': Icons.directions_run,
    'sleep': Icons.nightlight,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = context.l10n;
    final MetricsState state = ref.watch(metricsControllerProvider);

    if (state.loading) {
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

    if (state.error != null) {
      return AppScaffold(
        showAppBar: false,
        padded: false,
        body: AppPageBody(
          child: Center(
            child: FriendlyError(
              title: l.errorTitle,
              message: l.errorBody,
              retryLabel: l.errorRetry,
              onRetry: () => ref
                  .read(metricsControllerProvider.notifier)
                  .refresh(),
            ),
          ),
        ),
      );
    }

    return AppScaffold(
      title: l.metricsTitle,
      body: AppPageBody(
        child: GridView.count(
          crossAxisCount: 2,
          mainAxisSpacing: AppSpacing.lg,
          crossAxisSpacing: AppSpacing.lg,
          childAspectRatio: 0.9,
          children: <Widget>[
            for (final String key in kVisibleMetrics)
              _MetricTile(metricKey: key, record: state.values[key]),
          ],
        ),
      ),
    );
  }
}
/// One metric tile: icon, Farsi label, latest value + unit, last-recorded
/// date in subtle text. Tapping drills down to `/metrics/<metricType>`.
class _MetricTile extends StatelessWidget {
  const _MetricTile({required this.metricKey, this.record});

  final String metricKey;
  final HealthRecordLocal? record;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final bool hasValue = record != null;

    return AppCard(
      key: ValueKey<String>('metrics-$metricKey'),
      onTap: () {
        context.push('${AppRoutes.metrics}/$metricKey');
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            MetricsScreen._metricIcons[metricKey] ?? Icons.show_chart,
            size: 40,
            color: context.tokens.primary,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            _metricLabel(l, metricKey),
            style: AppTypeScale.bodyMedium.copyWith(
              color: context.tokens.text,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            hasValue
                ? '${_valueText(record!)}${_unitText(record!)}'
                : l.metricsNoValue,
            style: AppTypeScale.metricValue.copyWith(
              color: context.tokens.text,
            ),
          ),
          if (hasValue) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            Text(
              '${l.metricsLastRecorded} ${JalaliDates.date(record!.measuredAtUtc)}',
              style: AppTypeScale.caption.copyWith(
                color: context.tokens.textSubtle,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Farsi label for a known metric key; unknown keys pass through.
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

/// `120/80` for blood pressure, plain number otherwise; Persian digits.
String _valueText(HealthRecordLocal row) {
  if (row.valueNum == null) return row.valueText ?? '';
  if (row.metricType == 'blood_pressure' && row.valueNumSecondary != null) {
    return '${_num(row.valueNum!)}/${_num(row.valueNumSecondary!)}';
  }
  return _num(row.valueNum!);
}

/// `valueNum` as Persian digits; whole numbers show no decimal point.
String _num(double v) {
  final String s = v == v.roundToDouble() ? v.toInt().toString() : v.toString();
  return PersianNumbers.toPersian(s);
}

/// Display unit prefixed with a space, or empty when there is none.
String _unitText(HealthRecordLocal row) {
  final String raw = (row.unit ?? '').trim();
  if (raw.isEmpty) return '';
  if (row.metricType == 'sleep') return '';
  if (row.metricType == 'temperature') {
    final String norm = raw.toLowerCase().replaceAll('°', '').trim();
    if (norm == 'c' || norm == 'celsius' || norm == 'degc') return ' °C';
    return ' $raw';
  }
  return ' $raw';
}