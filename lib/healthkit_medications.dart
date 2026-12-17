/// Read-only access to the iOS 26 HealthKit Medications API: the medications
/// a person tracks in the Health app (`HKUserAnnotatedMedication`) and the
/// doses they log (`HKMedicationDoseEvent`).
///
/// ```dart
/// final meds = HealthKitMedications();
/// if (await meds.availability() != MedicationsAvailability.available) return;
/// await meds.requestAuthorization();
/// final list = await meds.getMedications(isArchived: false);
/// final doses = await meds.getDoseEvents(
///   start: DateTime.now().subtract(const Duration(days: 7)),
///   end: DateTime.now(),
/// );
/// ```
///
/// On Android, web, desktop and iOS older than 26 nothing throws: every call
/// reports the reason through [MedicationsAvailability] and returns no items.
library;

import 'healthkit_medications_platform_interface.dart';
import 'src/models.dart';

export 'src/exceptions.dart';
export 'src/models.dart';

/// Reads medications and dose events from HealthKit. Never writes.
///
/// The app needs the HealthKit capability (entitlement
/// `com.apple.developer.healthkit`) and `NSHealthShareUsageDescription` in
/// its Info.plist.
class HealthKitMedications {
  /// Creates an accessor. Instances are cheap and share the platform side.
  HealthKitMedications();

  HealthkitMedicationsPlatform get _platform =>
      HealthkitMedicationsPlatform.instance;

  /// Whether the medications API can be used here.
  Future<MedicationsAvailability> availability() => _platform.availability();

  /// Shows the system sheet where the person chooses which medications this
  /// app may read.
  ///
  /// The sheet appears on every call, so the person can change the choice;
  /// call it from a button rather than at every launch. Read access to a
  /// medication includes its dose events.
  ///
  /// Throws [HealthKitMedicationsException] with code
  /// `missingUsageDescription` if the Info.plist key is missing, or
  /// `healthKit` if HealthKit refuses (for example when the entitlement is
  /// missing).
  Future<MedicationAuthorizationResult> requestAuthorization() =>
      _platform.requestAuthorization();

  /// Reads the medications the person shared with this app.
  ///
  /// Pass [isArchived] or [hasSchedule] to filter, and [limit] to cap the
  /// count. Medications the person did not share are not returned.
  Future<MedicationsResult<Medication>> getMedications({
    bool? isArchived,
    bool? hasSchedule,
    int? limit,
  }) async {
    _checkLimit(limit);
    return _platform.getMedications(
      isArchived: isArchived,
      hasSchedule: hasSchedule,
      limit: limit,
    );
  }

  /// Reads dose events logged from [start] (inclusive) to [end], newest
  /// first.
  ///
  /// Restrict to some medications with [medicationIds] (values of
  /// [Medication.id]) and to some log results with [statuses]. Only doses of
  /// medications shared with this app are returned.
  Future<MedicationsResult<MedicationDoseEvent>> getDoseEvents({
    required DateTime start,
    required DateTime end,
    Iterable<String> medicationIds = const [],
    Iterable<DoseLogStatus> statuses = const [],
    int? limit,
  }) async {
    if (end.isBefore(start)) {
      throw ArgumentError.value(end, 'end', 'must not be before start');
    }
    if (statuses.contains(DoseLogStatus.unknown)) {
      throw ArgumentError.value(
        statuses,
        'statuses',
        'DoseLogStatus.unknown cannot be used as a filter',
      );
    }
    _checkLimit(limit);
    return _platform.getDoseEvents(
      start: start,
      end: end,
      medicationIds: medicationIds.toList(),
      statuses: statuses.toSet().toList(),
      limit: limit,
    );
  }

  static void _checkLimit(int? limit) {
    if (limit != null && limit <= 0) {
      throw ArgumentError.value(limit, 'limit', 'must be positive');
    }
  }
}
