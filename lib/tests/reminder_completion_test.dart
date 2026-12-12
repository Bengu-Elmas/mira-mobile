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

    check(
      !await completionService.isCompleted(reminderId: id, date: today),
      'New reminder is not completed.',
    );

    await completionService.setCompleted(
      reminderId: id,
      date: today,
      completed: true,
    );

    check(
      await completionService.isCompleted(reminderId: id, date: today),
      'Reminder marked as completed.',
    );

    final completedIds = await completionService.getCompletedReminderIds(today);

    check(completedIds.contains(id), 'Completed reminder ID retrieved.');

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

    check(
      !await completionService.isCompleted(reminderId: id, date: yesterday),
      'Completion does not affect other dates.',
    );

    await completionService.setCompleted(
      reminderId: id,
      date: yesterday,
      completed: true,
    );

    check(
      await completionService.isCompleted(reminderId: id, date: yesterday),
      'Another date completed independently.',
    );

    check(
      await completionService.isCompleted(reminderId: id, date: today),
      'Original date remains completed.',
    );

    await completionService.setCompleted(
      reminderId: id,
      date: today,
      completed: false,
    );

    check(
      !await completionService.isCompleted(reminderId: id, date: today),
      'Completion removed successfully.',
    );

    check(
      await completionService.isCompleted(reminderId: id, date: yesterday),
      'Removing one date does not affect another.',
    );

    await completionService.setCompleted(
      reminderId: id,
      date: today,
      completed: false,
    );

    check(
      !await completionService.isCompleted(reminderId: id, date: today),
      'Repeated unmark operation is safe.',
    );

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

    await reminderService.deleteReminder(id);

    temporaryId = null;

    final remainingRows = await db.query(
      'ReminderCompletions',
      where: 'ReminderId = ?',
      whereArgs: [id],
    );

    check(remainingRows.isEmpty, 'Deleting reminder removes its completions.');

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
      await reminderService.deleteReminder(temporaryId);
    }
  }
}
