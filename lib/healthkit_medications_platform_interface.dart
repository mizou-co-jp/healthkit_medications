import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'healthkit_medications_method_channel.dart';
import 'src/models.dart';

/// The interface that platform implementations of this plugin extend.
///
/// App code should use `HealthKitMedications` instead.
abstract class HealthkitMedicationsPlatform extends PlatformInterface {
  /// Constructs a HealthkitMedicationsPlatform.
  HealthkitMedicationsPlatform() : super(token: _token);

  static final Object _token = Object();

  static HealthkitMedicationsPlatform _instance =
      MethodChannelHealthkitMedications();

  /// The default instance of [HealthkitMedicationsPlatform] to use.
  ///
  /// Defaults to [MethodChannelHealthkitMedications].
  static HealthkitMedicationsPlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [HealthkitMedicationsPlatform] when
  /// they register themselves.
  static set instance(HealthkitMedicationsPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  /// See `HealthKitMedications.availability`.
  Future<MedicationsAvailability> availability() {
    throw UnimplementedError('availability() has not been implemented.');
  }

  /// See `HealthKitMedications.requestAuthorization`.
  Future<MedicationAuthorizationResult> requestAuthorization() {
    throw UnimplementedError(
      'requestAuthorization() has not been implemented.',
    );
  }

  /// See `HealthKitMedications.getMedications`.
  Future<MedicationsResult<Medication>> getMedications({
    bool? isArchived,
    bool? hasSchedule,
    int? limit,
  }) {
    throw UnimplementedError('getMedications() has not been implemented.');
  }

  /// See `HealthKitMedications.getDoseEvents`.
  Future<MedicationsResult<MedicationDoseEvent>> getDoseEvents({
    required DateTime start,
    required DateTime end,
    List<String> medicationIds = const [],
    List<DoseLogStatus> statuses = const [],
    int? limit,
  }) {
    throw UnimplementedError('getDoseEvents() has not been implemented.');
  }
}
