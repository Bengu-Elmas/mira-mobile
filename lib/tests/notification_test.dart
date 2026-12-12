import 'package:flutter/material.dart';
import '../services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await NotificationService.instance.initialize();

  runApp(const NotificationTestApp());
}

class NotificationTestApp extends StatelessWidget {
  const NotificationTestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: NotificationTestScreen(),
    );
  }
}

class NotificationTestScreen extends StatefulWidget {
  const NotificationTestScreen({super.key});

  @override
  State<NotificationTestScreen> createState() =>
      _NotificationTestScreenState();
}

class _NotificationTestScreenState
    extends State<NotificationTestScreen> {

  final _service = NotificationService.instance;

  String _status = 'Ready to test.';
  bool _busy = false;

  void _updateStatus(String message) {
    debugPrint(message);

    if (!mounted) return;

    setState(() {
      _status = message;
    });
  }

  Future<void> _testNotification({
    required bool scheduled,
  }) async {
    if (_busy) return;

    setState(() {
      _busy = true;
      _status = 'Checking permissions...';
    });

    try {
      final granted =
          await _service.requestNotificationPermission();

      if (!granted) {
        _updateStatus('FAIL: Notification permission denied.');
        return;
      }

      if (!scheduled) {
        await _service.showTestNotification();

        _updateStatus(
          'PASS: Instant notification sent.',
        );

        return;
      }

      final exactGranted =
          await _service.requestExactAlarmPermission();

      if (!exactGranted) {
        _updateStatus(
          'Exact alarm permission denied. '
          'Enable it in Settings and try again.',
        );
        return;
      }

      final scheduledDate =
          await _service.scheduleTestNotification();

      final pending =
          await _service.isTestNotificationPending();

      if (!pending) {
        _updateStatus(
          'FAIL: Notification was not found in pending requests.',
        );
        return;
      }

      _updateStatus(
        'PASS: Notification scheduled.\n'
        'Scheduled time: $scheduledDate\n'
        'Check your notification panel in 30 seconds.',
      );
    } catch (error) {
      _updateStatus('FAIL: $error');
    } finally {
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
        title: const Text('Notification Test'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.notifications_active,
                size: 80,
                color: Colors.deepPurple,
              ),
              const SizedBox(height: 24),

              Text(
                _status,
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 24),

              FilledButton(
                onPressed: _busy
                    ? null
                    : () => _testNotification(
                          scheduled: false,
                        ),
                child: const Text(
                  'Send Test Notification',
                ),
              ),

              const SizedBox(height: 12),

              FilledButton(
                onPressed: _busy
                    ? null
                    : () => _testNotification(
                          scheduled: true,
                        ),
                child: const Text(
                  'Schedule Notification (30s)',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}