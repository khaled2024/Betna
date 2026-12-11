import '../../../../core/utils/dates.dart';
import '../../../../core/storage/storage.dart';
import '../../../profiles/logic/profiles_provider.dart';

/// Calendar date of the night the bedtime story was finished (`yyyy-MM-dd`).
const bedtimeLockKey = 'bedtimeLock';

/// Videos and games open again at this local hour.
const bedtimeUnlockHour = 7;

/// Saves the night lock. [finishedAt] is the moment the good-night button was tapped.
Future<void> saveBedtimeLock(DateTime finishedAt, {int childIndex = 0}) {
  return Storage.write(
    storageKeyForChild(bedtimeLockKey, childIndex),
    dateKey(_nightOf(finishedAt)),
  );
}

/// Parent PIN unlock. Videos and games can open again right away.
Future<void> clearBedtimeLock({int childIndex = 0}) =>
    Storage.write(storageKeyForChild(bedtimeLockKey, childIndex), null);

/// True after the bedtime story, until 07:00 local time the next morning.
bool bedtimeBlocksPlay({DateTime? now, int childIndex = 0}) {
  final clock = now ?? DateTime.now();
  final night = _readNight(childIndex);
  if (night == null) return false;
  final start = DateTime(night.year, night.month, night.day);
  final unlock = DateTime(
    night.year,
    night.month,
    night.day + 1,
    bedtimeUnlockHour,
  );
  return !clock.isBefore(start) && clock.isBefore(unlock);
}

/// A finish before 07:00 still belongs to the night that started yesterday.
DateTime _nightOf(DateTime finishedAt) {
  final day = DateTime(finishedAt.year, finishedAt.month, finishedAt.day);
  if (finishedAt.hour < bedtimeUnlockHour) {
    return DateTime(day.year, day.month, day.day - 1);
  }
  return day;
}

DateTime? _readNight(int childIndex) {
  final raw = Storage.read(storageKeyForChild(bedtimeLockKey, childIndex));
  if (raw is! String || raw.isEmpty) return null;
  final parts = raw.split('-');
  if (parts.length != 3) return null;
  final year = int.tryParse(parts[0]);
  final month = int.tryParse(parts[1]);
  final day = int.tryParse(parts[2]);
  if (year == null || month == null || day == null) return null;
  if (month < 1 || month > 12 || day < 1 || day > 31) return null;
  return DateTime(year, month, day);
}
