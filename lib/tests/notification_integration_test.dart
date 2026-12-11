import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/reminder_service.dart';
import '../services/notification_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(const NotificationIntegrationTestApp());
}

class NotificationIntegrationTestApp extends StatelessWidget {
  const NotificationIntegrationTestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: NotificationIntegrationTestScreen(),
    );
  }
}

class NotificationIntegrationTestScreen extends StatefulWidget {
  const NotificationIntegrationTestScreen({super.key});

  @override
  State<NotificationIntegrationTestScreen> createState() =>
      _NotificationIntegrationTestScreenState();
}

class _NotificationIntegrationTestScreenState
    extends State<NotificationIntegrationTestScreen> {
  final _reminders = ReminderService.instance;
  final _notifications = NotificationService.instance;

  final List<String> _results = [];

  bool _busy = false;
  int _passed = 0;
  int _failed = 0;

  void _log(String message) {
    debugPrint(message);

    if (!mounted) return;

    setState(() {
      _results.add(message);
    });
  }

  void _check(bool condition, String message) {
    if (!condition) {
      throw StateError(message);
    }

    _passed++;
    _log('PASS: $message');
  }

  Set<int> _idsFor(int reminderId) {
    return {
      for (var day = 1; day <= 7; day++)
        reminderId * 8 + day,
    };
  }

  void _checkNotificationError(int reminderId) {
    final error = _reminders.getNotificationError(reminderId);

    if (error != null) {
      throw StateError(error);
    }
  }

  Future<void> _runTests() async {
    if (_busy) return;

    setState(() {
      _busy = true;
      _passed = 0;
      _failed = 0;
      _results.clear();
    });

    final temporaryIds = <int>{};

    try {
      final user = await AuthService.instance.getCurrentUser();

      if (user == null) {
        throw StateError('Please log in to MIRA first.');
      }

      await _notifications.initialize();

      final notificationGranted =
          await _notifications.requestNotificationPermission();

      final exactGranted =
          await _notifications.requestExactAlarmPermission();

      if (!notificationGranted || !exactGranted) {
        throw StateError('Required permissions are missing.');
      }

      final categories = await _reminders.getCategories();

      if (categories.isEmpty) {
        throw StateError('No categories found.');
      }

      final categoryId = categories.first.id;

      // TEST 1: CREATE REMINDER
      final idA = await _reminders.createReminder(
        categoryId: categoryId,
        name: 'Integration Test A',
        reminderTime: '09:00',
        days: [1, 3, 5],
        description: 'Temporary integration test.',
      );

      temporaryIds.add(idA);

      final reminderA = await _reminders.getReminderById(idA);

      _check(
        reminderA != null &&
            reminderA.name == 'Integration Test A',
        'Reminder created in SQLite.',
      );

      // TEST 2: AUTOMATIC SCHEDULING
      _checkNotificationError(idA);

      var pending =
          await _notifications.getPendingNotificationIds();

      final expectedA = {
        idA * 8 + 1,
        idA * 8 + 3,
        idA * 8 + 5,
      };

      _check(
        pending.intersection(_idsFor(idA)).length == 3 &&
            pending.containsAll(expectedA),
        'Three notifications automatically scheduled.',
      );

      // TEST 3: SECOND REMINDER
      final idB = await _reminders.createReminder(
        categoryId: categoryId,
        name: 'Integration Test B',
        reminderTime: '14:00',
        days: [2],
      );

      temporaryIds.add(idB);

      _checkNotificationError(idB);

      pending =
          await _notifications.getPendingNotificationIds();

      final expectedB = idB * 8 + 2;

      _check(
        pending.contains(expectedB) &&
            pending.intersection(_idsFor(idB)).length == 1,
        'Second reminder scheduled independently.',
      );

      // TEST 4: UPDATE REMINDER
      await _reminders.updateReminder(
        reminderId: idA,
        categoryId: categoryId,
        name: 'Updated Integration Test A',
        reminderTime: '10:30',
        days: [4, 6],
        description: 'Updated test reminder.',
      );

      final updated =
          await _reminders.getReminderById(idA);

      final updatedDays =
          await _reminders.getReminderDays(idA);

      _check(
        updated != null &&
            updated.name == 'Updated Integration Test A' &&
            updated.reminderTime == '10:30' &&
            updatedDays.length == 2 &&
            updatedDays.contains(4) &&
            updatedDays.contains(6),
        'Reminder updated in SQLite.',
      );

      // TEST 5: REPLACE NOTIFICATIONS
      _checkNotificationError(idA);

      pending =
          await _notifications.getPendingNotificationIds();

      final updatedExpectedA = {
        idA * 8 + 4,
        idA * 8 + 6,
      };

      _check(
        pending.intersection(expectedA).isEmpty &&
            pending.containsAll(updatedExpectedA) &&
            pending.intersection(_idsFor(idA)).length == 2,
        'Old notifications replaced with new notifications.',
      );

      // TEST 6: DELETE REMINDER
      await _reminders.deleteReminder(idA);

      final deleted =
          await _reminders.getReminderById(idA);

      _check(
        deleted == null,
        'Reminder deleted from SQLite.',
      );

      // TEST 7: CANCEL NOTIFICATIONS
      _checkNotificationError(idA);

      pending =
          await _notifications.getPendingNotificationIds();

      _check(
        pending.intersection(_idsFor(idA)).isEmpty,
        'Deleted reminder notifications cancelled.',
      );

      // TEST 8: REMINDER INDEPENDENCE
      final remainingB =
          await _reminders.getReminderById(idB);

      _check(
        remainingB != null && pending.contains(expectedB),
        'Other reminder remains unaffected.',
      );
    } catch (error) {
      _failed++;
      _log('FAIL: $error');
    } finally {
      // CLEAN UP TEMPORARY TEST DATA
      for (final id in temporaryIds) {
        try {
          final reminder =
              await _reminders.getReminderById(id);

          if (reminder != null) {
            await _reminders.deleteReminder(id);
          }

          await _notifications.cancelReminderNotifications(id);

          final pending =
              await _notifications.getPendingNotificationIds();

          final remaining =
              await _reminders.getReminderById(id);

          if (remaining != null ||
              pending.intersection(_idsFor(id)).isNotEmpty) {
            throw StateError('Test data still exists.');
          }
        } catch (error) {
          _failed++;
          _log('FAIL: Cleanup error: $error');
        }
      }

      if (_failed == 0 && _passed == 8) {
        _log('Cleanup completed.');
        _log('ALL NOTIFICATION INTEGRATION TESTS PASSED (8)');
      } else {
        _log(
          'Tests completed: $_passed passed, $_failed failed.',
        );
      }

      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification Integration Test'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton(
                onPressed: _busy ? null : _runTests,
                child: Text(
                  _busy
                      ? 'Running tests...'
                      : 'Run Integration Tests',
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Passed: $_passed / 8 | Failed: $_failed',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.builder(
                  itemCount: _results.length,
                  itemBuilder: (context, index) {
                    final result = _results[index];

                    final color = result.startsWith('FAIL')
                        ? Colors.red
                        : result.startsWith('PASS') ||
                              result.startsWith('ALL')
                            ? Colors.green
                            : Colors.black;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        result,
                        style: TextStyle(
                          color: color,
                          fontSize: 15,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}