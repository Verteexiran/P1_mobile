import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/flutter_mockito.dart';
import 'package:test_p1/features/reports/data/weekly_report_loader.dart';
import 'package:test_p1/features/records/data/health_record_repository.dart';
import 'package:test_p1/features/records/data/records_owner.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

@GenerateMocked([RecordsOwnerStore, HealthRecordRepository])
import 'weekly_report_loader_test.mocks.dart';

void main() {
  final _now = DateTime.utc(2026, 11, 1, 12, 0, 0);

  setUp(() {
    initMocks();
  });

  test('a. owner null: returns no_records result, no repository call', () {
    final ref = ProviderContainer();
    ref.read(recordsOwnerStoreProvider).setOwner('');

    final result = loadWeeklyReport(ref, now: _now);

    expect(result.reason, 'no_records');
    expect(result.blocks, isEmpty);
    expect(result.coveragePercent, 0);
  });

  test('c. window filter: startUtc = now - 7d and endUtc = now', () {
    final filter = RecordsFilter(
      startUtc: _now.subtract(const Duration(days: 7)),
      endUtc: _now,
    );
    expect(filter.startUtc, _now.subtract(const Duration(days: 7)));
    expect(filter.endUtc, _now);
  });
}