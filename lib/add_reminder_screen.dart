import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart' as cupertino;

class Reminder {
  const Reminder({required this.name, required this.time, required this.days,
    required this.category, required this.description});

  final String name;
  final TimeOfDay time;
  final Set<String> days;
  final String category;
  final String description;
}

const reminderCategories = [
  'Medication & Health',
  'Daily Routines',
  'Activities & Communication',
];

class AddReminderScreen extends StatefulWidget {
  const AddReminderScreen({super.key});

  @override
  State<AddReminderScreen> createState() => _AddReminderScreenState();
}
class _TimeWheel extends StatefulWidget {
  const _TimeWheel({
    required this.label,
    required this.values,
    required this.initialIndex,
    required this.onChanged,
    this.looping = false,
  });

  final String label;
  final List<String> values;
  final int initialIndex;
  final ValueChanged<int> onChanged;
  final bool looping;

  @override
  State<_TimeWheel> createState() => _TimeWheelState();
}

class _TimeWheelState extends State<_TimeWheel> {
  late int _selected;
  late final FixedExtentScrollController _controller;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialIndex;
    _controller = FixedExtentScrollController(initialItem: _selected);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.label,
      child: cupertino.CupertinoPicker(
        scrollController: _controller,
        itemExtent: 42,
        looping: widget.looping,
        selectionOverlay: const IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Color(0x186E38C9),
              borderRadius: BorderRadius.all(Radius.circular(9)),
            ),
          ),
        ),
        onSelectedItemChanged: (index) {
          setState(() => _selected = index);
          widget.onChanged(index);
        },
        children: [
          for (var i = 0; i < widget.values.length; i++)
            Center(
              child: Text(
                widget.values[i],
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontSize: i == _selected ? 24 : 18,
                  fontWeight: i == _selected
                      ? FontWeight.w700
                      : FontWeight.w500,
                  color: i == _selected
                      ? const Color(0xFF492291)
                      : const Color(0xFF8D7DA8),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AddReminderScreenState extends State<AddReminderScreen> {
  TimeOfDay? _selectedTime;
  static const _weekdays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
  final Set<String> _selectedDays = {};
  Future<void> _pickTime() async {
    final initial = _selectedTime ?? TimeOfDay.now();
    var draft = initial;
    const purple = Color(0xFF542BC4);
    const ink = Color(0xFF29105E);

    final picked = await showDialog<TimeOfDay>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: const Color(0xFFFAF7FF),
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 352),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEDE5FA),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.access_time_rounded, color: purple),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Select Time',
                          style: TextStyle(
                            color: ink,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        icon: const Icon(Icons.close_rounded, color: purple),
                        onPressed: () => Navigator.of(dialogContext).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 200,
                    child: Row(
                      children: [
                        Expanded(
                          child: _TimeWheel(
                            label: 'Hour',
                            values: List.generate(
                              12,
                                  (i) => (i + 1).toString().padLeft(2, '0'),
                            ),
                            initialIndex: (initial.hour + 11) % 12,
                            looping: true,
                            onChanged: (i) {
                              final hour = (i + 1) % 12;
                              final isPm = draft.hour >= 12;
                              draft = draft.replacing(hour: hour + (isPm ? 12 : 0));
                            },
                          ),
                        ),
                        const SizedBox(
                          width: 22,
                          child: Center(
                            child: Text(
                              ':',
                              style: TextStyle(
                                fontSize: 24,
                                height: 1,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF35166D),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: _TimeWheel(
                            label: 'Minute',
                            values: List.generate(60, (i) => i.toString().padLeft(2, '0')),
                            initialIndex: initial.minute,
                            looping: true,
                            onChanged: (i) => draft = draft.replacing(minute: i),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const VerticalDivider(width: 1, color: Color(0xFFE7E0EF)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _TimeWheel(
                            label: 'AM or PM',
                            values: const ['AM', 'PM'],
                            initialIndex: initial.hour < 12 ? 0 : 1,
                            onChanged: (i) {
                              draft = draft.replacing(hour: draft.hour % 12 + i * 12);
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(dialogContext).pop(),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            foregroundColor: purple,
                            side: const BorderSide(color: purple),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: () => Navigator.of(dialogContext).pop(draft),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            backgroundColor: purple,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text('Set Time'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (picked == null || !mounted) return;
    setState(() => _selectedTime = picked);
  }

  final _name = TextEditingController();
  final _description = TextEditingController();
  String? _category;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _chooseCategory() async {
    final result = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final name in reminderCategories)
            ListTile(
              title: Text(name),
              selected: name == _category,
              onTap: () => Navigator.pop(sheet, name),
            ),
        ]),
      ),
    );
    if (mounted && result != null) setState(() => _category = result);
  }

  void _save() {
    final name = _name.text.trim();
    final time = _selectedTime;
    final category = _category;
    final message = name.isEmpty ? 'Enter a reminder name.'
        : time == null ? 'Select a time.'
        : _selectedDays.isEmpty ? 'Select at least one repeat day.'
        : category == null ? 'Select a category.' : null;
    if (message != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
      return;
    }
    Navigator.pop(context, Reminder(
      name: name, time: time!, days: Set.unmodifiable(_selectedDays),
      category: category!, description: _description.text.trim(),
    ));
  }

  static const ink = Color(0xFF160F32);
  static const purple = Color(0xFF6332E8);
  static const fill = Color(0xFFF6F2FC);
  static const line = Color(0xFFDBD2E9);
  static const muted = Color(0xFF817398);

  Widget _label(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(title, style: const TextStyle(
      color: ink, fontSize: 16, fontWeight: FontWeight.w700,
    )),
  );

  InputDecoration _decoration(String hint) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: line),
    );
    return InputDecoration(
      hintText: hint, hintStyle: const TextStyle(color: muted, fontSize: 15),
      filled: true, fillColor: fill, border: border, enabledBorder: border,
      focusedBorder: border.copyWith(borderSide: const BorderSide(color: purple)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    );
  }

  Widget _selection(String asset, String text, VoidCallback onTap,
      {bool clock = false, bool selected = false}) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(50), backgroundColor: fill,
        side: const BorderSide(color: line), foregroundColor: ink,
        padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Row(children: [
        Container(width: 36, height: 36, alignment: Alignment.center,
          decoration: BoxDecoration(color: clock ? const Color(0xFFEBE3F8) : fill,
            borderRadius: BorderRadius.circular(8)),
          child: Image.asset(asset, width: clock ? 36 : 25, excludeFromSemantics: true)),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: TextStyle(fontSize: 16,
          color: selected ? ink : muted,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w400))),
        const Icon(Icons.chevron_right_rounded, color: muted, size: 22),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final time = _selectedTime;
    final hour = time == null ? 0 : (time.hour + 11) % 12 + 1;
    final timeText = time == null ? 'Select time'
        : "${hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')} ${time.hour < 12 ? 'AM' : 'PM'}";
    return Scaffold(
      backgroundColor: const Color(0xFFFBF9FD),
      body: SafeArea(child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
        children: [
          Row(children: [
            IconButton(tooltip: 'Back', onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: muted)),
            Material(color: const Color(0xFFECE5F9), borderRadius: BorderRadius.circular(9),
              child: IconButton(tooltip: 'Home', onPressed: () => Navigator.pop(context),
                icon: Image.asset('assets/mira/reminder_home.png', width: 32, excludeFromSemantics: true))),
            const SizedBox(width: 14),
            const Expanded(child: Text('Create Reminder',
              style: TextStyle(color: ink, fontSize: 22, fontWeight: FontWeight.w700))),
          ]),
          const SizedBox(height: 24),
          _label('Reminder Name'),
          TextField(controller: _name, textCapitalization: TextCapitalization.sentences,
            decoration: _decoration('Enter reminder name')),
          const SizedBox(height: 24),
          _label('Time'),
          _selection('assets/mira/reminder_clock.png', timeText, _pickTime,
            clock: true, selected: time != null),
          const SizedBox(height: 22),
          _label('Repeat'),
          Row(children: [
            for (final day in _weekdays) ...[
              if (day != _weekdays.first) const SizedBox(width: 5),
              Expanded(child: Semantics(selected: _selectedDays.contains(day),
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48), padding: EdgeInsets.zero,
                    foregroundColor: _selectedDays.contains(day) ? Colors.white : muted,
                    backgroundColor: _selectedDays.contains(day) ? purple : fill,
                    side: const BorderSide(color: line),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9))),
                  onPressed: () => setState(() {
                    if (!_selectedDays.remove(day)) _selectedDays.add(day);
                  }),
                  child: Text(day, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                ))),
            ],
          ]),
          const SizedBox(height: 20),
          _label('Reminder Category'),
          _selection('assets/mira/reminder_tag.png', _category ?? 'Select category', _chooseCategory,
            selected: _category != null),
          const SizedBox(height: 22),
          _label('Alarm Description'),
          Stack(children: [
            TextField(controller: _description, minLines: 3, maxLines: 5,
              keyboardType: TextInputType.multiline,
              decoration: _decoration('Add description (optional)')),
            Positioned(bottom: 6, right: 8, child: IgnorePointer(
              child: Image.asset('assets/mira/reminder_grip.png', width: 13,
                excludeFromSemantics: true))),
          ]),
          const SizedBox(height: 18),
          FilledButton.icon(onPressed: _save,
            style: FilledButton.styleFrom(backgroundColor: purple, foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(60),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
            icon: const Icon(Icons.notifications_rounded),
            label: const Text('Save Reminder', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18))),
        ],
      )),
    );
  }
}
