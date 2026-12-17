import Flutter
import Foundation
import HealthKit

/// An error sent to Dart as a `PlatformException`.
struct PluginError: Error {
  let code: String
  let message: String
  var details: [String: Any]? = nil

  var flutterError: FlutterError {
    FlutterError(code: code, message: message, details: details)
  }

  /// HealthKit errors keep their numeric code in `details.healthKitCode`.
  static func wrap(_ error: Error) -> PluginError {
    if let error = error as? PluginError { return error }
    if let error = error as? HKError {
      return PluginError(
        code: "healthKit", message: error.localizedDescription,
        details: ["healthKitCode": error.code.rawValue])
    }
    let ns = error as NSError
    return PluginError(
      code: "unknown", message: ns.localizedDescription,
      details: ["domain": ns.domain, "nativeCode": ns.code])
  }
}

/// Arguments of `getMedications`.
struct MedicationFilter {
  let isArchived: Bool?
  let hasSchedule: Bool?
  let limit: Int?

  init(_ args: [String: Any]) {
    isArchived = args["isArchived"] as? Bool
    hasSchedule = args["hasSchedule"] as? Bool
    limit = args["limit"] as? Int
  }
}

/// Arguments of `getDoseEvents`.
@available(iOS 26.0, *)
struct DoseEventFilter {
  let start: Date
  let end: Date
  let medicationIds: [String]
  let statuses: [HKMedicationDoseEvent.LogStatus]
  let limit: Int?

  init(_ args: [String: Any]) throws {
    guard let start = (args["start"] as? NSNumber)?.doubleValue,
      let end = (args["end"] as? NSNumber)?.doubleValue
    else {
      throw PluginError(code: "invalidArgument", message: "start and end are required.")
    }
    self.start = Date(timeIntervalSince1970: start / 1000)
    self.end = Date(timeIntervalSince1970: end / 1000)
    medicationIds = args["medicationIds"] as? [String] ?? []
    statuses = try (args["statuses"] as? [String] ?? []).map { name in
      guard let status = Medications.logStatus(named: name) else {
        throw PluginError(code: "invalidArgument", message: "Unknown log status: \(name)")
      }
      return status
    }
    limit = args["limit"] as? Int
  }
}
