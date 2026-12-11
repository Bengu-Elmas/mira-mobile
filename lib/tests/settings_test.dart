import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../mira_preferences.dart';
import '../models/user_settings.dart';
import '../services/auth_service.dart';
import '../services/settings_service.dart';

int passedTests = 0;

void check(bool condition, String message) {
  if (!condition) {
    throw StateError('FAILED: $message');
  }

  passedTests++;
  debugPrint('PASS $passedTests: $message');
}

Future<void> expectError(Future<void> Function() action, String message) async {
  try {
    await action();
  } on ArgumentError {
    check(true, message);
    return;
  } on StateError {
    check(true, message);
    return;
  }

  throw StateError('FAILED: $message');
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  String result;

  try {
    await runSettingsTests();
    result = 'ALL SETTINGS TESTS PASSED ($passedTests)';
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

// What the Android alarm code reads when a reminder fires.
Future<Map<String, dynamic>> _alarmPrefs() async {
  final store = await SharedPreferences.getInstance();
  await store.reload();

  return jsonDecode(store.getString(MiraPreferences.key) ?? '{}')
      as Map<String, dynamic>;
}

Future<void> runSettingsTests() async {
  final service = SettingsService.instance;
  final user = await AuthService.instance.getCurrentUser();

  // TEST 1: Active user
  check(user?.id != null, 'Active user found');

  final userId = user!.id!;

  // TEST 2: Load creates / reads the UserSettings row
  final loaded = await service.loadSettings();

  check(loaded.userId == userId, 'Settings loaded for this user');

  // Keep the user's real settings so we can put them back.
  final original = loaded;

  try {
    // TEST 3: Screen and database agree after loading
    check(
      service.fromPreferences(userId) == await service.getSettings(),
      'Screen settings match the database',
    );

    // TEST 4: Change every setting
    final saved = await service.updateSettings((p) {
      p.font = 2;
      p.contrast = true;
      p.dark = true;
      p.sound = 1;
      p.duration = 2;
      p.keep = false;
      p.clock24 = true;
    });

    check(
      saved.fontSize == 'Large' &&
          saved.highContrast &&
          saved.appearance == 'Dark' &&
          saved.alarmSound == 'Chime' &&
          saved.alarmDuration == 60 &&
          !saved.keepReminderVisible &&
          saved.timeFormat == '24h',
      'All settings changed',
    );

    // TEST 5: Saved in the UserSettings table
    final row = await service.getSettings();

    check(row == saved, 'Changes saved in UserSettings');

    // TEST 6: Applied on screen (font, colours, clock)
    check(
      miraPrefs.font == 2 &&
          miraPrefs.contrast &&
          miraPrefs.dark &&
          miraPrefs.clock24,
      'Changes applied to the app display',
    );

    // TEST 7: Alarm code sees the new sound, duration and keep visible
    final alarm = await _alarmPrefs();

    check(
      alarm['sound'] == 1 && alarm['duration'] == 2 && alarm['keep'] == false,
      'Alarm settings available to reminder alarms',
    );

    // TEST 8: One change at a time keeps the others
    await service.updateSettings((p) => p.font = 0);
    final one = await service.getSettings();

    check(
      one?.fontSize == 'Small' && one?.alarmSound == 'Chime',
      'Single change saved, others kept',
    );

    // TEST 9: Database copy wins on next load
    await miraPrefs.change(() => miraPrefs.dark = false);
    await service.loadSettings();

    check(miraPrefs.dark, 'Saved settings restored on load');

    // TEST 10: Invalid choice rejected and screen left unchanged
    await expectError(
      () => service.updateSettings((p) => p.sound = 7),
      'Invalid alarm sound rejected',
    );

    check(miraPrefs.sound == 1, 'Screen kept the last valid sound');

    // TEST 11: Invalid stored values fall back to defaults
    final fallback = UserSettings.fromMap({
      'UserId': userId,
      'FontSize': 'Huge',
      'AlarmDuration': 99,
      'TimeFormat': 'x',
    });

    check(
      fallback.fontSize == 'Medium' &&
          fallback.alarmDuration == 30 &&
          fallback.timeFormat == '12h',
      'Bad stored values fall back to defaults',
    );
  } finally {
    // Put the user's own settings back.
    await service.updateSettings((p) {
      p.font = original.fontIndex;
      p.contrast = original.highContrast;
      p.dark = original.dark;
      p.sound = original.soundIndex;
      p.duration = original.durationIndex;
      p.keep = original.keepReminderVisible;
      p.clock24 = original.clock24;
    });
  }

  // TEST 12: Original settings restored
  check(await service.getSettings() == original, 'Original settings restored');
}
