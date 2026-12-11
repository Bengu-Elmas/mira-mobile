part of 'home_screen.dart';

class _SettingsScreen extends StatelessWidget {
  const _SettingsScreen({required this.home, required this.add});
  final VoidCallback home, add;
  MiraPreferences get p => miraPrefs;

  // SAVE A SETTING: shows on screen at once, then saved to UserSettings.
  Future<void> _set(
    BuildContext context,
    void Function(MiraPreferences) change,
  ) async {
    try {
      await SettingsService.instance.updateSettings(change);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to save this setting. Please try again.'),
        ),
      );
    }
  }

  // PLAY THE CHOSEN ALARM SOUND FOR A FEW SECONDS
  Future<void> _testSound(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);

    if (p.sound == 2) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Silent: alarms will not make a sound.')),
      );
      return;
    }

    try {
      await AlarmService.instance.playAlarm(
        soundIndex: p.sound,
        durationSeconds: 15,
      );
      messenger.showSnackBar(
        SnackBar(content: Text('Playing ${MiraPreferences.sounds[p.sound]}...')),
      );
      await Future<void>.delayed(const Duration(seconds: 4));
      await AlarmService.instance.stopAlarm();
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Unable to play the alarm sound.')),
      );
    }
  }

  Widget _text(
    String label, {
    double size = 16,
    bool muted = false,
    Color? color,
  }) => Text(
    label,
    style: TextStyle(
      fontSize: size,
      color: color ?? (muted ? p.muted : p.ink),
      fontWeight: muted ? FontWeight.w400 : FontWeight.w700,
      height: 1.25,
    ),
  );

  Widget _group(String name, List<Widget> rows, [String? note]) => Padding(
    padding: const EdgeInsets.only(top: 19),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _text(name, size: 21),
        if (note != null) _text(note, muted: true, size: 15),
        const SizedBox(height: 7),
        Material(
          color: p.card,
          elevation: 2,
          shadowColor: const Color(0x246F52A1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
            side: BorderSide(color: p.edge, width: p.contrast ? 2 : 1),
          ),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(7),
            child: Column(
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i != 0)
                    Divider(height: 1, color: p.edge, indent: 5, endIndent: 5),
                  rows[i],
                ],
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _tile(
    IconData icon,
    String label,
    Widget control, {
    String? note,
    VoidCallback? tap,
    bool red = false,
    double needed = 0,
  }) {
    final color = red ? p.danger : p.accent;
    return Material(
      color: red ? p.warning : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: tap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 7),
          child: LayoutBuilder(
            builder: (context, box) {
              final below =
                  box.maxWidth <
                  needed * MediaQuery.textScalerOf(context).scale(1);
              final title = Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: red ? p.warning : p.tint,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(icon, color: color, size: 25),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _text(label, color: red ? color : p.ink),
                        if (note != null) _text(note, size: 13, muted: true),
                      ],
                    ),
                  ),
                ],
              );
              return below
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [title, const SizedBox(height: 8), control],
                    )
                  : Row(
                      children: [
                        Expanded(child: title),
                        const SizedBox(width: 5),
                        control,
                      ],
                    );
            },
          ),
        ),
      ),
    );
  }

  Widget _segments(
    List<String> labels,
    int current,
    ValueChanged<int> choose, {
    bool font = false,
  }) => Container(
    decoration: BoxDecoration(
      color: p.tint,
      borderRadius: BorderRadius.circular(13),
    ),
    child: Row(
      children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: Semantics(
              selected: i == current,
              button: true,
              child: Material(
                borderRadius: BorderRadius.circular(12),
                color: i == current ? p.button : Colors.transparent,
                child: InkWell(
                  onTap: () => choose(i),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    alignment: Alignment.center,
                    constraints: const BoxConstraints(minHeight: 48),
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: font
                        ? Column(
                            children: [
                              ExcludeSemantics(
                                child: _text(
                                  'Aa',
                                  size: 14 + i * 3.0,
                                  color: current == i ? Colors.white : p.muted,
                                ),
                              ),
                              _text(
                                labels[i],
                                size: 12,
                                color: current == i ? Colors.white : p.muted,
                              ),
                            ],
                          )
                        : Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 4,
                            children: [
                              Icon(
                                i == 0
                                    ? Icons.light_mode_rounded
                                    : Icons.dark_mode_rounded,
                                size: 18,
                                color: i == current ? Colors.white : p.muted,
                              ),
                              _text(
                                labels[i],
                                size: 14,
                                color: current == i ? Colors.white : p.muted,
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _switch(
    IconData icon,
    String label,
    String note,
    bool value,
    ValueChanged<bool> change,
  ) => MergeSemantics(
    child: _tile(
      icon,
      label,
      Switch(
        value: value,
        onChanged: change,
        activeTrackColor: p.button,
        activeThumbColor: Colors.white,
      ),
      note: note,
      tap: () => change(!value),
    ),
  );

  Widget _pick(
    BuildContext context,
    IconData icon,
    String label,
    List<String> choices,
    int index,
    ValueChanged<int> choose,
  ) => _tile(
    icon,
    label,
    Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _text(choices[index], size: 15, color: p.accent),
        Icon(Icons.chevron_right_rounded, color: p.accent),
      ],
    ),
    needed: 301,
    tap: () async {
      final next = await showModalBottomSheet<int>(
        context: context,
        showDragHandle: true,
        backgroundColor: p.card,
        builder: (sheet) => SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _text(label, size: 21),
                for (var i = 0; i < choices.length; i++)
                  ListTile(
                    title: _text(choices[i]),
                    selected: i == index,
                    trailing: Icon(
                      i == index ? Icons.check_circle : Icons.circle_outlined,
                      color: p.accent,
                    ),
                    onTap: () => Navigator.pop(sheet, i),
                  ),
              ],
            ),
          ),
        ),
      );
      if (next != null) choose(next);
    },
  );

  Widget _clock(BuildContext context, bool use24) {
    final on = p.clock24 == use24;
    return Semantics(
      checked: on,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: on ? p.tint : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: () => _set(context, (p) => p.clock24 = use24),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Icon(
                  on ? Icons.radio_button_checked : Icons.radio_button_off,
                  color: p.accent,
                  size: 26,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _text(
                    use24 ? '24-hour  (14:30)' : '12-hour  (2:30 PM)',
                    size: 16,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _account(BuildContext context, bool delete) async {
    final label = delete ? 'Delete account' : 'Log out';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        backgroundColor: p.card,
        scrollable: true,
        title: _text('$label?', size: 21),
        content: _text(
          delete
              ? 'This will permanently delete your local account, '
                    'saved personal information, reminders and settings.'
              : 'Are you sure you want to log out? '
                    'Your saved data will remain on this device. '
                    'Unsaved changes may be lost.',
          muted: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: _text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: delete ? const Color(0xFFB51635) : p.button,
            ),
            onPressed: () => Navigator.pop(dialog, true),
            child: _text(label, color: Colors.white),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    try {
      if (delete) {
        await AuthService.instance.deleteAccount();

        await SettingsService.instance.resetAfterAccountDeleted();
      } else {
        await AuthService.instance.logout();
      }

      if (!context.mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    } catch (_) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            delete
                ? 'Unable to delete account. Please try again.'
                : 'Unable to log out. Please try again.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => MiraDisplay(
    builder: (context) => Scaffold(
      backgroundColor: p.page,
      bottomNavigationBar: _MiraNav(home: home, add: add, settings: null),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 13, 16, 25),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: p.tint,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    Icons.settings_rounded,
                    size: 30,
                    color: p.accent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _text('Settings', size: 28),
                      _text(
                        'Make MIRA comfortable for you',
                        muted: true,
                        size: 15,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (p.storageError)
              _text(
                'Preferences are available for this session only.',
                color: p.danger,
              ),
            _group('Accessibility', [
              _tile(
                Icons.text_fields_rounded,
                'Font size',
                SizedBox(
                  width: 179,
                  child: _segments(
                    ['Small', 'Medium', 'Large'],
                    p.font,
                    (i) => _set(context, (p) => p.font = i),
                    font: true,
                  ),
                ),
                needed: 310,
              ),
              _switch(
                Icons.contrast,
                'High contrast mode',
                'Make text and buttons easier to see',
                p.contrast,
                (v) => _set(context, (p) => p.contrast = v),
              ),
              _tile(
                Icons.palette_rounded,
                'Appearance',
                SizedBox(
                  width: 172,
                  child: _segments(
                    ['Light', 'Dark'],
                    p.dark ? 1 : 0,
                    (i) => _set(context, (p) => p.dark = i == 1),
                  ),
                ),
                needed: 334,
              ),
            ]),
            _group('Notifications & alarms', [
              _pick(
                context,
                Icons.notifications_rounded,
                'Alarm sound',
                MiraPreferences.sounds,
                p.sound,
                (i) => _set(context, (p) => p.sound = i),
              ),
              _pick(
                context,
                Icons.schedule_rounded,
                'Alarm duration',
                MiraPreferences.lengths,
                p.duration,
                (i) => _set(context, (p) => p.duration = i),
              ),
              _switch(
                Icons.alarm_rounded,
                'Keep reminder visible',
                'Show until marked completed',
                p.keep,
                (v) => _set(context, (p) => p.keep = v),
              ),
              _tile(
                Icons.volume_up_rounded,
                'Test alarm sound',
                Icon(Icons.play_arrow_rounded, color: p.accent),
                note: 'Plays the chosen sound for a few seconds',
                tap: () => _testSound(context),
              ),
            ]),
            const SizedBox(height: 6),
            _text(
              'Changes apply to the next reminder alarm.',
              size: 13,
              muted: true,
            ),
            _group('Time format', [
              _clock(context, false),
              _clock(context, true),
            ], 'Select your preferred time format'),
            _group('Account', [
              _tile(
                Icons.logout_rounded,
                'Log out',
                Icon(Icons.chevron_right, color: p.accent),
                tap: () => _account(context, false),
              ),
              _tile(
                Icons.delete_outline_rounded,
                'Delete account',
                Icon(Icons.chevron_right, color: p.danger),
                red: true,
                tap: () => _account(context, true),
              ),
            ]),
          ],
        ),
      ),
    ),
  );
}

class _MiraNav extends StatelessWidget {
  const _MiraNav({
    required this.home,
    required this.add,
    required this.settings,
  });
  final VoidCallback home, add;
  final VoidCallback? settings;

  Widget _tab(IconData icon, String label, bool active, VoidCallback? tap) {
    final color = active ? miraPrefs.accent : miraPrefs.muted;
    return Expanded(
      child: Semantics(
        selected: active,
        button: true,
        child: InkWell(
          onTap: tap,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 28),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
              const SizedBox(height: 3),
              Container(
                width: 44,
                height: 3,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(3),
                  color: active ? color : Colors.transparent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Material(
    color: miraPrefs.card,
    elevation: 12,
    borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            _tab(Icons.home_rounded, 'Home', settings != null, home),
            Expanded(
              flex: 2,
              child: FilledButton.icon(
                onPressed: add,
                style: FilledButton.styleFrom(
                  backgroundColor: miraPrefs.button,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 51),
                  padding: const EdgeInsets.symmetric(horizontal: 7),
                ),
                icon: const Icon(Icons.add_rounded, size: 24),
                label: const Text(
                  'Add Reminder',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
            ),
            _tab(
              Icons.settings_rounded,
              'Settings',
              settings == null,
              settings,
            ),
          ],
        ),
      ),
    ),
  );
}
