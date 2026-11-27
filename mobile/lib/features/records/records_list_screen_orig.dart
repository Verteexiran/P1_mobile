import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:test_p1/app/constants.dart';
import 'package:test_p1/core/utils/jalali_dates.dart';
import 'package:test_p1/core/utils/persian_numbers.dart';
import 'package:test_p1/design_system/components/app_button.dart';
import 'package:test_p1/design_system/components/app_card.dart';
import 'package:test_p1/design_system/components/app_page_body.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/components/status_pill.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/home/sync_status_card.dart';
import 'package:test_p1/features/records/records_catalog.dart';
import 'package:test_p1/features/records/records_list_controller.dart';
import 'package:test_p1/features/records/data/health_record_local.dart';
import 'package:test_p1/l10n/l10n.dart';

/// F05: paged, fully offline list of the signed-in owner's local records.
/// Widgets never touch SQL directly; every read goes through
/// [recordsListControllerProvider] (rules layering).
class RecordsListScreen extends ConsumerWidget {
  final ScrollController _scrollController = ScrollController();

  RecordsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = context.l10n;
    final RecordsListState state = ref.watch(recordsListControllerProvider);

    return AppScaffold(
      title: l.recordsTitle,
      body: AppPageBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (final HealthRecordLocal r in state.rows)
              Padding(
                padding: const EdgeInsets.only(
                  top: AppSpacing.lg,
                  bottom: AppSpacing.sm,
                ),
                child: AppCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              _metricLabel(l, r.metricType),
                              style: AppTypeScale.bodyMedium,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              r.unit == null ||
                                      r.unit!.isEmpty ||
                                      r.metricType == 'sleep'
                                  ? _valueText(r)
                                  : '${_valueText(r)} ${r.unit}',
                              style: AppTypeScale.small.copyWith(
                                color: context.tokens.textSubtle,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      if (r.syncState == SyncState.synced)
                        const StatusPill(
                          label: 'synced',
                          icon: Icons.check_circle_outline,
                          tone: StatusTone.success,
                        )
                      else if (r.syncState == SyncState.rejected)
                        const StatusPill(
                          label: 'rejected',
                          icon: Icons.cancel_outlined,
                          tone: StatusTone.gentleError,
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// Infinite scroll: near the end, ask for the next page.
  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(recordsListControllerProvider.notifier).loadMore();
    }
  }

  String _metricLabel(AppLocalizations l, String key) {
    switch (key) {
      case 'heart_rate':
        return l.metricHeartRate;
      case 'blood_pressure':
        return l.metricBloodPressure;
      case 'glucose':
        return l.metricGlucose;
      case 'weight':
        return l.metricWeight;
      case 'spo2':
        return l.metricSpo2;
      case 'temperature':
        return l.metricTemperature;
      case 'steps':
        return l.metricSteps;
      case 'sleep':
        return l.metricSleep;
      default:
        return key;
    }
  }

  String _valueText(HealthRecordLocal r) {
    if (r.valueNum != null) {
      if (r.metricType == 'sleep') {
        final int total = r.valueNum!.round();
        final int h = total ~/ 60;
        final int m = total % 60;
        return '$h ساعت و $m دقیقه'.replaceAllMapped(
          RegExp(r'\d+'),
          (m) => PersianNumbers.toPersian(m.group(0)!),
        );
      }
      final String primary = _num(r.valueNum!);
      if (r.metricType == 'blood_pressure' && r.valueNumSecondary != null) {
        return '$primary/${_num(r.valueNumSecondary!)}';
      }
      return primary;
    }
    return r.valueText ?? '';
  }

  String _num(double v) {
    final String s = v == v.roundToDouble()
        ? v.toInt().toString()
        : v.toString();
    return PersianNumbers.toPersian(s);
  }
}
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/home/sync_status_card.dart';
import 'package:test_p1/features/records/records_catalog.dart';
import 'package:test_p1/features/records/records_list_controller.dart';
import 'package:test_p1/features/records/data/health_record_local.dart';
import 'package:test_p1/l10n/l10n.dart';

/// F05: paged, fully offline list of the signed-in owner's local records.
/// Widgets never touch SQL directly; every read goes through
/// [recordsListControllerProvider] (rules layering).
class RecordsListScreen extends ConsumerWidget {
  final ScrollController _scrollController = ScrollController();

  RecordsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = context.l10n;
    final RecordsListState state = ref.watch(recordsListControllerProvider);

    return AppScaffold(
      title: l.recordsTitle,
      body: AppPageBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (final HealthRecordLocal r in state.rows)
              Padding(
                padding: const EdgeInsets.only(
                  top: AppSpacing.lg,
                  bottom: AppSpacing.sm,
                ),
                child: AppCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              _metricLabel(l, r.metricType),
                              style: AppTypeScale.bodyMedium,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              r.unit == null ||
                                      r.unit!.isEmpty ||
                                      r.metricType == 'sleep'
                                  ? _valueText(r)
                                  : '${_valueText(r)} ${r.unit}',
                              style: AppTypeScale.small.copyWith(
                                color: context.tokens.textSubtle,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      if (r.syncState == SyncState.synced)
                        const StatusPill(
                          label: 'synced',
                          icon: Icons.check_circle_outline,
                          tone: StatusTone.success,
                        )
                      else if (r.syncState == SyncState.rejected)
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: <Widget>[
                            const StatusPill(
                              label: 'rejected',
                              icon: Icons.error_outline,
                              tone: StatusTone.gentleError,
                            ),
                            Padding(
                              padding: const EdgeInsets.only(top: AppSpacing.xs),
                              child: Text(
                                'reject reason',
                                style: AppTypeScale.caption.copyWith(
                                  color: context.tokens.error,
                                ),
                                textAlign: TextAlign.end,
                              ),
                            ),
                          ],
                        )
                      else
                        const StatusPill(label: 'pending', icon: Icons.schedule),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
}

  }

}

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// Infinite scroll: near the end, ask for the next page.
  void _onScroll() {
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 200) {
      ref.read(recordsListControllerProvider.notifier).loadMore();
    }
  }

  String _metricLabel(AppLocalizations l, String key) {
    switch (key) {
      case 'heart_rate':
        return l.metricHeartRate;
      case 'blood_pressure':
        return l.metricBloodPressure;
      case 'glucose':
        return l.metricGlucose;
      case 'weight':
        return l.metricWeight;
      case 'spo2':
        return l.metricSpo2;
      case 'temperature':
        return l.metricTemperature;
      case 'steps':
        return l.metricSteps;
      case 'sleep':
        return l.metricSleep;
      default:
        return key;
    }
  }

  String _valueText(HealthRecordLocal r) {
    if (r.valueNum != null) {
      if (r.metricType == 'sleep') {
        final int total = r.valueNum!.round();
        final int h = total ~/ 60;
        final int m = total % 60;
        return '$h ساعت و $m دقیقه'.replaceAllMapped(
          RegExp(r'\d+'),
          (m) => PersianNumbers.toPersian(m.group(0)!),
        );
      }
      final String primary = _num(r.valueNum!);
      if (r.metricType == 'blood_pressure' && r.valueNumSecondary != null) {
        return '$primary/${_num(r.valueNumSecondary!)}';
      }
      return primary;
    }
    return r.valueText ?? '';
  }

  String _num(double v) {
    final String s = v == v.roundToDouble()
        ? v.toInt().toString()
        : v.toString();
    return PersianNumbers.toPersian(s);
  }
}
String _metricLabel(AppLocalizations l, String key) {
    switch (key) {
      case 'heart_rate':
        return l.metricHeartRate;
      case 'blood_pressure':
        return l.metricBloodPressure;
      case 'glucose':
        return l.metricGlucose;
      case 'weight':
        return l.metricWeight;
      case 'spo2':
        return l.metricSpo2;
      case 'temperature':
        return l.metricTemperature;
      case 'steps':
        return l.metricSteps;
      case 'sleep':
        return l.metricSleep;
      default:
        return key;
    }
  }

  String _valueText(HealthRecordLocal r) {
    if (r.valueNum != null) {
      if (r.metricType == 'sleep') {
        final int total = r.valueNum!.round();
        final int h = total ~/ 60;
        final int m = total % 60;
        return '$h ساعت و $m دقیقه'.replaceAllMapped(
          RegExp(r'\d+'),
          (m) => PersianNumbers.toPersian(m.group(0)!),
        );
      }
      final String primary = _num(r.valueNum!);
      if (r.metricType == 'blood_pressure' && r.valueNumSecondary != null) {
        return '$primary/${_num(r.valueNumSecondary!)}';
      }
      return primary;
    }
    return r.valueText ?? '';
  }

  String _num(double v) {
    final String s = v == v.roundToDouble()
        ? v.toInt().toString()
        : v.toString();
    return PersianNumbers.toPersian(s);
  }
}