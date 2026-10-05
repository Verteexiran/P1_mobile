# Health Records API — `/api/v1/health` (Task A6)

Records, filtering, date ranges — plus **devices and health sources**.
Overview/errors: `docs/api/mobile-contract.md`. Schemas:
`backend/app/schemas/health_record.py`, `backend/app/schemas/device.py`.
Local-first boundary: `docs/api/sync.md` (ADR-0003).
Domain model: `docs/domain/health-data.md`.

**Status:** all five operations are implemented — the three record operations
(Task A6) and the two device/source domains (Task A10: devices + health
sources). Shapes are final: `source_record_id` was added to the create body
(additive-only v1) and the list gained an optional `source_key` filter.

## Design reminders

- One canonical record shape covers every metric: `metric_type` is a free
  string (`heart_rate`, `blood_pressure`, `glucose`, `weight`, `spo2`,
  `temperature`, future metrics need no app changes).
- Composite metrics use `value_num` + `value_num_secondary`
  (blood pressure 120/80 → 120.0 + 80.0, unit `mmHg`).
- Requests identify the user **only** via the bearer token —
  `HealthRecordCreateRequest` has no `user_id` (ADR-0002).
- `source_key` (stable string) is used instead of internal `source_id`.
- The record body is **source-agnostic**: no Android/iOS field exists anywhere
  — Health Connect, HealthKit, manual entry, and future integrations all
  reduce to `source_key` / `source_record_id` / `device_id` (see
  `docs/domain/health-data.md`).

## Records

### GET `/api/v1/health/records` — 200

Filtered, paginated list of the records the user chose to store on the
server. Ordered by `measured_at` then `id`. Always one bounded page — history
is never loaded unbounded (ADR-0005).

Query parameters (all optional):

| param         | type     | constraints        | meaning                              |
| ------------- | -------- | ------------------ | ------------------------------------ |
| `metric_type` | str      | max 64             | only this metric                     |
| `source_key`  | str      | max 64             | only this source (`manual`, `apple_health`, `google_fit`) |
| `start`       | datetime | ISO 8601           | inclusive lower bound of `measured_at` |
| `end`         | datetime | ISO 8601           | inclusive upper bound of `measured_at` |
| `device_id`   | int      | —                  | only records from this device        |
| `limit`       | int      | 1–500, default 100 | page size                            |
| `offset`      | int      | ≥ 0, default 0     | rows to skip                         |

`start` after `end` is `422`. `total` is the filtered count (one bounded
COUNT query); `has_more` tells the app whether to fetch the next page.

Response 200 (`HealthRecordListResponse`):

```json
{
  "items": [
    {
      "id": 10, "user_id": 7, "metric_type": "blood_pressure",
      "value_num": 120.0, "value_num_secondary": 80.0, "value_text": null,
      "unit": "mmHg", "measured_at": "2026-10-03T10:30:00Z",
      "source_id": 1, "device_id": 3, "source_record_id": null, "extra": null,
      "created_at": "2026-10-03T10:30:00Z", "updated_at": "2026-10-03T10:30:00Z"
    }
  ],
  "page": {"limit": 100, "offset": 0, "has_more": true, "total": 250}
}
```

Errors: `401`, `422` (bad date, bad range, or bad limit/offset).

### POST `/api/v1/health/records` — 201 (200 for an idempotent re-post)

Creates one record **when the app explicitly wants a server copy** (backup,
cross-device, or feeding analytics/AI). The full raw history stays local.

Request (`HealthRecordCreateRequest`):

```json
{
  "metric_type": "heart_rate",
  "measured_at": "2026-10-03T10:30:00Z",
  "value_num": 72.0,
  "value_num_secondary": null,
  "value_text": null,
  "unit": "bpm",
  "source_key": "manual",
  "device_id": null,
  "source_record_id": null,
  "extra": null
}
```

- `metric_type`, `measured_at` required; at least one of
  `value_num`/`value_num_secondary`/`value_text` is required (otherwise
  `422`). Numbers must be finite (booleans, NaN, and infinities are `422`);
  text is trimmed and blank text counts as absent.
- `source_key` defaults to `manual` when omitted; unknown keys are stored
  under that key (additive vocabulary — no app changes for new integrations).
- `device_id` must belong to the caller (foreign or unknown ids are `422`).
- Validation is technical only: medically unusual values (e.g. a heart rate
  of 220) are stored as-is — interpretation belongs to analytics/AI/reports.
- Idempotency: the same `(user, metric_type, measured_at, source,
  source_record_id)` tuple is stored once — a re-post returns the stored row
  with **200** instead of inserting again. Equal values alone never dedup.

Response 201 (new row) or 200 (duplicate re-post): `HealthRecordRead`
(record shape above).
Errors: `401`, `422`, `404` never (unknown device is `422`).

### GET `/api/v1/health/records/{record_id}` — 200

Response 200: `HealthRecordRead`. Errors: `401`, `404 not_found` (unknown id
or another user's record), `422`.

## Devices and health sources

### POST `/api/v1/devices` — 201

Registers the calling device. Re-registering the same `external_id` for the
same user is idempotent (returns the existing device).

Request (`DeviceRegisterRequest`):

```json
{"name": "Pixel 9", "external_id": "android-abc123", "source_key": "manual"}
```

Response 201 (`DeviceRead`):

```json
{
  "id": 3, "name": "Pixel 9", "external_id": "android-abc123",
  "source": {"id": 1, "key": "manual", "display_name": "Manual entry"},
  "created_at": "2026-10-03T10:30:00Z", "updated_at": "2026-10-03T10:30:00Z"
}
```

Errors: `401`, `409 conflict` (external_id used by a different device),
`422`, `501`.

### GET `/api/v1/devices` — 200

Query: `limit` (1–500, default 100), `offset` (≥ 0).
Response (`DeviceListResponse`): `{"items": [DeviceRead...], "page": PageMeta}`.

### GET `/api/v1/devices/sources` — 200

Known data origins (small fixed list, not paginated).
Response (`HealthSourceListResponse`):

```json
{"items": [{"id": 1, "key": "manual", "display_name": "Manual entry"}]}
```

Keys are stable strings the app may hard-code after first fetch:
`manual`, plus vendor sources as seeded (e.g. `apple_health`, `google_fit`).

### GET `/api/v1/devices/{device_id}` — 200

Response: `DeviceRead`. Errors: `401`, `404`, `422`, `501`.

### GET `/api/v1/devices/{device_id}/status` — 200

Response (`DeviceStatusResponse`):

```json
{
  "device_id": 3, "status": "synced",
  "last_sync_at": "2026-10-03T10:30:00Z",
  "source_key": "manual", "message": null
}
```

`status` enum: `never_synced` (no sync yet), `synced` (fresh),
`stale` (older than the source's expected interval), `error` (see `message`),
`unknown`. Errors: `401`, `404`, `501`.

## Client checklist

- [ ] Send `metric_type` + `measured_at` in UTC ISO 8601.
- [ ] Render blood pressure from `value_num`/`value_num_secondary`.
- [ ] Treat `404` on record fetch as "deleted elsewhere" → drop locally if
      the server is the backup of record.
- [ ] Register the device once after login, reuse the returned `id`.
