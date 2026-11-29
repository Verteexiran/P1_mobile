# Engineering Merge Plan: Mobile Metrics Detail Screen

## Detail screen API sheet

1. lib/features/insights/insight_trend_controller.dart:
   - Provider name: insightTrendControllerProvider
   - State class: InsightTrendState
   - State fields: range (InsightRange), metricType (String), chartType (InsightChartType), loading (bool), offline (bool), errorCode (String?), series (MetricSeries?)
   - load(...) signature: Future<void> load({required String metricType, required InsightRange range})
   - retry() signature: Future<void> retry() => load(metricType: state.metricType, range: state.range)

2. lib/features/insights/insights_screen.dart:
   - Range chips l10n keys: insightsRange7, insightsRange30, insightsRange90
   - Trend card loading: CircularProgressIndicator
   - Trend card error: shows error with retry button (uses errorRetry, errorTitle)
   - Trend card insufficient data: _NoData widget shows insightsNoDataTitle + insightsNoDataBody
   - Metric-label switch (exact):
     'heart_rate' => l.metricHeartRate,
     'blood_pressure' => l.metricBloodPressure,
     'glucose' => l.metricGlucose,
     'weight' => l.metricWeight,
     'spo2' => l.metricSpo2,
     'temperature' => l.metricTemperature,
     'steps' => l.metricSteps,
     'sleep' => l.metricSleep,
     _ => key

3. lib/features/insights/insights_trend_chart.dart:
   - Constructor parameters: required MetricSeries series, bool showTrendLine, bool showBars

4. lib/core/features/analytics/analytics_dtos.dart:
   - InsightRange values: InsightRange.days7(7), InsightRange.days30(30), InsightRange.days90(90) [from insight_trend_controller]
   - MetricSeries fields: metricType (String), unit (String), granularity (String), periodStart (String), periodEnd (String), points (List<TrendPoint>), coverage (AnalyticsCoverage), trend (TrendResult), baseline (BaselineStats?)
   - MetricSeries unit examples: 'bpm', 'mmHg', 'mg/dL'
   - TrendPoint fields: date (String - ISO8601 UTC), avg (double?), min (double?), max (double?), count (int)
   - AnalyticsCoverage fields: basis (String), expected (int), observed (int), ratio (double)

5. lib/features/records/data/health_record_repository.dart:
   - list(...) method signature: Future<RecordsPage> list({required String ownerKey, RecordsFilter filter = const RecordsFilter(), int limit = 100, int offset = 0, RecordsOrder order = RecordsOrder.newestFirst})
   - RecordsPage items field: final List<HealthRecordLocal> items
   - RecordsFilter constructor: const RecordsFilter({this.metricType, this.sourceKey, this.startUtc, this.endUtc})

6. lib/features/records/data/records_providers.dart:
   - Provider names: localDatabaseProvider, healthRecordRepositoryProvider, recordsOwnerStoreProvider

7. lib/features/records/data/records_owner.dart and records_list_controller.dart:
   - Owner key obtained via: SecureRecordsOwnerStore.readOwner() (FlutterSecureStorage) or InMemoryRecordsOwnerStore (in-memory string)
   - RecordsOwnerStore.readOwner() returns Future<String?>

8. lib/features/records/data/health_record_local.dart:
   - Exact field names: id, ownerKey, clientRecordId, metricType, valueNum, valueNumSecondary, valueText, unit, measuredAtUtc, sourceKey, deviceId, sourceRecordId, extra, syncState, serverRecordId, syncRejectReason, createdAtUtc, updatedAtUtc

9. lib/core/utils/jalali_dates.dart and lib/core/utils/persian_numbers.dart:
   - jalali_dates.dart methods: date(DateTime utc), long(DateTime utc), dateTime(DateTime utc), fromIso(String iso8601Utc, {bool withTime = false}), jalaliToGregorian(int year, int month, int day), toGregorian(int year, int month, int day), fromJalali(int year, int month, int day), gregorianToJalali(DateTime utc), toJalali(DateTime utc)
   - persian_numbers.dart methods: toPersian(String input), toLatin(String input), digits(num input), format(num value, {int fractionDigits = 0})

10. lib/app/router.dart:
    - MetricDetailScreen construction: MetricDetailScreen(metricType: state.pathParameters['metricType']!)
    - Parameter name: metricType

11. lib/l10n/app_fa.arb:
    - Confirmed keys exist: insightsRange7, insightsRange30, insightsRange90, insightsLineLegend, insightsNoDataTitle, insightsNoDataBody, errorTitle, errorRetry, errorNetwork, errorServer, errorUnknown, metricsHistoryTitle, metricsHistoryEmpty
    - Metric label keys used by switch: metricHeartRate, metricBloodPressure, metricGlucose, metricWeight, metricSpo2, metricTemperature, metricSteps, metricSleep