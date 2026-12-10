import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

final miraPrefs = MiraPreferences();

class MiraPreferences extends ChangeNotifier {
  static const key = 'mira.preferences.v1';
  static const sounds = ['Gentle Bell', 'Chime', 'Silent'];
  static const lengths = ['15 seconds', '30 seconds', '1 minute'];
  bool dark = false, contrast = false, keep = true, clock24 = false;
  int font = 1, sound = 0, duration = 1;
  bool storageError = false;
  SharedPreferences? _store;
  Future<void>? _loading;
  Future<void> load() => _loading ??= _read();
  Future<void> _read() async {
    try {
      _store = await SharedPreferences.getInstance();
      final data = jsonDecode(_store!.getString(key) ?? '{}') as Map<String,dynamic>;
      dark = data['dark'] == true;
      contrast = data['contrast'] == true;
      keep = data['keep'] != false;
      clock24 = data['clock24'] == true;
      int choice(String name, int fallback) {
        final n = data[name];
        return n is int && n >= 0 && n < 3 ? n : fallback;
      }
      font = choice('font', 1);
      sound = choice('sound', 0);
      duration = choice('duration', 1);
    } catch (_) {
      storageError = true;
    }
    notifyListeners();
  }

  Future<void> change(VoidCallback update) async {
    await load();
    update();
    notifyListeners();
    try {
      final ok = await _store?.setString(key, jsonEncode({
        'dark': dark, 'contrast': contrast, 'keep': keep, 'clock24': clock24,
        'font': font, 'sound': sound, 'duration': duration,
      }));
      storageError = ok != true;
    } catch (_) {
      storageError = true;
    }
    notifyListeners();
  }

  Color get page => dark ? const Color(0xFF181425) : const Color(0xFFFDFCFF);
  Color get card => dark ? const Color(0xFF282238) : Colors.white;
  Color get ink => dark ? Colors.white : contrast ? Colors.black : const Color(0xFF190C40);
  Color get muted => contrast ? ink : dark ? const Color(0xFFE1D9F4) : const Color(0xFF594E72);
  Color get tint => dark ? const Color(0xFF40335E) : const Color(0xFFF0EBFE);
  Color get edge => contrast ? ink : dark ? const Color(0xFF86769F) : const Color(0xFFDBD3ED);
  Color get accent => dark ? const Color(0xFFD2B8FF) : contrast ? const Color(0xFF310B92) : const Color(0xFF5931CF);
  Color get button => contrast ? const Color(0xFF35128F) : const Color(0xFF6032DD);
  Color get danger => dark ? const Color(0xFFFFA9BC) : const Color(0xFFB51635);
  Color get warning => dark ? const Color(0xFF482134) : const Color(0xFFFFF0F4);
}

class MiraDisplay extends StatelessWidget {
  const MiraDisplay({super.key, required this.builder});
  final WidgetBuilder builder;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: miraPrefs,
    builder: (context, _) {
      final p = miraPrefs;
      final media = MediaQuery.of(context);
      final scale = media.textScaler.scale(16) / 16;
      final factor = [0.94, 1.0, 1.16][p.font];
      final theme = Theme.of(context);
      final colors = ColorScheme.fromSeed(seedColor: p.button,
        brightness: p.dark ? Brightness.dark : Brightness.light,
        contrastLevel: p.contrast ? 1 : 0).copyWith(surface: p.card, onSurface: p.ink);
      return MediaQuery(
        data: media.copyWith(textScaler: TextScaler.linear(scale * factor),
          highContrast: p.contrast || media.highContrast),
        child: Theme(data: theme.copyWith(
          colorScheme: colors, scaffoldBackgroundColor: p.page, canvasColor: p.card,
          textTheme: theme.textTheme.apply(bodyColor: p.ink, displayColor: p.ink),
          iconTheme: IconThemeData(color: p.ink),
          dividerColor: p.edge,
        ), child: Builder(builder: builder)),
      );
    },
  );
}
