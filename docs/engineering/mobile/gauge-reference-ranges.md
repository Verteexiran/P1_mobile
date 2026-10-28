# Gauge reference ranges (source-checked)

## 1. Intro

Ranges live in `mobile/lib/features/home/domain/metric_ranges.dart` (class `MetricRanges`, function `evaluate(metricKey, value, secondary, unit)`). Status enum `MetricStatus { normal, attention, danger, none }`. Every value below copied from the code. Commit hash: 
d091fe4233633685f39d7e6a353b8f65a48fd184

## 2. Metrics table

| key | Farsi name | unit | normal | attention | danger | implausible | scale | source |
|---|---|---|---|---|---|---|---|---|
| heart_rate | ضربان قلب | bpm | 60-100 (>=60 and <=100) | 50-110 (>=50 and <=110) | <50 or >110 (inside plausible) | <20 or >250 | arc (v-30)/(180-30) | Mayo Clinic / AHA resting norm 60-100 bpm (code comment) |
| blood_pressure | فشار خون | mmHg sys/dia | sys<120 and dia<80 | sys 120-139 or dia 80-89 | sys>=140 or dia>=90 | sys<50 or >260, or dia<30 or >180 | arc (v-70)/(200-70) on systolic | AHA/ACC categories (code comment) |
| glucose | قند خون | mg/dL or mmol/L | 70-<100 mg/dL | 100-125 mg/dL | <70 or >=126 mg/dL | <20 or >600 mg/dL | (mgdl-50)/(300-50) | ADA fasting plasma glucose; 1 mmol/L = 18.01559 mg/dL (code comment) |
| spo2 | اکسیژن خون | % | 95-100 | 90-94.999 | <90 | <60 or >100 | (v-80)/(100-80), display 0-100 | general pulse-oximetry reference (code comment) |
| temperature | دما | C or F | 36.1-37.2 C | 35.0-<38.0 C (excl normal) | <35.0 or >=38.0 C | <30 or >43 C | (c-34)/(40-34) | general adult reference (code comment) |
| weight | وزن | kg or lb | none (neutral) | none | none (except implausible) | <20 kg or >300 kg | none | no universal normal (code comment) |

## 3. Boundary rules in words

- heart_rate: 60 exactly -> normal; 100 exactly -> normal; 50 exactly -> attention; 110 exactly -> attention; 49 -> danger; 111 -> danger; 20 exactly -> danger (not implausible); 19 -> danger+implausible; 250 exactly -> danger (not implausible); 251 -> danger+implausible.
- blood_pressure systolic: <120 normal (if dia also normal); 120-139 attention; >=140 danger. diastolic: <80 normal; 80-89 attention; >=90 danger. Worse of the two wins.
- blood_pressure: sys 50 exactly or 260 exactly -> not implausible; 49 or 261 -> danger+implausible. dia 30 exactly or 180 exactly -> not implausible; 29 or 181 -> danger+implausible.
- glucose: 70 exactly -> normal (>=70 and <100); 99.999 -> normal; 100 exactly -> attention; 125 exactly -> attention; 126 exactly -> danger; 69 -> danger (not implausible, since >=20); 20 exactly -> danger (not implausible); 19 -> danger+implausible; 600 exactly -> danger (not implausible); 601 -> danger+implausible.
- spo2: 95 exactly -> normal; 100 exactly -> normal; 94.999 -> attention; 90 exactly -> attention; 89.999 -> danger; 60 exactly -> danger (not implausible); 59 -> danger+implausible; 100 exactly -> normal (plausible max 100).
- temperature: 36.1 exactly -> normal; 37.2 exactly -> normal; 35.0 exactly -> attention; 37.999 -> attention; 38.0 exactly -> danger; 34.999 -> danger; 30 exactly -> danger (not implausible); 29.999 -> danger+implausible; 43 exactly -> danger (not implausible); 43.001 -> danger+implausible. F converted to C first.
- weight: 20 kg exactly -> not implausible (status none); 19.999 kg -> danger+implausible; 300 kg exactly -> not implausible; 300.001 kg -> danger+implausible. lb converted via *0.45359237.

## 4. Special rules

- Implausible: value outside plausible envelope -> danger + implausible=true (UI shows Farsi check-value hint; manual entry shows calm warning, never blocks).
- Metrics with status none: weight (no universal normal), unknown metric keys, unknown units, missing/non-finite value.
- Blood pressure: worse of systolic and diastolic wins; missing half ignored (returns none), never normal; if both missing -> none. Implausible check independent.
- Unit conversions: glucose mmol/L * 18.01559 to mg/dL; temperature F -> C (v-32)*5/9; weight lb -> kg *0.45359237.
- No device/platform/locale-dependent rules in the code.

## 5. Sources

- Heart rate: Mayo Clinic / AHA resting norm 60-100 bpm (code comment).
- Blood pressure: AHA/ACC categories (code comment).
- Glucose: ADA fasting plasma glucose; app does not record fasting state (code comment).
- SpO2: general pulse-oximetry reference (code comment).
- Temperature: general adult reference (code comment).
- Weight: no universal normal (code comment).

### Public references to check (NOT verified by code)

Owner may consult WHO/AHA/ADA/ACC guidelines; not verified by this codebase.

## 6. Disclaimer

Exact text: `راهنما بر اساس محدوده‌های مرجع عمومی است و تشخیص پزشکی نیست.`
Appears in `mobile/lib/features/home/latest_values_card.dart` around the gauge disclaimer caption (line ~70), key `gaugeDisclaimer` in `mobile/lib/l10n/app_fa.arb`.

## 7. How to change a range

- File: `mobile/lib/features/home/domain/metric_ranges.dart`, function `evaluate` and helpers.
- Tests: `mobile/test/metric_ranges_test.dart`, `mobile/test/health_gauge_test.dart`.
- Localized strings that must match: `gaugeNormal`, `gaugeCaution`/attention, `gaugeDanger`, `gaugeDisclaimer`, `recordsImplausibleHint`.
- After editing: run `powershell -ExecutionPolicy Bypass -File .\scripts\check.ps1 -SkipBuild` (or full check.ps1).

## 8. Changelog

Edit this section when a range changes: date, metric, old value, new value, reason.

