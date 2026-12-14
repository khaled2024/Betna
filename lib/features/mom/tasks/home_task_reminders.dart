import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'home_task_models.dart';

/// Schedules gentle local reminders for Mom's home tasks using dedicated
/// notification IDs (50000..58999) so they never collide with HealthReminders.
abstract final class HomeTaskReminders {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static bool _asked = false;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'mom_tasks_v1',
      'مهام البيت',
      channelDescription: 'تذكيرات لطيفة لمهام البيت اليومية',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentSound: true,
      presentBanner: true,
    ),
  );

  static int _idFor(String taskId) => 50000 + (taskId.hashCode.abs() % 9000);

  static Future<bool> _ensureReady() async {
    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) return false;
    if (_ready) return true;
    try {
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
      return true;
    } catch (e) {
      debugPrint('HomeTaskReminders.init failed: $e');
      return false;
    }
  }

  static Future<void> _askPermissionOnce() async {
    if (_asked) return;
    _asked = true;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await android?.requestNotificationsPermission();
      await android?.requestExactAlarmsPermission();
      await _plugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, sound: true, badge: false);
    } catch (_) {}
  }

  /// Schedules a one-shot reminder at the next occurrence of [task.reminderHour]:[task.reminderMinute].
  static Future<void> schedule(HomeTask task) async {
    if (!task.hasReminder || task.done) {
      await cancel(task.id);
      return;
    }
    if (!await _ensureReady()) return;
    try {
      await _askPermissionOnce();
      final now = DateTime.now();
      var at = DateTime(
        now.year,
        now.month,
        now.day,
        task.reminderHour!,
        task.reminderMinute!,
      );
      if (!at.isAfter(now)) {
        at = at.add(const Duration(days: 1));
      }
      await _plugin.zonedSchedule(
        id: _idFor(task.id),
        scheduledDate: tz.TZDateTime.from(at, tz.local),
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        title: '${task.emoji} تذكير: ${task.title}',
        body: 'مهمة سريعة (${task.minutes} د) — يا بطلة البيت ✨',
      );
    } catch (e) {
      debugPrint('HomeTaskReminders.schedule failed: $e');
    }
  }

  static Future<void> cancel(String taskId) async {
    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) return;
    if (!_ready) return;
    try {
      await _plugin.cancel(id: _idFor(taskId));
    } catch (_) {}
  }
}
