# Weekly report diagnosis (read-only)

## Step 1: Report period

Backend 
eport_service._window (lines 184-205): for weekly, span=7, returns today - 6 days .. today (UTC). Mobile sends only key (no start/end) for weekly (reports_repository requestReport body = {key}); backend picks window. Timezone: UTC (datetime.now(UTC).date()).

## Step 2: Record count

DB query last 7 days: 22 rows, 22 distinct client_record_id (no duplicates). Report window 2026-10-18..2026-10-24 has 37 rows. Difference is window, not duplicates.

## Step 3: Stored report

reports table has no status/period columns; payload contains period {start,end}. Body as observed. No AiProvider/AI_PROVIDER/ai_providers in report path (grep found none in report_service).

## Step 4: English text

build_narrative (report_service.py lines 107-130) emits English labels including developer note. Strings are backend-generated, not in app_fa.arb.

## Step 5: Likely causes (ranked)

1. Window mismatch: report uses UTC calendar week-ish last 7 days ending generation date; owner entered 22 in last 7 days relative to phone.
2. Body is English developer-facing text.
3. Readiness insufficient due to missing components.
