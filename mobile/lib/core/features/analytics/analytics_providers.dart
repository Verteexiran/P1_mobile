/// F07 providers for the analytics subsystem.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/features/analytics/analytics_repository.dart';
import 'package:test_p1/core/network/providers.dart';

/// Thin analytics API over the single backend client.
final Provider<AnalyticsRepository> analyticsRepositoryProvider =
    Provider<AnalyticsRepository>((Ref ref) {
      return AnalyticsRepository(client: ref.read(apiClientProvider));
    });
