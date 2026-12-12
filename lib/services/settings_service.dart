import 'package:shared_preferences/shared_preferences.dart';

import '../mira_preferences.dart';
import '../models/user_settings.dart';
import '../repositories/user_settings_repository.dart';
import 'auth_service.dart';

// Keeps the user's UserSettings row and the app's display preferences
// (miraPrefs) in step.
//
// The UserSettings table is the saved copy for the logged-in user.
// miraPrefs is what the screens read, and its shared_preferences copy is
// what the Android alarm code reads when a reminder fires (sound,
// duration, keep visible), so every change is written to both.
class SettingsService {
  SettingsService._();

  static final SettingsService instance = SettingsService._();

  // Remembers which user's row was first filled from this device.
  static const String _syncedKey = 'mira.settings.synced_user';

  final UserSettingsRepository _repository = UserSettingsRepository();

  final AuthService _authService = AuthService.instance;

  // GET CURRENT USER ID
  Future<int> _requireUserId() async {
    final user = await _authService.getCurrentUser();

    if (user == null || user.id == null) {
      throw StateError('You must be logged in.');
    }

    return user.id!;
  }

  // CURRENT SCREEN CHOICES AS A SETTINGS ROW
  UserSettings fromPreferences(int userId, [MiraPreferences? prefs]) {
    final p = prefs ?? miraPrefs;

    return UserSettings.fromChoices(
      userId: userId,
      font: p.font,
      contrast: p.contrast,
      dark: p.dark,
      sound: p.sound,
      duration: p.duration,
      keep: p.keep,
      clock24: p.clock24,
    );
  }

  // GET SAVED SETTINGS
  Future<UserSettings?> getSettings() async {
    final userId = await _requireUserId();

    return _repository.getSettings(userId);
  }

  // LOAD SETTINGS AFTER LOGIN / APP START
  // The first time a user is seen on this device, the choices already
  // made on the device are saved to the database (the sign-up row only
  // holds table defaults). After that the database copy wins.
  Future<UserSettings> loadSettings() async {
    final userId = await _requireUserId();

    await miraPrefs.load();

    final store = await SharedPreferences.getInstance();
    final saved = await _repository.getSettings(userId);

    if (saved == null || store.getInt(_syncedKey) != userId) {
      final current = fromPreferences(userId);

      await _repository.saveSettings(current);
      await store.setInt(_syncedKey, userId);

      return current;
    }

    if (saved != fromPreferences(userId)) {
      await miraPrefs.change(() => _apply(saved));
    }

    return saved;
  }

  // CHANGE ONE OR MORE SETTINGS
  // The change is checked on a scratch copy first, so an invalid choice
  // never reaches the screen. Then it is shown at once and saved.
  Future<UserSettings> updateSettings(
    void Function(MiraPreferences) change,
  ) async {
    final userId = await _requireUserId();

    await miraPrefs.load();

    final draft = MiraPreferences();
    _copy(fromPreferences(userId), draft);
    change(draft);

    final next = fromPreferences(userId, draft);

    await miraPrefs.change(() => _apply(next));
    await _repository.saveSettings(next);

    return next;
  }

  // RESET AFTER THE ACCOUNT IS DELETED
  // The row itself is removed with the user (ON DELETE CASCADE).
  Future<void> resetAfterAccountDeleted() async {
    await miraPrefs.change(() => _apply(UserSettings(userId: 0)));

    final store = await SharedPreferences.getInstance();
    await store.remove(_syncedKey);
  }

  // COPY A SETTINGS ROW INTO THE SCREEN PREFERENCES
  void _apply(UserSettings settings) => _copy(settings, miraPrefs);

  void _copy(UserSettings settings, MiraPreferences target) {
    target
      ..font = settings.fontIndex
      ..contrast = settings.highContrast
      ..dark = settings.dark
      ..sound = settings.soundIndex
      ..duration = settings.durationIndex
      ..keep = settings.keepReminderVisible
      ..clock24 = settings.clock24;
  }
}
