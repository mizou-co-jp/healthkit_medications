import 'package:flutter/material.dart';
import 'package:healthkit_medications/healthkit_medications.dart';

void main() => runApp(const MaterialApp(home: MedicationsPage()));

/// Allow → list medications → show the last 30 days of dose events.
class MedicationsPage extends StatefulWidget {
  const MedicationsPage({super.key});

  @override
  State<MedicationsPage> createState() => _MedicationsPageState();
}

class _MedicationsPageState extends State<MedicationsPage> {
  final _meds = HealthKitMedications();
  MedicationsAvailability? _availability;
  List<Medication> _medications = const [];
  List<MedicationDoseEvent> _doses = const [];
  String? _message;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // Only check availability at launch. Reading waits until the person taps
    // Allow (or Reload), so a slow first HealthKit call cannot lock the page.
    _run(() async => _availability = await _meds.availability());
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } on HealthKitMedicationsException catch (e) {
      _message = e.toString();
    } catch (e) {
      _message = 'Error: $e';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _load() async {
    _availability = await _meds.availability();
    final medications = await _meds.getMedications();
    final now = DateTime.now();
    final doses = await _meds.getDoseEvents(
      start: now.subtract(const Duration(days: 30)),
      end: now,
    );
    _medications = medications.items;
    _doses = doses.items;
    _message = medications.isAvailable
        ? '${_medications.length} medications, ${_doses.length} doses (30 days)'
        : 'Not available: ${medications.availability.name}';
  }

  Future<void> _allow() async {
    final result = await _meds.requestAuthorization();
    _message = result.completed ? 'Sheet completed' : 'Sheet not completed';
    await _load();
  }

  String _medicationName(String id) {
    for (final m in _medications) {
      if (m.id == id) return m.name;
    }
    return 'Unknown medication';
  }

  @override
  Widget build(BuildContext context) {
    final available = _availability?.isAvailable ?? false;
    return Scaffold(
      appBar: AppBar(title: const Text('HealthKit Medications')),
      body: ListView(
        children: [
          ListTile(
            title: Text('Availability: ${_availability?.name ?? '…'}'),
            subtitle: _message == null ? null : Text(_message!),
            trailing: Wrap(
              spacing: 8,
              children: [
                OutlinedButton(
                  onPressed: available && !_busy ? () => _run(_load) : null,
                  child: const Text('Reload'),
                ),
                FilledButton(
                  onPressed: available && !_busy ? () => _run(_allow) : null,
                  child: const Text('Allow'),
                ),
              ],
            ),
          ),
          const _Header('Medications'),
          for (final m in _medications)
            ListTile(
              leading: const Icon(Icons.medication),
              title: Text(m.name),
              subtitle: Text(
                '${m.generalForm.name}'
                '${m.hasSchedule ? ' · scheduled' : ''}'
                '${m.isArchived ? ' · archived' : ''}',
              ),
            ),
          const _Header('Doses (last 30 days)'),
          for (final d in _doses)
            ListTile(
              leading: Icon(
                d.logStatus == DoseLogStatus.taken
                    ? Icons.check_circle
                    : Icons.radio_button_unchecked,
              ),
              title: Text(_medicationName(d.medicationId)),
              subtitle: Text(
                '${d.logStatus.name} · ${d.startDate}'
                '${d.doseQuantity == null ? '' : ' · ${d.doseQuantity} ${d.unit}'}',
              ),
            ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
}
