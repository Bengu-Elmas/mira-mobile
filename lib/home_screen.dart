import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'add_reminder_screen.dart';

const _ink = Color(0xFF190C40);
const _purple = Color(0xFF753AE6);
const _muted = Color(0xFF71668A);
const _art = 'assets/mira/';
const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = ['January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December'];
const _fullDays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _descriptions = ['Medicines and appointments', 'Meals and everyday habits', 'Walks, calls and social time'];
const _icons = ['home_health.png', 'home_routines.png', 'home_activities.png'];

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.displayName = 'Elif'});

  final String displayName;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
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
    const samples = [
      ['Morning medicine', 'Check appointment time', 'Evening medicine'],
      ['Breakfast', 'Drink water', 'Lunch', 'Afternoon snack', 'Dinner'],
      ['Morning walk', 'Call my daughter', 'Listen to music', 'Read a book'],
    ];
    const completedCounts = [2, 3, 1];
    for (var group = 0; group < samples.length; group++) {
      for (var i = 0; i < samples[group].length; i++) {
        final reminder = Reminder(name: samples[group][i],
          time: TimeOfDay(hour: 8 + i * 2, minute: 0), days: _weekdays.toSet(),
          category: reminderCategories[group], description: '');
        _reminders.add(reminder);
        if (i < completedCounts[group]) _done.add(reminder);
      }
    }
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      final next = DateTime.now();
      if (_now.millisecondsSinceEpoch ~/ 60000 != next.millisecondsSinceEpoch ~/ 60000) {
        setState(() => _now = next);
      }
    });
  }

  @override
  void dispose() {
    _clock.cancel();
    super.dispose();
  }

  String _format(TimeOfDay time) => MaterialLocalizations.of(context)
      .formatTimeOfDay(time, alwaysUse24HourFormat: _use24Hours);

  Future<void> _addReminder() async {
    final item = await Navigator.push<Reminder>(context,
      MaterialPageRoute<Reminder>(builder: (_) => const AddReminderScreen()));
    if (!mounted || item == null) return;
    setState(() => _reminders.add(item));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Reminder saved: ${item.name}')));
  }

  void _openCategory(String category) {
    final day = _day;
    final done = _done;
    final items = _reminders.where((r) => r.category == category &&
        r.days.contains(_weekdays[day.weekday - 1])).toList()
      ..sort((a, b) => (a.time.hour * 60 + a.time.minute)
          .compareTo(b.time.hour * 60 + b.time.minute));
    showModalBottomSheet<void>(
      context: context, showDragHandle: true, isScrollControlled: true,
      builder: (sheet) => StatefulBuilder(builder: (_, refresh) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheet).height * .72),
          child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
            Text(category, style: Theme.of(sheet).textTheme.titleLarge),
            for (final item in items)
              CheckboxListTile(
                title: Text(item.name), value: done.contains(item),
                subtitle: Text([_format(item.time), if (item.description.isNotEmpty) item.description].join(' · ')),
                onChanged: (value) {
                  setState(() { if (value == true) { done.add(item); } else { done.remove(item); } });
                  refresh(() {});
                }),
          ]),
        ),
      )),
    );
  }

  void _info() => showModalBottomSheet<void>(context: context, showDragHandle: true,
    builder: (sheet) => SafeArea(child: ListTile(
      leading: const Icon(Icons.badge_outlined), title: const Text('My Information'),
      subtitle: Text('Name: ${widget.displayName}'),
      trailing: IconButton(tooltip: 'Close', icon: const Icon(Icons.close),
        onPressed: () => Navigator.pop(sheet)),
    )));

  void _settings() => showModalBottomSheet<void>(context: context, showDragHandle: true,
    builder: (_) => StatefulBuilder(builder: (_, refresh) => SafeArea(
      child: SwitchListTile(title: const Text('24-hour clock'), value: _use24Hours,
        onChanged: (value) {
          setState(() => _use24Hours = value);
          refresh(() {});
        }),
    )));

  @override
  Widget build(BuildContext context) {
    final today = _reminders.where((r) => r.days.contains(_weekdays[_now.weekday - 1])).toList();
    final greeting = _now.hour < 12 ? 'Good morning' : _now.hour < 18 ? 'Good afternoon' : 'Good evening';
    final u = (MediaQuery.sizeOf(context).width / 513).clamp(.63, .90).toDouble();
    return Scaffold(
      backgroundColor: const Color(0xFFFDFCFD),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(color: Color(0xFFFBF9FE),
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
          boxShadow: [BoxShadow(color: Color(0x147350A8), blurRadius: 18, offset: Offset(0,-4))]),
        child: SafeArea(top: false, child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(children: [
            Expanded(child: Semantics(selected: true, child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.home_rounded, color: _purple, size: 29),
              const Text('Home', style: TextStyle(color: _purple, fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              Container(width: 44, height: 3, decoration: BoxDecoration(color: _purple, borderRadius: BorderRadius.circular(3))),
            ]))),
            Flexible(flex: 2, child: FilledButton.icon(onPressed: _addReminder,
              style: FilledButton.styleFrom(backgroundColor: _purple, foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12), minimumSize: const Size.fromHeight(48)),
              icon: const Icon(Icons.add, size: 25),
              label: const Text('Add Reminder', textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w600)))),
            Expanded(child: TextButton(onPressed: _settings, child: const Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.settings_rounded, color: _muted, size: 26),
              Text('Settings', style: TextStyle(color: _muted)),
            ]))),
          ]),
        )),
      ),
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
              Text('$greeting, ${widget.displayName}', style: TextStyle(fontSize: 31*u,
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
          Image.asset('$_art${_icons[index]}', width: 88*u, height: 90*u,
            excludeFromSemantics: true),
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
