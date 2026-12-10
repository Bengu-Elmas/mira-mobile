import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../services/auth_service.dart';
import '../services/reminder_service.dart';
import '../services/reminder_completion_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final tests = runCompletionTests();

  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        appBar: AppBar(title: const Text('Reminder Completion Test')),
        body: FutureBuilder<List<String>>(
          future: tests,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Text(
                  'TEST FAILED\n\n${snapshot.error}',
                  style: const TextStyle(color: Colors.red),
                ),
              );
            }

            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final results = snapshot.data!;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ALL COMPLETION TESTS PASSED (${results.length})',
                    style: const TextStyle(
                      color: Colors.green,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),
                  for (final result in results)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(result),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    ),
  );
}

Future<List<String>> runCompletionTests() async {
  final results = <String>[];

  final reminderService = ReminderService.instance;
  final completionService = ReminderCompletionService.instance;

  int? temporaryId;

  void check(bool condition, String message) {
    if (!condition) {
      throw StateError('FAILED: $message');
    }

    results.add('PASS: $message');
    debugPrint('PASS: $message');
  }

  final user = await AuthService.instance.getCurrentUser();

  if (user == null) {
    throw StateError('Please log in before running tests.');
  }

  final now = DateTime.now();

  final today = DateTime(now.year, now.month, now.day);

  final yesterday = DateTime(now.year, now.month, now.day - 1);

  final unscheduledDate = DateTime(now.year, now.month, now.day - 2);

  try {
    final id = await reminderService.createReminder(
      categoryId: 2,
      name: 'Temporary Completion Test',
      reminderTime: '09:30',
      days: [today.weekday, yesterday.weekday],
      description: 'Temporary test reminder.',
    );

    temporaryId = id;

    // TEST 1: Initial completion status
    check(
      !await completionService.isCompleted(reminderId: id, date: today),
      'New reminder is not completed.',
    );

    // TEST 2: Mark as completed
    await completionService.setCompleted(
      reminderId: id,
      date: today,
      completed: true,
    );

    check(
      await completionService.isCompleted(reminderId: id, date: today),
      'Reminder marked as completed.',
    );

    // TEST 3: Retrieve completed reminder IDs
    final completedIds = await completionService.getCompletedReminderIds(today);

    check(completedIds.contains(id), 'Completed reminder ID retrieved.');

    // TEST 4: Duplicate completion prevention
    await completionService.setCompleted(
      reminderId: id,
      date: today,
      completed: true,
    );

    final db = await DatabaseHelper.instance.database;

    final todayText =
        '${today.year.toString().padLeft(4, '0')}-'
        '${today.month.toString().padLeft(2, '0')}-'
        '${today.day.toString().padLeft(2, '0')}';

    final duplicateRows = await db.query(
      'ReminderCompletions',
      where: 'ReminderId = ? AND CompletionDate = ?',
      whereArgs: [id, todayText],
    );

    check(duplicateRows.length == 1, 'Duplicate completion prevented.');

    // TEST 5: Date independence
    check(
      !await completionService.isCompleted(reminderId: id, date: yesterday),
      'Completion does not affect other dates.',
    );

    // TEST 6: Complete another date
    await completionService.setCompleted(
      reminderId: id,
      date: yesterday,
      completed: true,
    );

    check(
      await completionService.isCompleted(reminderId: id, date: yesterday),
      'Another date completed independently.',
    );

    // TEST 7: Original date remains completed
    check(
      await completionService.isCompleted(reminderId: id, date: today),
      'Original date remains completed.',
    );

    // TEST 8: Unmark completion
    await completionService.setCompleted(
      reminderId: id,
      date: today,
      completed: false,
    );

    check(
      !await completionService.isCompleted(reminderId: id, date: today),
      'Completion removed successfully.',
    );

    // TEST 9: Other date remains completed
    check(
      await completionService.isCompleted(reminderId: id, date: yesterday),
      'Removing one date does not affect another.',
    );

    // TEST 10: Repeated unmark operation
    await completionService.setCompleted(
      reminderId: id,
      date: today,
      completed: false,
    );

    check(
      !await completionService.isCompleted(reminderId: id, date: today),
      'Repeated unmark operation is safe.',
    );

    // TEST 11: Unscheduled day validation
    bool invalidDayRejected = false;

    try {
      await completionService.setCompleted(
        reminderId: id,
        date: unscheduledDate,
        completed: true,
      );
    } on StateError catch (error) {
      invalidDayRejected =
          error.message == 'Reminder is not scheduled for this day.';
    }

    check(invalidDayRejected, 'Unscheduled day rejected.');

    // TEST 12: Cascade delete
    await reminderService.deleteReminder(id);

    temporaryId = null;

    final remainingRows = await db.query(
      'ReminderCompletions',
      where: 'ReminderId = ?',
      whereArgs: [id],
    );

    check(remainingRows.isEmpty, 'Deleting reminder removes its completions.');

    // TEST 13: Invalid reminder validation
    bool invalidReminderRejected = false;

    try {
      await completionService.setCompleted(
        reminderId: id,
        date: today,
        completed: true,
      );
    } on StateError catch (error) {
      invalidReminderRejected = error.message == 'Reminder not found.';
    }

    check(invalidReminderRejected, 'Nonexistent reminder rejected.');

    return results;
  } finally {
    if (temporaryId != null) {
      await reminderService.deleteReminder(temporaryId!);
    }
  }
}
