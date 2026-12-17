import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'healthkit_medications_platform_interface.dart';
import 'src/exceptions.dart';
import 'src/models.dart';

/// An implementation of [HealthkitMedicationsPlatform] that uses a method
/// channel to talk to the iOS side.
///
/// On platforms without the native side (Android, web, desktop) every call
/// answers with [MedicationsAvailability.unsupportedPlatform] instead of
/// throwing.
class MethodChannelHealthkitMedications extends HealthkitMedicationsPlatform {
  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final methodChannel = const MethodChannel(
    'jp.co.mizou/healthkit_medications',
  );

  /// Invokes [method] and returns its map answer, or `null` when the native
  /// side does not exist on this platform.
  Future<Map<Object?, Object?>?> _invoke(
    String method, [
    Map<String, Object?>? args,
  ]) async {
    try {
      return await methodChannel.invokeMapMethod<Object?, Object?>(
        method,
        args,
      );
    } on MissingPluginException {
      return null;
    } on PlatformException catch (e) {
      throw HealthKitMedicationsException.fromPlatform(e);
    }
  }

  static MedicationsAvailability _availability(Map<Object?, Object?>? map) =>
      map == null
      ? MedicationsAvailability.unsupportedPlatform
      : MedicationsAvailability.fromName(map['availability'] as String?);

  static MedicationsResult<T> _items<T>(
    Map<Object?, Object?>? map,
    T Function(Map<Object?, Object?>) parse,
  ) => MedicationsResult(_availability(map), [
    for (final item in map?['items'] as List<Object?>? ?? const [])
      parse(item! as Map<Object?, Object?>),
  ]);

  @override
  Future<MedicationsAvailability> availability() async =>
      _availability(await _invoke('availability'));

  @override
  Future<MedicationAuthorizationResult> requestAuthorization() async {
    final map = await _invoke('requestAuthorization');
    return MedicationAuthorizationResult(
      _availability(map),
      completed: map?['completed'] as bool? ?? false,
    );
  }

  @override
  Future<MedicationsResult<Medication>> getMedications({
    bool? isArchived,
    bool? hasSchedule,
    int? limit,
  }) async => _items(
    await _invoke('getMedications', {
      'isArchived': isArchived,
      'hasSchedule': hasSchedule,
      'limit': limit,
    }),
    Medication.fromMap,
  );

  @override
  Future<MedicationsResult<MedicationDoseEvent>> getDoseEvents({
    required DateTime start,
    required DateTime end,
    List<String> medicationIds = const [],
    List<DoseLogStatus> statuses = const [],
    int? limit,
  }) async => _items(
    await _invoke('getDoseEvents', {
      'start': start.millisecondsSinceEpoch,
      'end': end.millisecondsSinceEpoch,
      'medicationIds': medicationIds,
      'statuses': [for (final s in statuses) s.name],
      'limit': limit,
    }),
    MedicationDoseEvent.fromMap,
  );
}
