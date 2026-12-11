part of 'home_screen.dart';

int _ageAt(DateTime birth, DateTime today) {
  final beforeBirthday = today.month < birth.month ||
      (today.month == birth.month && today.day < birth.day);
  return today.year - birth.year - (beforeBirthday ? 1 : 0);
}

typedef _SaveInfo = Future<void> Function(Map<String, String>, Set<Reminder>);

Map<String, String> _emptyInfo(String name) => {
  'Full name': name.trim(), 'Age': '', 'Gender': '', 'Address': '',
  'Name 1': '', 'Relationship 1': '', 'Phone 1': '',
  'Name 2': '', 'Relationship 2': '', 'Phone 2': '',
  'Conditions': '', 'Drug allergy': '', 'Food allergy': '',
  'Hearing loss': '', 'Eyesight': '', 'Right eye': '', 'Left eye': '',
};

Color get _infoBlue => miraPrefs.accent;
Color get _infoLine => miraPrefs.edge;
Color get _infoTint => miraPrefs.tint;
Color get _infoRed => miraPrefs.danger;
TextStyle get _infoBold => TextStyle(fontSize: 17, height: 1.25, fontWeight: FontWeight.w700, color: _ink);
TextStyle get _infoSmall => TextStyle(fontSize: 14, color: miraPrefs.muted, height: 1.4);

Widget _infoHeading(String title) => Padding(
  padding: const EdgeInsets.only(top: 17, bottom: 8),
  child: Text(title, style: _infoBold.copyWith(fontSize: 19)),
);

Widget _infoCard(Widget child, {bool emergency = false, bool profile = false}) {
  return Container(
    padding: const EdgeInsets.all(11),
    decoration: BoxDecoration(
      color: emergency ? miraPrefs.warning : miraPrefs.card,
      gradient: profile ? LinearGradient(
        begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [miraPrefs.tint, (miraPrefs.dark ? Color(0xFF392952) : Color(0xFFE8DEFF))]) : null,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: emergency ? const Color(0xFFF2C6CE) : _infoLine),
      boxShadow: const [BoxShadow(color: Color(0x09462684), blurRadius: 8, offset: Offset(0, 2))],
    ),
    child: child,
  );
}

Widget _infoIcon(IconData icon, {bool red = false}) => Container(
  height: 50, width: 50,
  decoration: BoxDecoration(
    color: red ? miraPrefs.warning : _infoTint,
    borderRadius: BorderRadius.circular(9),
  ),
  child: Icon(icon, size: 33, color: red ? _infoRed : _infoBlue),
);

class _MyInfoScreen extends StatefulWidget {
  const _MyInfoScreen({required this.profile, required this.medications,
    required this.health, required this.format, required this.onSave});
  final Map<String, String> profile;
  final Set<Reminder> medications;
  final List<Reminder> health;
  final String Function(TimeOfDay) format;
  final _SaveInfo onSave;

  @override
  State<_MyInfoScreen> createState() => _MyInfoState();
}

class _MyInfoState extends State<_MyInfoScreen> {
  late Map<String, String> data;
  late Set<Reminder> selected;

  @override
  void initState() {
    super.initState();
    data = widget.profile;
    selected = {...widget.medications};
  }

  String field(String key) => data[key]!.isEmpty ? '—' : data[key]!;

  Future<void> _edit() async {
    final result = await Navigator.of(context).push<_InfoDraft>(
      MaterialPageRoute<_InfoDraft>(builder: (_) => _EditInfo(
        onSave: widget.onSave, values: data, selected: selected, health: widget.health, format: widget.format,
      )),
    );
    if (!mounted || result == null) return;
    setState(() {
      data = result.values;
      selected = result.selected;
    });
    _success(context, 'Personal information saved.');
  }

  Future<void> _copy() async {
    var notice = 'Address copied';
    try {
      await Clipboard.setData(ClipboardData(text: data['Address']!));
    } catch (_) {
      notice = 'Could not copy address';
    }
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(notice)));
    }
  }

  void _call(String name, String phone) {
    showDialog<void>(context: context, builder: (dialog) => AlertDialog(
      backgroundColor: miraPrefs.card,
      title: Text('Call preview', style: TextStyle(color: _ink)),
      content: Text('$name\n$phone\n\nDemo only. No call was placed.', style: TextStyle(color: _ink)),
      actions: [TextButton(onPressed: () => Navigator.pop(dialog), child: const Text('Close'))],
    ));
  }

  Widget _contact(int i) {
    final name = field('Name $i');
    final number = field('Phone $i');
    final first = name.split(RegExp(r'\s+')).first;
    return Padding(padding: const EdgeInsets.only(bottom: 10), child: _infoCard(
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          _infoIcon(Icons.person_rounded),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: _infoBold),
            Text(field('Relationship $i'), style: _infoSmall),
            Text(number, style: _infoSmall.copyWith(color: _infoBlue)),
          ])),
        ]),
        const SizedBox(height: 7),
        FilledButton.icon(
          style: _buttonStyle(_infoBlue),
          onPressed: () => _call(name, number),
          icon: const Icon(Icons.phone_rounded),
          label: Text('Call $first'),
        ),
      ]),
    ));
  }

  ButtonStyle _buttonStyle(Color color) => FilledButton.styleFrom(
    minimumSize: const Size(0, 46), backgroundColor: color == _infoRed ? const Color(0xFFB51635) : miraPrefs.button, foregroundColor: Colors.white,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
  );

  Widget _medicalHistory() => _infoCard(Column(children: [
    Row(children: [
      _infoIcon(Icons.medical_services_rounded),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Conditions', style: _infoSmall),
        Text(field('Conditions')),
      ])),
    ]),
    for (final key in ['Drug allergy', 'Food allergy', 'Hearing loss', 'Eyesight', 'Right eye', 'Left eye']) ...[
      Divider(height: 28, color: _infoLine),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(flex: 3, child: Text(key, style: _infoSmall)),
        const SizedBox(width: 9),
        Expanded(flex: 7, child: Text(
          (key == 'Right eye' || key == 'Left eye') && data[key]!.isNotEmpty
              ? '${field(key)} D' : field(key),
          style: TextStyle(fontSize: 16, color: _ink),
        )),
      ]),
    ],
    const SizedBox(height: 9),
  ]));

  Widget _medicine(Reminder item) {
    final name = item.name.replaceFirst(RegExp(r'^Take\s+', caseSensitive: false), '');
    final schedule = item.days.length == 7 ? 'Every day' : _weekdays.where(item.days.contains).join(', ');
    final detail = [if (item.description.isNotEmpty) item.description, schedule].join(' · ');
    return Padding(padding: const EdgeInsets.only(bottom: 9), child: _infoCard(Row(children: [
      Container(
        width: 52, height: 52, alignment: Alignment.center,
        decoration: BoxDecoration(color: _infoTint, borderRadius: BorderRadius.circular(10)),
        child: Transform.rotate(angle: -.785398, child: Container(
          width: 36, height: 17,
          decoration: BoxDecoration(
            border: Border.all(color: _infoBlue, width: 1.8),
            borderRadius: BorderRadius.circular(14),
            gradient: const LinearGradient(
              colors: [Colors.white, Colors.white, Color(0xFF6027DE), Color(0xFF9964FA)],
              stops: [0, .49, .5, 1],
            ),
          ),
        )),
      ),
      const SizedBox(width: 14),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(name, style: _infoBold),
        const SizedBox(height: 3),
        Text('$detail, ${widget.format(item.time)}', style: _infoSmall),
      ])),
    ])));
  }

  @override
  Widget build(BuildContext context) => MiraDisplay(builder: _content);

  Widget _content(BuildContext context) {
    return Scaffold(
      backgroundColor: miraPrefs.page,
      body: SafeArea(bottom: false, child: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(4, 7, 12, 6), child: Row(children: [
          IconButton(tooltip: 'Back', onPressed: () => Navigator.pop(context),
            icon: Icon(Icons.arrow_back_ios_new_rounded, size: 21, color: _infoBlue)),
          IconButton.filledTonal(tooltip: 'Home', onPressed: () => Navigator.pop(context),
            style: IconButton.styleFrom(backgroundColor: _infoTint, foregroundColor: _ink,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9))),
            icon: const Icon(Icons.home_outlined)),
          const SizedBox(width: 10),
          Expanded(child: Text('My Information', style: _infoBold.copyWith(fontSize: 20))),
          TextButton.icon(onPressed: _edit,
            style: TextButton.styleFrom(backgroundColor: _infoTint, foregroundColor: _infoBlue,
              padding: const EdgeInsets.symmetric(horizontal: 9),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            icon: const Icon(Icons.edit_outlined, size: 19), label: const Text('Edit')),
        ])),
        Expanded(child: SingleChildScrollView(child: Column(children: [
          Padding(padding: const EdgeInsets.fromLTRB(18, 6, 18, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('Important details about me', style: _infoSmall),
              const SizedBox(height: 9),
              _infoCard(Row(children: [
                const CircleAvatar(radius: 38, backgroundColor: Color(0xFFDCD0FA),
                  child: Icon(Icons.person_rounded, size: 70, color: Color(0xFF8560D9))),
                const SizedBox(width: 13),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('My name is', style: _infoSmall),
                  Text(data['Full name']!.isEmpty ? 'Tap Edit to add your name' : '${field("Full name")} 💜', style: _infoBold.copyWith(fontSize: 25)),
                  const SizedBox(height: 5),
                  Text('Age: ${field("Age")}  ·  Gender: ${field("Gender")}',
                    style: _infoBold.copyWith(fontSize: 14)),
                ])),
              ]), profile: true),
              _infoHeading('My home address'),
              _infoCard(Row(children: [
                _infoIcon(Icons.location_on_rounded),
                const SizedBox(width: 12),
                Expanded(child: SelectableText(field('Address'), style: _infoBold.copyWith(
                  fontSize: 16, fontWeight: FontWeight.w500))),
                IconButton(tooltip: 'Copy address', color: _infoBlue,
                  onPressed: data['Address']!.isEmpty ? null : _copy,
                  icon: const Icon(Icons.copy_rounded)),
              ])),
              _infoHeading('People I can call'),
              if (data['Name 1']!.isEmpty && data['Name 2']!.isEmpty)
                Padding(padding: const EdgeInsets.only(bottom: 12),
                  child: Text('Tap Edit to add a contact.', style: _infoSmall)),
              for (final i in [1, 2]) if (data['Name $i']!.isNotEmpty) _contact(i),
              _infoCard(Row(children: [
                _infoIcon(Icons.phone_in_talk_rounded, red: true),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Emergency Services', style: _infoBold.copyWith(fontSize: 14)),
                  Text('112', style: _infoBold.copyWith(fontSize: 23, color: _infoRed)),
                ])),
                FilledButton.icon(style: _buttonStyle(_infoRed),
                  onPressed: () => _call('Emergency Services', '112'),
                  icon: const Icon(Icons.phone_rounded, size: 19), label: const Text('Call 112')),
              ]), emergency: true),
              _infoHeading('Medical history'),
              _medicalHistory(),
              _infoHeading('Medications I take'),
              if (selected.isEmpty) Text('No medications selected.', style: _infoSmall),
              for (final item in widget.health) if (selected.contains(item)) _medicine(item),
            ]),
          ),
          SizedBox(height: 65 + MediaQuery.paddingOf(context).bottom,
            width: double.infinity, child: const CustomPaint(painter: _InfoWaves())),
        ]))),
      ])),
    );
  }
}

class _InfoWaves extends CustomPainter {
  const _InfoWaves();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final back = Path()
      ..moveTo(0, 8)
      ..cubicTo(w*.14, 10, w*.18, 56, w*.34, 45)
      ..cubicTo(w*.48, 34, w*.5, 17, w*.66, 37)
      ..cubicTo(w*.85, 61, w*.88, 24, w, 5)
      ..lineTo(w, h)..lineTo(0, h)..close();
    canvas.drawPath(back, Paint()..color = const Color(0xFFE9DCF8));
    final front = Path()
      ..moveTo(0, 25)
      ..cubicTo(w*.12, 22, w*.2, 63, w*.35, 51)
      ..cubicTo(w*.51, 39, w*.55, 22, w*.7, 43)
      ..cubicTo(w*.84, 60, w*.93, 19, w, 16)
      ..lineTo(w, h)..lineTo(0, h)..close();
    canvas.drawPath(front, Paint()..shader = const LinearGradient(
      begin: Alignment.topLeft, end: Alignment.bottomRight,
      colors: [Color(0xFFE4D3F7), Color(0xFFD5BCEF)],
    ).createShader(Offset.zero & size));
  }

  @override
  bool shouldRepaint(_InfoWaves oldDelegate) => false;
}

class _InfoDraft {
  const _InfoDraft(this.values, this.selected);
  final Map<String, String> values;
  final Set<Reminder> selected;
}

class _EditInfo extends StatefulWidget {
  final _SaveInfo onSave;
  const _EditInfo({required this.onSave, required this.values, required this.health,
    required this.selected, required this.format});
  final Map<String, String> values;
  final List<Reminder> health;
  final Set<Reminder> selected;
  final String Function(TimeOfDay) format;

  @override
  State<_EditInfo> createState() => _EditInfoState();
}

class _EditInfoState extends State<_EditInfo> {
  final _form = GlobalKey<FormState>();
  late final Map<String, String> draft;
  late final Set<Reminder> medications;

  @override
  void initState() {
    super.initState();
    draft = {...widget.values};
    medications = {...widget.selected};
  }

  bool get _changed =>
      draft.entries.any((entry) => widget.values[entry.key] != entry.value) ||
      medications.length != widget.selected.length ||
      !medications.containsAll(widget.selected);

  Future<void> _leave() async {
    if (_saving) return;
    if (_changed && !await confirmDiscardChanges(context)) return;
    if (mounted) Navigator.pop(context);
  }

  bool _saving = false;

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Check the highlighted fields above.')));
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.onSave(draft, medications);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to save. Please try again.')),
      );
      return;
    }
    if (mounted) Navigator.pop(context, _InfoDraft(draft, medications));
  }

  Widget _input(String key) {
    if (key == 'Age') {
      return ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text('Birth date: ${draft['Birth date']}'),
        subtitle: Text('Age: ${draft['Age']}'),
        trailing: const Icon(Icons.calendar_month),
        onTap: () async {
          final current = DateTime.parse(draft['Birth date']!);
          final now = DateTime.now();
          final date = await showDatePicker(
            context: context,
            initialDate: current,
            firstDate: DateTime(current.year < 1800 ? current.year : 1800),
            lastDate: now,
          );
          if (!mounted || date == null) return;
          setState(() {
            draft['Birth date'] = date.toIso8601String().split('T').first;
            draft['Age'] = _ageAt(date, now).toString();
          });
        },
      );
    }
    if (key == 'Gender') {
      return DropdownButtonFormField<String>(
        initialValue: draft[key],
        decoration: const InputDecoration(labelText: 'Gender'),
        items: [
          for (final value in ['Female', 'Male', 'Other'])
            DropdownMenuItem(value: value, child: Text(value)),
        ],
        onChanged: (value) {
          if (value != null) setState(() => draft[key] = value);
        },
      );
    }
    final eye = key == 'Right eye' || key == 'Left eye';
    final phone = key.startsWith('Phone');
    final multiline = key == 'Address' || key == 'Conditions';
    return Padding(padding: const EdgeInsets.only(bottom: 14), child: TextFormField(
      initialValue: draft[key],
      style: TextStyle(fontSize: 17, color: _ink),
      onChanged: (value) => setState(() {
        final text = value.trim();
        draft[key] = eye ? text.replaceFirst(RegExp(r'\s*[dD]$'), '') : text;
      }),
      keyboardType: phone ? TextInputType.phone : key == 'Age' ? TextInputType.number
          : multiline ? TextInputType.multiline : TextInputType.text,
      minLines: multiline ? 2 : 1, maxLines: multiline ? 4 : 1,
      decoration: InputDecoration(
        floatingLabelBehavior: FloatingLabelBehavior.always,
        labelStyle: TextStyle(fontSize: 19, color: miraPrefs.accent),
        suffixText: eye ? 'D' : null,
        labelText: key, filled: true, fillColor: miraPrefs.tint,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(11)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(11),
          borderSide: BorderSide(color: miraPrefs.edge)),
      ),
      validator: (raw) {
        final value = raw?.trim() ?? '';
        if (key == 'Full name' && value.isEmpty) return 'Enter your name.';
        if (eye && !MedicalInfoService.instance.isValidEyeValue(value)) {
          return 'Use a number like -2.00 or +1.25.';
        }
        if (key == 'Age' && value.isNotEmpty) {
          final age = int.tryParse(value);
          if (age == null || age < 0 || age > 130) return 'Check your age.';
        }
        for (final i in [1, 2]) {
          if (key == 'Name $i' || key == 'Phone $i') {
            final used = ['Name $i', 'Relationship $i', 'Phone $i']
                .any((k) => draft[k]!.isNotEmpty);
            if (used && value.isEmpty) return 'Enter a name and phone number.';
            if (phone && used && !RegExp(r'^\+?[0-9]{7,15}$')
                .hasMatch(value.replaceAll(RegExp(r'[\s()-]'), ''))) {
              return 'Check the phone number.';
            }
          }
        }
        return null;
      },
    ));
  }

  @override
  Widget build(BuildContext context) => MiraDisplay(builder: _content);

  Widget _content(BuildContext context) {
    return PopScope<_InfoDraft>(
      canPop: !_changed && !_saving,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        backgroundColor: miraPrefs.page,
        appBar: AppBar(leading: BackButton(onPressed: _leave), title: Text('Edit My Information', style: _infoBold),
          backgroundColor: miraPrefs.page, foregroundColor: _ink),
        body: AbsorbPointer(absorbing: _saving, child: SafeArea(top: false, child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 26),
          child: Form(key: _form, child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final key in draft.keys.where((key) => key != 'Birth date')) ...[
                if (key == 'Full name') _infoHeading('Personal details'),
                if (key == 'Name 1') _infoHeading('Contact 1'),
                if (key == 'Name 2') _infoHeading('Contact 2'),
                if (key == 'Conditions') _infoHeading('Medical history'),
                if (key == 'Eyesight') _infoHeading('Eyesight'),
                if (key == 'Right eye') Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text('Enter each eye’s prescription separately. Include the + or − sign. Leave it blank if you’re unsure.',
                    style: TextStyle(fontSize: 16, height: 1.4, color: _ink)),
                ),
                _input(key),
              ],
              _infoHeading('Medications I take'),
              Text('Choose which Medication & Health reminders to show here.',
                style: _infoSmall),
              for (final item in widget.health)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero, activeColor: _infoBlue,
                  title: Text(item.name), subtitle: Text(widget.format(item.time)),
                  value: medications.contains(item),
                  onChanged: (value) => setState(() {
                    if (value == true) {
                      medications.add(item);
                    } else {
                      medications.remove(item);
                    }
                  }),
                ),
              const SizedBox(height: 18),
              FilledButton.icon(onPressed: _save, icon: const Icon(Icons.check_rounded),
                label: Text(_saving ? 'Saving…' : 'Save Changes'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(54), backgroundColor: miraPrefs.button,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                )),
            ],
          )),
        ))),
      ),
    );
  }
}
