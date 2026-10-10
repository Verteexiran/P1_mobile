/// F08 providers for the AI subsystem.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/features/ai/ai_repository.dart';
import 'package:test_p1/core/network/providers.dart';

/// Thin AI API over the single backend client.
final Provider<AiRepository> aiRepositoryProvider = Provider<AiRepository>((
  Ref ref,
) {
  return AiRepository(client: ref.read(apiClientProvider));
});
