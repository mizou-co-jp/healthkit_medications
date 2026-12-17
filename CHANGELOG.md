# Changelog

## 0.1.0

First release.

- `availability()` reports whether the iOS 26 Medications API can be used.
- `requestAuthorization()` shows the per-object read permission sheet.
- `getMedications()` reads `HKUserAnnotatedMedication` (filters: archived,
  scheduled, limit).
- `getDoseEvents()` reads `HKMedicationDoseEvent` in a date range (filters:
  medication ids, log statuses, limit).
- No exceptions on unsupported platforms or older iOS versions; typed
  `HealthKitMedicationsException` for real failures.
