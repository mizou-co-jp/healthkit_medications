import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'healthkit_medications_method_channel.dart';

abstract class HealthkitMedicationsPlatform extends PlatformInterface {
  /// Constructs a HealthkitMedicationsPlatform.
  HealthkitMedicationsPlatform() : super(token: _token);

  static final Object _token = Object();

  static HealthkitMedicationsPlatform _instance = MethodChannelHealthkitMedications();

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

  Future<String?> getPlatformVersion() {
    throw UnimplementedError('platformVersion() has not been implemented.');
  }
}
