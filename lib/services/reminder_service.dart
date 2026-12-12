import 'package:flutter/foundation.dart'
    show debugPrint, kIsWeb, defaultTargetPlatform, TargetPlatform;

import '../models/category.dart';
import '../models/reminder.dart';
import '../repositories/category_repository.dart';
import '../repositories/reminder_repository.dart';
import 'auth_service.dart';
import 'notification_service.dart';

class ReminderService {
  ReminderService._();

  static final ReminderService instance = ReminderService._();

  final ReminderRepository _reminderRepository = ReminderRepository();

  final CategoryRepository _categoryRepository = CategoryRepository();

  final AuthService _authService = AuthService.instance;

  final NotificationService _notificationService = NotificationService.instance;

  final Map<int, String> _notificationErrors = {};

  Future<int> _requireUserId() async {
    final user = await _authService.getCurrentUser();

    if (user == null || user.id == null) {
      throw StateError('You must be logged in.');
    }

    return user.id!;
  }

  Future<List<Category>> getCategories() async {
    await _requireUserId();

    return _categoryRepository.getAllCategories();
  }

  Future<int> createReminder({
    required int categoryId,
    required String name,
    required String reminderTime,
    required List<int> days,
    String? description,
  }) async {
    final userId = await _requireUserId();

    await _validateReminder(
      categoryId: categoryId,
      name: name,
      reminderTime: reminderTime,
      days: days,
    );

    final reminder = Reminder(
      userId: userId,
      categoryId: categoryId,
      name: name.trim(),
      reminderTime: reminderTime,
      description: _normalizeDescription(description),
    );

    final reminderId = await _reminderRepository.createReminder(reminder, days);

    await _runNotificationOperation(
      reminderId,
      () => _replaceReminderNotifications(
        reminderId: reminderId,
        reminder: reminder,
        days: days,
      ),
    );

    return reminderId;
  }

  Future<List<Reminder>> getReminders({int? categoryId}) async {
    final userId = await _requireUserId();

    return _reminderRepository.getReminders(userId, categoryId: categoryId);
  }

  Future<Reminder?> getReminderById(int reminderId) async {
    final userId = await _requireUserId();

    return _reminderRepository.getReminderById(reminderId, userId);
  }

  Future<List<int>> getReminderDays(int reminderId) async {
    final userId = await _requireUserId();

    return _reminderRepository.getReminderDays(reminderId, userId);
  }

  Future<List<Reminder>> getRemindersForDate(DateTime date) async {
    final userId = await _requireUserId();

    return _reminderRepository.getRemindersForDay(userId, date.weekday);
  }

  Future<List<Reminder>> getTodayReminders() async {
    return getRemindersForDate(DateTime.now());
  }

  Future<void> updateReminder({
    required int reminderId,
    required int categoryId,
    required String name,
    required String reminderTime,
    required List<int> days,
    String? description,
  }) async {
    final userId = await _requireUserId();

    await _validateReminder(
      categoryId: categoryId,
      name: name,
      reminderTime: reminderTime,
      days: days,
    );

    final reminder = Reminder(
      id: reminderId,
      userId: userId,
      categoryId: categoryId,
      name: name.trim(),
      reminderTime: reminderTime,
      description: _normalizeDescription(description),
    );

    final updatedRows = await _reminderRepository.updateReminder(
      reminder,
      days,
    );

    if (updatedRows == 0) {
      throw StateError('Reminder not found.');
    }

    await _runNotificationOperation(
      reminderId,
      () => _replaceReminderNotifications(
        reminderId: reminderId,
        reminder: reminder,
        days: days,
      ),
    );
  }

  Future<void> deleteReminder(int reminderId) async {
    final userId = await _requireUserId();

    final deletedRows = await _reminderRepository.deleteReminder(
      reminderId,
      userId,
    );

    if (deletedRows == 0) {
      throw StateError('Reminder not found.');
    }

    await _runNotificationOperation(
      reminderId,
      () => _notificationService.cancelReminderNotifications(reminderId),
    );
  }

  Future<void> _replaceReminderNotifications({
    required int reminderId,
    required Reminder reminder,
    required List<int> days,
  }) async {
    await _notificationService.cancelReminderNotifications(reminderId);

    try {
      await _notificationService.scheduleWeeklyReminder(
        reminderId: reminderId,
        name: reminder.name,
        reminderTime: reminder.reminderTime,
        days: days,
        description: reminder.description,
      );
    } catch (_) {
      try {
        await _notificationService.cancelReminderNotifications(reminderId);
      } catch (cleanupError) {
        debugPrint('Notification cleanup failed: $cleanupError');
      }

      rethrow;
    }
  }

  Future<void> _runNotificationOperation(
    int reminderId,
    Future<void> Function() operation,
  ) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return;
    }

    try {
      await operation();

      _notificationErrors.remove(reminderId);
    } catch (error) {
      _notificationErrors[reminderId] = error.toString();

      debugPrint(
        'Notification error for reminder '
        '$reminderId: $error',
      );
    }
  }

  String? getNotificationError(int reminderId) {
    return _notificationErrors[reminderId];
  }

  Map<int, String> getNotificationErrors() {
    return Map<int, String>.unmodifiable(_notificationErrors);
  }

  Future<void> _validateReminder({
    required int categoryId,
    required String name,
    required String reminderTime,
    required List<int> days,
  }) async {
    if (name.trim().isEmpty) {
      throw ArgumentError('Reminder name is required.');
    }

    final timePattern = RegExp(r'^([01][0-9]|2[0-3]):[0-5][0-9]$');

    if (!timePattern.hasMatch(reminderTime)) {
      throw ArgumentError('Invalid time. Use HH:mm format.');
    }

    if (days.isEmpty) {
      throw ArgumentError('Select at least one repeat day.');
    }

    if (days.any((day) => day < 1 || day > 7)) {
      throw ArgumentError('Invalid repeat day.');
    }

    final category = await _categoryRepository.getCategoryById(categoryId);

    if (category == null) {
      throw ArgumentError('Invalid category.');
    }
  }

  String? _normalizeDescription(String? description) {
    final value = description?.trim();

    if (value == null || value.isEmpty) {
      return null;
    }

    return value;
  }

  Future<bool> synchronizeNotifications() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return true;
    }

    final userId = await _requireUserId();

    final reminders = await _reminderRepository.getReminders(userId);

    final reminderIds = reminders.map((reminder) => reminder.id!).toSet();

    final pendingIds = await _notificationService.getPendingNotificationIds();

    bool success = true;

    final orphanReminderIds = pendingIds
        .where((id) => id >= 9 && id % 8 != 0)
        .map((id) => id ~/ 8)
        .where((id) => !reminderIds.contains(id))
        .toSet();

    for (final reminderId in orphanReminderIds) {
      await _runNotificationOperation(
        reminderId,
        () => _notificationService.cancelReminderNotifications(reminderId),
      );

      if (getNotificationError(reminderId) != null) {
        success = false;
      }
    }

    for (final reminder in reminders) {
      final reminderId = reminder.id!;

      final days = await _reminderRepository.getReminderDays(
        reminderId,
        userId,
      );

      await _runNotificationOperation(
        reminderId,
        () => _notificationService.synchronizeWeeklyReminder(
          reminderId: reminderId,
          name: reminder.name,
          reminderTime: reminder.reminderTime,
          days: days,
          description: reminder.description,
        ),
      );

      if (getNotificationError(reminderId) != null) {
        success = false;
      }
    }

    return success;
  }
}
