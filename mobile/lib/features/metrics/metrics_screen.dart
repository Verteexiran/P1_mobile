/// Metrics overview: one row per visible metric in a single list group.
/// Tapping a row opens that metric's detail route.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:test_p1/app/constants.dart';
import 'package:test_p1/core/constants/visible_metrics.dart';
import 'package:test_p1/core/utils/jalali_dates.dart';
import 'package:test_p1/core/utils/persian_numbers.dart';
import 'package:test_p1/design_system/components/app_list.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/components/friendly_error.dart';
import 'package:test_p1/design_system/components/value_text.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/metrics/metrics_controller.dart';
import 'package:test_p1/features/records/data/health_record_local.dart';
import 'package:test_p1/l10n/l10n.dart';

/// Overview screen of the Metrics tab: one row per visible metric.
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
      return const AppScaffold(
        showAppBar: false,
        padded: false,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (state.error != null) {
      return AppScaffold(
        showAppBar: false,
        padded: false,
        body: Center(
          child: FriendlyError(
            title: l.errorTitle,
            message: l.errorBody,
            retryLabel: l.errorRetry,
            onRetry: () => ref
                .read(metricsControllerProvider.notifier)
                .refresh(),
          ),
        ),
      );
    }

    return AppScaffold(
      title: l.metricsTitle,
      padded: false,
      body: ListView(
        padding: const EdgeInsets.only(
          left: AppSpacing.pageHorizontal,
          right: AppSpacing.pageHorizontal,
          top: AppSpacing.sm,
          bottom: AppSpacing.xxl,
        ),
        children: <Widget>[
          AppListGroup(
            children: <Widget>[
              for (final String key in kVisibleMetrics)
                _metricRow(context, l, key, state.values[key]),
            ],
          ),
        ],
      ),
    );
  }

  AppListRow _metricRow(
    BuildContext context,
    AppLocalizations l,
    String key,
    HealthRecordLocal? record,
  ) {
    final AppThemeTokens tokens = context.tokens;

    return AppListRow(
      key: ValueKey<String>('metrics-$key'),
      onTap: () {
        context.push('${AppRoutes.metrics}/$key');
      },
      leading: Icon(
        _metricIcons[key] ?? Icons.show_chart,
        size: 22,
        color: tokens.textMuted,
      ),
      title: _metricLabel(l, key),
      subtitle: record != null
          ? '${l.metricsLastRecorded} ${JalaliDates.date(record.measuredAtUtc)}'
          : null,
      trailing: record != null
          ? ValueWithUnit(
              value: _valueText(record),
              unit: _unitText(record),
            )
          : Text(
              l.metricsNoValue,
              style: AppTypeScale.small.copyWith(color: tokens.textSubtle),
            ),
      showChevron: true,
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