/// The outcome of attempting to load the weekly report.
class WeeklyReportLoadOutcome {
  /// `true` when the repository call errored; the [report] below is then only a
  /// placeholder and must not be shown as a successful calculation.
  final bool hasError;

  /// Human-readable reason for the failure, if [hasError] is `true`.
  final String? error;

  /// Total number of [HealthRecordLocal] rows read from the window.
  final int recordCount;

  /// The computed report, when [hasError] is `false`.
  final WeeklyReportResult report;

  const WeeklyReportLoadOutcome._({
    required this.hasError,
    this.error,
    required this.recordCount,
    required this.report,
  });

  factory WeeklyReportLoadOutcome.ok(WeeklyReportResult report, int recordCount) =>
      WeeklyReportLoadOutcome._(
        hasError: false,
        error: null,
        recordCount: recordCount,
        report: report,
      );

  factory WeeklyReportLoadOutcome.error(String error, {int recordCount = 0}) =>
      WeeklyReportLoadOutcome._(
        hasError: true,
        error: error,
        recordCount: recordCount,
        report: const WeeklyReportResult(),
      );
}

/// Loads the weekly report for the current record owner.
///
/// Reads the owner key from [recordsOwnerStoreProvider]; when no owner key is
/// present it returns an empty report with reason `no_records`. Otherwise it
/// fetches *every* page of [HealthRecordLocal] rows inside the window
/// `[now - 7 days, now]` by following the repository's pagination until
/// [RecordsPage.hasMore] is `false`, then delegates the calculation to
/// [WeeklyReport.compute] with the Tehran offset of +03:30.
///
/// The [now] parameter is supplied by the outermost call site (by default
/// [DateTime.now()]); the loader itself never calls [DateTime.now()].
Future<WeeklyReportLoadOutcome> loadWeeklyReport({
  DateTime now = DateTime.now(),
  required WidgetRef ref,
}) async {
  try {
    final RecordsOwnerStore ownerStore = ref.read(recordsOwnerStoreProvider);
    final String? ownerKey = await ownerStore.readOwner();

    if (ownerKey == null || ownerKey.isEmpty) {
      return WeeklyReportLoadOutcome.ok(
        const WeeklyReportResult(
          blocks: <WeeklyMetricBlock>[],
          reason: 'no_records',
          coveragePercent: 0,
          dailyPoints: <WeeklyDailyPoint>[],
          limitations: <WeeklyLimitation>[],
        ),
        recordCount: 0,
      );
    }

    final HealthRecordRepository repository = await ref.read(healthRecordRepositoryProvider.future);

    final List<HealthRecordLocal> records = <HealthRecordLocal>[];
    int offset = 0;
    bool hasMore = true;
    const int limit = 100;
    final RecordsFilter filter = RecordsFilter(
      startUtc: now.subtract(const Duration(days: 7)),
      endUtc: now,
    );

    while (hasMore) {
      final RecordsPage page = await repository.list(
        ownerKey: ownerKey,
        filter: filter,
        limit: limit,
        offset: offset,
      );
      records.addAll(page.items);
      hasMore = page.hasMore;
      offset += limit;
    }

    return WeeklyReportLoadOutcome.ok(
      WeeklyReport.compute(
        now: now,
        tehranOffset: const Duration(hours: 3, minutes: 30),
        records: records,
      ),
      recordCount: records.length,
    );
  } catch (e) {
    return WeeklyReportLoadOutcome.error(e.toString());
  }
}

