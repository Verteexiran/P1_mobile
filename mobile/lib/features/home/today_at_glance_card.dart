import 'package:flutter/material.dart';

import 'package:test_p1/core/utils/persian_numbers.dart';
import 'package:test_p1/design_system/components/app_card.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/records/data/health_record_local.dart';
import 'package:test_p1/l10n/l10n.dart';

class TodayAtGlanceCard extends StatelessWidget {
  const TodayAtGlanceCard({
    super.key,
    required this.records,
    required this.loading,
    required this.error,
    required this.onRetry,
    required this.onAdd,
  });

  final List<HealthRecordLocal> records;
  final bool loading;
  final bool error;
  final VoidCallback onRetry;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final AppThemeTokens tokens = context.tokens;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  l.homeTodayHeading,
                  style: AppTypeScale.label.copyWith(color: tokens.textMuted),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Semantics(
                label: l.homeRecordManual,
                button: true,
                child: InkWell(
                  onTap: onAdd,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: tokens.primary,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Icon(Icons.add, color: tokens.onPrimary, size: 22),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            PersianNumbers.toPersian(records.length.toString()),
            style: AppTypeScale.display.copyWith(color: tokens.text),
          ),
          const SizedBox(height: AppSpacing.md),
          if (records.isEmpty && !loading && !error)
            Text(
              l.homeTodayEmpty,
              style: AppTypeScale.bodyMedium.copyWith(color: tokens.textMuted),
            ),
          if (loading && records.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: tokens.textMuted,
                  ),
                ),
              ),
            )
          else if (error)
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    l.homeTodayError,
                    style: AppTypeScale.small.copyWith(color: tokens.textMuted),
                  ),
                ),
                TextButton(
                  onPressed: onRetry,
                  child: Text(
                    l.errorRetry,
                    style: AppTypeScale.smallMedium.copyWith(
                      color: tokens.primary,
                    ),
                  ),
                ),
              ],
            )
          else if (records.isEmpty)
            const SizedBox.shrink()
          else
            Column(
              children: <Widget>[
                for (int i = 0; i < records.length; i++) ...<Widget>[
                  if (i > 0)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.sm,
                      ),
                      child: Divider(
                        height: 1,
                        color: tokens.outline,
                      ),
                    ),
                  _RecordRow(record: records[i], l: l),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _RecordRow extends StatelessWidget {
  const _RecordRow({required this.record, required this.l});

  final HealthRecordLocal record;
  final AppLocalizations l;

  @override
  Widget build(BuildContext context) {
    final AppThemeTokens tokens = context.tokens;
    final String value = _valueText(record);
    final DateTime localTime = record.measuredAtUtc.toLocal();
    final String time = PersianNumbers.toPersian(
      '${localTime.hour.toString().padLeft(2, '0')}:'
      '${localTime.minute.toString().padLeft(2, '0')}',
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: context.tokens.textMuted,
              shape: BoxShape.circle,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                _metricLabel(record.metricType),
                style: AppTypeScale.bodyMedium.copyWith(color: tokens.text),
              ),
              const SizedBox(height: 2),
              Text(
                '${_sourceLabel(record.sourceKey)} · ${_syncLabel(record.syncState)}',
                style: AppTypeScale.caption.copyWith(color: tokens.textSubtle),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                value,
                textAlign: TextAlign.end,
                style: AppTypeScale.bodyMedium.copyWith(color: tokens.text),
              ),
              const SizedBox(height: 2),
              Text(
                time,
                style: AppTypeScale.caption.copyWith(color: tokens.textSubtle),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _metricLabel(String key) => switch (key) {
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

  String _sourceLabel(String key) => switch (key) {
    'manual' => l.homeRecordManual,
    'google_fit' || 'apple_health' => l.homeRecordDevice,
    _ => key,
  };

  String _syncLabel(SyncState state) => switch (state) {
    SyncState.pending => l.statusPending,
    SyncState.synced => l.statusSynced,
    SyncState.rejected => l.syncRejected,
  };

  String _valueText(HealthRecordLocal row) {
    if (row.valueNum == null) {
      return row.valueText?.trim().isNotEmpty == true
          ? row.valueText!.trim()
          : l.homeRecordNoValue;
    }
    if (row.metricType == 'sleep') {
      final int minutes = row.valueNum!.round();
      final int hours = minutes ~/ 60;
      final int remainder = minutes % 60;
      return '${PersianNumbers.toPersian(hours.toString())} ساعت '
          '${PersianNumbers.toPersian(remainder.toString())} دقیقه';
    }
    String number(double value) => PersianNumbers.toPersian(
      value == value.roundToDouble()
          ? value.toInt().toString()
          : value.toString(),
    );
    final String primary = number(row.valueNum!);
    final String measurement =
        row.metricType == 'blood_pressure' && row.valueNumSecondary != null
        ? '$primary/${number(row.valueNumSecondary!)}'
        : primary;
    final String unit = (row.unit ?? '').trim();
    return unit.isEmpty ? measurement : '$measurement $unit';
  }
}
