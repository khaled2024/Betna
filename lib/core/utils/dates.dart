import '../../features/settings/logic/app_copy.dart';

/// Weeks start on Saturday.
const weekdayOrder = [
  DateTime.saturday,
  DateTime.sunday,
  DateTime.monday,
  DateTime.tuesday,
  DateTime.wednesday,
  DateTime.thursday,
  DateTime.friday,
];

/// Localized weekday labels (Arabic / English from app language).
Map<int, String> weekdayNames([AppCopy? copy]) => (copy ?? currentAppCopy()).weekdayMap;

String weekdayName(int dartWeekday, [AppCopy? copy]) =>
    (copy ?? currentAppCopy()).weekday(dartWeekday);

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime addDays(DateTime d, int days) => DateTime(d.year, d.month, d.day + days);

DateTime weekStartOf(DateTime d) => addDays(dateOnly(d), -((d.weekday - DateTime.saturday) % 7));

DateTime dateForWeekday(DateTime weekStart, int weekday) => addDays(weekStart, (weekday - DateTime.saturday) % 7);

String dateKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime parseDateKey(String key) {
  final p = key.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}

String shortDate(DateTime d) => '${d.day}/${d.month}';
