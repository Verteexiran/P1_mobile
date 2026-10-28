# Gauge reference ranges (source-checked against code)

## 1. Intro

Ranges live in `mobile/lib/features/home/domain/metric_ranges.dart` (class `MetricRanges`, function `evaluate(metricKey, value, secondary, unit)`, lines 47-88). Status enum `MetricStatus { normal, attention, danger, none }` (line 27). Every value copied from code at commit 25e7918defe239227044739f3c64beee9284ab14.

## 2. Metrics table

| key | Farsi name | unit | normal | attention | danger | implausible | scale | source (code lines) |
|---|---|---|---|---|---|---|---|---|
| heart_rate | ضربان قلب | bpm | 60-100 (lines 57-58) | 50-110 (lines 59-60) | <50 or >110 (line 204-206) | <20 or >250 (lines 61-62, 186-191) | (v-30)/(180-30) (line 126) | lines 11 (Mayo/AHA) |
| blood_pressure | فشار خون | mmHg sys/dia | sys<120 and dia<80 (lines 236,240) | sys 120-139 or dia 80-89 (lines 237,241) | sys>=140 or dia>=90 (lines 238,242) | sys<50 or >260, or dia<30 or >180 (lines 219-226) | (v-70)/(200-70) on systolic (line 128) | lines 12-14 (AHA/ACC) |
| glucose | قند خون | mg/dL or mmol/L | 70-<100 mg/dL (lines 278-282) | 100-125 mg/dL (lines 284-288) | <70 or >=126 mg/dL (line 290-293) | <20 or >600 mg/dL (lines 272-277) | (mgdl-50)/(300-50) (line 390) | lines 15-18 (ADA) |
| spo2 | اکسیژن خون | % | 95-100 (lines 71-72) | 90-94.999 (lines 73-74) | <90 (line 204-206) | <60 or >100 (lines 75-76, 186-191) | (v-80)/(100-80), display 0-100 (lines 132,144-158) | lines 19-20 |
| temperature | دما | C or F | 36.1-37.2 C (line 325) | 35.0-<38.0 C excl normal (line 331) | <35.0 or >=38.0 C (line 337-340) | <30 or >43 C (lines 319-324) | (c-34)/(40-34) (line 399) | lines 21-22 |
| weight | وزن | kg or lb | none (neutral) (lines 368-371) | none | none except implausible | <20 kg or >300 kg (lines 362-367) | none (line 136 default null) | line 23 |

## 3. Boundary rules in words

- heart_rate: 60 -> normal (line 192); 100 -> normal; 50 -> attention (line 198); 110 -> attention; 49 -> danger (line 204); 111 -> danger; 20 -> danger not implausible (line 186 check uses < so 20 passes); 19 -> danger+implausible; 250 -> danger not implausible; 251 -> danger+implausible.
- blood_pressure: sys 120 -> attention (line 240 `v <= 139`? actually `if (v < 120) normal; if (v <= 139) attention`); sys 139 -> attention; sys 140 -> danger. dia 80 -> attention (line 236 `if (v < 80) normal; if (v <= 89) attention`); dia 89 -> attention; dia 90 -> danger. Worse wins (lines 227-229, 245-253).
- glucose: 70 -> normal (line 278 `mgdl >= 70 && mgdl < 100`); 99.999 -> normal; 100 -> attention (line 284); 125 -> attention; 126 -> danger (final return line 290); 69 -> danger not implausible (>=20); 19 -> danger+implausible; 600 -> danger not implausible; 601 -> danger+implausible.
- spo2: 95 -> normal (line 192); 100 -> normal; 94.999 -> attention (line 198); 90 -> attention; 89.999 -> danger (line 204); 60 -> danger not implausible; 59 -> danger+implausible; 100 -> normal (plausible max 100, line 76).
- temperature: 36.1 -> normal (line 325); 37.2 -> normal; 35.0 -> attention (line 331 `c >= 35.0 && c < 38.0`); 37.999 -> attention; 38.0 -> danger (line 337); 34.999 -> danger; 30 -> danger not implausible (line 319 `c < 30`); 29.999 -> danger+implausible; 43 -> danger not implausible; 43.001 -> danger+implausible. F converted first (line 318).
- weight: 20 kg -> not implausible, status none (line 362 `kg < 20`); 19.999 kg -> danger+implausible (line 362-366); 300 kg -> not implausible; 300.001 kg -> danger+implausible. lb converted (line 355).

## 4. Special rules

- Implausible check first (lines 186-191, 219-226, 272-277, 319-324, 362-367), then status. Weight: implausible check lines 362-367 before returning none lines 368-371.
- Metrics with status none: weight (lines 368-371), unknown metric keys (line 82-86), unknown units (lines 265-269, 312-316, 357-361), missing/non-finite value (lines 180-185, 213-217, 256-260, 297-301, 344-348).
- Blood pressure: worse of systolic/diastolic (lines 227-229, 245-253, order none < normal < attention < danger). Missing half ignored (line 234 returns none).
- Unit conversions: glucose mmol/L * 18.01559 (line 44, 271); temperature F -> C (line 318); weight lb -> kg *0.45359237 (line 355).
- No device/platform/locale-dependent rules.

## 5. Sources

- Heart rate: lines 11 (Mayo Clinic / AHA).
- Blood pressure: lines 12-14 (AHA/ACC).
- Glucose: lines 15-18 (ADA).
- SpO2: lines 19-20 (general pulse-oximetry).
- Temperature: lines 21-22 (general adult reference).
- Weight: line 23 (no universal normal).

### Public references to check (NOT verified by code)

Owner may consult WHO/AHA/ADA/ACC guidelines; not verified by this codebase.

## 6. Disclaimer

Exact text: `راهنما بر اساس محدوده‌های مرجع عمومی است و تشخیص پزشکی نیست.`
Appears in `mobile/lib/features/home/latest_values_card.dart` (line ~70), key `gaugeDisclaimer` in `mobile/lib/l10n/app_fa.arb` (line 381).

## 7. How to change a range

- File: `mobile/lib/features/home/domain/metric_ranges.dart`, function `evaluate` and helpers `_single`, `_bloodPressure`, `_glucose`, `_temperature`, `_weight`.
- Tests: `mobile/test/metric_ranges_test.dart`, `mobile/test/health_gauge_test.dart`.
- Localized strings: `gaugeNormal`, caution/attention, danger, `gaugeDisclaimer`, `recordsImplausibleHint`.
- After editing run: `powershell -ExecutionPolicy Bypass -File .\scripts\check.ps1`.

## 8. Changelog

Edit this section when a range changes: date, metric, old value, new value, reason.

