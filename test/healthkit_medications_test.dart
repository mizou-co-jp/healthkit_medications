import 'package:flutter_test/flutter_test.dart';
import 'package:healthkit_medications/healthkit_medications.dart';
import 'package:healthkit_medications/healthkit_medications_platform_interface.dart';
import 'package:healthkit_medications/healthkit_medications_method_channel.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockHealthkitMedicationsPlatform
    with MockPlatformInterfaceMixin
    implements HealthkitMedicationsPlatform {
  @override
  Future<String?> getPlatformVersion() => Future.value('42');
}

void main() {
  final HealthkitMedicationsPlatform initialPlatform = HealthkitMedicationsPlatform.instance;

  test('$MethodChannelHealthkitMedications is the default instance', () {
    expect(initialPlatform, isInstanceOf<MethodChannelHealthkitMedications>());
  });

  test('getPlatformVersion', () async {
    HealthkitMedications healthkitMedicationsPlugin = HealthkitMedications();
    MockHealthkitMedicationsPlatform fakePlatform = MockHealthkitMedicationsPlatform();
    HealthkitMedicationsPlatform.instance = fakePlatform;

    expect(await healthkitMedicationsPlugin.getPlatformVersion(), '42');
  });
}
