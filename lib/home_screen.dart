import 'dart:async';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'add_reminder_screen.dart';

part 'reminder_list_screen.dart';
part 'my_info_screen.dart';

const _ink = Color(0xFF190C40);
const _purple = Color(0xFF753AE6);
const _muted = Color(0xFF71668A);
const _art = 'assets/mira/';
const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = ['January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December'];
const _fullDays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _descriptions = ['Medicines and appointments', 'Meals and everyday habits', 'Walks, calls and social time'];


void _success(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..removeCurrentSnackBar()
    ..showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 4),
      backgroundColor: const Color(0xFF402276),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      content: Row(children: [
        const Icon(Icons.check_circle_rounded, size: 28, color: Colors.white),
        const SizedBox(width: 12),
        Expanded(child: Text(message, style: const TextStyle(
          color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600))),
      ]),
    ));
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.displayName = 'Elif'});

  final String displayName;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _revision = ValueNotifier<int>(0);

  void _change(VoidCallback change) {
    if (!mounted) return;
    setState(change);
    _revision.value++;
  }

  late DateTime _now;
  late Timer _clock;
  bool _use24Hours = false;
  final List<Reminder> _reminders = [];
  // Each date has its own completion set, including for recurring reminders.
  final Map<DateTime, Set<Reminder>> _completed = {};

  DateTime get _day => DateTime(_now.year, _now.month, _now.day);
  Set<Reminder> get _done => _completed.putIfAbsent(_day, () => <Reminder>{});

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    _profile = _sampleInfo(widget.displayName);
    const samples = [
      ['Take Donepezil', 'Take Metoprolol', 'Take Atorvastatin'],
      ['Breakfast', 'Drink water', 'Lunch', 'Afternoon snack', 'Dinner'],
      ['Morning walk', 'Call my daughter', 'Listen to music', 'Read a book'],
    ];
    const completedCounts = [2, 3, 1];
    for (var group = 0; group < samples.length; group++) {
      for (var i = 0; i < samples[group].length; i++) {
        final reminder = Reminder(name: samples[group][i],
          time: TimeOfDay(hour: group == 0 ? [9, 9, 21][i] : 8 + i * 2, minute: 0), days: _weekdays.toSet(),
          category: reminderCategories[group], description: group == 0 ? ['5 mg', '25 mg', '20 mg'][i] : '');
        _reminders.add(reminder);
        if (group == 0) _medications.add(reminder);
        if (i < completedCounts[group]) _done.add(reminder);
      }
    }
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      final next = DateTime.now();
      if (_now.millisecondsSinceEpoch ~/ 60000 != next.millisecondsSinceEpoch ~/ 60000) {
        _change(() => _now = next);
      }
    });
  }

  @override
  void dispose() {
    _clock.cancel();
    _revision.dispose();
    super.dispose();
  }

  String _format(TimeOfDay time) => MaterialLocalizations.of(context)
      .formatTimeOfDay(time, alwaysUse24HourFormat: _use24Hours);

  void _goHome() {
    final home = ModalRoute.of(context);
    if (home != null) Navigator.of(context).popUntil((route) => route == home);
  }

  Future<void> _form({String? category, Reminder? original}) async {
    var deleted = false;
    final result = await Navigator.push<Reminder>(context,
      MaterialPageRoute<Reminder>(
        settings: RouteSettings(name: original == null ? '/create-reminder' : '/edit-reminder'),
        builder: (_) => AddReminderScreen(
          initialCategory: category, original: original, onHome: _goHome,
          use24Hours: _use24Hours,
          onDelete: original == null ? null : () => _change(() {
            deleted = _reminders.remove(original);
            _medications.remove(original);
            for (final day in _completed.values) {
              day.remove(original);
            }
          }),
        ),
      ),
    );
    if (!mounted) return;
    if (deleted) {
      _success(context, 'Reminder deleted successfully.');
      return;
    }
    if (result == null) return;
    _change(() {
      if (original == null) {
        _reminders.add(result);
      } else {
        final index = _reminders.indexOf(original);
        if (index < 0) return;
        _reminders[index] = result;
        if (_medications.remove(original) && result.category == reminderCategories.first) {
          _medications.add(result);
        }
        for (final day in _completed.values) {
          if (day.remove(original)) day.add(result);
        }
      }
    });
    _success(context, original == null
        ? 'Reminder added successfully.'
        : 'Reminder updated successfully.');
  }

  void _openCategory(String category) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ValueListenableBuilder<int>(
        valueListenable: _revision,
        builder: (_, version, child) {
          final items = _reminders.where((r) => r.category == category).toList()
            ..sort((a, b) {
              final order = (a.time.hour * 60 + a.time.minute)
                  .compareTo(b.time.hour * 60 + b.time.minute);
              return order != 0 ? order : a.name.compareTo(b.name);
            });
          return _ReminderListScreen(
            category: category, items: items, date: _day, done: _done,
            format: _format, bar: _bottomBar(category),
            onEdit: (item) => _form(original: item),
            onToggle: (item) => _change(() {
              if (!_done.remove(item)) _done.add(item);
            }),
          );
        },
      ),
    ));
  }

  late Map<String, String> _profile;
  final _medications = <Reminder>{};
  String get firstName => _profile['Full name']!.trim().split(RegExp(r'\s+')).first;

  void _info() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => _MyInfoScreen(
        profile: _profile,
        medications: _medications,
        health: _reminders.where((r) => r.category == reminderCategories.first).toList()
          ..sort((a, b) => (60 * a.time.hour + a.time.minute)
              .compareTo(60 * b.time.hour + b.time.minute)),
        format: _format,
        onSave: (data, selected) => _change(() {
          _profile = data;
          _medications
            ..clear()
            ..addAll(selected);
        }),
      ),
    ));
  }

  void _settings() => showModalBottomSheet<void>(context: context, showDragHandle: true,
    builder: (_) => StatefulBuilder(builder: (_, refresh) => SafeArea(
      child: SwitchListTile(title: const Text('24-hour clock'), value: _use24Hours,
        onChanged: (value) {
          _change(() => _use24Hours = value);
          refresh(() {});
        }),
    )));

  Widget _bottomBar([String? category]) => DecoratedBox(
        decoration: const BoxDecoration(color: Color(0xFFFBF9FE),
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
          boxShadow: [BoxShadow(color: Color(0x147350A8), blurRadius: 18, offset: Offset(0,-4))]),
        child: SafeArea(top: false, child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(children: [
            Expanded(child: InkWell(onTap: category == null ? null : _goHome, child: Semantics(selected: true, child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.home_rounded, color: _purple, size: 29),
              const Text('Home', style: TextStyle(color: _purple, fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              Container(width: 44, height: 3, decoration: BoxDecoration(color: _purple, borderRadius: BorderRadius.circular(3))),
            ])))),
            Flexible(flex: 2, child: FilledButton.icon(onPressed: () => _form(category: category),
              style: FilledButton.styleFrom(backgroundColor: _purple, foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12), minimumSize: const Size.fromHeight(48)),
              icon: const Icon(Icons.add, size: 25),
              label: const Text('Add Reminder', textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w600)))),
            Expanded(child: TextButton(style: TextButton.styleFrom(padding: EdgeInsets.zero), onPressed: _settings, child: const Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.settings_rounded, color: _muted, size: 26),
              Text('Settings', style: TextStyle(color: _muted)),
            ]))),
          ]),
        )),
      );

  @override
  Widget build(BuildContext context) {
    final today = _reminders.where((r) => r.days.contains(_weekdays[_now.weekday - 1])).toList();
    final greeting = _now.hour < 12 ? 'Good morning' : _now.hour < 18 ? 'Good afternoon' : 'Good evening';
    final u = (MediaQuery.sizeOf(context).width / 513).clamp(.63, .90).toDouble();
    return Scaffold(
      backgroundColor: const Color(0xFFFDFCFD),
      bottomNavigationBar: _bottomBar(),
      body: SafeArea(bottom: false, child: ListView(
        padding: EdgeInsets.fromLTRB(20*u, 20*u, 20*u, 28*u),
        children: [
          Row(children: [
            SvgPicture.asset('${_art}logo.svg', width: 66*u, height: 66*u, excludeFromSemantics: true),
            SizedBox(width: 10*u),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('MIRA', style: TextStyle(fontSize: 46*u, height: 1, fontWeight: FontWeight.w800, color: _ink)),
              Text('Mind & Recall Assistant', style: TextStyle(fontSize: 16*u, color: _muted)),
            ])),
            OutlinedButton.icon(onPressed: _info,
              icon: Icon(Icons.badge_outlined, size: 32*u), label: const Text('My Info'),
              style: OutlinedButton.styleFrom(backgroundColor: const Color(0xFFF1EBFB), foregroundColor: _ink,
                minimumSize: Size(0, 60*u), padding: EdgeInsets.symmetric(horizontal: 17*u),
                textStyle: TextStyle(fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
                  fontSize: 19*u, fontWeight: FontWeight.w700),
                side: const BorderSide(color: Color(0xFFD8CBE6)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(21*u)))),
          ]),
          SizedBox(height: 18*u),
          Container(
            constraints: BoxConstraints(minHeight: 207*u),
            padding: EdgeInsets.symmetric(horizontal: 19*u, vertical: 20*u),
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(17*u),
              image: const DecorationImage(image: AssetImage('${_art}home_landscape.png'), fit: BoxFit.fill)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text('$greeting, $firstName', style: TextStyle(fontSize: 31*u,
                height: 1.15, fontWeight: FontWeight.w700, color: _ink)),
              SizedBox(height: 6*u),
              Text('${_fullDays[_now.weekday-1]}, ${_now.day} ${_months[_now.month-1]}',
                style: TextStyle(fontSize: 20*u, color: _muted)),
              SizedBox(height: 12*u),
              Text(_format(TimeOfDay.fromDateTime(_now)), style: TextStyle(fontSize: 39*u,
                height: 1.15, fontWeight: FontWeight.w800, color: _ink)),
              SizedBox(height: 7*u),
              Text('One step at a time 💜', style: TextStyle(fontSize: 19*u, color: _muted)),
            ]),
          ),
          SizedBox(height: 25*u),
          Padding(padding: EdgeInsets.symmetric(horizontal: 4*u), child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Today’s plan', style: TextStyle(color: _ink, fontSize: 33*u, height: 1.2, fontWeight: FontWeight.w700)),
            SizedBox(height: 4*u),
            Text('${today.where(_done.contains).length} of ${today.length} tasks completed today',
              style: TextStyle(color: _muted, fontSize: 19*u)),
          ])),
          SizedBox(height: 16*u),
          for (var i = 0; i < reminderCategories.length; i++)
            _PlanCard(index: i, unit: u,
              total: today.where((r) => r.category == reminderCategories[i]).length,
              complete: today.where((r) => r.category == reminderCategories[i] && _done.contains(r)).length,
              onTap: () => _openCategory(reminderCategories[i])),
        ],
      )),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.index, required this.unit, required this.total,
    required this.complete, required this.onTap});
  final int index, total, complete;
  final double unit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final u = unit;
    return Padding(padding: EdgeInsets.only(bottom: 12*u), child: Material(
      color: Colors.white, elevation: 2, shadowColor: const Color(0x26634A91),
      borderRadius: BorderRadius.circular(18*u), clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: Container(
        constraints: BoxConstraints(minHeight: 136*u),
        padding: EdgeInsets.symmetric(horizontal: 17*u, vertical: 13*u),
        child: Row(children: [
          _CategoryLogo(index, size: 88 * u),
          SizedBox(width: 17*u),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(reminderCategories[index], style: TextStyle(color: _ink, fontSize: 19*u, height: 1.16, fontWeight: FontWeight.w700)),
            SizedBox(height: 6*u),
            Text(_descriptions[index], style: TextStyle(color: _muted, fontSize: 17*u, height: 1.22)),
          ])),
          SizedBox(width: 11*u),
          SizedBox.square(dimension: 78*u, child: Stack(alignment: Alignment.center, children: [
            Positioned.fill(child: CircularProgressIndicator(
              value: total == 0 ? 0 : complete/total, strokeWidth: 8*u,
              strokeCap: StrokeCap.round, color: _purple, backgroundColor: const Color(0xFFECE2FA))),
            Text('$complete/$total', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 21*u, color: _ink)),
          ])),
          SizedBox(width: 12*u),
          Icon(Icons.chevron_right_rounded, size: 22*u, color: _muted),
        ]),
      )),
    ));
  }
}

class _CategoryLogo extends StatelessWidget {
  const _CategoryLogo(this.index, {required this.size});

  final int index;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _CategoryPainter(index)),
    );
  }
}

class _CategoryPainter extends CustomPainter {
  const _CategoryPainter(this.index);
  final int index;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 64, size.height / 64);
    final violet = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF9865F8), Color(0xFF642BDB), Color(0xFF48169E)],
      ).createShader(const Rect.fromLTWH(9, 7, 46, 49));
    final white = Paint()..color = Colors.white;
    void box(double x, double y, double w, double h, double r, Paint paint) {
      canvas.drawRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, w, h), Radius.circular(r)), paint);
    }

    box(0, 0, 64, 64, 13, Paint()..color = const Color(0xFFF0EAFC));
    if (index == 0) {
      // Medicine bottle and a two-tone capsule.
      box(17, 9, 26, 8, 2.5, violet);
      box(13, 20, 34, 31, 5, violet);
      box(20, 33, 18, 5, 1.4, white);
      box(26.5, 26.5, 5, 18, 1.4, white);
      canvas.save();
      canvas.translate(45, 46);
      canvas.rotate(-.72);
      box(-14, -7.5, 28, 15, 7.5, Paint()..color = const Color(0xFFF0EAFC));
      box(-12, -6, 24, 12, 6, Paint()..shader = const LinearGradient(
        colors: [Color(0xFF6225CE), Color(0xFF8042E6), Colors.white, Color(0xFFE5D6FF)],
        stops: [0, .5, .5, 1],
      ).createShader(const Rect.fromLTWH(-12, -6, 24, 12)));
      canvas.restore();
    } else if (index == 1) {
      final roof = Path()..moveTo(10, 31)..lineTo(32, 11)..lineTo(54, 31);
      canvas.drawPath(roof, Paint()
        ..shader = violet.shader
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 6);
      final house = Path()
        ..moveTo(15, 32)..lineTo(32, 17)..lineTo(49, 32)
        ..lineTo(49, 49)..quadraticBezierTo(49, 53, 45, 53)
        ..lineTo(38, 53)..lineTo(38, 40)..quadraticBezierTo(38, 37, 35, 37)
        ..lineTo(29, 37)..quadraticBezierTo(26, 37, 26, 40)
        ..lineTo(26, 53)..lineTo(19, 53)..quadraticBezierTo(15, 53, 15, 49)
        ..close();
      canvas.drawPath(house, violet);
    } else {
      box(19, 8, 29, 20, 10, violet);
      canvas.drawPath(Path()..moveTo(27, 25)..lineTo(25, 32)
        ..lineTo(36, 26)..close(), violet);
      for (final x in [27.0, 33.5, 40.0]) {
        canvas.drawCircle(Offset(x, 18), 1.65, white);
      }
      for (final x in [19.0, 45.0]) {
        canvas.drawCircle(Offset(x, 36), 5.8, violet);
        canvas.drawPath(Path()
          ..moveTo(x - 11, 51)..quadraticBezierTo(x - 11, 44, x, 44)
          ..quadraticBezierTo(x + 11, 44, x + 11, 51)
          ..quadraticBezierTo(x + 11, 54, x + 8, 54)
          ..lineTo(x - 8, 54)..quadraticBezierTo(x - 11, 54, x - 11, 51)
          ..close(), violet);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CategoryPainter oldDelegate) => index != oldDelegate.index;
}
