/// Whether the HealthKit Medications API can be used where the app runs.
enum MedicationsAvailability {
  /// The API can be used (iOS 26 or later with health data available).
  available,

  /// The app is not running on iOS (Android, web, desktop).
  unsupportedPlatform,

  /// The app runs on iOS older than 26, which has no medications API.
  unsupportedOsVersion,

  /// HealthKit reports that health data is not available on this device.
  healthDataUnavailable;

  /// Whether the API can be used.
  bool get isAvailable => this == available;

  /// Parses the name sent by the platform side.
  static MedicationsAvailability fromName(String? name) => values.firstWhere(
    (v) => v.name == name,
    orElse: () => unsupportedPlatform,
  );
}

/// The answer to a read call.
///
/// When [availability] is not [MedicationsAvailability.available], [items] is
/// empty and nothing was read.
class MedicationsResult<T> {
  /// Creates a result.
  const MedicationsResult(this.availability, this.items);

  /// Whether the API could be used for this call.
  final MedicationsAvailability availability;

  /// The values read, empty when the API is not available.
  final List<T> items;

  /// Whether the API could be used for this call.
  bool get isAvailable => availability.isAvailable;
}

/// The answer to `HealthKitMedications.requestAuthorization`.
class MedicationAuthorizationResult {
  /// Creates a result.
  const MedicationAuthorizationResult(
    this.availability, {
    required this.completed,
  });

  /// Whether the API could be used for this call.
  final MedicationsAvailability availability;

  /// Whether the system sheet was shown and finished without being cancelled.
  ///
  /// This does not say which medications were shared: like all HealthKit
  /// read access, the app cannot tell. Read the medications to find out what
  /// it can see.
  final bool completed;
}

/// The general physical form of a medication.
enum MedicationGeneralForm {
  /// Capsule.
  capsule,

  /// Cream.
  cream,

  /// Medical device.
  device,

  /// Drops.
  drops,

  /// Foam.
  foam,

  /// Gel.
  gel,

  /// Inhaler.
  inhaler,

  /// Injection.
  injection,

  /// Liquid.
  liquid,

  /// Lotion.
  lotion,

  /// Ointment.
  ointment,

  /// Patch.
  patch,

  /// Powder.
  powder,

  /// Spray.
  spray,

  /// Suppository.
  suppository,

  /// Tablet.
  tablet,

  /// Topical.
  topical,

  /// Unknown or a form added in a later iOS version.
  unknown;

  /// Parses the name sent by the platform side.
  static MedicationGeneralForm fromName(String? name) =>
      values.firstWhere((v) => v.name == name, orElse: () => unknown);
}

/// A code for the medication in a clinical coding system (such as RxNorm).
class ClinicalCoding {
  /// Creates a coding.
  const ClinicalCoding({
    required this.system,
    required this.code,
    this.version,
  });

  /// Creates a coding from the platform map.
  factory ClinicalCoding.fromMap(Map<Object?, Object?> map) => ClinicalCoding(
    system: map['system'] as String,
    code: map['code'] as String,
    version: map['version'] as String?,
  );

  /// The coding system, as a URL (for example `http://www.nlm.nih.gov/research/umls/rxnorm`).
  final String system;

  /// The version of the coding system, if known.
  final String? version;

  /// The code within [system].
  final String code;

  @override
  String toString() => 'ClinicalCoding($system, $code)';
}

/// A medication the person tracks in the Health app
/// (`HKUserAnnotatedMedication`).
class Medication {
  /// Creates a medication.
  const Medication({
    required this.id,
    required this.displayText,
    required this.isArchived,
    required this.hasSchedule,
    required this.generalForm,
    this.nickname,
    this.relatedCodings = const [],
  });

  /// Creates a medication from the platform map.
  factory Medication.fromMap(Map<Object?, Object?> map) => Medication(
    id: map['id'] as String,
    displayText: map['displayText'] as String,
    nickname: map['nickname'] as String?,
    isArchived: map['isArchived'] as bool,
    hasSchedule: map['hasSchedule'] as bool,
    generalForm: MedicationGeneralForm.fromName(map['generalForm'] as String?),
    relatedCodings: [
      for (final c in map['relatedCodings'] as List<Object?>? ?? const [])
        ClinicalCoding.fromMap(c! as Map<Object?, Object?>),
    ],
  );

  /// An opaque id for the medication concept.
  ///
  /// It equals [MedicationDoseEvent.medicationId] of this medication's dose
  /// events and can be passed to `getDoseEvents(medicationIds: ...)`. Do not
  /// parse it; it is only meant for comparing and passing back.
  final String id;

  /// The medication's name as HealthKit describes it.
  final String displayText;

  /// The name the person gave the medication, if any.
  final String? nickname;

  /// Whether the person archived the medication (no longer takes it).
  final bool isArchived;

  /// Whether the person set up a reminder schedule for it.
  final bool hasSchedule;

  /// The general form, such as tablet or inhaler.
  final MedicationGeneralForm generalForm;

  /// Codes for this medication in clinical coding systems.
  final List<ClinicalCoding> relatedCodings;

  /// The name to show: the [nickname] if set, otherwise [displayText].
  String get name => nickname ?? displayText;

  @override
  String toString() => 'Medication($name)';
}

/// What the person logged for a dose.
enum DoseLogStatus {
  /// The person did not respond to a scheduled reminder.
  notInteracted,

  /// The reminder notification could not be delivered.
  notificationNotSent,

  /// The person snoozed the reminder.
  snoozed,

  /// The person took the dose.
  taken,

  /// The person skipped the dose.
  skipped,

  /// The person undid an earlier log.
  notLogged,

  /// A status added in a later iOS version.
  unknown;

  /// Parses the name sent by the platform side.
  static DoseLogStatus fromName(String? name) =>
      values.firstWhere((v) => v.name == name, orElse: () => unknown);
}

/// Whether a dose was logged for a scheduled reminder or as needed.
enum DoseScheduleType {
  /// Logged outside any schedule.
  asNeeded,

  /// Logged for a scheduled reminder.
  schedule,

  /// A type added in a later iOS version.
  unknown;

  /// Parses the name sent by the platform side.
  static DoseScheduleType fromName(String? name) =>
      values.firstWhere((v) => v.name == name, orElse: () => unknown);
}

/// One logged dose (`HKMedicationDoseEvent`).
class MedicationDoseEvent {
  /// Creates a dose event.
  const MedicationDoseEvent({
    required this.uuid,
    required this.medicationId,
    required this.logStatus,
    required this.scheduleType,
    required this.unit,
    required this.startDate,
    required this.endDate,
    required this.sourceName,
    required this.sourceBundleIdentifier,
    this.scheduledDate,
    this.scheduledDoseQuantity,
    this.doseQuantity,
  });

  /// Creates a dose event from the platform map.
  factory MedicationDoseEvent.fromMap(Map<Object?, Object?> map) =>
      MedicationDoseEvent(
        uuid: map['uuid'] as String,
        medicationId: map['medicationId'] as String,
        logStatus: DoseLogStatus.fromName(map['logStatus'] as String?),
        scheduleType: DoseScheduleType.fromName(map['scheduleType'] as String?),
        scheduledDate: _date(map['scheduledDate']),
        scheduledDoseQuantity: (map['scheduledDoseQuantity'] as num?)
            ?.toDouble(),
        doseQuantity: (map['doseQuantity'] as num?)?.toDouble(),
        unit: map['unit'] as String,
        startDate: _date(map['startDate'])!,
        endDate: _date(map['endDate'])!,
        sourceName: map['sourceName'] as String,
        sourceBundleIdentifier: map['sourceBundleIdentifier'] as String,
      );

  static DateTime? _date(Object? millis) => millis == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch((millis as num).toInt());

  /// The HealthKit sample's UUID.
  final String uuid;

  /// The [Medication.id] of the medication this dose belongs to.
  final String medicationId;

  /// What the person logged.
  final DoseLogStatus logStatus;

  /// Whether the dose was scheduled or taken as needed.
  final DoseScheduleType scheduleType;

  /// The reminder time this dose belongs to, for scheduled doses.
  final DateTime? scheduledDate;

  /// The amount the schedule called for, in [unit].
  final double? scheduledDoseQuantity;

  /// The amount logged, in [unit].
  final double? doseQuantity;

  /// The HealthKit unit string of the quantities (often `count`).
  final String unit;

  /// When the dose was logged (local time).
  final DateTime startDate;

  /// The sample's end date; usually equal to [startDate].
  final DateTime endDate;

  /// The name of the app or device that wrote the log.
  final String sourceName;

  /// The bundle identifier of the app that wrote the log.
  final String sourceBundleIdentifier;

  @override
  String toString() =>
      'MedicationDoseEvent(${logStatus.name}, $startDate, $doseQuantity $unit)';
}
