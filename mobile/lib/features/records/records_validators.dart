import 'package:test_p1/core/utils/persian_numbers.dart';

/// Technical-only validation, mirroring the frozen contract
/// (`HealthRecordCreateRequest`). No medical judgement: unusual values pass.
class RecordsValidators {
  const RecordsValidators._();

  static const int maxMetricLen = 64;
  static const int maxUnitLen = 32;
  static const int maxTextLen = 1000;
  static const int maxSourceLen = 64;

  static String? metricType(String? raw) {
    final String v = (raw ?? '').trim();
    if (v.isEmpty) return 'required';
    if (v.length > maxMetricLen) return 'tooLong';
    return null;
  }

  static String? unit(String? raw) {
    if (raw == null) return null;
    final String v = raw.trim();
    if (v.isEmpty) return null;
    if (v.length > maxUnitLen) return 'tooLong';
    return null;
  }

  static String? note(String? raw) {
    if (raw == null) return null;
    if (raw.trim().isEmpty) return null;
    if (raw.trim().length > maxTextLen) return 'tooLong';
    return null;
  }

  /// Parses a localized number; null when empty. Returns null + error code.
  static ({double? value, String? error}) number(
    String? raw, {
    required bool required,
  }) {
    final String latin = PersianNumbers.toLatin((raw ?? '').trim());
    if (latin.isEmpty) {
      return (value: null, error: required ? 'required' : null);
    }
    final double? parsed = double.tryParse(latin);
    if (parsed == null || !parsed.isFinite) {
      return (value: null, error: 'invalidNumber');
    }
    return (value: parsed, error: null);
  }

  /// At least one value slot is required (contract rule).
  static String? requireOneValue({double? a, double? b, String? text}) {
    final bool hasText = text != null && text.trim().isNotEmpty;
    if (a == null && b == null && !hasText) {
      return 'needsValue';
    }
    return null;
  }

  static String? dateRange({DateTime? start, DateTime? end}) {
    if (start != null && end != null && start.isAfter(end)) return 'badRange';
    return null;
  }

  /// Trims text; blank counts as absent (contract rule).
  static String? cleanText(String? raw) {
    if (raw == null) return null;
    final String v = raw.trim();
    return v.isEmpty ? null : v;
  }
}
