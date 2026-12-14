import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/storage.dart';
import 'home_task_models.dart';
import 'home_task_reminders.dart';

final homeTasksProvider =
    NotifierProvider<HomeTasksNotifier, List<HomeTask>>(HomeTasksNotifier.new);

class HomeTasksNotifier extends Notifier<List<HomeTask>> {
  static final _rng = math.Random();

  @override
  List<HomeTask> build() {
    if (!Storage.isReady) return _defaultStarterTasks();
    final raw = Storage.read(StorageKeys.momTasks);
    if (raw is List) {
      final parsed = [
        for (final item in raw)
          if (item is Map)
            HomeTask.fromJson(Map<String, dynamic>.from(item)),
      ].where((t) => t.title.isNotEmpty).toList();
      if (parsed.isNotEmpty) return parsed;
    }
    return _defaultStarterTasks();
  }

  static List<HomeTask> _defaultStarterTasks() {
    final now = DateTime.now().millisecondsSinceEpoch;
    return [
      HomeTask(
        id: 'starter_1',
        title: 'ترتيب الصالة وتهوية الشباك',
        emoji: '🪟',
        category: HomeTaskCategory.cleaning,
        slot: HomeTaskSlot.morning,
        minutes: 10,
        kidHelper: true,
        createdAt: now,
      ),
      HomeTask(
        id: 'starter_2',
        title: 'تجهيز فكرة الغدا وتظبيط الرخامة',
        emoji: '🍳',
        category: HomeTaskCategory.kitchen,
        slot: HomeTaskSlot.afternoon,
        minutes: 15,
        createdAt: now + 1,
      ),
      HomeTask(
        id: 'starter_3',
        title: 'كوباية شاي أو قهوة هادية ليكي لوحدك',
        emoji: '☕',
        category: HomeTaskCategory.selfCare,
        slot: HomeTaskSlot.evening,
        minutes: 10,
        createdAt: now + 2,
      ),
    ];
  }

  void _save(List<HomeTask> next) {
    state = next;
    if (Storage.isReady) {
      Storage.write(
        StorageKeys.momTasks,
        next.map((t) => t.toJson()).toList(),
      );
    }
  }

  static String newId() =>
      't_${DateTime.now().microsecondsSinceEpoch}_${_rng.nextInt(9999)}';

  void add({
    required String title,
    required HomeTaskCategory category,
    String? emoji,
    HomeTaskSlot slot = HomeTaskSlot.anytime,
    int minutes = 15,
    bool kidHelper = false,
    bool aiSuggested = false,
    int? reminderHour,
    int? reminderMinute,
  }) {
    final clean = title.trim();
    if (clean.isEmpty) return;
    final task = HomeTask(
      id: newId(),
      title: clean,
      emoji: (emoji == null || emoji.trim().isEmpty) ? category.emoji : emoji,
      category: category,
      slot: slot,
      minutes: minutes.clamp(5, 120),
      kidHelper: kidHelper,
      aiSuggested: aiSuggested,
      reminderHour: reminderHour,
      reminderMinute: reminderMinute,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    _save([task, ...state]);
    if (task.hasReminder) {
      unawaited(HomeTaskReminders.schedule(task));
    }
  }

  void setReminder(String id, {int? hour, int? minute}) {
    HomeTask? updated;
    final clear = hour == null || minute == null;
    final next = [
      for (final t in state)
        if (t.id == id)
          (updated = t.copyWith(
            reminderHour: hour,
            reminderMinute: minute,
            clearReminder: clear,
          ))
        else
          t,
    ];
    _save(next);
    if (updated != null) {
      if (clear || updated.done) {
        unawaited(HomeTaskReminders.cancel(id));
      } else {
        unawaited(HomeTaskReminders.schedule(updated));
      }
    }
  }

  void addBatch(List<HomeTask> tasks) {
    if (tasks.isEmpty) return;
    final existingTitles = state.map((t) => t.title.trim()).toSet();
    final fresh = [
      for (final t in tasks)
        if (!existingTitles.contains(t.title.trim()))
          HomeTask(
            id: newId(),
            title: t.title.trim(),
            emoji: t.emoji,
            category: t.category,
            slot: t.slot,
            minutes: t.minutes,
            kidHelper: t.kidHelper,
            aiSuggested: true,
            createdAt: DateTime.now().millisecondsSinceEpoch,
          ),
    ];
    if (fresh.isEmpty) return;
    _save([...fresh, ...state]);
  }

  HomeTask? toggle(String id) {
    HomeTask? updated;
    final next = [
      for (final t in state)
        if (t.id == id)
          (updated = t.copyWith(done: !t.done))
        else
          t,
    ];
    _save(next);
    if (updated != null) {
      if (updated.done) {
        unawaited(HomeTaskReminders.cancel(id));
      } else if (updated.hasReminder) {
        unawaited(HomeTaskReminders.schedule(updated));
      }
    }
    return updated;
  }

  void remove(String id) {
    _save(state.where((t) => t.id != id).toList());
    unawaited(HomeTaskReminders.cancel(id));
  }

  void clearCompleted() {
    for (final t in state.where((e) => e.done)) {
      unawaited(HomeTaskReminders.cancel(t.id));
    }
    _save(state.where((t) => !t.done).toList());
  }
}
