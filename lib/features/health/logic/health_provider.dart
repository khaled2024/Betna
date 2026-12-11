import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/dates.dart';
import '../../../core/storage/storage.dart';
import '../../../core/widgets/home_screen_widget.dart';
import '../../settings/logic/app_copy.dart';
import '../data/health_models.dart';
import 'health_reminders.dart';

export '../data/health_models.dart';

final healthProvider = NotifierProvider<HealthNotifier, HealthData>(HealthNotifier.new);

class HealthNotifier extends Notifier<HealthData> {
  @override
  HealthData build() {
    final raw = Storage.read(StorageKeys.health) as Map?;
    return raw == null ? const HealthData() : HealthData.fromJson(Map<String, dynamic>.from(raw));
  }

  Future<void> _set(HealthData d) async {
    state = d;
    HealthReminders.sync(d);
    await Storage.write(StorageKeys.health, d.toJson());
    await HomeScreenWidget.sync();
  }

  Future<void> setBirthDate(DateTime d) => _set(state.copyWith(birthDate: dateOnly(d)));

  Future<void> toggleVaccine(String id, {DateTime? on}) {
    final done = Map.of(state.vaccinesDone);
    done.containsKey(id) ? done.remove(id) : done[id] = dateKey(on ?? DateTime.now());
    return _set(state.copyWith(vaccinesDone: done));
  }

  Future<void> addMedicine(Medicine m) => _set(state.copyWith(medicines: [...state.medicines, m]));

  Future<void> removeMedicine(String id) =>
      _set(state.copyWith(medicines: state.medicines.where((m) => m.id != id).toList()));

  Future<void> toggleDose(Medicine m, String time) {
    final key = dateKey(DateTime.now());
    final today = Set.of(state.doses[key] ?? const <String>{});
    final dose = '${m.id}@$time';
    today.contains(dose) ? today.remove(dose) : today.add(dose);
    final cutoff = dateKey(addDays(DateTime.now(), -60));
    return _set(
      state.copyWith(
        doses: {
          for (final e in state.doses.entries)
            if (e.key.compareTo(cutoff) >= 0) e.key: e.value,
          key: today,
        },
      ),
    );
  }

  Future<void> addGrowth(GrowthEntry g) {
    final list = [...state.growth.where((x) => dateKey(x.date) != dateKey(g.date)), g]
      ..sort((a, b) => a.date.compareTo(b.date));
    return _set(state.copyWith(growth: list));
  }

  Future<void> removeGrowth(GrowthEntry g) => _set(state.copyWith(growth: state.growth.where((x) => x != g).toList()));

  Future<void> addAppointment(Appointment a) {
    final list = [...state.appointments, a]..sort((x, y) => x.at.compareTo(y.at));
    return _set(state.copyWith(appointments: list));
  }

  Future<void> removeAppointment(String id) =>
      _set(state.copyWith(appointments: state.appointments.where((a) => a.id != id).toList()));
}

/// "سنة و3 شهور" / "1 year and 3 months" style age.
String ageLabel(DateTime birth, [DateTime? now]) {
  final today = now ?? DateTime.now();
  var months = (today.year - birth.year) * 12 + today.month - birth.month;
  if (today.day < birth.day) months--;
  final copy = currentAppCopy();
  if (months < 1) {
    final days = today.difference(birth).inDays;
    return copy.t('$days يوم', days == 1 ? '1 day' : '$days days');
  }
  final years = months ~/ 12;
  final rest = months % 12;
  String y(int n) => copy.isArabic
      ? (n == 1 ? 'سنة' : (n == 2 ? 'سنتين' : '$n سنين'))
      : (n == 1 ? '1 year' : '$n years');
  String m(int n) => copy.isArabic
      ? (n == 1 ? 'شهر' : (n == 2 ? 'شهرين' : '$n شهور'))
      : (n == 1 ? '1 month' : '$n months');
  if (years == 0) return m(rest);
  if (rest == 0) return y(years);
  return copy.t('${y(years)} و${m(rest)}', '${y(years)} and ${m(rest)}');
}
