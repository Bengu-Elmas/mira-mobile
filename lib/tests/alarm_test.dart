import 'package:flutter/material.dart';

import '../services/alarm_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: AlarmTestScreen(),
    ),
  );
}

class AlarmTestScreen extends StatefulWidget {
  const AlarmTestScreen({super.key});

  @override
  State<AlarmTestScreen> createState() => _AlarmTestScreenState();
}

class _AlarmTestScreenState extends State<AlarmTestScreen> {
  final _alarm = AlarmService.instance;

  String _status = 'Ready for testing';

  Future<void> _play(int sound, int duration) async {
    try {
      await _alarm.playAlarm(soundIndex: sound, durationSeconds: duration);

      final playing = await _alarm.isAlarmPlaying();

      if (!mounted) return;

      setState(() {
        _status =
            'Sound: $sound | Duration: $duration seconds'
            '\nIs playing: $playing';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _status = 'ERROR: $e';
      });
    }
  }

  Future<void> _stop() async {
    try {
      await _alarm.stopAlarm();

      final playing = await _alarm.isAlarmPlaying();

      if (!mounted) return;

      setState(() {
        _status = 'Alarm stopped.\nIs playing: $playing';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _status = 'ERROR: $e';
      });
    }
  }

  Future<void> _check() async {
    try {
      final playing = await _alarm.isAlarmPlaying();

      if (!mounted) return;

      setState(() {
        _status = 'Is playing: $playing';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _status = 'ERROR: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MIRA Alarm Test'),
        backgroundColor: Colors.deepPurple.shade100,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            _status,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),

          ElevatedButton(
            onPressed: () => _play(0, 15),
            child: const Text('Gentle Bell - 15 seconds'),
          ),

          ElevatedButton(
            onPressed: () => _play(0, 30),
            child: const Text('Gentle Bell - 30 seconds'),
          ),

          ElevatedButton(
            onPressed: () => _play(1, 15),
            child: const Text('Chime - 15 seconds'),
          ),

          ElevatedButton(
            onPressed: () => _play(1, 60),
            child: const Text('Chime - 60 seconds'),
          ),

          ElevatedButton(
            onPressed: () => _play(2, 15),
            child: const Text('Silent Mode'),
          ),

          const SizedBox(height: 20),

          FilledButton(
            onPressed: _stop,
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Stop Alarm'),
          ),

          OutlinedButton(
            onPressed: _check,
            child: const Text('Check Alarm Status'),
          ),
        ],
      ),
    );
  }
}
