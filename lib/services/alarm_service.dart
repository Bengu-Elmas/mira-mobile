import 'package:flutter/services.dart';

class AlarmService {
  AlarmService._();

  static final AlarmService instance = AlarmService._();

  static const MethodChannel _channel = MethodChannel('mira/alarm');

  Future<void> playAlarm({
    required int soundIndex,
    required int durationSeconds,
  }) async {
    if (soundIndex < 0 || soundIndex > 2) {
      throw ArgumentError('Invalid alarm sound.');
    }

    if (![15, 30, 60].contains(durationSeconds)) {
      throw ArgumentError('Invalid alarm duration.');
    }

    await _channel.invokeMethod<void>('playAlarm', {
      'soundIndex': soundIndex,
      'durationSeconds': durationSeconds,
    });
  }

  Future<void> stopAlarm() async {
    await _channel.invokeMethod<void>('stopAlarm');
  }

  Future<bool> isAlarmPlaying() async {
    return await _channel.invokeMethod<bool>('isAlarmPlaying') ?? false;
  }
}
