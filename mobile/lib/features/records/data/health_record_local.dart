/// One locally stored health measurement: every field the frozen contract
/// needs, plus local-only columns (`ownerKey`, `clientRecordId`,
/// `syncState`, and from F06 `serverRecordId` / `syncRejectReason`).
/// Unknown map keys are ignored, never round-tripped.
class HealthRecordLocal {
  const HealthRecordLocal({
    this.id,
    required this.ownerKey,
    required this.clientRecordId,
    required this.metricType,
    this.valueNum,
    this.valueNumSecondary,
    this.valueText,
    this.unit,
    required this.measuredAtUtc,
    this.sourceKey = 'manual',
    this.deviceId,
    this.sourceRecordId,
    this.extra,
    this.syncState = SyncState.pending,
    this.serverRecordId,
    this.syncRejectReason,
    required this.createdAtUtc,
    required this.updatedAtUtc,
  });

  /// Row id. Null before the first insert.
  final int? id;

  /// Per-user scope. Never sent to the backend (ADR-0002).
  final String ownerKey;

  /// Idempotency key, exactly as the contract requires: generated once per
  /// row (UUID-like), unique per owner, reused by the F06 sync worker as
  /// `SyncRecordInput.client_record_id`.
  final String clientRecordId;

  /// Free-string metric (`heart_rate`, `blood_pressure`, ...).
  final String metricType;

  final double? valueNum;
  final double? valueNumSecondary;

  /// Optional note. The contract allows it (`value_text`, max 1000).
  final String? valueText;

  /// Stored verbatim, never converted (`bpm`, `mmHg`, `mg/dL`, ...).
  final String? unit;

  /// Original measurement time, always UTC.
  final DateTime measuredAtUtc;

  /// Stable origin key (`manual` for hand entry).
  final String sourceKey;

  final int? deviceId;

  /// Vendor id. Null for manual entries.
  final String? sourceRecordId;

  /// Leftover JSON, kept as raw text.
  final String? extra;

  /// Local-only upload state.
  final SyncState syncState;

  /// F06: this row's id on the backend, written when a `/sync/changes`
  /// upsert maps it (or an upload acknowledgement ties it) to the server.
  final int? serverRecordId;

  /// F06: the machine `rejected[].code` kept when the server refused this
  /// record (`invalid_value`, `duplicate`, ...). English server sentences
  /// are never stored (rules 5); the UI maps the code to Farsi.
  final String? syncRejectReason;

  final DateTime createdAtUtc;
  final DateTime updatedAtUtc;

  HealthRecordLocal copyWith({
    int? Function()? id,
    SyncState? syncState,
    DateTime? updatedAtUtc,
    int? Function()? serverRecordId,
    String? Function()? syncRejectReason,
  }) {
    return HealthRecordLocal(
      id: id != null ? id() : this.id,
      ownerKey: ownerKey,
      clientRecordId: clientRecordId,
      metricType: metricType,
      valueNum: valueNum,
      valueNumSecondary: valueNumSecondary,
      valueText: valueText,
      unit: unit,
      measuredAtUtc: measuredAtUtc,
      sourceKey: sourceKey,
      deviceId: deviceId,
      sourceRecordId: sourceRecordId,
      extra: extra,
      syncState: syncState ?? this.syncState,
      serverRecordId: serverRecordId != null
          ? serverRecordId()
          : this.serverRecordId,
      syncRejectReason: syncRejectReason != null
          ? syncRejectReason()
          : this.syncRejectReason,
      createdAtUtc: createdAtUtc,
      updatedAtUtc: updatedAtUtc ?? this.updatedAtUtc,
    );
  }

  /// Reads the known columns, ignoring anything else (frozen-contract rule:
  /// additive backend changes can never break parsing).
  factory HealthRecordLocal.fromMap(Map<String, Object?> map) {
    return HealthRecordLocal(
      id: _asInt(map['id']),
      ownerKey: map['owner_key'] as String? ?? '',
      clientRecordId: map['client_record_id'] as String? ?? '',
      metricType: map['metric_type'] as String? ?? '',
      valueNum: _asDouble(map['value_num']),
      valueNumSecondary: _asDouble(map['value_num_secondary']),
      valueText: map['value_text'] as String?,
      unit: map['unit'] as String?,
      measuredAtUtc: _asDate(map['measured_at_utc']),
      sourceKey: map['source_key'] as String? ?? 'manual',
      deviceId: _asInt(map['device_id']),
      sourceRecordId: map['source_record_id'] as String?,
      extra: map['extra'] as String?,
      syncState: SyncStateParsing.fromName(map['sync_state'] as String?),
      serverRecordId: _asInt(map['server_record_id']),
      syncRejectReason: map['sync_reject_reason'] as String?,
      createdAtUtc: _asDate(map['created_at_utc']),
      updatedAtUtc: _asDate(map['updated_at_utc']),
    );
  }

  /// Only known columns; unknown keys are never written.
  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) 'id': id,
      'owner_key': ownerKey,
      'client_record_id': clientRecordId,
      'metric_type': metricType,
      'value_num': valueNum,
      'value_num_secondary': valueNumSecondary,
      'value_text': valueText,
      'unit': unit,
      'measured_at_utc': measuredAtUtc.millisecondsSinceEpoch,
      'source_key': sourceKey,
      'device_id': deviceId,
      'source_record_id': sourceRecordId,
      'extra': extra,
      'sync_state': syncState.name,
      'server_record_id': serverRecordId,
      'sync_reject_reason': syncRejectReason,
      'created_at_utc': createdAtUtc.millisecondsSinceEpoch,
      'updated_at_utc': updatedAtUtc.millisecondsSinceEpoch,
    };
  }

  static int? _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return null;
  }

  static double? _asDouble(Object? value) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return null;
  }

  static DateTime _asDate(Object? value) {
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
    }
    return DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
  }
}

/// Local-only upload state. `pending` at creation; the F06 sync worker
/// flips rows to `synced`/`rejected`. The default arm keeps future values
/// from blanking the UI.
enum SyncState { pending, synced, rejected }

extension SyncStateParsing on SyncState {
  static SyncState fromName(String? name) {
    return switch (name) {
      'synced' => SyncState.synced,
      'rejected' => SyncState.rejected,
      _ => SyncState.pending,
    };
  }
}
