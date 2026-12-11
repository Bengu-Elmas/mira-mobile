import 'package:flutter/material.dart';
import '../services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(const WeeklyNotificationTestApp());
}

class WeeklyNotificationTestApp extends StatelessWidget {
  const WeeklyNotificationTestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: WeeklyNotificationTestScreen(),
    );
  }
}

class WeeklyNotificationTestScreen extends StatefulWidget {
  const WeeklyNotificationTestScreen({super.key});

  @override
  State<WeeklyNotificationTestScreen> createState() =>
      _WeeklyNotificationTestScreenState();
}

class _WeeklyNotificationTestScreenState
    extends State<WeeklyNotificationTestScreen> {

  final _service = NotificationService.instance;

  final List<String> _results = [];

  bool _busy = false;
  int _passed = 0;
  int _failed = 0;

  static const int reminderA = 268435454;
  static const int reminderB = 268435455;

  void _log(String message) {
    debugPrint(message);

    if (!mounted) return;

    setState(() {
      _results.add(message);
    });
  }

  void _check(bool condition, String message) {
    if (condition) {
      _passed++;
      _log('PASS: $message');
    } else {
      _failed++;
      _log('FAIL: $message');
    }
  }

  Set<int> _idsFor(int reminderId) {
    return {
      for (var day = 1; day <= 7; day++)
        reminderId * 8 + day,
    };
  }

  Future<void> _runTests() async {
    if (_busy) return;

    setState(() {
      _busy = true;
      _results.clear();
      _passed = 0;
      _failed = 0;
    });

    var cleanupRequired = false;

    try {
      await _service.initialize();

      final notificationGranted =
          await _service.requestNotificationPermission();

      final exactGranted =
          await _service.requestExactAlarmPermission();

      if (!notificationGranted || !exactGranted) {
        throw StateError('Required permissions are missing.');
      }

      final initialIds =
          await _service.getPendingNotificationIds();

      final testIds = {
        ..._idsFor(reminderA),
        ..._idsFor(reminderB),
      };

      if (initialIds.intersection(testIds).isNotEmpty) {
        throw StateError('Test notification IDs already exist.');
      }

      cleanupRequired = true;

      final expectedA = {
        reminderA * 8 + 1,
        reminderA * 8 + 3,
        reminderA * 8 + 5,
      };

      final expectedB = reminderB * 8 + 2;

      // TEST 1: SCHEDULE MULTIPLE DAYS
      await _service.scheduleWeeklyReminder(
        reminderId: reminderA,
        name: 'Test Reminder A',
        reminderTime: '09:00',
        days: [1, 3, 5],
        description: 'Weekly notification test.',
      );

      var pending =
          await _service.getPendingNotificationIds();

      _check(
        pending.intersection(_idsFor(reminderA)).length == 3 &&
            pending.containsAll(expectedA),
        'Three weekly notifications scheduled.',
      );

      // TEST 2: DUPLICATE DAYS
      await _service.scheduleWeeklyReminder(
        reminderId: reminderA,
        name: 'Test Reminder A',
        reminderTime: '09:00',
        days: [1, 1, 3, 5, 5],
      );

      pending = await _service.getPendingNotificationIds();

      _check(
        pending.intersection(_idsFor(reminderA)).length == 3 &&
            pending.containsAll(expectedA),
        'Duplicate weekdays prevented.',
      );

      // TEST 3: SECOND REMINDER
      await _service.scheduleWeeklyReminder(
        reminderId: reminderB,
        name: 'Test Reminder B',
        reminderTime: '14:00',
        days: [2],
      );

      pending = await _service.getPendingNotificationIds();

      _check(
        pending.contains(expectedB) &&
            pending.intersection(_idsFor(reminderB)).length == 1,
        'Second reminder scheduled.',
      );

      // TEST 4: UNIQUE NOTIFICATION IDS
      _check(
        pending.intersection(testIds).length == 4,
        'Four unique notification IDs created.',
      );

      // TEST 5: CANCEL REMINDER A
      await _service.cancelReminderNotifications(reminderA);

      pending = await _service.getPendingNotificationIds();

      _check(
        pending.intersection(_idsFor(reminderA)).isEmpty,
        'All notifications of reminder A cancelled.',
      );

      // TEST 6: REMINDER INDEPENDENCE
      _check(
        pending.contains(expectedB),
        'Cancelling reminder A does not affect reminder B.',
      );

      // TEST 7: CANCEL REMINDER B
      await _service.cancelReminderNotifications(reminderB);

      pending = await _service.getPendingNotificationIds();

      _check(
        pending.intersection(testIds).isEmpty,
        'All test notifications cancelled.',
      );

      // TEST 8: INVALID WEEKDAY
      var invalidDayRejected = false;

      try {
        await _service.scheduleWeeklyReminder(
          reminderId: reminderA,
          name: 'Invalid Day Test',
          reminderTime: '09:00',
          days: [8],
        );
      } on ArgumentError {
        invalidDayRejected = true;
      }

      _check(
        invalidDayRejected,
        'Invalid weekday rejected.',
      );

      // TEST 9: INVALID TIME
      var invalidTimeRejected = false;

      try {
        await _service.scheduleWeeklyReminder(
          reminderId: reminderA,
          name: 'Invalid Time Test',
          reminderTime: '25:00',
          days: [1],
        );
      } on ArgumentError {
        invalidTimeRejected = true;
      }

      _check(
        invalidTimeRejected,
        'Invalid reminder time rejected.',
      );

      // TEST 10: EMPTY DAYS
      var emptyDaysRejected = false;

      try {
        await _service.scheduleWeeklyReminder(
          reminderId: reminderA,
          name: 'Empty Days Test',
          reminderTime: '09:00',
          days: [],
        );
      } on ArgumentError {
        emptyDaysRejected = true;
      }

      _check(
        emptyDaysRejected,
        'Empty weekday list rejected.',
      );

    } catch (error) {
      _failed++;
      _log('FAIL: $error');
    } finally {
      if (cleanupRequired) {
        try {
          await _service.cancelReminderNotifications(reminderA);
          await _service.cancelReminderNotifications(reminderB);

          final remaining =
              await _service.getPendingNotificationIds();

          if (remaining.intersection({
            ..._idsFor(reminderA),
            ..._idsFor(reminderB),
          }).isNotEmpty) {
            throw StateError('Test notifications still pending.');
          }

          _log('Cleanup completed.');
        } catch (error) {
          _failed++;
          _log('FAIL: Cleanup error: $error');
        }
      }

      if (_failed == 0 && _passed == 10) {
        _log('ALL WEEKLY NOTIFICATION TESTS PASSED (10)');
      } else {
        _log('Tests completed: $_passed passed, $_failed failed.');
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
        title: const Text('Weekly Notification Test'),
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
                  _busy ? 'Running tests...' : 'Run Weekly Tests',
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Passed: $_passed / 10 | Failed: $_failed',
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