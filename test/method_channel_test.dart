import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthkit_medications/healthkit_medications.dart';
import 'package:healthkit_medications/healthkit_medications_method_channel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final platform = MethodChannelHealthkitMedications();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];

  void answer(Object? Function(MethodCall call)? handler) {
    calls.clear();
    messenger.setMockMethodCallHandler(
      platform.methodChannel,
      handler == null
          ? null
          : (call) async {
              calls.add(call);
              return handler(call);
            },
    );
  }

  tearDown(() => answer(null));

  test(
    'no native side reports unsupportedPlatform instead of throwing',
    () async {
      answer(null);
      final meds = HealthKitMedications();
      expect(
        await meds.availability(),
        MedicationsAvailability.unsupportedPlatform,
      );
      final auth = await meds.requestAuthorization();
      expect(auth.availability, MedicationsAvailability.unsupportedPlatform);
      expect(auth.completed, isFalse);
      final list = await meds.getMedications();
      expect(list.isAvailable, isFalse);
      expect(list.items, isEmpty);
    },
  );

  test('older iOS reports unsupportedOsVersion with no items', () async {
    answer(
      (_) => {'availability': 'unsupportedOsVersion', 'items': <Object?>[]},
    );
    final result = await platform.getDoseEvents(
      start: DateTime(2026),
      end: DateTime(2026, 2),
    );
    expect(result.availability, MedicationsAvailability.unsupportedOsVersion);
    expect(result.items, isEmpty);
  });

  test('medications and dose events are parsed and linked by id', () async {
    final taken = DateTime(2026, 12, 1, 8, 5);
    answer(
      (call) => switch (call.method) {
        'getMedications' => {
          'availability': 'available',
          'items': [
            {
              'id': 'abc',
              'displayText': 'Ibuprofen 200 mg Oral Tablet',
              'nickname': 'Pain relief',
              'isArchived': false,
              'hasSchedule': true,
              'generalForm': 'tablet',
              'relatedCodings': [
                {'system': 'rxnorm', 'version': null, 'code': '310965'},
              ],
            },
          ],
        },
        _ => {
          'availability': 'available',
          'items': [
            {
              'uuid': 'u1',
              'medicationId': 'abc',
              'logStatus': 'taken',
              'scheduleType': 'schedule',
              'scheduledDate': taken.millisecondsSinceEpoch,
              'scheduledDoseQuantity': 1,
              'doseQuantity': 1.0,
              'unit': 'count',
              'startDate': taken.millisecondsSinceEpoch,
              'endDate': taken.millisecondsSinceEpoch,
              'sourceName': 'Health',
              'sourceBundleIdentifier': 'com.apple.Health',
            },
          ],
        },
      },
    );
    final meds = HealthKitMedications();
    final med = (await meds.getMedications()).items.single;
    expect(med.name, 'Pain relief');
    expect(med.generalForm, MedicationGeneralForm.tablet);
    expect(med.relatedCodings.single.code, '310965');

    final dose = (await meds.getDoseEvents(
      start: DateTime(2026, 12),
      end: DateTime(2026, 12, 31),
      medicationIds: [med.id],
      statuses: [DoseLogStatus.taken, DoseLogStatus.taken],
      limit: 10,
    )).items.single;
    expect(dose.medicationId, med.id);
    expect(dose.logStatus, DoseLogStatus.taken);
    expect(dose.scheduleType, DoseScheduleType.schedule);
    expect(dose.scheduledDoseQuantity, 1.0);
    expect(dose.startDate, taken);

    expect(calls.map((c) => c.method), ['getMedications', 'getDoseEvents']);
    final args = calls.last.arguments as Map;
    expect(args['start'], DateTime(2026, 12).millisecondsSinceEpoch);
    expect(args['medicationIds'], ['abc']);
    expect(args['statuses'], ['taken']);
    expect(args['limit'], 10);
  });

  test('unknown enum names fall back to unknown', () {
    expect(
      MedicationGeneralForm.fromName('hologram'),
      MedicationGeneralForm.unknown,
    );
    expect(DoseLogStatus.fromName(null), DoseLogStatus.unknown);
  });

  test('native errors become HealthKitMedicationsException', () async {
    answer(
      (_) => throw PlatformException(
        code: 'healthKit',
        message: 'Missing entitlement',
        details: {'healthKitCode': 4},
      ),
    );
    await expectLater(
      HealthKitMedications().requestAuthorization(),
      throwsA(
        isA<HealthKitMedicationsException>()
            .having((e) => e.code, 'code', 'healthKit')
            .having((e) => e.healthKitCode, 'healthKitCode', 4),
      ),
    );
  });

  test('invalid arguments are rejected before calling native code', () {
    final meds = HealthKitMedications();
    expect(
      () => meds.getDoseEvents(start: DateTime(2026, 2), end: DateTime(2026)),
      throwsArgumentError,
    );
    expect(() => meds.getMedications(limit: 0), throwsArgumentError);
    expect(
      () => meds.getDoseEvents(
        start: DateTime(2026),
        end: DateTime(2026, 2),
        statuses: [DoseLogStatus.unknown],
      ),
      throwsArgumentError,
    );
  });
}
