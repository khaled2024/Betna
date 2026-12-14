import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../../core/utils/dates.dart';
import '../../../core/storage/storage.dart';
import '../data/health_models.dart';

/// Local reminders for medicine doses, doctor visits and the next vaccine.
/// Everything is rescheduled from scratch whenever the health data changes.
abstract final class HealthReminders {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static bool _asked = false;

  /// iOS keeps at most 64 pending notifications per app.
  static const _maxPending = 60;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      // معرّف جديد عشان يُعاد إنشاء القناة بأولوية max على الأجهزة المنصبة خلاص
      'health_v2',
      'الصحة',
      channelDescription: 'مواعيد الدوا والكشف والتطعيم',
      importance: Importance.max,
      priority: Priority.high,
      fullScreenIntent: true,
    ),
    iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true, presentBanner: true),
  );

  static Future<void> init() async {
    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) return;
    try {
      tzdata.initializeTimeZones();
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Africa/Cairo'));
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestSoundPermission: false,
          requestBadgePermission: false,
        ),
      ),
    );
    _ready = true;
    final raw = Storage.read(StorageKeys.health) as Map?;
    if (raw != null) await sync(HealthData.fromJson(Map<String, dynamic>.from(raw)));
  }

  static Future<void> _askOnce() async {
    if (_asked) return;
    _asked = true;
    final androidImplementation = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await androidImplementation?.requestNotificationsPermission();
    // أندرويد 12+ : صلاحية التنبيهات الدقيقة (exactAllowWhileIdle)
    await androidImplementation?.requestExactAlarmsPermission();
    await _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()?.requestPermissions(
      alert: true,
      sound: true,
      badge: false,
    );
  }

  static Future<void> _queue = Future.value();

  /// Runs one at a time so quick edits never interleave cancel and schedule.
  static Future<void> sync(HealthData data) => _queue = _queue.then((_) => _sync(data));

  static Future<void> _sync(HealthData data) async {
    if (!_ready) return;
    try {
      final plan = _plan(data, DateTime.now());
      for (var i = 0; i < _maxPending; i++) {
        await _plugin.cancel(id: i);
      }
      if (plan.isEmpty) return;
      await _askOnce();
      var id = 0;
      for (final r in plan.take(_maxPending)) {
        await _plugin.zonedSchedule(
          id: id++,
          scheduledDate: tz.TZDateTime.from(r.at, tz.local),
          notificationDetails: _details,
          // جدولة دقيقة + تشغيل حتى في Doze Mode (لا تأخير لساعات)
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          title: r.title,
          body: r.body,
          matchDateTimeComponents: r.daily ? DateTimeComponents.time : null,
        );
      }
    } catch (e) {
      debugPrint('HealthReminders.sync failed: $e');
    }
  }

  /// Soonest first, so the cap drops the far-away ones.
  static List<_Reminder> _plan(HealthData data, DateTime now) {
    final list = <_Reminder>[];
    final today = dateOnly(now);

    for (final m in data.medicines) {
      final title = '💊 ميعاد ${m.name}';
      final body = m.dose.isEmpty ? 'متنسيش الجرعة' : 'الجرعة: ${m.dose}';
      for (final time in m.times) {
        final parts = time.split(':').map(int.parse).toList();
        DateTime at(DateTime day) => DateTime(day.year, day.month, day.day, parts[0], parts[1]);
        if (m.days == 0) {
          // Ongoing: one daily repeating reminder from the next occurrence.
          var first = at(today.isBefore(dateOnly(m.start)) ? dateOnly(m.start) : today);
          if (!first.isAfter(now)) first = first.add(const Duration(days: 1));
          list.add(_Reminder(first, title, body, daily: true));
        } else {
          for (var d = 0; d < 14; d++) {
            final day = addDays(today, d);
            if (!m.activeOn(day)) continue;
            final when = at(day);
            if (when.isAfter(now)) list.add(_Reminder(when, title, body));
          }
        }
      }
    }

    for (final a in data.appointments) {
      final dayBefore = DateTime(a.at.year, a.at.month, a.at.day - 1, 20);
      final soon = a.at.subtract(const Duration(hours: 2));
      final time = '${a.at.hour.toString().padLeft(2, '0')}:${a.at.minute.toString().padLeft(2, '0')}';
      if (dayBefore.isAfter(now)) list.add(_Reminder(dayBefore, '🩺 بكرة: ${a.title}', 'الساعة $time'));
      if (soon.isAfter(now)) list.add(_Reminder(soon, '🩺 كمان ساعتين: ${a.title}', a.note.isEmpty ? time : a.note));
    }

    final birth = data.birthDate;
    final vaccine = data.nextVaccine;
    if (birth != null && vaccine != null) {
      final due = vaccine.dueFrom(birth);
      final before = DateTime(due.year, due.month, due.day - 3, 10);
      final onDay = DateTime(due.year, due.month, due.day, 10);
      if (before.isAfter(now)) list.add(_Reminder(before, '💉 تطعيم بعد ٣ أيام', vaccine.name));
      if (onDay.isAfter(now)) list.add(_Reminder(onDay, '💉 ميعاد التطعيم النهارده', vaccine.name));
    }

    return list..sort((a, b) => a.at.compareTo(b.at));
  }
}

class _Reminder {
  const _Reminder(this.at, this.title, this.body, {this.daily = false});

  final DateTime at;
  final String title;
  final String body;
  final bool daily;
}
