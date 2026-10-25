/// F06 network DTOs for the frozen sync API (docs/api/sync.md) and the
/// device registry API (docs/engineering/task-a10-final-report.md).
///
/// Only the fields the mobile worker needs live here. `fromJson` reads known
/// keys and ignores the rest, so additive backend changes cannot break
/// parsing. No code generation is used.
library;

/// A health source the backend may register and the worker may upload to.
///
/// Only the machine key (e.g. `manual`) is carried here; display names are a
/// UI concern.
class HealthSourceRef {
  const HealthSourceRef({required this.key, required this.displayName});

  factory HealthSourceRef.fromJson(Map<String, Object?> json) {
    return HealthSourceRef(
      key: json['key'] as String? ?? '',
      displayName: json['display_name'] as String? ?? '',
    );
  }

  final String key;
  final String displayName;

  Map<String, Object?> toJson() => <String, Object?>{
    'key': key,
    'display_name': displayName,
  };

  static List<HealthSourceRef> parseList(Map<String, Object?> json) {
    final Object? items = json['items'];
    if (items is! List) return <HealthSourceRef>[];
    return items
        .whereType<Map<String, Object?>>()
        .map(HealthSourceRef.fromJson)
        .toList();
  }
}

/// `GET /devices/sources` — the read-only source list.
class HealthSourceListResponse {
  const HealthSourceListResponse({required this.items});

  factory HealthSourceListResponse.fromJson(Map<String, Object?> json) =>
      HealthSourceListResponse(items: HealthSourceRef.parseList(json));

  final List<HealthSourceRef> items;

  Map<String, Object?> toJson() => <String, Object?>{
    'items': items.map((s) => s.toJson()).toList(),
  };
}

/// One registered device (`GET /devices`, `POST /devices` response).
class DeviceRead {
  const DeviceRead({
    required this.id,
    required this.name,
    required this.externalId,
    required this.source,
    required this.createdAt,
    required this.updatedAt,
  });

  factory DeviceRead.fromJson(Map<String, Object?> json) {
    final Object? source = json['source'];
    String sourceKey = '';
    if (source is Map) {
      final Object? key = source['key'];
      if (key is String) {
        sourceKey = key;
      }
    } else if (source is String) {
      sourceKey = source;
    }
    final Object? rawId = json['id'];
    final int id = rawId is int ? rawId : (rawId is num ? rawId.toInt() : 0);
    return DeviceRead(
      id: id,
      name: json['name'] as String? ?? '',
      externalId: json['external_id'] as String? ?? '',
      source: sourceKey,
      createdAt: _asDateTime(json['created_at']),
      updatedAt: _asDateTime(json['updated_at']),
    );
  }

  final int id;
  final String name;
  final String externalId;
  final String source;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'name': name,
    'external_id': externalId,
    'source': source,
    if (createdAt != null) 'created_at': createdAt!.toUtc().toIso8601String(),
    if (updatedAt != null) 'updated_at': updatedAt!.toUtc().toIso8601String(),
  };

  static DateTime? _asDateTime(Object? value) {
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
    }
    if (value is num) {
      return DateTime.fromMillisecondsSinceEpoch(value.toInt(), isUtc: true);
    }
    if (value is String) {
      return DateTime.tryParse(value);
    }
    return null;
  }
}

/// Page of the authenticated user's devices (`GET /devices`).
class DeviceListResponse {
  const DeviceListResponse({required this.items, this.hasMore = false});

  factory DeviceListResponse.fromJson(Map<String, Object?> json) {
    final Object? items = json['items'];
    final List<DeviceRead> parsed = items is List
        ? items
              .whereType<Map<String, Object?>>()
              .map(DeviceRead.fromJson)
              .toList()
        : <DeviceRead>[];
    bool hasMore = false;
    final Object? page = json['page'];
    if (page is Map<String, Object?>) {
      final Object? more = page['has_more'];
      if (more is bool) {
        hasMore = more;
      } else if (more is num) {
        hasMore = more.toInt() == 1;
      }
    }
    return DeviceListResponse(items: parsed, hasMore: hasMore);
  }

  final List<DeviceRead> items;
  final bool hasMore;
}

/// `POST /devices` request. `source_key` is the health source of the records
/// the device uploads; only known keys are accepted (`manual`,
/// `apple_health`, `google_fit`); anything else is rejected with 422.
class DeviceRegistrationRequest {
  const DeviceRegistrationRequest({
    required this.name,
    required this.sourceKey,
    required this.externalId,
    this.kind,
    this.brand,
    this.platform,
    this.dataPlatform,
    this.model,
    this.status,
    this.lastImportAt,
  });

  factory DeviceRegistrationRequest.fromJson(Map<String, Object?> json) {
    return DeviceRegistrationRequest(
      name: json['name'] as String? ?? '',
      sourceKey: json['source_key'] as String? ?? '',
      externalId: json['external_id'] as String? ?? '',
      kind: json['kind'] as String?,
      brand: json['brand'] as String?,
      platform: json['platform'] as String?,
      dataPlatform: json['data_platform'] as String?,
      model: json['model'] as String?,
      status: json['status'] as String?,
    );
  }

  final String name;
  final String sourceKey;
  final String externalId;

  /// `phone` or `watch` — the device kind, per the B1 contract.
  final String? kind;

  /// Watch brand: `samsung`, `apple`, `xiaomi`; null for phones.
  final String? brand;

  /// `android` or `ios`.
  final String? platform;

  /// Health store key: `google_fit` or `apple_health`.
  final String? dataPlatform;

  /// Optional model name, e.g. "Galaxy Watch 6".
  final String? model;

  /// `connected` or `disconnected`.
  final String? status;

  /// UTC ISO-8601 of the last successful import.
  final DateTime? lastImportAt;

  Map<String, Object?> toJson() => <String, Object?>{
    'name': name,
    'source_key': sourceKey,
    'external_id': externalId,
    if (kind != null) 'kind': kind,
    if (brand != null) 'brand': brand,
    if (platform != null) 'platform': platform,
    if (dataPlatform != null) 'data_platform': dataPlatform,
    if (model != null) 'model': model,
    if (status != null) 'status': status,
    if (lastImportAt != null)
      'last_import_at': lastImportAt!.toUtc().toIso8601String(),
  };
}

/// One record in an upload batch (`POST /sync/upload.records`).
class SyncUploadRecord {
  const SyncUploadRecord({
    required this.clientRecordId,
    required this.metricType,
    required this.measuredAt,
    this.valueNum,
    this.valueNumSecondary,
    this.unit,
    this.valueText,
    this.sourceRecordId,
    this.extra,
  });

  factory SyncUploadRecord.fromJson(Map<String, Object?> json) {
    return SyncUploadRecord(
      clientRecordId: json['client_record_id'] as String? ?? '',
      metricType: json['metric_type'] as String? ?? '',
      measuredAt: _asDateTime(json['measured_at']) ?? DateTime.utc(1970),
      valueNum: _asDouble(json['value_num']),
      valueNumSecondary: _asDouble(json['value_num_secondary']),
      unit: json['unit'] as String?,
      valueText: json['value_text'] as String?,
      sourceRecordId: json['source_record_id'] as String?,
      extra: json['extra'] is Map<String, Object?>
          ? json['extra'] as Map<String, Object?>
          : null,
    );
  }

  final String clientRecordId;
  final String metricType;
  final DateTime measuredAt;
  final double? valueNum;
  final double? valueNumSecondary;
  final String? unit;
  final String? valueText;
  final String? sourceRecordId;
  final Map<String, Object?>? extra;

  Map<String, Object?> toJson() => <String, Object?>{
    'client_record_id': clientRecordId,
    'metric_type': metricType,
    'measured_at': measuredAt.toUtc().toIso8601String(),
    if (valueNum != null) 'value_num': valueNum,
    if (valueNumSecondary != null) 'value_num_secondary': valueNumSecondary,
    if (unit != null) 'unit': unit,
    if (valueText != null) 'value_text': valueText,
    if (sourceRecordId != null) 'source_record_id': sourceRecordId,
    if (extra != null) 'extra': extra,
  };

  static double? _asDouble(Object? value) {
    if (value is double) {
      return value;
    }
    if (value is num && value is! bool) {
      return value.toDouble();
    }
    return null;
  }

  static DateTime? _asDateTime(Object? value) {
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
    }
    if (value is num) {
      return DateTime.fromMillisecondsSinceEpoch(value.toInt(), isUtc: true);
    }
    if (value is String) {
      return DateTime.tryParse(value);
    }
    return null;
  }
}

/// `POST /sync/upload` request (docs/api/sync.md, §POST).
class SyncUploadRequest {
  const SyncUploadRequest({
    required this.sourceKey,
    required this.clientId,
    this.deviceId,
    required this.sentAt,
    required this.records,
  });

  factory SyncUploadRequest.fromJson(Map<String, Object?> json) {
    final Object? records = json['records'];
    final List<SyncUploadRecord> parsed = records is List
        ? records
              .whereType<Map<String, Object?>>()
              .map(SyncUploadRecord.fromJson)
              .toList()
        : <SyncUploadRecord>[];
    return SyncUploadRequest(
      sourceKey: json['source_key'] as String? ?? '',
      clientId: json['client_id'] as String? ?? '',
      deviceId: _asInt(json['device_id']),
      sentAt: _asDateTime(json['sent_at']) ?? DateTime.utc(1970),
      records: parsed,
    );
  }

  final String sourceKey;
  final String clientId;
  final int? deviceId;
  final DateTime sentAt;
  final List<SyncUploadRecord> records;

  Map<String, Object?> toJson() => <String, Object?>{
    'source_key': sourceKey,
    'client_id': clientId,
    if (deviceId != null) 'device_id': deviceId,
    'sent_at': sentAt.toUtc().toIso8601String(),
    'records': records.map((SyncUploadRecord r) => r.toJson()).toList(),
  };

  static int? _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return null;
  }

  static DateTime? _asDateTime(Object? value) {
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
    }
    if (value is num) {
      return DateTime.fromMillisecondsSinceEpoch(value.toInt(), isUtc: true);
    }
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}

/// Per-source status row of `GET /sync/status`.
class SyncStatusSource {
  const SyncStatusSource({
    required this.sourceKey,
    required this.cursor,
    required this.lastSyncAt,
  });

  factory SyncStatusSource.fromJson(Map<String, Object?> json) =>
      SyncStatusSource(
        sourceKey: json['source_key'] as String? ?? '',
        cursor: json['cursor'] as String?,
        lastSyncAt: _asDateTime(json['last_sync_at']),
      );

  final String sourceKey;
  final String? cursor;
  final DateTime? lastSyncAt;

  static DateTime? _asDateTime(Object? value) {
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
    }
    if (value is num) {
      return DateTime.fromMillisecondsSinceEpoch(value.toInt(), isUtc: true);
    }
    if (value is String) {
      return DateTime.tryParse(value);
    }
    return null;
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'source_key': sourceKey,
    if (cursor != null) 'cursor': cursor,
    if (lastSyncAt != null)
      'last_sync_at': lastSyncAt!.toUtc().toIso8601String(),
  };
}

/// Per-source status row of `GET /sync/status` (DTO-facing).
class SyncStatusResponse {
  const SyncStatusResponse({
    required this.serverTime,
    required this.maxBatchSize,
    required this.sources,
  });

  factory SyncStatusResponse.fromJson(Map<String, Object?> json) {
    final Object? sources = json['sources'];
    final List<SyncStatusSource> parsed = sources is List
        ? sources
              .whereType<Map<String, Object?>>()
              .map(SyncStatusSource.fromJson)
              .toList()
        : <SyncStatusSource>[];
    return SyncStatusResponse(
      serverTime: _asDateTime(json['server_time']),
      maxBatchSize: _asInt(json['max_batch_size'], 500),
      sources: parsed,
    );
  }

  final DateTime? serverTime;
  final int maxBatchSize;
  final List<SyncStatusSource> sources;

  /// The upload watermark for [sourceKey] (null before the first upload).
  String? cursorFor(String sourceKey) {
    for (final SyncStatusSource entry in sources) {
      if (entry.sourceKey == sourceKey) {
        final String? cursor = entry.cursor;
        if (cursor == null || cursor.isEmpty) {
          return null;
        }
        return cursor;
      }
    }
    return null;
  }

  static int _asInt(Object? value, [int fallback = 0]) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    return fallback;
  }

  static DateTime? _asDateTime(Object? value) {
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
    }
    if (value is num) {
      return DateTime.fromMillisecondsSinceEpoch(value.toInt(), isUtc: true);
    }
    if (value is String) {
      return DateTime.tryParse(value);
    }
    return null;
  }
}

/// Outcome object of `POST /sync/upload`.
class SyncUploadResponse {
  const SyncUploadResponse({
    required this.clientId,
    required this.accepted,
    required this.duplicates,
    required this.rejected,
    required this.failed,
    required this.nextCursor,
    required this.serverTime,
  });

  factory SyncUploadResponse.fromJson(Map<String, Object?> json) {
    final Object? rawCursor = json['next_cursor'];
    final String? cursor = rawCursor is String && rawCursor.isNotEmpty
        ? rawCursor
        : null;
    return SyncUploadResponse(
      clientId: json['client_id'] as String? ?? '',
      accepted: _asInt(json['accepted'], 0),
      duplicates: _asInt(json['duplicates'], 0),
      rejected: _parseRejections(json['rejected']),
      failed: _parseFailures(json['failed']),
      nextCursor: cursor,
      serverTime: _asDateTime(json['server_time']),
    );
  }

  final String clientId;
  final int accepted;
  final int duplicates;
  final List<SyncUploadRejection> rejected;
  final List<SyncUploadFailure> failed;
  final String? nextCursor;
  final DateTime? serverTime;

  /// True when at least one row was stored or already present.
  bool get anythingStored => accepted + duplicates > 0;

  static List<SyncUploadRejection> _parseRejections(Object? value) {
    if (value is! List) {
      return <SyncUploadRejection>[];
    }
    return value
        .whereType<Map<String, Object?>>()
        .map(
          (Map<String, Object?> m) => SyncUploadRejection(
            clientRecordId: m['client_record_id'] as String? ?? '',
            code: m['code'] as String? ?? '',
            message: m['message'] as String? ?? '',
          ),
        )
        .toList();
  }

  static List<SyncUploadFailure> _parseFailures(Object? value) {
    if (value is! List) {
      return <SyncUploadFailure>[];
    }
    return value
        .whereType<Map<String, Object?>>()
        .map(
          (Map<String, Object?> m) => SyncUploadFailure(
            clientRecordId: m['client_record_id'] as String? ?? '',
            code: m['code'] as String? ?? '',
            message: m['message'] as String? ?? '',
            retryable: m['retryable'] == true,
          ),
        )
        .toList();
  }

  static int _asInt(Object? value, [int fallback = 0]) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    return fallback;
  }

  static DateTime? _asDateTime(Object? value) {
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
    }
    if (value is num) {
      return DateTime.fromMillisecondsSinceEpoch(value.toInt(), isUtc: true);
    }
    if (value is String) {
      return DateTime.tryParse(value);
    }
    return null;
  }
}

/// One rejected record of an upload response. The code is machine-readable;
/// the English `message` is never stored or shown.
class SyncUploadRejection {
  const SyncUploadRejection({
    required this.clientRecordId,
    required this.code,
    required this.message,
  });

  final String clientRecordId;
  final String code;
  final String message;
}

/// One failed record of an upload response. `retryable` is always `true` in
/// P1 (`storage_error`); a retry of the unchanged batch replays the stored
/// result.
class SyncUploadFailure {
  const SyncUploadFailure({
    required this.clientRecordId,
    required this.code,
    required this.message,
    required this.retryable,
  });

  final String clientRecordId;
  final String code;
  final String message;
  final bool retryable;
}

/// `GET /sync/changes` response (docs/api/sync.md, §GET).
class SyncChangesResponse {
  const SyncChangesResponse({
    required this.changes,
    required this.nextCursor,
    required this.hasMore,
    required this.serverTime,
  });

  factory SyncChangesResponse.fromJson(Map<String, Object?> json) {
    final Object? changes = json['changes'];
    final List<SyncChange> parsed = changes is List
        ? changes
              .whereType<Map<String, Object?>>()
              .map(SyncChange.fromJson)
              .toList()
        : <SyncChange>[];
    final Object? rawCursor = json['next_cursor'];
    final String? cursor = rawCursor is String && rawCursor.isNotEmpty
        ? rawCursor
        : null;
    return SyncChangesResponse(
      changes: parsed,
      nextCursor: cursor,
      hasMore: _asBool(json['has_more'], false),
      serverTime: _asDateTime(json['server_time']),
    );
  }

  final List<SyncChange> changes;
  final String? nextCursor;
  final bool hasMore;
  final DateTime? serverTime;

  static bool _asBool(Object? value, [bool fallback = false]) {
    if (value is bool) {
      return value;
    }
    if (value is num) {
      return value.toInt() == 1;
    }
    return fallback;
  }

  static DateTime? _asDateTime(Object? value) {
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
    }
    if (value is num) {
      return DateTime.fromMillisecondsSinceEpoch(value.toInt(), isUtc: true);
    }
    if (value is String) {
      return DateTime.tryParse(value);
    }
    return null;
  }
}

/// One entry of `GET /sync/changes.changes`. In P1 `op` is always `upsert`.
///
/// The `record` map is the frozen-contract payload; it is NOT parsed into a
/// domain object here — the worker passes the known fields straight to
/// [HealthRecordRepository.applyServerRecord] so a new contract field can
/// never break this client.
class SyncChange {
  const SyncChange({
    required this.op,
    required this.recordId,
    required this.changedAt,
    required this.record,
  });

  factory SyncChange.fromJson(Map<String, Object?> json) {
    final Object? raw = json['record'];
    final Map<String, Object?> record = raw is Map<String, Object?>
        ? raw
        : <String, Object?>{};
    if (raw is Map && record.isEmpty) {
      for (final MapEntry<dynamic, dynamic> entry in raw.entries) {
        record[entry.key.toString()] = entry.value;
      }
    }
    return SyncChange(
      op: json['op'] as String? ?? 'upsert',
      recordId: _asInt(json['record_id'], 0),
      changedAt: _asDateTime(json['changed_at']) ?? DateTime.utc(1970),
      record: record,
    );
  }

  final String op;
  final int recordId;
  final DateTime changedAt;
  final Map<String, Object?> record;

  bool get isUpsert => op == 'upsert';

  static DateTime? _asDateTime(Object? value) {
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
    }
    if (value is num) {
      return DateTime.fromMillisecondsSinceEpoch(value.toInt(), isUtc: true);
    }
    if (value is String) {
      return DateTime.tryParse(value);
    }
    return null;
  }

  static int _asInt(Object? value, [int fallback = 0]) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    return fallback;
  }
}
