/// F07 "latest values" card: the newest local record for each known metric,
/// rendered offline-first from the phone's own history (rule 6) as a
/// two-column grid of clinical circular gauges. Values carry Persian
/// digits; blood pressure keeps its `120/80` form. Tapping a gauge opens
/// that metric's history in Insights. Gauge bands are informational
/// reference context, never a diagnosis.
library;

import 'package:flutter/material.dart';

import 'package:test_p1/core/utils/persian_numbers.dart';
import 'package:test_p1/design_system/components/app_card.dart';
import 'package:test_p1/design_system/components/health_gauge.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/home/metric_bands.dart';
import 'package:test_p1/features/records/data/health_record_local.dart';
import 'package:test_p1/l10n/l10n.dart';

class LatestValuesCard extends StatelessWidget {
  const LatestValuesCard({super.key, required this.values, this.onMetricTap});

  final List<HealthRecordLocal> values;

  /// Fired with the metric key when a gauge is tapped. Null disables taps.
  final ValueChanged<String>? onMetricTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.timeline, color: AppColors.primary),
              const SizedBox(width: AppSpacing.sm),
              Text(l.dashLatestTitle, style: AppTypeScale.bodyMedium),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (values.isEmpty)
            Text(l.dashLatestEmpty, style: AppTypeScale.small)
          else ...<Widget>[
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: AppSpacing.sm,
                crossAxisSpacing: AppSpacing.sm,
                mainAxisExtent: 144,
              ),
              itemCount: values.length,
              itemBuilder: (BuildContext context, int index) {
                final HealthRecordLocal row = values[index];
                final MetricBand band = MetricBands.classify(
                  row.metricType,
                  row.valueNum,
                  row.valueNumSecondary,
                );
                return Center(
                  child: HealthGauge(
                    metricKey: row.metricType,
                    label: _metricLabel(l, row.metricType),
                    valueText: _valueText(row),
                    unit: (row.unit ?? '').isEmpty ? null : row.unit,
                    band: band,
                    bandLabel: _bandLabel(l, band),
                    onTap: onMetricTap,
                  ),
                );
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(l.gaugeDisclaimer, style: AppTypeScale.caption),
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
    _ => key,
  };
}

/// Farsi band word; unknown (e.g. weight) shows no band line.
String? _bandLabel(AppLocalizations l, MetricBand band) {
  return switch (band) {
    MetricBand.normal => l.gaugeNormal,
    MetricBand.caution => l.gaugeCaution,
    MetricBand.danger => l.gaugeDanger,
    MetricBand.unknown => null,
  };
}

/// `120/80` for blood pressure, plain number otherwise; Persian digits.
String _valueText(HealthRecordLocal row) {
  if (row.valueNum == null) return row.valueText ?? '';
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
