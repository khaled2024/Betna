import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/storage.dart';
import '../data/story.dart';

final storiesProvider = NotifierProvider<StoriesNotifier, List<BedtimeStory>>(
  StoriesNotifier.new,
);

class StoriesNotifier extends Notifier<List<BedtimeStory>> {
  @override
  List<BedtimeStory> build() {
    final raw = Storage.read(StorageKeys.stories) as List? ?? const [];
    return [
      for (final j in raw)
        BedtimeStory.fromJson(Map<String, dynamic>.from(j as Map)),
    ];
  }

  Future<void> _save() =>
      Storage.write(StorageKeys.stories, [for (final s in state) s.toJson()]);

  Future<void> add(BedtimeStory story) {
    state = [story, ...state].take(30).toList();
    return _save();
  }

  Future<void> remove(String id) {
    state = [
      for (final s in state)
        if (s.id != id) s,
    ];
    return _save();
  }
}
