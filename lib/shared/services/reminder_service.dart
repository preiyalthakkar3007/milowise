import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// The evening "did you log today?" nudge.
///
/// It's a single local notification that repeats daily at the chosen time.
/// Whenever something gets logged, the next one is pushed to tomorrow, so
/// people who already logged today don't get nagged.
class ReminderService {
  static const _id = 1001;
  static const _enabledKey = 'reminder_enabled';
  static const _hourKey = 'reminder_hour';
  static const _minuteKey = 'reminder_minute';
  static const defaultTime = TimeOfDay(hour: 20, minute: 0);

  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static Future<void> init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    try {
      final local = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(local.identifier));
    } catch (_) {
      // Unknown zone name: fall back to UTC rather than not reminding at all
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_stat_milo'),
      ),
    );
    _ready = true;
  }

  static Future<bool> isEnabled() async =>
      (await SharedPreferences.getInstance()).getBool(_enabledKey) ?? false;

  static Future<TimeOfDay> time() async {
    final prefs = await SharedPreferences.getInstance();
    return TimeOfDay(
      hour: prefs.getInt(_hourKey) ?? defaultTime.hour,
      minute: prefs.getInt(_minuteKey) ?? defaultTime.minute,
    );
  }

  /// Turns reminders on, asking for notification permission on Android 13+.
  /// Returns false if the person said no.
  static Future<bool> enable({TimeOfDay? at}) async {
    await init();
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final granted = await android?.requestNotificationsPermission() ?? true;
    if (!granted) return false;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_enabledKey, true);
    if (at != null) {
      await prefs.setInt(_hourKey, at.hour);
      await prefs.setInt(_minuteKey, at.minute);
    }
    await _schedule(skipToday: false);
    return true;
  }

  static Future<void> disable() async {
    await init();
    await (await SharedPreferences.getInstance()).setBool(_enabledKey, false);
    await _plugin.cancel(id: _id);
  }

  static Future<void> setTime(TimeOfDay at) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_hourKey, at.hour);
    await prefs.setInt(_minuteKey, at.minute);
    if (await isEnabled()) await _schedule(skipToday: false);
  }

  /// Call when the home screen knows whether anything was logged today.
  static Future<void> sync({required bool loggedToday}) async {
    if (!await isEnabled()) return;
    await _schedule(skipToday: loggedToday);
  }

  static Future<void> _schedule({required bool skipToday}) async {
    await init();
    final at = await time();
    final now = tz.TZDateTime.now(tz.local);
    var next = tz.TZDateTime(tz.local, now.year, now.month, now.day, at.hour, at.minute);
    if (skipToday || !next.isAfter(now)) {
      next = next.add(const Duration(days: 1));
    }

    await _plugin.cancel(id: _id);
    await _plugin.zonedSchedule(
      id: _id,
      title: 'Milo is waiting 🐾',
      body: "Log today's spending to keep your streak going.",
      scheduledDate: next,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_reminder',
          'Daily reminder',
          channelDescription: 'A nudge in the evening if you haven\'t logged anything yet',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      ),
      // Inexact is fine for a nudge and doesn't need the exact alarm permission
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }
}
