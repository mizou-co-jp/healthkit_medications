import 'package:flutter/services.dart';

/// A failure reported by HealthKit or by the plugin.
///
/// Not being able to use the API on this platform or OS version is not an
/// exception; it is reported through `MedicationsAvailability` instead.
class HealthKitMedicationsException implements Exception {
  /// Creates an exception.
  const HealthKitMedicationsException(
    this.code,
    this.message, {
    this.healthKitCode,
  });

  /// Converts a [PlatformException] from the method channel.
  factory HealthKitMedicationsException.fromPlatform(PlatformException e) {
    final details = e.details;
    return HealthKitMedicationsException(
      e.code,
      e.message ?? '',
      healthKitCode: details is Map ? details['healthKitCode'] as int? : null,
    );
  }

  /// A short machine-readable code:
  ///
  /// * `missingUsageDescription`: `NSHealthShareUsageDescription` is missing
  ///   from the app's Info.plist.
  /// * `healthKit`: HealthKit returned an error; see [healthKitCode].
  /// * `invalidArgument`: an argument could not be used.
  /// * `unknown`: any other native error.
  final String code;

  /// A human-readable description.
  final String message;

  /// The `HKError.Code` raw value when [code] is `healthKit`
  /// (for example 4 = authorization denied, which is also what a missing
  /// HealthKit entitlement produces).
  final int? healthKitCode;

  @override
  String toString() =>
      'HealthKitMedicationsException($code${healthKitCode == null ? '' : ' $healthKitCode'}): $message';
}
