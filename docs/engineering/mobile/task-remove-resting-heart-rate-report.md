# Task report — remove resting heart rate from mobile UI/import

## Summary
Removed "resting heart rate" from the mobile app UI and platform import mappings. The backend metric key and stored local records remain intact; records are filtered out of every screen.

## Visible metrics
Single constant: `kVisibleMetrics` in `mobile/lib/core/constants/visible_metrics.dart`.
Contains 8 metrics: heart_rate, blood_pressure, glucose, weight, spo2, temperature, steps, sleep.
(Previously 9; after removal 8.)

## Changes
- Insights metric grid uses `kVisibleMetrics`; label switch no longer handles resting heart rate.
- Records list controller filters `resting_heart_rate` rows from displayed items.
- Health import no longer maps/reads RESTING_HEART_RATE (`health_metric_mapping`, `health_package_bridge`, `fake_health_bridge`, `health_bridge`, `health_aggregation`).
- Readiness card and connected devices screen no longer label resting heart rate.
- Removed unused l10n keys `metricRestingHeartRate`, `dashCompRestingHeartRate` and regenerated.
- Updated `health_bridge_test.dart`; added `visible_metrics_test.dart`.

## Storage
No DB migration or record deletion. Existing local records remain but are hidden.
