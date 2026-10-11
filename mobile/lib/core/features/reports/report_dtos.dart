/// F09: DTOs for the frozen `/reports` contract (docs/api/reports.md).
///
/// Parsing is tolerant: unknown keys are ignored (rules 4 additive-only
/// v1), every missing value becomes a documented default. Display code
/// decides what "empty" means, never the DTO. Report bodies are never
/// logged.
library;

import 'dart:convert';

import 'package:test_p1/core/features/reports/report_status.dart';

/// The four report kinds the backend accepts. Sent verbatim (rules 4).
class ReportKeys {
  ReportKeys._();

  static const String weekly = 'weekly_summary';
  static const String monthly = 'monthly_summary';
  static const String custom = 'custom_range';
  static const String doctor = 'doctor_summary';

  static const List<String> all = <String>[weekly, monthly, custom, doctor];
}

/// Metadata of one report (no body): `POST /reports` and `GET /reports`.
class ReportMetadataDto {
  const ReportMetadataDto({
    required this.id,
    required this.key,
    required this.title,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ReportMetadataDto.fromJson(Map<String, Object?> json) {
    return ReportMetadataDto(
      id: (json['id'] as num?)?.toInt() ?? 0,
      key: json['key'] as String? ?? '',
      title: json['title'] as String? ?? '',
      status: ReportStatusParsing.fromName(json['status'] as String?),
      createdAt: json['created_at'] as String? ?? '',
      updatedAt: json['updated_at'] as String? ?? '',
    );
  }

  final int id;
  final String key;
  final String title;
  final ReportStatus status;
  final String createdAt;
  final String updatedAt;
}

/// Full report: `GET /reports/{id}`. `body` is null while pending/running.
class ReportReadDto {
  const ReportReadDto({
    required this.id,
    required this.key,
    required this.title,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.body,
    this.payload,
  });

  factory ReportReadDto.fromJson(Map<String, Object?> json) {
    Map<String, Object?>? payload;
    final Object? raw = json['payload'];
    if (raw is Map) {
      payload = <String, Object?>{};
      for (final MapEntry<dynamic, dynamic> e in raw.entries) {
        payload[e.key.toString()] = e.value;
      }
    }
    return ReportReadDto(
      id: (json['id'] as num?)?.toInt() ?? 0,
      key: json['key'] as String? ?? '',
      title: json['title'] as String? ?? '',
      status: ReportStatusParsing.fromName(json['status'] as String?),
      createdAt: json['created_at'] as String? ?? '',
      updatedAt: json['updated_at'] as String? ?? '',
      body: json['body'] as String?,
      payload: payload,
    );
  }

  final int id;
  final String key;
  final String title;
  final ReportStatus status;
  final String createdAt;
  final String updatedAt;
  final String? body;
  final Map<String, Object?>? payload;

  /// Explicit limits the app must show next to the numbers
  /// (`payload.limitations[]`). Unknown shapes become an empty list.
  List<String> get limitations {
    final Map<String, Object?>? p = payload;
    if (p == null) return const <String>[];
    final Object? raw = p['limitations'];
    if (raw is! List) return const <String>[];
    final List<String> out = <String>[];
    for (final Object? item in raw) {
      if (item is String && item.isNotEmpty) out.add(item);
    }
    return out;
  }

  /// Encodes [payload] for the offline cache. Never includes the body
  /// twice: the body has its own column.
  String? get payloadJson {
    final Map<String, Object?>? p = payload;
    if (p == null) return null;
    try {
      return jsonEncode(p);
    } catch (_) {
      return null;
    }
  }
}

/// One page of report metadata: `GET /reports`.
class ReportListDto {
  const ReportListDto({
    required this.items,
    required this.total,
    required this.hasMore,
  });

  factory ReportListDto.fromJson(Map<String, Object?> json) {
    final List<ReportMetadataDto> items = <ReportMetadataDto>[];
    final Object? rawItems = json['items'];
    if (rawItems is List) {
      for (final Object? item in rawItems) {
        if (item is Map<String, Object?>) {
          items.add(ReportMetadataDto.fromJson(item));
        } else if (item is Map) {
          final Map<String, Object?> m = <String, Object?>{};
          for (final MapEntry<dynamic, dynamic> e in item.entries) {
            m[e.key.toString()] = e.value;
          }
          items.add(ReportMetadataDto.fromJson(m));
        }
      }
    }
    int total = items.length;
    bool hasMore = false;
    final Object? page = json['page'];
    if (page is Map) {
      final Object? t = page['total'];
      if (t is num) total = t.toInt();
      final Object? h = page['has_more'];
      if (h is bool) hasMore = h;
    }
    return ReportListDto(items: items, total: total, hasMore: hasMore);
  }

  final List<ReportMetadataDto> items;
  final int total;
  final bool hasMore;
}
