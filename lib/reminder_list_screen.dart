part of 'home_screen.dart';

class _ReminderListScreen extends StatelessWidget {
  const _ReminderListScreen({
    required this.category, required this.items, required this.date,
    required this.done, required this.format, required this.bar,
    required this.onEdit, required this.onToggle,
  });

  final String category;
  final List<Reminder> items;
  final DateTime date;
  final Set<Reminder> done;
  final String Function(TimeOfDay) format;
  final Widget bar;
  final ValueChanged<Reminder> onEdit, onToggle;

  static TextStyle get _title => TextStyle(
    color: _ink, fontSize: 22, fontWeight: FontWeight.w700, height: 1.2,
  );

  Widget _progress(int index, int count, int total) {
    return Container(
      padding: const EdgeInsets.fromLTRB(15, 16, 15, 17),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        gradient: LinearGradient(
          colors: [miraPrefs.tint, (miraPrefs.dark ? Color(0xFF392952) : Color(0xFFEAE4FC))],
        ),
        boxShadow: const [BoxShadow(color: Color(0x126445A8), blurRadius: 15)],
      ),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${_fullDays[date.weekday - 1]}, ${date.day} ${_months[date.month - 1]}',
            style: TextStyle(color: _muted, fontSize: 13)),
          const SizedBox(height: 10),
          Row(children: [
            _CategoryLogo(index, size: 56),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Today’s progress', style: TextStyle(
                color: _ink, fontSize: 18, fontWeight: FontWeight.w700, height: 1.2)),
              const SizedBox(height: 5),
              Text('$count of $total reminders completed',
                style: TextStyle(color: _muted, fontSize: 12)),
            ])),
          ]),
        ])),
        const SizedBox(width: 9),
        SizedBox.square(dimension: 66, child: Stack(alignment: Alignment.center, children: [
          Positioned.fill(child: CircularProgressIndicator(
            strokeWidth: 8, strokeCap: StrokeCap.round,
            color: _purple, backgroundColor: miraPrefs.tint,
            value: total == 0 ? 0 : count / total,
          )),
          Padding(padding: const EdgeInsets.all(6), child: FittedBox(
            fit: BoxFit.scaleDown, child: Text('$count/$total',
              style: TextStyle(color: _ink, fontSize: 18, fontWeight: FontWeight.w700)))),
        ])),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => MiraDisplay(builder: _content);

  Widget _content(BuildContext context) {
    final index = reminderCategories.indexOf(category);
    bool due(Reminder r) => r.days.contains(_weekdays[date.weekday - 1]);
    final today = items.where(due).toList();
    final later = items.where((r) => !due(r)).toList();
    Widget card(Reminder r) => _ReminderCard(
      item: r, group: index, time: format(r.time),
      completed: due(r) && done.contains(r),
      edit: () => onEdit(r), toggle: due(r) ? () => onToggle(r) : null,
    );
    return Scaffold(
      backgroundColor: miraPrefs.page,
      bottomNavigationBar: bar,
      body: SafeArea(bottom: false, child: ListView(
        padding: const EdgeInsets.fromLTRB(15, 8, 15, 26),
        children: [
          Row(children: [
            IconButton(tooltip: 'Back', onPressed: () => Navigator.pop(context),
              padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 32),
              icon: Icon(Icons.arrow_back_ios_new_rounded, color: _purple, size: 21)),
            Material(color: miraPrefs.tint, borderRadius: BorderRadius.circular(9),
              child: IconButton(tooltip: 'Home', onPressed: () => Navigator.pop(context),
                icon: Icon(Icons.home_outlined, size: 26, color: miraPrefs.ink))),
            const SizedBox(width: 12),
            Expanded(child: Text(category, style: _title)),
          ]),
          const SizedBox(height: 11),
          _progress(index, today.where(done.contains).length, today.length),
          const SizedBox(height: 22),
          Text('Today’s reminders', style: _title),
          const SizedBox(height: 12),
          if (today.isEmpty)
            Padding(padding: EdgeInsets.symmetric(vertical: 20),
              child: Text('No reminders scheduled for today.',
                textAlign: TextAlign.center, style: TextStyle(color: _muted))),
          ...today.map(card),
          if (later.isNotEmpty) ...[
            const SizedBox(height: 15),
            Text('Other days', style: _title),
            const SizedBox(height: 12),
            ...later.map(card),
          ],
        ],
      )),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  const _ReminderCard({
    required this.item, required this.group, required this.time,
    required this.completed, required this.edit, required this.toggle,
  });
  final Reminder item;
  final int group;
  final String time;
  final bool completed;
  final VoidCallback edit;
  final VoidCallback? toggle;

  Widget _symbol() {
    final name = item.name.toLowerCase();
    final icon = group == 1
        ? (name.contains('water') ? Icons.water_drop_rounded : Icons.restaurant_rounded)
        : name.contains('walk') ? Icons.directions_walk_rounded
        : name.contains('call') ? Icons.phone_rounded
        : name.contains('music') ? Icons.music_note_rounded
        : name.contains('book') ? Icons.menu_book_rounded : Icons.forum_rounded;
    return Container(
      width: 58, height: 58, alignment: Alignment.center,
      decoration: BoxDecoration(color: miraPrefs.tint,
        borderRadius: BorderRadius.circular(9)),
      child: group != 0 ? Icon(icon, size: 33, color: _purple)
          : Transform.rotate(angle: -.785398, child: Container(
              width: 40, height: 19,
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFF6132D0), width: 2),
                borderRadius: BorderRadius.circular(16),
                gradient: const LinearGradient(
                  colors: [Colors.white, Colors.white, Color(0xFF6027DE), Color(0xFF9964FA)],
                  stops: [0, .49, .5, 1],
                ),
              ),
            )),
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = toggle != null;
    final status = !today ? 'Scheduled' : completed ? 'Completed' : 'Upcoming';
    final detail = [if (item.description.isNotEmpty) item.description, time].join(' · ');
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(12, 5, 8, 5),
      decoration: BoxDecoration(
        color: completed ? (miraPrefs.dark ? Color(0xFF392952) : Color(0xFFEBE2FF)) : miraPrefs.card,
        border: Border.all(
          color: completed ? miraPrefs.edge : miraPrefs.edge,
          width: 1.3,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Color(0x164C2A81), blurRadius: 7, offset: Offset(0, 3))],
      ),
      child: Row(children: [
        _symbol(),
        const SizedBox(width: 13),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(item.name, style: TextStyle(
            color: _ink, fontWeight: FontWeight.w700, fontSize: 16, height: 1.25)),
          const SizedBox(height: 5),
          Text(detail, style: TextStyle(color: miraPrefs.muted, fontSize: 13)),
          if (!completed) ...[
            const SizedBox(height: 12),
            Row(children: [
              Icon(today ? Icons.notifications_rounded : Icons.repeat_rounded,
                color: _purple, size: 17),
              const SizedBox(width: 4),
              Expanded(child: Text(today ? 'Reminder set for $time'
                  : _weekdays.where(item.days.contains).join(' · '),
                style: TextStyle(color: miraPrefs.muted, fontSize: 11))),
            ]),
          ],
        ])),
        const SizedBox(width: 5),
        SizedBox(width: 80, child: Column(children: [
          if (today)
            Semantics(checked: completed, label: item.name, child: IconButton(
              tooltip: completed ? 'Mark incomplete' : 'Mark completed',
              onPressed: toggle, padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 44),
              icon: Icon(completed ? Icons.check_circle_rounded : Icons.circle_outlined,
                color: completed ? _purple : miraPrefs.accent, size: 34),
            )),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(color: miraPrefs.tint,
              borderRadius: BorderRadius.circular(16)),
            child: Text(status, textAlign: TextAlign.center,
              style: TextStyle(color: miraPrefs.accent, fontSize: 10, fontWeight: FontWeight.w600)),
          ),
          OutlinedButton.icon(
            onPressed: edit, icon: const Icon(Icons.edit_rounded, size: 16),
            label: const Text('Edit', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(72, 29), foregroundColor: miraPrefs.accent,
              backgroundColor: miraPrefs.card,
              side: BorderSide(color: miraPrefs.edge),
              padding: const EdgeInsets.symmetric(horizontal: 5),
            ),
          ),
        ])),
      ]),
    );
  }
}
