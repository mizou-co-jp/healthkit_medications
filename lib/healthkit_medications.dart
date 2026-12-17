
import 'healthkit_medications_platform_interface.dart';

class HealthkitMedications {
  Future<String?> getPlatformVersion() {
    return HealthkitMedicationsPlatform.instance.getPlatformVersion();
  }
}
