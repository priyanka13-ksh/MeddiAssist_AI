import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../core/theme/app_colors.dart';
import '../core/utils/web_helper.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  static const String _timeZoneName = 'Asia/Kolkata';

  static const int _medicationIdBase = 1000;
  static const int _appointmentIdBase = 500000;

  final Map<String, Timer> _activeTimers = {};
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation(_timeZoneName));

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const settings = InitializationSettings(android: androidSettings, iOS: iosSettings);

    await _plugin.initialize(settings);
    _initialized = true;
  }

  Future<void> requestPermissions() async {
    if (kIsWeb) {
      await requestWebNotificationPermission();
    } else {
      await _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();

      await _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestExactAlarmsPermission();

      await _plugin
          .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    }
  }

  /// Triggers an immediate notification popup on Computer (Desktop OS notification)
  /// and Phone Notification Bar.
  Future<void> showInstantNotification({
    required String title,
    required String body,
  }) async {
    if (!_initialized) await init();

    if (kIsWeb) {
      showWebNotification(title, body);
    }

    const androidDetails = AndroidNotificationDetails(
      'medication_alarms',
      'Medication Alarms',
      channelDescription: 'High priority medication alarms and reminders',
      importance: Importance.max,
      priority: Priority.high,
      fullScreenIntent: true,
      showWhen: true,
    );
    const details = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true, presentBadge: true),
    );

    try {
      await _plugin.show(
        DateTime.now().millisecondsSinceEpoch ~/ 1000,
        title,
        body,
        details,
      );
    } catch (_) {}
  }

  /// Displays a floating pop-up notification at the top of the Computer / Phone screen.
  void showTopBannerNotification(
    BuildContext context, {
    required String title,
    required String message,
  }) {
    final overlay = Overlay.of(context);
    late OverlayEntry entry;

    entry = OverlayEntry(
      builder: (ctx) => Positioned(
        top: MediaQuery.of(ctx).padding.top + 12,
        left: 16,
        right: 16,
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.18),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
              border: Border.all(color: AppColors.primary.withOpacity(0.4), width: 1.5),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                    color: AppColors.primaryLight,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.notifications_active_rounded, color: AppColors.primary, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.lightTextPrimary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        message,
                        style: const TextStyle(fontSize: 12, color: AppColors.lightTextMuted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: () => entry.remove(),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    overlay.insert(entry);
    Future.delayed(const Duration(seconds: 6), () {
      if (entry.mounted) entry.remove();
    });
  }

  /// Flexible parser supporting "3:20", "3:20 AM", "3:20 PM", "15:20", "03:20:00"
  ({int hour, int minute})? _parseTimeLabel(String label) {
    final clean = label.trim().toUpperCase();
    if (clean.isEmpty) return null;

    // 1. Explicit AM / PM format
    final amPmMatch = RegExp(r'^(\d{1,2}):(\d{2})(?::\d{2})?\s*(AM|PM)$').firstMatch(clean);
    if (amPmMatch != null) {
      int hour = int.parse(amPmMatch.group(1)!);
      final minute = int.parse(amPmMatch.group(2)!);
      final isPm = amPmMatch.group(3) == 'PM';

      if (isPm && hour != 12) hour += 12;
      if (!isPm && hour == 12) hour = 0;
      return (hour: hour % 24, minute: minute % 60);
    }

    // 2. Plain time format (e.g. "3:20", "15:20", "03:20")
    final plainMatch = RegExp(r'^(\d{1,2}):(\d{2})(?::\d{2})?$').firstMatch(clean);
    if (plainMatch != null) {
      int hour = int.parse(plainMatch.group(1)!);
      final minute = int.parse(plainMatch.group(2)!);

      final now = DateTime.now();
      // If hour < 12 and afternoon/evening (>= 12), check if 12-hour offset is intended
      if (hour < 12 && now.hour >= 12) {
        final hour24 = hour + 12;
        if (hour24 > now.hour || (hour24 == now.hour && minute >= now.minute)) {
          hour = hour24;
        }
      }

      return (hour: hour % 24, minute: minute % 60);
    }

    return null;
  }

  tz.TZDateTime _nextInstanceOf(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  /// Schedules one daily, repeating notification per dose time in
  /// `medication.time` (comma-separated, e.g. "8:00 AM, 8:00 PM").
  /// Call `cancelForMedication` first if you're re-scheduling an edit.
  Future<void> scheduleMedicationReminders({
    required int medicationId,
    required String medicationName,
    required String dose,
    required String timeLabelsCsv,
    DateTime? endDate,
  }) async {
    if (endDate != null && DateTime.now().isAfter(endDate)) {
      return;
    }
    if (!_initialized) await init();

    final slots = timeLabelsCsv.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();

    const androidDetails = AndroidNotificationDetails(
      'medication_reminders',
      'Medication Reminders',
      channelDescription: 'Reminders to take your scheduled medication.',
      importance: Importance.high,
      priority: Priority.high,
    );
    const details = NotificationDetails(android: androidDetails, iOS: DarwinNotificationDetails());

    for (var i = 0; i < slots.length; i++) {
      final parsed = _parseTimeLabel(slots[i]);
      if (parsed == null) continue; // skip anything we can't parse rather than fail the whole batch

      final id = _medicationIdBase + (medicationId * 10) + i;
      final scheduled = _nextInstanceOf(parsed.hour, parsed.minute);

      await _plugin.zonedSchedule(
        id,
        'Medication reminder',
        dose.isEmpty ? medicationName : '$medicationName • $dose',
        scheduled,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time, // repeats daily at this time
      );
    }
  }

  /// Sets active timers to fire top popup + computer OS & phone bar notifications
  /// PRECISELY at the scheduled time!
  void scheduleRealtimeAlarmTimer({
    required BuildContext? context,
    required int medicationId,
    required String medicationName,
    required String dose,
    required String timeLabelsCsv,
    DateTime? endDate,
  }) {
    if (endDate != null && DateTime.now().isAfter(endDate)) {
      return;
    }
    final slots = timeLabelsCsv.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();

    for (var i = 0; i < slots.length; i++) {
      final parsed = _parseTimeLabel(slots[i]);
      if (parsed == null) continue;

      final key = '$medicationId-$i';
      _activeTimers[key]?.cancel();

      final now = tz.TZDateTime.now(tz.local);
      var targetTime = tz.TZDateTime(tz.local, now.year, now.month, now.day, parsed.hour, parsed.minute);

      if (targetTime.isBefore(now)) {
        // If set right on the boundary (within 45 seconds), fire now!
        if (now.difference(targetTime).inSeconds <= 45) {
          _triggerAlarm(context, medicationName, dose, slots[i]);
          continue;
        } else {
          targetTime = targetTime.add(const Duration(days: 1));
        }
      }

      // Check if targetTime exceeds endDate
      if (endDate != null && targetTime.isAfter(endDate)) {
        continue;
      }

      final delay = targetTime.difference(now);

      _activeTimers[key] = Timer(delay, () {
        _triggerAlarm(context, medicationName, dose, slots[i]);
      });
    }
  }

  void _triggerAlarm(BuildContext? context, String medicationName, String dose, String slotLabel) {
    final title = 'Medication Alarm: $medicationName 💊';
    final body = 'Time to take ${dose.isEmpty ? medicationName : "$medicationName ($dose)"} • Scheduled at $slotLabel';

    showInstantNotification(title: title, body: body);

    if (context != null && context.mounted) {
      showTopBannerNotification(context, title: title, message: body);
    }
  }

  /// Cancels all reminders for one medication (up to 10 dose slots/day,
  /// which comfortably covers anything this app's UI lets someone enter).
  Future<void> cancelForMedication(int medicationId) async {
    for (var i = 0; i < 10; i++) {
      final key = '$medicationId-$i';
      _activeTimers[key]?.cancel();
      _activeTimers.remove(key);
      await _plugin.cancel(_medicationIdBase + (medicationId * 10) + i);
    }
  }

  /// Schedules a one-time reminder 30 minutes before an appointment.
  /// Silently does nothing if that reminder time has already passed
  /// (e.g. booking something starting in the next half hour).
  Future<void> scheduleAppointmentReminder({
    required int appointmentId,
    required String doctorName,
    required DateTime scheduledAt,
    BuildContext? context,
  }) async {
    if (!_initialized) await init();

    final reminderTime = tz.TZDateTime.from(scheduledAt, tz.local).subtract(const Duration(minutes: 30));
    final now = tz.TZDateTime.now(tz.local);
    if (reminderTime.isBefore(now)) return;

    const androidDetails = AndroidNotificationDetails(
      'appointment_reminders',
      'Appointment Reminders',
      channelDescription: 'Reminders shortly before a booked appointment.',
      importance: Importance.high,
      priority: Priority.high,
    );
    const details = NotificationDetails(android: androidDetails, iOS: DarwinNotificationDetails());

    await _plugin.zonedSchedule(
      _appointmentIdBase + appointmentId,
      'Upcoming appointment',
      'Your appointment with $doctorName is in 30 minutes.',
      reminderTime,
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
    );

    // Schedule real-time pop-up banner timer
    final key = 'appt-$appointmentId';
    _activeTimers[key]?.cancel();
    final delay = reminderTime.difference(now);
    _activeTimers[key] = Timer(delay, () {
      const title = 'Appointment Reminder 🩺';
      final body = 'Your appointment with $doctorName is in 30 minutes!';
      showInstantNotification(title: title, body: body);
      if (context != null && context.mounted) {
        showTopBannerNotification(context, title: title, message: body);
      }
    });
  }

  Future<void> cancelAppointmentReminder(int appointmentId) async {
    final key = 'appt-$appointmentId';
    _activeTimers[key]?.cancel();
    _activeTimers.remove(key);
    await _plugin.cancel(_appointmentIdBase + appointmentId);
  }
}
