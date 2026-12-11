import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:home_helper/core/storage/storage.dart';
import 'package:home_helper/features/kids/bedtime/logic/bedtime_gate.dart';
import 'package:home_helper/features/profiles/logic/profiles_provider.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final dir = await Directory.systemTemp.createTemp('bedtime_story');
    await Storage.initForTest(dir.path);
  });

  setUp(() async {
    await clearBedtimeLock();
    await clearBedtimeLock(childIndex: 1);
  });

  test('bedtimeBlocksPlay closes play until 07:00 the next morning', () async {
    final finished = DateTime(2026, 12, 9, 21);

    expect(bedtimeBlocksPlay(now: finished), isFalse);

    await saveBedtimeLock(finished);
    expect(Storage.read(bedtimeLockKey), '2026-12-09');
    expect(bedtimeBlocksPlay(now: finished), isTrue);
    expect(bedtimeBlocksPlay(now: DateTime(2026, 12, 10, 6, 59)), isTrue);
    expect(bedtimeBlocksPlay(now: DateTime(2026, 12, 10, 7)), isFalse);
  });

  test('bedtime lock is per child', () async {
    final finished = DateTime(2026, 12, 9, 21);
    await saveBedtimeLock(finished, childIndex: 0);
    expect(bedtimeBlocksPlay(now: finished, childIndex: 0), isTrue);
    expect(bedtimeBlocksPlay(now: finished, childIndex: 1), isFalse);
    expect(
      Storage.read(storageKeyForChild(bedtimeLockKey, 1)),
      isNull,
    );
  });
}
