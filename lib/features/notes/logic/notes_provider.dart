import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/storage.dart';
import '../data/note.dart';

export '../data/note.dart';

final notesProvider = NotifierProvider<NotesNotifier, List<HomeNote>>(NotesNotifier.new);

class NotesNotifier extends Notifier<List<HomeNote>> {
  @override
  List<HomeNote> build() {
    final raw = Storage.read(StorageKeys.notes) as List?;
    return [for (final n in raw ?? const []) HomeNote.fromJson(Map<String, dynamic>.from(n as Map))];
  }

  Future<void> _save() => Storage.write(StorageKeys.notes, state.map((n) => n.toJson()).toList());

  Future<void> add(String text) {
    state = [
      HomeNote(id: DateTime.now().microsecondsSinceEpoch.toString(), text: text, createdAt: DateTime.now()),
      ...state,
    ];
    return _save();
  }

  Future<void> toggle(String id) {
    state = [
      for (final n in state) n.id == id ? HomeNote(id: n.id, text: n.text, createdAt: n.createdAt, done: !n.done) : n,
    ];
    return _save();
  }

  Future<void> remove(String id) {
    state = state.where((n) => n.id != id).toList();
    return _save();
  }

  Future<void> clearDone() {
    state = state.where((n) => !n.done).toList();
    return _save();
  }
}
