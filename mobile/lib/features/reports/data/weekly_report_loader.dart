import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_p1/features/records/data/health_record_local.dart';
import 'package:test_p1/features/records/data/health_record_repository.dart';
import 'package:test_p1/features/records/data/records_owner.dart';
import 'package:test_p1/features/records/data/records_providers.dart';
import 'package:test_p1/features/reports/domain/weekly_report.dart';

/// Top-level function that loads the weekly report for the current record owner.
///
/// The [now] parameter defaults to [DateTime.now()] only inside this function's
/// body; the calculation in [weekly_report.dart] never calls [DateTime.now()].
Future<WeeklyReportResult> loadWeeklyReport(WidgetRef ref, {DateTime? now}) async {
  final effectiveNow = now ?? DateTime.now();

  // Step a: read the owner key
  final ownerStore = ref.read(recordsOwnerStoreProvider);
  final ownerKey = await ownerStore.readOwner();
  if (ownerKey == null || ownerKey.isEmpty) {
    // Produce the zero-records result (reason: no_records)
    return WeeklyReport.compute(
      now: effectiveNow,
      tehranOffset: const Duration(hours: 3, minutes: 30),
      records: [],
    );
  }

  // Step b: get the repository
  final repository = await ref.read(healthRecordRepositoryProvider);

  // Step c: fetch EVERY page of records in the window [now - 7 days, now]
  final allRecords = <HealthRecordLocal>[];
  int offset = 0;
  const int limit = 100;
  final filter = RecordsFilter(
    startUtc: effectiveNow.subtract(const Duration(days: 7)),
    endUtc: effectiveNow,
  );

  while (true) {
    final page = await repository.list(
      ownerKey: ownerKey,
      filter: filter,
      limit: limit,
      offset: offset,
    );
    allRecords.addAll(page.items);
    if (!page.hasMore) break;
    offset += limit;
  }

  // Step d: compute the report
  return WeeklyReport.compute(
    now: effectiveNow,
    tehranOffset: const Duration(hours: 3, minutes: 30),
    records: allRecords,
  );
}