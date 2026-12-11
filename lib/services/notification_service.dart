import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;



class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static const MethodChannel _alarmChannel = MethodChannel('mira/alarm');

  bool _initialized = false;

  // INITIALIZE NOTIFICATION SYSTEM
  Future<void> initialize() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();

    final timeZone = await FlutterTimezone.getLocalTimezone();

    tz.setLocalLocation(tz.getLocation(timeZone.identifier));

    const androidSettings = AndroidInitializationSettings(
      'ic_mira_notification',
    );

    const settings = InitializationSettings(android: androidSettings);

    final initialized = await _notifications.initialize(settings: settings);

    if (initialized != true) {
      throw StateError('Notification initialization failed.');
    }

    _initialized = true;
  }

  // REQUEST NOTIFICATION PERMISSION
  Future<bool> requestNotificationPermission() async {
    await initialize();

    final android = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    if (android == null) return false;

    return await android.requestNotificationsPermission() ?? false;
  }

  // REQUEST EXACT ALARM PERMISSION
  Future<bool> requestExactAlarmPermission() async {
    await initialize();

    final android = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    if (android == null) return false;

    return await android.requestExactAlarmsPermission() ?? false;
  }

  // SHOW INSTANT TEST NOTIFICATION
  Future<void> showTestNotification() async {
    await initialize();

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'mira_test_notifications',
        'MIRA Test Notifications',
        channelDescription: 'Notifications for testing MIRA.',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        color: Color(0xFF64009F),
        enableVibration: true,
      ),
    );

    await _notifications.show(
      id: 0,
      title: 'MIRA',
      body: 'Your notification system is working!',
      notificationDetails: details,
    );
  }

  // SCHEDULE TEST NOTIFICATION
  Future<DateTime> scheduleTestNotification() async {
    await initialize();

    final scheduledDate = tz.TZDateTime.now(tz.local)
        .add(const Duration(seconds: 30));

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'mira_scheduled_test',
        'MIRA Scheduled Notifications',
        channelDescription: 'Scheduled notification tests.',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        color: Color(0xFF64009F),
        enableVibration: true,
      ),
    );

    await _notifications.zonedSchedule(
      id: 1,
      title: 'MIRA Reminder',
      body: 'Your scheduled notification is working!',
      scheduledDate: scheduledDate,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );

    return scheduledDate;
  }

  // CHECK PENDING TEST NOTIFICATION
  Future<bool> isTestNotificationPending() async {
    await initialize();

    final pending = await _notifications.pendingNotificationRequests();

    return pending.any((notification) => notification.id == 1);
  }

  // GENERATE UNIQUE NOTIFICATION ID
  int _notificationId(int reminderId, int weekday) {
    if (reminderId <= 0 || reminderId > 268435455) {
      throw ArgumentError('Invalid reminder ID.');
    }

    if (weekday < 1 || weekday > 7) {
      throw ArgumentError('Invalid weekday.');
    }

    return reminderId * 8 + weekday;
  }

  // FORMAT OCCURRENCE DATE AS YYYY-MM-DD
  String _formatDate(DateTime date) {
    final localDate = date.toLocal();

    final year = localDate.year.toString().padLeft(4, '0');

    final month = localDate.month.toString().padLeft(2, '0');

    final day = localDate.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  // SCHEDULE WEEKLY REMINDER
  Future<void> scheduleWeeklyReminder({
    required int reminderId,
    required String name,
    required String reminderTime,
    required List<int> days,
    String? description,
    bool preserveDisplayed = false,
  }) async {
    await initialize();

    if (name.trim().isEmpty) {
      throw ArgumentError('Reminder name is required.');
    }

    if (!RegExp(r'^([01][0-9]|2[0-3]):[0-5][0-9]$').hasMatch(reminderTime)) {
      throw ArgumentError('Invalid reminder time.');
    }

    if (days.isEmpty || days.any((day) => day < 1 || day > 7)) {
      throw ArgumentError('Invalid reminder days.');
    }

    if (reminderId <= 0 || reminderId > 268435455) {
      throw ArgumentError('Invalid reminder ID.');
    }

    await _checkRequiredPermissions();

    final uniqueDays = days.toSet().toList()..sort();

    final parts = reminderTime.split(':');

    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);

    final descriptionText = description?.trim() ?? '';

    final body = descriptionText.isEmpty
        ? 'It is time for your reminder.'
        : descriptionText;

    final legacyPending = await _notifications.pendingNotificationRequests();

    final legacyIds = legacyPending
        .map((notification) => notification.id)
        .toSet();

    for (final day in uniqueDays) {
      final id = _notificationId(reminderId, day);

      // During synchronization, preserve displayed
      // native notifications unless a legacy
      // schedule must be migrated.
      if (!preserveDisplayed || legacyIds.contains(id)) {
        await _notifications.cancel(id: id);
      }

      // Schedule or update the native Android alarm
      // without dismissing its displayed notification.
      await _alarmChannel.invokeMethod<void>('scheduleReminder', {
        'id': id,
        'title': name.trim(),
        'body': body,
        'weekday': day,
        'hour': hour,
        'minute': minute,
      });
    }
  }

  // SYNCHRONIZE WITHOUT REMOVING VALID NOTIFICATIONS
  Future<void> synchronizeWeeklyReminder({
    required int reminderId,
    required String name,
    required String reminderTime,
    required List<int> days,
    String? description,
  }) async {
    await initialize();

    final expectedIds = days
        .map((day) => _notificationId(reminderId, day))
        .toSet();

    // Repair valid schedules without dismissing
    // notifications or stopping active playback.
    await scheduleWeeklyReminder(
      reminderId: reminderId,
      name: name,
      reminderTime: reminderTime,
      days: days,
      description: description,
      preserveDisplayed: true,
    );

    final pendingIds = await getPendingNotificationIds();

    // Remove schedules for days that no longer
    // belong to this reminder.
    final obsoleteIds = pendingIds.where(
      (id) =>
          id >= 9 &&
          id % 8 != 0 &&
          id ~/ 8 == reminderId &&
          !expectedIds.contains(id),
    );

    for (final id in obsoleteIds) {
      await _cancelScheduledNotification(id);
    }
  }

  // DISMISS NOTIFICATION FOR A SPECIFIC OCCURRENCE
  Future<void> dismissReminderOccurrence({
    required int reminderId,
    required DateTime date,
  }) async {
    await initialize();

    final localDate = date.toLocal();

    final id = _notificationId(reminderId, localDate.weekday);

    await _alarmChannel.invokeMethod<void>('dismissReminderOccurrence', {
      'id': id,
      'occurrenceDate': _formatDate(localDate),
    });
  }

  // CANCEL ONE SCHEDULED NOTIFICATION
  Future<void> _cancelScheduledNotification(int id) async {
    await _notifications.cancel(id: id);

    await _alarmChannel.invokeMethod<void>('cancelReminder', {'id': id});
  }

  // CANCEL ALL NOTIFICATIONS OF A REMINDER
  Future<void> cancelReminderNotifications(int reminderId) async {
    await initialize();

    for (var day = 1; day <= 7; day++) {
      final id = _notificationId(reminderId, day);

      await _cancelScheduledNotification(id);
    }
  }

  // GET PENDING NOTIFICATION IDS
  Future<Set<int>> getPendingNotificationIds() async {
    await initialize();

    final legacyPending = await _notifications.pendingNotificationRequests();

    final nativePending = await _alarmChannel.invokeListMethod<int>(
      'getPendingReminderIds',
    );

    return <int>{
      ...legacyPending.map((notification) => notification.id),
      ...?nativePending,
    };
  }

  // CHECK REQUIRED NOTIFICATION PERMISSIONS
  Future<void> _checkRequiredPermissions() async {
    final android = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    if (android == null) {
      throw StateError('Android notification service is unavailable.');
    }

    final notificationsEnabled =
        await android.areNotificationsEnabled() ?? false;

    if (!notificationsEnabled) {
      throw StateError('Notification permission is disabled.');
    }

    final exactAlarmsEnabled =
        await android.canScheduleExactNotifications() ?? false;

    if (!exactAlarmsEnabled) {
      throw StateError('Exact alarm permission is disabled.');
    }
  }

  // CANCEL ALL MIRA NOTIFICATIONS
  Future<void> cancelAllNotifications() async {
    await initialize();

    await _alarmChannel.invokeMethod<void>('cancelAllReminders');

    await _notifications.cancelAll();

    final pending = await getPendingNotificationIds();

    if (pending.isNotEmpty) {
      throw StateError('Some notifications could not be cancelled.');
    }
  }
}
