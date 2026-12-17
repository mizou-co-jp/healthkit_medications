# healthkit_medications

Read-only Flutter access to the HealthKit Medications API that Apple added in
iOS 26:

- the medications a person tracks in the Health app
  (`HKUserAnnotatedMedication`), and
- the doses they log for them (`HKMedicationDoseEvent`).

The plugin never writes to HealthKit. On Android, web, desktop and iOS older
than 26 nothing throws: each call tells you why the API is unavailable and
returns no items.

| Platform | Support |
| --- | --- |
| iOS 26+ | Full |
| iOS 15–25 | Builds and runs; reports `unsupportedOsVersion` |
| Other platforms | Reports `unsupportedPlatform` |

## Installation

```sh
flutter pub add healthkit_medications
```

### iOS setup

1. **HealthKit capability.** In Xcode, open the Runner target, choose
   *Signing & Capabilities* and add **HealthKit**. This adds the entitlement
   `com.apple.developer.healthkit` to `Runner.entitlements`:

   ```xml
   <key>com.apple.developer.healthkit</key>
   <true/>
   ```

   Your App ID needs the HealthKit capability as well. Without the
   entitlement, HealthKit refuses every call.

2. **Usage description.** Add `NSHealthShareUsageDescription` to
   `ios/Runner/Info.plist`, explaining why the app reads medications:

   ```xml
   <key>NSHealthShareUsageDescription</key>
   <string>Shows the medications and doses you choose to share.</string>
   ```

   The plugin checks this key before showing the permission sheet and throws
   `HealthKitMedicationsException` with code `missingUsageDescription` instead
   of letting HealthKit crash the app.

   App Store Connect also rejects the upload (error 90683) unless
   `NSHealthUpdateUsageDescription` is present too, even though this plugin
   never writes. Add it with an honest sentence:

   ```xml
   <key>NSHealthUpdateUsageDescription</key>
   <string>This app does not write health data.</string>
   ```

## Usage

```dart
import 'package:healthkit_medications/healthkit_medications.dart';

final meds = HealthKitMedications();

// 1. Can the API be used here?
final availability = await meds.availability();
if (!availability.isAvailable) {
  print('Not available: ${availability.name}');
  return;
}

// 2. Ask which medications the app may read (shows the system sheet).
await meds.requestAuthorization();

// 3. Read the medications that were shared.
final medications = (await meds.getMedications(isArchived: false)).items;
for (final m in medications) {
  print('${m.name} (${m.generalForm.name})');
}

// 4. Read the doses logged in the last 7 days, newest first.
final now = DateTime.now();
final doses = (await meds.getDoseEvents(
  start: now.subtract(const Duration(days: 7)),
  end: now,
  statuses: [DoseLogStatus.taken],
)).items;
for (final d in doses) {
  final name = medications.firstWhere((m) => m.id == d.medicationId).name;
  print('$name taken at ${d.startDate}');
}
```

### How authorization works

Medications use HealthKit's *per-object* authorization: the system sheet lists
the person's medications and they pick which ones the app may read. Read
access to a medication includes its dose events, so there is no separate
request for doses.

- The sheet appears on every `requestAuthorization()` call (so the person can
  change the choice). Call it from a button, not at every launch.
- `MedicationAuthorizationResult.completed` only says whether the sheet
  finished. As with all HealthKit reads, the app cannot learn what was
  declined; it simply sees fewer (or no) medications.

### Matching doses to medications

`Medication.id` and `MedicationDoseEvent.medicationId` hold the same opaque
string for the same medication concept. Compare them, or pass ids to
`getDoseEvents(medicationIds: ...)`. Do not parse or store them as a
long-term key across devices.

### Availability

| Value | Meaning |
| --- | --- |
| `available` | iOS 26+ with health data available |
| `unsupportedOsVersion` | iOS older than 26 |
| `healthDataUnavailable` | HealthKit has no data store on this device |
| `unsupportedPlatform` | Not running on iOS |

Every read returns a `MedicationsResult` that carries the availability next
to the items, so you can tell "nothing shared" (`available`, empty) from
"cannot read here" (not `available`).

### Errors

Failures from HealthKit or bad setup throw `HealthKitMedicationsException`:

| `code` | Cause |
| --- | --- |
| `missingUsageDescription` | `NSHealthShareUsageDescription` is missing |
| `healthKit` | HealthKit returned an error; `healthKitCode` holds the `HKError.Code` |
| `invalidArgument` | An argument could not be used |
| `unknown` | Any other native error |

Invalid Dart arguments (an `end` before `start`, a non-positive `limit`)
throw `ArgumentError` before any native call.

## Example

[`example/`](example) shows one screen: an *Allow* button, the shared
medications and the doses from the last 30 days.

## License

MIT
