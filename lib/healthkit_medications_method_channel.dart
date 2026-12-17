import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'healthkit_medications_platform_interface.dart';

/// An implementation of [HealthkitMedicationsPlatform] that uses method channels.
class MethodChannelHealthkitMedications extends HealthkitMedicationsPlatform {
  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final methodChannel = const MethodChannel('healthkit_medications');

  @override
  Future<String?> getPlatformVersion() async {
    final version = await methodChannel.invokeMethod<String>(
      'getPlatformVersion',
    );
    return version;
  }
}
