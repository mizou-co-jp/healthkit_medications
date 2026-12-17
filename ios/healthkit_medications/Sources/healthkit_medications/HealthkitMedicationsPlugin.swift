import Flutter
import HealthKit
import UIKit

/// Flutter entry point. Every call is read-only: the plugin never writes to
/// HealthKit.
///
/// Each answer is a map that carries `availability`. When the API cannot be
/// used (iOS older than 26, or no health data on this device) the call
/// succeeds with that availability and no items, so Dart never has to catch
/// an exception for the "not supported here" case.
public class HealthkitMedicationsPlugin: NSObject, FlutterPlugin {
  private lazy var store = HKHealthStore()

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "jp.co.mizou/healthkit_medications", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(HealthkitMedicationsPlugin(), channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    Task { @MainActor in
      do {
        guard let value = try await self.route(call.method, args) else {
          result(FlutterMethodNotImplemented)
          return
        }
        result(value)
      } catch {
        result(PluginError.wrap(error).flutterError)
      }
    }
  }

  /// Returns `nil` for unknown methods.
  @MainActor
  private func route(_ method: String, _ args: [String: Any]) async throws -> Any? {
    switch method {
    case "availability":
      return ["availability": Availability.current.rawValue]
    case "requestAuthorization":
      guard #available(iOS 26.0, *), Availability.current == .available else {
        return ["availability": Availability.current.rawValue, "completed": false]
      }
      let completed = try await Medications.requestAuthorization(store)
      return ["availability": Availability.available.rawValue, "completed": completed]
    case "getMedications":
      guard #available(iOS 26.0, *), Availability.current == .available else {
        return ["availability": Availability.current.rawValue, "items": [Any]()]
      }
      let items = try await Medications.medications(store, MedicationFilter(args))
      return ["availability": Availability.available.rawValue, "items": items]
    case "getDoseEvents":
      guard #available(iOS 26.0, *), Availability.current == .available else {
        return ["availability": Availability.current.rawValue, "items": [Any]()]
      }
      let items = try await Medications.doseEvents(store, try DoseEventFilter(args))
      return ["availability": Availability.available.rawValue, "items": items]
    default:
      return nil
    }
  }
}

/// Whether the medications API can be used on this device.
enum Availability: String {
  case available
  /// The system is older than iOS 26.
  case unsupportedOsVersion
  /// `HKHealthStore.isHealthDataAvailable()` is false (for example some iPads).
  case healthDataUnavailable

  static var current: Availability {
    guard #available(iOS 26.0, *) else { return .unsupportedOsVersion }
    return HKHealthStore.isHealthDataAvailable() ? .available : .healthDataUnavailable
  }
}
