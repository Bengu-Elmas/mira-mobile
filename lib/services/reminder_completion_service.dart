import 'package:flutter/foundation.dart'
    show debugPrint, kIsWeb, defaultTargetPlatform, TargetPlatform;

import '../repositories/reminder_completion_repository.dart';

import 'auth_service.dart';
import 'reminder_service.dart';
import 'notification_service.dart';

class ReminderCompletionService {
  ReminderCompletionService._();

  static final ReminderCompletionService instance =
      ReminderCompletionService._();

  final ReminderCompletionRepository _repository =
      ReminderCompletionRepository();

  final NotificationService _notificationService = NotificationService.instance;

  // CHECK CURRENT USER
  Future<int> _requireUserId() async {
    final user = await AuthService.instance.getCurrentUser();

    if (user == null || user.id == null) {
      throw StateError('No authenticated user.');
    }

    return user.id!;
  }

  // CONVERT DATE TO YYYY-MM-DD
  String _formatDate(DateTime date) {
    final localDate = date.toLocal();

    final year = localDate.year.toString().padLeft(4, '0');

    final month = localDate.month.toString().padLeft(2, '0');

    final day = localDate.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  // GET COMPLETED REMINDERS FOR A SPECIFIC DATE
  Future<Set<int>> getCompletedReminderIds(DateTime date) async {
    final userId = await _requireUserId();

    return _repository.getCompletedReminderIds(userId, _formatDate(date));
  }

  // GET TODAY'S COMPLETED REMINDERS
  Future<Set<int>> getTodayCompletedReminderIds() async {
    return getCompletedReminderIds(DateTime.now());
  }

  // MARK OR UNMARK A REMINDER
  Future<void> setCompleted({
    required int reminderId,
    required DateTime date,
    required bool completed,
  }) async {
    final userId = await _requireUserId();

    final localDate = date.toLocal();

    final reminder = await ReminderService.instance.getReminderById(reminderId);

    if (reminder == null || reminder.userId != userId) {
      throw StateError('Reminder not found.');
    }

    if (completed) {
      final days = await ReminderService.instance.getReminderDays(reminderId);

      if (!days.contains(localDate.weekday)) {
        throw StateError('Reminder is not scheduled for this day.');
      }
    }

    // Save completion status to the database.
    await _repository.setCompleted(
      userId: userId,
      reminderId: reminderId,
      completionDate: _formatDate(localDate),
      completed: completed,
    );

    // Dismiss the notification when marked completed.
    if (completed) {
      await _dismissCompletedNotification(
        reminderId: reminderId,
        date: localDate,
      );
    }
  }

  // DISMISS COMPLETED REMINDER NOTIFICATION
  Future<void> _dismissCompletedNotification({
    required int reminderId,
    required DateTime date,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return;
    }

    try {
      await _notificationService.dismissReminderOccurrence(
        reminderId: reminderId,
        date: date,
      );
    } catch (error) {
      debugPrint(
        'Unable to dismiss completed reminder '
        '$reminderId: $error',
      );
    }
  }

  // CHECK COMPLETION STATUS
  Future<bool> isCompleted({
    required int reminderId,
    required DateTime date,
  }) async {
    final completedIds = await getCompletedReminderIds(date);

    return completedIds.contains(reminderId);
  }
}
