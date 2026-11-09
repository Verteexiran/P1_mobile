/// M1: real [HealthBridge] over the `health` package (v13.3.2).
///
/// READ ACCESS ONLY: only hasPermissions/requestAuthorization (READ) and
/// getHealthDataFromTypes are ever called. No write API is referenced.
///
/// Device-kind honesty: the package exposes `deviceModel` on iOS only
/// (always null on Android) plus `sourceId`/`sourceName` on both. M1 does
/// not guess phone vs watch from those strings: samples whose origin or
/// device fields resolve to a known watch brand read as `watch`, and
/// everything else reads as `unknown`.
library;

import 'package:health/health.dart';
import 'package:test_p1/core/features/health/health_bridge.dart';

/// Backend metric key -> platform types to read.
List<HealthDataType> typesForMetric(String metric) {
  return switch (metric) {
    'heart_rate' => <HealthDataType>[HealthDataType.HEART_RATE],
    'resting_heart_rate' => <HealthDataType>[HealthDataType.RESTING_HEART_RATE],
    'steps' => <HealthDataType>[HealthDataType.STEPS],
    'sleep' => <HealthDataType>[HealthDataType.SLEEP_SESSION],
    'spo2' => <HealthDataType>[HealthDataType.BLOOD_OXYGEN],
    'weight' => <HealthDataType>[HealthDataType.WEIGHT],
    'temperature' => <HealthDataType>[HealthDataType.BODY_TEMPERATURE],
    'blood_pressure' => <HealthDataType>[
      HealthDataType.BLOOD_PRESSURE_SYSTOLIC,
      HealthDataType.BLOOD_PRESSURE_DIASTOLIC,
    ],
    'glucose' => <HealthDataType>[HealthDataType.BLOOD_GLUCOSE],
    _ => <HealthDataType>[],
  };
}

/// All platform types M1 reads.
List<HealthDataType> allM1Types() => <HealthDataType>[
  HealthDataType.HEART_RATE,
  HealthDataType.RESTING_HEART_RATE,
  HealthDataType.STEPS,
  HealthDataType.SLEEP_SESSION,
  HealthDataType.BLOOD_OXYGEN,
  HealthDataType.WEIGHT,
  HealthDataType.BODY_TEMPERATURE,
  HealthDataType.BLOOD_PRESSURE_SYSTOLIC,
  HealthDataType.BLOOD_PRESSURE_DIASTOLIC,
  HealthDataType.BLOOD_GLUCOSE,
];

/// READ-only access list matching [types].
List<HealthDataAccess> readAccessFor(List<HealthDataType> types) =>
    <HealthDataAccess>[
      for (int i = 0; i < types.length; i++) HealthDataAccess.READ,
    ];
