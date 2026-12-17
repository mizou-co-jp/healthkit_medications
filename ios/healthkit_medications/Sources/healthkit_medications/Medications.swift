import Foundation
import HealthKit

/// Read-only access to HKUserAnnotatedMedication and HKMedicationDoseEvent.
@available(iOS 26.0, *)
enum Medications {
  /// Shows the system sheet where the person picks which medications the app
  /// may read. Reading a medication also grants its dose events, so no second
  /// request is needed.
  ///
  /// Returns `true` when the sheet completed and `false` when the person
  /// cancelled it. As with all HealthKit read access, the result does not say
  /// which medications (if any) were shared.
  static func requestAuthorization(_ store: HKHealthStore) async throws -> Bool {
    // HealthKit raises an Objective-C exception (which Swift cannot catch)
    // when this key is missing, so check it first and fail with a clear error.
    guard Bundle.main.object(forInfoDictionaryKey: "NSHealthShareUsageDescription") != nil
    else {
      throw PluginError(
        code: "missingUsageDescription",
        message: "Add NSHealthShareUsageDescription to the app's Info.plist.")
    }
    return try await withCheckedThrowingContinuation { continuation in
      store.requestPerObjectReadAuthorization(
        for: HKObjectType.userAnnotatedMedicationType(), predicate: nil
      ) { success, error in
        if let error = error as? HKError, error.code == .errorUserCanceled {
          continuation.resume(returning: false)
        } else if let error {
          continuation.resume(throwing: error)
        } else {
          continuation.resume(returning: success)
        }
      }
    }
  }

  static func medications(_ store: HKHealthStore, _ filter: MedicationFilter) async throws
    -> [[String: Any]]
  {
    var predicates: [NSPredicate] = []
    if let isArchived = filter.isArchived {
      predicates.append(HKQuery.predicateForUserAnnotatedMedications(isArchived: isArchived))
    }
    if let hasSchedule = filter.hasSchedule {
      predicates.append(HKQuery.predicateForUserAnnotatedMedications(hasSchedule: hasSchedule))
    }
    let descriptor = HKUserAnnotatedMedicationQueryDescriptor(
      predicate: predicates.isEmpty
        ? nil : NSCompoundPredicate(andPredicateWithSubpredicates: predicates),
      limit: filter.limit)
    return try await descriptor.result(for: store).map(encode)
  }

  static func doseEvents(_ store: HKHealthStore, _ filter: DoseEventFilter) async throws
    -> [[String: Any]]
  {
    var predicates: [NSPredicate] = [
      HKQuery.predicateForSamples(withStart: filter.start, end: filter.end, options: .strictStartDate)
    ]
    if !filter.medicationIds.isEmpty {
      let ids = try Set(filter.medicationIds.map(ConceptId.decode))
      predicates.append(HKQuery.predicateForMedicationDoseEvent(medicationConceptIdentifiers: ids))
    }
    if !filter.statuses.isEmpty {
      // The Swift refinement of the set-based predicate is not public, so
      // combine single-status predicates instead.
      predicates.append(
        NSCompoundPredicate(
          orPredicateWithSubpredicates: filter.statuses.map {
            HKQuery.predicateForMedicationDoseEvent(status: $0)
          }))
    }
    let predicate = NSCompoundPredicate(andPredicateWithSubpredicates: predicates)
    let samples: [HKSample] = try await withCheckedThrowingContinuation { continuation in
      let query = HKSampleQuery(
        sampleType: HKObjectType.medicationDoseEventType(),
        predicate: predicate,
        limit: filter.limit ?? HKObjectQueryNoLimit,
        sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)]
      ) { _, samples, error in
        if let error {
          continuation.resume(throwing: error)
        } else {
          continuation.resume(returning: samples ?? [])
        }
      }
      store.execute(query)
    }
    return try samples.compactMap { $0 as? HKMedicationDoseEvent }.map(encode)
  }

  // MARK: - Encoding

  static func encode(_ item: HKUserAnnotatedMedication) throws -> [String: Any] {
    let concept = item.medication
    return [
      "id": try ConceptId.encode(concept.identifier),
      "displayText": concept.displayText,
      "nickname": item.nickname ?? NSNull(),
      "isArchived": item.isArchived,
      "hasSchedule": item.hasSchedule,
      "generalForm": generalForm(concept.generalForm),
      "relatedCodings": concept.relatedCodings.map { coding in
        [
          "system": coding.system,
          "version": coding.version ?? NSNull(),
          "code": coding.code,
        ] as [String: Any]
      },
    ]
  }

  static func encode(_ event: HKMedicationDoseEvent) throws -> [String: Any] {
    let source = event.sourceRevision.source
    return [
      "uuid": event.uuid.uuidString,
      "medicationId": try ConceptId.encode(event.medicationConceptIdentifier),
      "logStatus": logStatus(event.logStatus),
      "scheduleType": scheduleType(event.scheduleType),
      "scheduledDate": event.scheduledDate.map(millis) ?? NSNull(),
      "scheduledDoseQuantity": event.scheduledDoseQuantity ?? NSNull(),
      "doseQuantity": event.doseQuantity ?? NSNull(),
      "unit": event.unit.unitString,
      "startDate": millis(event.startDate),
      "endDate": millis(event.endDate),
      "sourceName": source.name,
      "sourceBundleIdentifier": source.bundleIdentifier,
    ]
  }

  static func millis(_ date: Date) -> Int64 {
    Int64((date.timeIntervalSince1970 * 1000).rounded())
  }

  static let generalForms: [(HKMedicationGeneralForm, String)] = [
    (.capsule, "capsule"), (.cream, "cream"), (.device, "device"), (.drops, "drops"),
    (.foam, "foam"), (.gel, "gel"), (.inhaler, "inhaler"), (.injection, "injection"),
    (.liquid, "liquid"), (.lotion, "lotion"), (.ointment, "ointment"), (.patch, "patch"),
    (.powder, "powder"), (.spray, "spray"), (.suppository, "suppository"),
    (.tablet, "tablet"), (.topical, "topical"), (.unknown, "unknown"),
  ]

  static func generalForm(_ form: HKMedicationGeneralForm) -> String {
    generalForms.first { $0.0 == form }?.1 ?? "unknown"
  }

  static func logStatus(_ status: HKMedicationDoseEvent.LogStatus) -> String {
    switch status {
    case .notInteracted: return "notInteracted"
    case .notificationNotSent: return "notificationNotSent"
    case .snoozed: return "snoozed"
    case .taken: return "taken"
    case .skipped: return "skipped"
    case .notLogged: return "notLogged"
    @unknown default: return "unknown"
    }
  }

  static func logStatus(named name: String) -> HKMedicationDoseEvent.LogStatus? {
    switch name {
    case "notInteracted": return .notInteracted
    case "notificationNotSent": return .notificationNotSent
    case "snoozed": return .snoozed
    case "taken": return .taken
    case "skipped": return .skipped
    case "notLogged": return .notLogged
    default: return nil
    }
  }

  static func scheduleType(_ type: HKMedicationDoseEvent.ScheduleType) -> String {
    switch type {
    case .asNeeded: return "asNeeded"
    case .schedule: return "schedule"
    @unknown default: return "unknown"
    }
  }
}

/// HKHealthConceptIdentifier has no public string form, so it travels to Dart
/// as its secure-coded archive in base64.
///
/// Apple does not promise that two equal identifiers archive to the same
/// bytes, so the plugin also remembers every identifier it has sent: an
/// identifier that is `isEqual` to one already sent gets the same string
/// back. That keeps `MedicationDoseEvent.medicationId` equal to
/// `Medication.id` within a run, and decoding a known string returns the
/// remembered identifier.
@available(iOS 26.0, *)
enum ConceptId {
  private static let lock = NSLock()
  nonisolated(unsafe) private static var known: [(id: HKHealthConceptIdentifier, token: String)] = []

  static func encode(_ id: HKHealthConceptIdentifier) throws -> String {
    lock.lock()
    defer { lock.unlock() }
    if let hit = known.first(where: { $0.id.isEqual(id) }) { return hit.token }
    let token = try NSKeyedArchiver.archivedData(withRootObject: id, requiringSecureCoding: true)
      .base64EncodedString()
    known.append((id, token))
    return token
  }

  static func decode(_ value: String) throws -> HKHealthConceptIdentifier {
    lock.lock()
    let hit = known.first(where: { $0.token == value })?.id
    lock.unlock()
    if let hit { return hit }
    guard let data = Data(base64Encoded: value),
      let id = try NSKeyedUnarchiver.unarchivedObject(
        ofClass: HKHealthConceptIdentifier.self, from: data)
    else {
      throw PluginError(code: "invalidArgument", message: "Unknown medication id.")
    }
    return id
  }
}
