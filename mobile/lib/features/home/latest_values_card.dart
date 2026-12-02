/// Latest values section for the Home dashboard.
///
/// One section label and one [AppListGroup]. Each row shows an outlined
/// icon, the metric name, a status dot with its word, and the value with its
/// unit. Tapping a row opens the details bottom sheet. Status logic stays in
/// [MetricRanges]; this file is presentation only.
library;

import 'package:flutter/material.dart';

import 'package:test_p1/core/utils/jalali_dates.dart';
import 'package:test_p1/core/utils/persian_numbers.dart';
import 'package:test_p1/design_system/components/app_button.dart';
import 'package:test_p1/design_system/components/app_list.dart';
import 'package:test_p1/design_system/components/value_text.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/home/domain/metric_ranges.dart';
import 'package:test_p1/features/records/data/health_record_local.dart';
import 'package:test_p1/l10n/l10n.dart';

class LatestValuesCard extends StatelessWidget {
  const LatestValuesCard({super.key, required this.values, this.onMetricTap});

  final List<HealthRecordLocal> values;

  /// Fired with the metric key when the sheet asks to view the trend.
  /// Null hides the sheet button.
  final ValueChanged<String>? onMetricTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final AppThemeTokens tokens = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AppSectionLabel(label: l.dashLatestTitle),
        if (values.isEmpty)
          Text(
            l.dashLatestEmpty,
            style: AppTypeScale.bodyMedium.copyWith(color: tokens.textMuted),
          )
        else ...<Widget>[
          AppListGroup(
            children: <Widget>[
              for (final HealthRecordLocal row in values) _row(context, l, row),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l.gaugeDisclaimer,
            style: AppTypeScale.caption.copyWith(color: tokens.textSubtle),
          ),
        ],
      ],
    );
  }

  Widget _row(BuildContext context, AppLocalizations l, HealthRecordLocal row) {
    final AppThemeTokens tokens = context.tokens;
    final MetricEvaluation ev = MetricRanges.evaluate(
      row.metricType,
      row.valueNum,
      row.valueNumSecondary,
      row.unit,
    );
    final Color dot = switch (ev.status) {
      MetricStatus.normal => tokens.primary,
      MetricStatus.attention || MetricStatus.danger => tokens.warning,
      MetricStatus.none => tokens.textSubtle,
    };
    return AppListRow(
      onTap: () => _openDetails(context, l, row, ev),
      leading: Icon(
        _metricIcon(row.metricType),
        size: 24,
        color: tokens.textMuted,
      ),
      title: _metricLabel(l, row.metricType),
      subtitleWidget: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          StatusDot(color: dot),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(
              _statusLabel(l, ev.status),
              style: AppTypeScale.caption.copyWith(color: tokens.textSubtle),
            ),
          ),
        ],
      ),
      trailing: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 150),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerEnd,
          child: ValueWithUnit(
            value: _valueText(row),
            unit: _displayUnit(row) ?? '',
          ),
        ),
      ),
    );
  }

  /// Opens the details bottom sheet for one record.
  void _openDetails(
    BuildContext context,
    AppLocalizations l,
    HealthRecordLocal row,
    MetricEvaluation ev,
  ) {
    final String metric = _metricLabel(l, row.metricType);
    final String value = _valueText(row);
    final String? unit = _displayUnit(row);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.tokens.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadii.modal),
        ),
      ),
      builder: (BuildContext sheetContext) {
        final AppLocalizations sl = sheetContext.l10n;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  metric,
                  style: AppTypeScale.h4.copyWith(
                    color: sheetContext.tokens.text,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  unit == null ? value : '$value $unit',
                  style: AppTypeScale.bodyMedium.copyWith(
                    color: sheetContext.tokens.text,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _statusLabel(sl, ev.status),
                  style: AppTypeScale.small.copyWith(
                    color: sheetContext.tokens.textMuted,
                  ),
                ),
                if (ev.status == MetricStatus.danger) ...<Widget>[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    sl.gaugeRecheckHint,
                    style: AppTypeScale.small.copyWith(
                      color: sheetContext.tokens.textMuted,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.xs),
                Text(
                  JalaliDates.dateTime(row.measuredAtUtc),
                  style: AppTypeScale.caption.copyWith(
                    color: sheetContext.tokens.textSubtle,
                  ),
                ),
                if (ev.implausible) ...<Widget>[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    sl.gaugeCheckValue,
                    style: AppTypeScale.small.copyWith(
                      color: sheetContext.tokens.textMuted,
                    ),
                  ),
                ],
                if (onMetricTap != null) ...<Widget>[
                  const SizedBox(height: AppSpacing.lg),
                  AppButton(
                    label: sl.gaugeViewTrend,
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      onMetricTap!(row.metricType);
                    },
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Outlined icon per metric key.
IconData _metricIcon(String key) {
  return switch (key) {
    'heart_rate' => Icons.favorite_border,
    'blood_pressure' => Icons.monitor_heart_outlined,
    'glucose' => Icons.bloodtype_outlined,
    'weight' => Icons.monitor_weight_outlined,
    'spo2' => Icons.air,
    'temperature' => Icons.thermostat,
    'steps' => Icons.directions_walk,
    'sleep' => Icons.bedtime_outlined,
    _ => Icons.show_chart,
  };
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
    _ => key,
  };
}

/// Farsi status word for rows and the sheet.
String _statusLabel(AppLocalizations l, MetricStatus status) {
  return switch (status) {
    MetricStatus.normal => l.gaugeNormal,
    MetricStatus.attention => l.gaugeCaution,
    MetricStatus.danger => l.gaugeDanger,
    MetricStatus.none => l.gaugeNone,
  };
}

/// Display unit: temperature shows the degree sign, others pass through.
String? _displayUnit(HealthRecordLocal row) {
  final String raw = (row.unit ?? '').trim();
  if (raw.isEmpty) return null;
  if (row.metricType == 'sleep') return null;
  if (row.metricType == 'temperature') {
    final String norm = raw.toLowerCase().replaceAll('\u00B0', '').trim();
    if (norm == 'c' || norm == 'celsius' || norm == 'degc') return '\u00B0C';
    return raw;
  }
  return raw;
}

/// `120/80` for blood pressure, plain number otherwise; Persian digits.
String _valueText(HealthRecordLocal row) {
  if (row.valueNum == null) return row.valueText ?? '';
  if (row.metricType == 'sleep') {
    final int total = row.valueNum!.round();
    final int h = total ~/ 60;
    final int m = total % 60;
    final String hours = PersianNumbers.toPersian(h.toString());
    final String minutes = PersianNumbers.toPersian(m.toString());
    return '$hours \u0633\u0627\u0639\u062A \u0648 $minutes \u062F\u0642\u06CC\u0642\u0647';
  }
  final String primary = _num(row.valueNum!);
  if (row.metricType == 'blood_pressure' && row.valueNumSecondary != null) {
    return '$primary/${_num(row.valueNumSecondary!)}';
  }
  return primary;
}

String _num(double v) {
  final String s = v == v.roundToDouble() ? v.toInt().toString() : v.toString();
  return PersianNumbers.toPersian(s);
}