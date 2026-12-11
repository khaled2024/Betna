import '../../../core/utils/dates.dart';

class Vaccine {
  const Vaccine(this.id, this.name, this.ageMonths, {this.ageDays = 0});

  final String id;
  final String name;
  final int ageMonths;
  final int ageDays;

  DateTime dueFrom(DateTime birth) => DateTime(birth.year, birth.month + ageMonths, birth.day + ageDays);
}

/// Egypt's mandatory schedule, approximate; the vaccination card is the reference.
const vaccineSchedule = [
  Vaccine('hepb0', 'الالتهاب الكبدي B (جرعة صفرية)', 0),
  Vaccine('polio0', 'شلل الأطفال بالفم (جرعة صفرية)', 0, ageDays: 7),
  Vaccine('bcg', 'الدرن (BCG)', 1),
  Vaccine('m2', 'شلل الأطفال + الخماسي (جرعة أولى)', 2),
  Vaccine('m4', 'شلل الأطفال + الخماسي (جرعة تانية)', 4),
  Vaccine('m6', 'شلل الأطفال + الخماسي (جرعة تالتة)', 6),
  Vaccine('m9', 'شلل الأطفال + فيتامين أ', 9),
  Vaccine('m12', 'الحصبة والنكاف والحصبة الألمانية MMR + شلل الأطفال', 12),
  Vaccine('m18', 'MMR (جرعة تانية) + الثلاثي البكتيري + شلل الأطفال + فيتامين أ', 18),
];

class Medicine {
  const Medicine({
    required this.id,
    required this.name,
    required this.dose,
    required this.times,
    required this.start,
    this.days = 0,
  });

  final String id;
  final String name;
  final String dose;

  /// "HH:mm", sorted.
  final List<String> times;
  final DateTime start;

  /// 0 means ongoing.
  final int days;

  bool activeOn(DateTime day) {
    final d = dateOnly(day);
    if (d.isBefore(dateOnly(start))) return false;
    return days == 0 || d.isBefore(addDays(dateOnly(start), days));
  }

  int dayNumber(DateTime day) => dateOnly(day).difference(dateOnly(start)).inDays + 1;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'dose': dose,
    'times': times,
    'start': dateKey(start),
    'days': days,
  };

  factory Medicine.fromJson(Map<String, dynamic> j) => Medicine(
    id: j['id'] as String,
    name: j['name'] as String,
    dose: j['dose'] as String? ?? '',
    times: List<String>.from(j['times'] as List? ?? const []),
    start: parseDateKey(j['start'] as String),
    days: j['days'] as int? ?? 0,
  );
}

class GrowthEntry {
  const GrowthEntry({required this.date, this.heightCm, this.weightKg});

  final DateTime date;
  final double? heightCm;
  final double? weightKg;

  Map<String, dynamic> toJson() => {'date': dateKey(date), 'height': heightCm, 'weight': weightKg};

  factory GrowthEntry.fromJson(Map<String, dynamic> j) => GrowthEntry(
    date: parseDateKey(j['date'] as String),
    heightCm: (j['height'] as num?)?.toDouble(),
    weightKg: (j['weight'] as num?)?.toDouble(),
  );
}

class Appointment {
  const Appointment({required this.id, required this.at, required this.title, this.note = ''});

  final String id;
  final DateTime at;
  final String title;
  final String note;

  Map<String, dynamic> toJson() => {'id': id, 'at': at.toIso8601String(), 'title': title, 'note': note};

  factory Appointment.fromJson(Map<String, dynamic> j) => Appointment(
    id: j['id'] as String,
    at: DateTime.parse(j['at'] as String),
    title: j['title'] as String,
    note: j['note'] as String? ?? '',
  );
}

class HealthData {
  const HealthData({
    this.birthDate,
    this.vaccinesDone = const {},
    this.medicines = const [],
    this.doses = const {},
    this.growth = const [],
    this.appointments = const [],
  });

  final DateTime? birthDate;

  /// Vaccine id to the date key it was given.
  final Map<String, String> vaccinesDone;
  final List<Medicine> medicines;

  /// Date key to the doses taken that day, as "medicineId@HH:mm".
  final Map<String, Set<String>> doses;

  /// Oldest first.
  final List<GrowthEntry> growth;

  /// Soonest first.
  final List<Appointment> appointments;

  Set<String> dosesOn(DateTime day) => doses[dateKey(day)] ?? const {};

  List<(Medicine, String)> dosesDueOn(DateTime day) => [
    for (final m in medicines)
      if (m.activeOn(day))
        for (final t in m.times) (m, t),
  ]..sort((a, b) => a.$2.compareTo(b.$2));

  int dosesLeftToday() {
    final now = DateTime.now();
    final taken = dosesOn(now);
    return dosesDueOn(now).where((d) => !taken.contains('${d.$1.id}@${d.$2}')).length;
  }

  Vaccine? get nextVaccine => vaccineSchedule.where((v) => !vaccinesDone.containsKey(v.id)).firstOrNull;

  Appointment? get nextAppointment => appointments.where((a) => a.at.isAfter(DateTime.now())).firstOrNull;

  HealthData copyWith({
    DateTime? birthDate,
    Map<String, String>? vaccinesDone,
    List<Medicine>? medicines,
    Map<String, Set<String>>? doses,
    List<GrowthEntry>? growth,
    List<Appointment>? appointments,
  }) => HealthData(
    birthDate: birthDate ?? this.birthDate,
    vaccinesDone: vaccinesDone ?? this.vaccinesDone,
    medicines: medicines ?? this.medicines,
    doses: doses ?? this.doses,
    growth: growth ?? this.growth,
    appointments: appointments ?? this.appointments,
  );

  Map<String, dynamic> toJson() => {
    'birthDate': birthDate == null ? null : dateKey(birthDate!),
    'vaccinesDone': vaccinesDone,
    'medicines': medicines.map((m) => m.toJson()).toList(),
    'doses': {for (final e in doses.entries) e.key: e.value.toList()},
    'growth': growth.map((g) => g.toJson()).toList(),
    'appointments': appointments.map((a) => a.toJson()).toList(),
  };

  factory HealthData.fromJson(Map<String, dynamic> j) => HealthData(
    birthDate: j['birthDate'] == null ? null : parseDateKey(j['birthDate'] as String),
    vaccinesDone: Map<String, String>.from(j['vaccinesDone'] as Map? ?? const {}),
    medicines: [
      for (final m in j['medicines'] as List? ?? const []) Medicine.fromJson(Map<String, dynamic>.from(m as Map)),
    ],
    doses: {
      for (final e in (j['doses'] as Map? ?? const {}).entries) e.key as String: Set<String>.from(e.value as List),
    },
    growth: [
      for (final g in j['growth'] as List? ?? const []) GrowthEntry.fromJson(Map<String, dynamic>.from(g as Map)),
    ],
    appointments: [
      for (final a in j['appointments'] as List? ?? const []) Appointment.fromJson(Map<String, dynamic>.from(a as Map)),
    ],
  );
}
