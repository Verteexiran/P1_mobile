/// Report data provider: read-only report computation from the local database.
///
/// Layer: controller (Riverpod) -> repository -> data source. This provider
/// reads only, makes no network calls, and never logs health values or
/// personal data.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/features/records/data/health_record_local.dart';
import 'package:test_p1/features/records/data/health_record_repository.dart';
import 'package:test_p1/features/records/data/records_owner.dart';
import 'package:test_p1/features/records/data/records_providers.dart';
import 'package:test_p1/features/reports/domain/report_period.dart';
import 'package:test_p1/features/reports/domain/report_summary.dart';

const int _maxReadings = 500; // safety limit for yearly periods

/// Parameters for a report query. Equality is by period type plus the local
/// calendar date of [anchor], so the same anchor instant in different time
/// zones does not create duplicate entries.
class ReportQuery {
  const ReportQuery({
    required this.periodType,
    required this.anchor,
  });

  final ReportPeriodType periodType;
  final DateTime anchor;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
          other is ReportQuery &&
              runtimeType == other.runtimeType &&
              periodType == other.periodType &&
              _sameLocalDate(anchor, other.anchor);

  @override
  int get hashCode => Object.hash(periodType, _localDateKey(anchor));

  static bool _sameLocalDate(DateTime a, DateTime b) {
    final la = a.toLocal();
    final lb = b.toLocal();
    return la.year == lb.year &&
        la.month == lb.month &&
        la.day == lb.day;
  }

  static int _localDateKey(DateTime d) {
    final l = d.toLocal();
    return Object.hash(l.year, l.month, l.day);
  }
}

/// Computes [ReportResult] for [query] from the local database.
///
/// Reads only (paginated `HealthRecordRepository.list` by date range). No
/// writes, no network, no logging of health values or personal data.
final reportProvider = FutureProvider.family<ReportResult, ReportQuery>(
  (ref, query) async {
    final repository = await ref.read(healthRecordRepositoryProvider);
    final ownerStore = ref.read(recordsOwnerStoreProvider);
    final ownerKey = await ownerStore.readOwner();

    final period = ReportPeriod.forDate(query.periodType, query.anchor);
    final readings = <HealthRecordLocal>[];

    if (ownerKey != null && ownerKey.isNotEmpty) {
      int offset = 0;
      const int limit = 100;
      while (true) {
        final page = await repository.list(
          ownerKey: ownerKey,
          filter: RecordsFilter(
            startUtc: period.start,
            endUtc: period.end,
          ),
          limit: limit,
          offset: offset,
        );
        readings.addAll(page.items);
        if (readings.length >= _maxReadings) {
          readings.removeRange(0, readings.length - _maxReadings);
          break;
        }
        if (!page.hasMore) break;
        offset += limit;
      }
    }

    return computeReport(readings, period);
  },
);
