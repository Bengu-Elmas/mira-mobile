// One row of the UserSettings table (created for every user at sign up).
//
// The Settings screen works with list positions (0, 1, 2), so this model
// also converts between the stored text/number values and those positions.
class UserSettings {
  static const fontSizes = ['Small', 'Medium', 'Large'];
  static const appearances = ['Light', 'Dark'];
  static const alarmSounds = ['Gentle Bell', 'Chime', 'Silent'];
  static const alarmDurations = [15, 30, 60];
  static const timeFormats = ['12h', '24h'];

  final int userId;
  final String fontSize;
  final bool highContrast;
  final String appearance;
  final String alarmSound;
  final int alarmDuration;
  final bool keepReminderVisible;
  final String timeFormat;

  UserSettings({
    required this.userId,
    this.fontSize = 'Medium',
    this.highContrast = false,
    this.appearance = 'Light',
    this.alarmSound = 'Gentle Bell',
    this.alarmDuration = 30,
    this.keepReminderVisible = true,
    this.timeFormat = '12h',
  }) {
    _check(fontSizes.contains(fontSize), 'Invalid font size.');
    _check(appearances.contains(appearance), 'Invalid appearance.');
    _check(alarmSounds.contains(alarmSound), 'Invalid alarm sound.');
    _check(alarmDurations.contains(alarmDuration), 'Invalid alarm duration.');
    _check(timeFormats.contains(timeFormat), 'Invalid time format.');
  }

  static void _check(bool ok, String message) {
    if (!ok) throw ArgumentError(message);
  }

  // Build from the positions used by the Settings screen.
  factory UserSettings.fromChoices({
    required int userId,
    required int font,
    required bool contrast,
    required bool dark,
    required int sound,
    required int duration,
    required bool keep,
    required bool clock24,
  }) {
    String pick(List<String> list, int i, String what) {
      if (i < 0 || i >= list.length) throw ArgumentError('Invalid $what.');
      return list[i];
    }

    if (duration < 0 || duration >= alarmDurations.length) {
      throw ArgumentError('Invalid alarm duration.');
    }

    return UserSettings(
      userId: userId,
      fontSize: pick(fontSizes, font, 'font size'),
      highContrast: contrast,
      appearance: dark ? 'Dark' : 'Light',
      alarmSound: pick(alarmSounds, sound, 'alarm sound'),
      alarmDuration: alarmDurations[duration],
      keepReminderVisible: keep,
      timeFormat: clock24 ? '24h' : '12h',
    );
  }

  int get fontIndex => fontSizes.indexOf(fontSize);
  int get soundIndex => alarmSounds.indexOf(alarmSound);
  int get durationIndex => alarmDurations.indexOf(alarmDuration);
  bool get dark => appearance == 'Dark';
  bool get clock24 => timeFormat == '24h';

  Map<String, dynamic> toMap() {
    return {
      'UserId': userId,
      'FontSize': fontSize,
      'HighContrast': highContrast ? 1 : 0,
      'Appearance': appearance,
      'AlarmSound': alarmSound,
      'AlarmDuration': alarmDuration,
      'KeepReminderVisible': keepReminderVisible ? 1 : 0,
      'TimeFormat': timeFormat,
    };
  }

  // Unknown stored values fall back to the defaults instead of crashing.
  factory UserSettings.fromMap(Map<String, dynamic> map) {
    String text(String key, List<String> allowed, String fallback) {
      final value = map[key];
      return allowed.contains(value) ? value as String : fallback;
    }

    final duration = map['AlarmDuration'];

    return UserSettings(
      userId: map['UserId'] as int,
      fontSize: text('FontSize', fontSizes, 'Medium'),
      highContrast: map['HighContrast'] == 1,
      appearance: text('Appearance', appearances, 'Light'),
      alarmSound: text('AlarmSound', alarmSounds, 'Gentle Bell'),
      alarmDuration: alarmDurations.contains(duration) ? duration as int : 30,
      keepReminderVisible: map['KeepReminderVisible'] == 1,
      timeFormat: text('TimeFormat', timeFormats, '12h'),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is UserSettings &&
      other.userId == userId &&
      other.fontSize == fontSize &&
      other.highContrast == highContrast &&
      other.appearance == appearance &&
      other.alarmSound == alarmSound &&
      other.alarmDuration == alarmDuration &&
      other.keepReminderVisible == keepReminderVisible &&
      other.timeFormat == timeFormat;

  @override
  int get hashCode => Object.hash(
    userId,
    fontSize,
    highContrast,
    appearance,
    alarmSound,
    alarmDuration,
    keepReminderVisible,
    timeFormat,
  );
}
