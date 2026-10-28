# Gauge reference ranges

All ranges live in mobile/lib/features/home/domain/metric_ranges.dart.

| key | normal | attention | danger | implausible |
|---|---|---|---|---|
| heart_rate | 60-100 | 50-110 | below 50 or above 110 | <20 or >250 |
| blood_pressure | sys<120 and dia<80 | sys 120-139 or dia 80-89 | sys>=140 or dia>=90 | sys<50 or >260, or dia<30 or >180 |
| glucose | 70-<100 mg/dL | 100-125 mg/dL | <70 or >=126 mg/dL | <20 or >600 mg/dL |
| spo2 | 95-100 | 90-94.999 | <90 | <60 or >100 |
| temperature | 36.1-37.2 C | 35.0-<38.0 C | <35.0 or >=38.0 C | <30 or >43 C |
| weight | none (neutral) | none | none (except implausible) | <20 kg or >300 kg |

Disclaimer: راهنما بر اساس محدوده‌های مرجع عمومی است و تشخیص پزشکی نیست.

How to change: edit metric_ranges.dart; update health_gauge_test.dart; run flutter analyze/test/format.
