import 'package:flutter/widgets.dart';

import '../database/database_helper.dart';
import '../services/auth_service.dart';
import '../services/reminder_service.dart';

int passedTests = 0;

void check(bool condition, String message) {
  if (!condition) {
    throw StateError('FAILED: $message');
  }

  passedTests++;
  debugPrint('PASS $passedTests: $message');
}

Future<void> expectArgumentError(
  Future<void> Function() action,
  String message,
) async {
  try {
    await action();
  } on ArgumentError {
    check(true, message);
    return;
  }

  throw StateError('FAILED: $message');
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  String result;

  try {
    await runReminderTests();
    result = 'ALL REMINDER TESTS PASSED ($passedTests)';
  } catch (error, stackTrace) {
    result = 'TEST FAILED: $error';
    debugPrintStack(stackTrace: stackTrace);
  }

  debugPrint(result);

  runApp(
    Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: const Color(0xFFFFFFFF),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              result,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF5931CF), fontSize: 22),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> runReminderTests() async {
  final service = ReminderService.instance;
  final user = await AuthService.instance.getCurrentUser();

  int? testReminderId;

  try {
    // TEST 1: Active user
    check(user?.id != null, 'Active user found');

    // TEST 2: Categories
    final categories = await service.getCategories();

    check(categories.length == 3, 'Three categories found');

    // TEST 3: Create reminder
    final id = await service.createReminder(
      categoryId: 1,
      name: 'TEST - Take Medicine',
      reminderTime: '09:30',
      days: [1, 3, 5],
      description: 'Test reminder description',
    );

    testReminderId = id;

    check(id > 0, 'Reminder created');

    // TEST 4: Read by ID
    final reminder = await service.getReminderById(id);

    check(
      reminder != null &&
          reminder.name == 'TEST - Take Medicine' &&
          reminder.reminderTime == '09:30' &&
          reminder.userId == user?.id &&
          reminder.categoryId == 1 &&
          reminder.description == 'Test reminder description',
      'Reminder data saved correctly',
    );

    // TEST 5: Repeat days
    final days = await service.getReminderDays(id);

    check(days.join(',') == '1,3,5', 'Repeat days saved correctly');

    // TEST 6: Get all reminders
    final allReminders = await service.getReminders();

    check(allReminders.any((r) => r.id == id), 'Reminder found in list');

    // TEST 7: Category filtering
    final categoryOne = await service.getReminders(categoryId: 1);

    final categoryTwo = await service.getReminders(categoryId: 2);

    check(
      categoryOne.any((r) => r.id == id) && !categoryTwo.any((r) => r.id == id),
      'Category filtering works',
    );

    // TEST 8: Day filtering
    final monday = await service.getRemindersForDate(DateTime(2026, 12, 7));

    final tuesday = await service.getRemindersForDate(DateTime(2026, 12, 8));

    check(
      monday.any((r) => r.id == id) && !tuesday.any((r) => r.id == id),
      'Repeat day filtering works',
    );

    // TEST 9: Empty name validation
    await expectArgumentError(() async {
      await service.createReminder(
        categoryId: 1,
        name: ' ',
        reminderTime: '09:30',
        days: [1],
      );
    }, 'Empty reminder name rejected');

    // TEST 10: Invalid time validation
    await expectArgumentError(() async {
      await service.createReminder(
        categoryId: 1,
        name: 'Invalid time',
        reminderTime: '25:90',
        days: [1],
      );
    }, 'Invalid time rejected');

    // TEST 11: Invalid category validation
    await expectArgumentError(() async {
      await service.createReminder(
        categoryId: 999,
        name: 'Invalid category',
        reminderTime: '09:30',
        days: [1],
      );
    }, 'Invalid category rejected');

    // TEST 12: Empty repeat days
    await expectArgumentError(() async {
      await service.createReminder(
        categoryId: 1,
        name: 'Empty days',
        reminderTime: '09:30',
        days: [],
      );
    }, 'Empty repeat days rejected');

    // TEST 13: Invalid repeat days
    await expectArgumentError(() async {
      await service.createReminder(
        categoryId: 1,
        name: 'Invalid days',
        reminderTime: '09:30',
        days: [0, 8],
      );
    }, 'Invalid repeat days rejected');

    // TEST 14: Update reminder
    await service.updateReminder(
      reminderId: id,
      categoryId: 2,
      name: 'TEST - Drink Water',
      reminderTime: '14:00',
      days: [2, 4, 6],
      description: 'Updated description',
    );

    final updated = await service.getReminderById(id);

    check(
      updated != null &&
          updated.name == 'TEST - Drink Water' &&
          updated.categoryId == 2 &&
          updated.reminderTime == '14:00' &&
          updated.description == 'Updated description' &&
          updated.updatedAt != null,
      'Reminder updated correctly',
    );

    // TEST 15: Update repeat days
    final updatedDays = await service.getReminderDays(id);

    check(updatedDays.join(',') == '2,4,6', 'Repeat days updated correctly');

    // TEST 16: Delete reminder
    await service.deleteReminder(id);

    final deleted = await service.getReminderById(id);

    check(deleted == null, 'Reminder deleted');

    // TEST 17: Cascade deletion
    final db = await DatabaseHelper.instance.database;

    final remainingDays = await db.query(
      'ReminderDays',
      where: 'ReminderId = ?',
      whereArgs: [id],
    );

    check(remainingDays.isEmpty, 'Related repeat days deleted automatically');

    testReminderId = null;
  } finally {
    // Clean up the test reminder if a test fails.
    final id = testReminderId;

    if (id != null) {
      final reminder = await service.getReminderById(id);

      if (reminder != null) {
        await service.deleteReminder(id);
      }
    }
  }
}
