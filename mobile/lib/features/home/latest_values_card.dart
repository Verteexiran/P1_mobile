/// Minimal latest values section for the Home dashboard.
///
/// Calm, compact and offline-first: a start-aligned H4 title with normal top
/// padding, a centered 3-per-row [Wrap] of full-ring gauge tiles, then one
/// small disclaimer caption. Tapping a tile opens the details bottom sheet.
/// Status logic stays in [MetricRanges]; this file is presentation only.
library;

import 'package:flutter/material.dart';

import 'package:test_p1/core/utils/jalali_dates.dart';
import 'package:test_p1/core/utils/persian_numbers.dart';
import 'package:test_p1/design_system/components/app_button.dart';
import 'package:test_p1/design_system/components/health_gauge.dart';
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
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              l.dashLatestTitle,
              style: AppTypeScale.h4.copyWith(color: context.tokens.text),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (values.isEmpty)
            Text(l.dashLatestEmpty, style: AppTypeScale.small)
          else ...<Widget>[
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                const double gap = AppSpacing.lg;
                final double tileWidth = ((constraints.maxWidth - gap * 2) / 3)
                    .floorToDouble();
                return Wrap(
                  spacing: gap,
                  runSpacing: AppSpacing.xl,
                  alignment: WrapAlignment.center,
                  children: <Widget>[
                    for (final HealthRecordLocal row in values)
                      SizedBox(
                        width: tileWidth,
                        child: _gauge(context, l, row),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                l.gaugeDisclaimer,
                style: AppTypeScale.caption.copyWith(
                  color: context.tokens.textSubtle,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// One minimal tile: classification and display unit only.
  Widget _gauge(
    BuildContext context,
    AppLocalizations l,
    HealthRecordLocal row,
  ) {
    final MetricEvaluation ev = MetricRanges.evaluate(
      row.metricType,
      row.valueNum,
      row.valueNumSecondary,
      row.unit,
    );
    return HealthGauge(
      metricKey: row.metricType,
      label: _metricLabel(l, row.metricType),
      valueText: _valueText(row),
      unit: _displayUnit(row),
      status: ev.status,
      bandLabel: ev.status == MetricStatus.none
          ? ''
          : _statusLabel(l, ev.status),
      onTap: (_) => _openDetails(context, l, row, ev),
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

/// Farsi status word for the sheet and semantics.
String _statusLabel(AppLocalizations l, MetricStatus status) {
  return switch (status) {
    MetricStatus.normal => l.gaugeNormal,
    MetricStatus.attention => l.gaugeCaution,
    MetricStatus.danger => l.gaugeDanger,
    MetricStatus.none => l.gaugeNone,
  };
}

/// Display unit: temperature shows "°C", others pass through verbatim.
String? _displayUnit(HealthRecordLocal row) {
  final String raw = (row.unit ?? '').trim();
  if (raw.isEmpty) return null;
  if (row.metricType == 'sleep') return null;
  if (row.metricType == 'temperature') {
    final String norm = raw.toLowerCase().replaceAll('°', '').trim();
    if (norm == 'c' || norm == 'celsius' || norm == 'degc') return '°C';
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
    return '${PersianNumbers.toPersian(h.toString())} ساعت و ${PersianNumbers.toPersian(m.toString())} دقیقه';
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
