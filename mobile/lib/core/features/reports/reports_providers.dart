/// F09 providers for the reports subsystem.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/features/reports/report_cache.dart';
import 'package:test_p1/core/features/reports/reports_repository.dart';
import 'package:test_p1/core/network/providers.dart';
import 'package:test_p1/features/records/data/records_providers.dart';

/// Thin reports API over the single backend client.
final Provider<ReportsRepository> reportsRepositoryProvider =
    Provider<ReportsRepository>((Ref ref) {
      return ReportsRepository(client: ref.read(apiClientProvider));
    });

/// Offline cache of finished reports. Overridden in tests with an
/// in-memory executor.
final Provider<Future<ReportCache>> reportCacheProvider =
    Provider<Future<ReportCache>>((Ref ref) async {
      final executor = await ref.watch(localDatabaseProvider).database;
      return ReportCache(executor);
    });
