import 'mira_preferences.dart';

import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart' as cupertino;

import 'models/reminder.dart' as db;
import 'services/reminder_service.dart';

Future<bool> confirmDiscardChanges(BuildContext context) async {
  FocusScope.of(context).unfocus();

  final leave = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      backgroundColor: miraPrefs.page,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      scrollable: true,
      title: Text(
        'Leave without saving?',
        style: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: miraPrefs.ink,
        ),
      ),
      content: Text(
        'You will lose your changes if you leave now.',
        style: TextStyle(fontSize: 18, height: 1.4, color: miraPrefs.ink),
      ),
      actions: [
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () => Navigator.pop(dialog, false),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF5430CD),
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 52),
            ),
            child: const Text('Keep editing', style: TextStyle(fontSize: 17)),
          ),
        ),
        SizedBox(
          width: double.infinity,
          child: TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            style: TextButton.styleFrom(
              foregroundColor: miraPrefs.danger,
              minimumSize: const Size(0, 50),
            ),
            child: const Text(
              'Leave without saving',
              style: TextStyle(fontSize: 17),
            ),
          ),
        ),
      ],
    ),
  );

  return leave == true;
}

class Reminder {
  final int? id;
  final String name;
  final TimeOfDay time;
  final Set<String> days;
  final String category;
  final String description;

  const Reminder({
    this.id,
    required this.name,
    required this.time,
    required this.days,
    required this.category,
    required this.description,
  });

  static const databaseWeekdays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  factory Reminder.fromDatabase(db.Reminder item, List<int> repeatDays) {
    final timeParts = item.reminderTime.split(':');

    return Reminder(
      id: item.id,
      name: item.name,
      time: TimeOfDay(
        hour: int.parse(timeParts[0]),
        minute: int.parse(timeParts[1]),
      ),
      days: repeatDays.map((day) => databaseWeekdays[day - 1]).toSet(),
      category: reminderCategories[item.categoryId - 1],
      description: item.description ?? '',
    );
  }
}

const reminderCategories = [
  'Medication & Health',
  'Daily Routines',
  'Activities & Communication',
];

class AddReminderScreen extends StatefulWidget {
  const AddReminderScreen({
    super.key,
    this.initialCategory,
    this.original,
    this.onDelete,
    this.onHome,
    this.use24Hours = false,
  }) : assert((original == null) == (onDelete == null));

  final String? initialCategory;
  final Reminder? original;
  final VoidCallback? onDelete, onHome;
  final bool use24Hours;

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
                  color: i == _selected ? miraPrefs.accent : miraPrefs.muted,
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

  final _name = TextEditingController();
  final _description = TextEditingController();

  String? _category;

  bool get _editing => widget.original != null;
  bool _saving = false;

  @override
  void initState() {
    super.initState();

    final item = widget.original;

    _category = item?.category ?? widget.initialCategory;

    if (item != null) {
      _name.text = item.name;
      _description.text = item.description;
      _selectedTime = item.time;
      _selectedDays.addAll(item.days);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final initial = _selectedTime ?? TimeOfDay.now();
    final use24 = widget.use24Hours;

    var draft = initial;

    final purple = miraPrefs.accent;
    final ink = miraPrefs.ink;

    final picked = await showDialog<TimeOfDay>(
      context: context,
      builder: (outer) => MiraDisplay(
        builder: (dialogContext) {
          return Dialog(
            backgroundColor: miraPrefs.page,
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 24,
              vertical: 16,
            ),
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
                            color: miraPrefs.tint,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(Icons.access_time_rounded, color: purple),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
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
                          icon: Icon(Icons.close_rounded, color: purple),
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
                                use24 ? 24 : 12,
                                (i) => (use24 ? i : i + 1).toString().padLeft(
                                  2,
                                  '0',
                                ),
                              ),
                              initialIndex: use24
                                  ? initial.hour
                                  : (initial.hour + 11) % 12,
                              looping: true,
                              onChanged: (i) {
                                final hour = use24
                                    ? i
                                    : (i + 1) % 12 +
                                          (draft.hour >= 12 ? 12 : 0);

                                draft = draft.replacing(hour: hour);
                              },
                            ),
                          ),
                          SizedBox(
                            width: 22,
                            child: Center(
                              child: Text(
                                ':',
                                style: TextStyle(
                                  fontSize: 24,
                                  height: 1,
                                  fontWeight: FontWeight.w700,
                                  color: miraPrefs.ink,
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: _TimeWheel(
                              label: 'Minute',
                              values: List.generate(
                                60,
                                (i) => i.toString().padLeft(2, '0'),
                              ),
                              initialIndex: initial.minute,
                              looping: true,
                              onChanged: (i) {
                                draft = draft.replacing(minute: i);
                              },
                            ),
                          ),
                          if (!use24) ...[
                            const SizedBox(width: 8),
                            VerticalDivider(width: 1, color: miraPrefs.edge),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _TimeWheel(
                                label: 'AM or PM',
                                values: const ['AM', 'PM'],
                                initialIndex: initial.hour < 12 ? 0 : 1,
                                onChanged: (i) {
                                  draft = draft.replacing(
                                    hour: draft.hour % 12 + i * 12,
                                  );
                                },
                              ),
                            ),
                          ],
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
                              side: BorderSide(color: purple),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: Text(
                              'Cancel',
                              style: TextStyle(color: miraPrefs.accent),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            onPressed: () =>
                                Navigator.of(dialogContext).pop(draft),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 48),
                              backgroundColor: miraPrefs.button,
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
      ),
    );

    if (picked == null || !mounted) return;

    setState(() => _selectedTime = picked);
  }

  void _textChanged(String value) => setState(() {});

  bool get _changed {
    final item = widget.original;
    final days = item?.days ?? const <String>{};

    return _name.text.trim() != (item?.name ?? '') ||
        _description.text.trim() != (item?.description ?? '') ||
        _selectedTime != item?.time ||
        _category != (item?.category ?? widget.initialCategory) ||
        days.length != _selectedDays.length ||
        !days.containsAll(_selectedDays);
  }

  Future<void> _leave({bool home = false}) async {
    if (_saving) return;

    if (_changed && !await confirmDiscardChanges(context)) {
      return;
    }

    if (!mounted || _saving) return;

    if (home && widget.onHome != null) {
      widget.onHome!();
    } else {
      Navigator.pop(context);
    }
  }

  // SHOW NOTIFICATION WARNING
  Future<void> _showNotificationWarning({
    required String title,
    required String message,
  }) async {
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialog) => AlertDialog(
        backgroundColor: miraPrefs.page,
        title: Text(title, style: TextStyle(color: miraPrefs.ink)),
        content: Text(
          message,
          style: TextStyle(color: miraPrefs.ink, fontSize: 17, height: 1.4),
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: miraPrefs.button,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialog),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  // DELETE REMINDER
  Future<void> _confirmDelete() async {
    if (_saving) return;

    final remove = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        backgroundColor: miraPrefs.page,
        title: Text('Delete reminder?', style: TextStyle(color: miraPrefs.ink)),
        content: SingleChildScrollView(
          child: Text(
            'Delete “${widget.original!.name}” for all repeat days? '
            'This cannot be undone.',
            style: TextStyle(color: miraPrefs.ink),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text('Cancel', style: TextStyle(color: miraPrefs.accent)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            style: FilledButton.styleFrom(backgroundColor: miraPrefs.button),
            child: const Text('Yes, delete'),
          ),
        ],
      ),
    );

    if (!mounted || remove != true || _saving) return;

    FocusScope.of(context).unfocus();
    setState(() => _saving = true);

    try {
      final id = widget.original?.id;

      if (id == null) {
        throw StateError('Reminder ID is missing.');
      }

      final service = ReminderService.instance;

      await service.deleteReminder(id);

      if (!mounted) return;

      if (service.getNotificationError(id) != null) {
        await _showNotificationWarning(
          title: 'Reminder deleted',
          message:
              'Your reminder has been deleted, but its scheduled '
              'notifications could not be cancelled. '
              'Please restart MIRA to retry the operation.',
        );
      }

      if (!mounted) return;

      widget.onDelete!();

      Navigator.pop(context);
    } catch (error) {
      debugPrint('Delete reminder error: $error');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to delete reminder. Please try again.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Widget _actions() {
    final save = FilledButton.icon(
      onPressed: _saving ? null : _save,
      style: FilledButton.styleFrom(
        backgroundColor: miraPrefs.button,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 58),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      icon: const Icon(Icons.notifications_rounded, size: 25),
      label: Text(
        _saving
            ? 'Please wait...'
            : _editing
            ? 'Update Reminder'
            : 'Save Reminder',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: _editing ? 14 : 18,
        ),
      ),
    );

    if (!_editing) return save;

    final delete = OutlinedButton.icon(
      onPressed: _saving ? null : _confirmDelete,
      style: OutlinedButton.styleFrom(
        foregroundColor: purple,
        side: BorderSide(color: miraPrefs.edge),
        minimumSize: const Size(0, 58),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      icon: const Icon(Icons.delete_outline_rounded, size: 21),
      label: const Text(
        'Delete',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
    );

    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth < 302 ||
            MediaQuery.textScalerOf(context).scale(14) > 16) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [save, const SizedBox(height: 8), delete],
          );
        }

        return Row(
          children: [
            Expanded(flex: 39, child: delete),
            const SizedBox(width: 7),
            Expanded(flex: 61, child: save),
          ],
        );
      },
    );
  }

  Future<void> _chooseCategory() async {
    final result = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: miraPrefs.card,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final name in reminderCategories)
              ListTile(
                title: Text(name, style: TextStyle(color: miraPrefs.ink)),
                selected: name == _category,
                onTap: () => Navigator.pop(sheet, name),
              ),
          ],
        ),
      ),
    );

    if (mounted && result != null) {
      setState(() => _category = result);
    }
  }

  // CREATE AND UPDATE REMINDER
  Future<void> _save() async {
    if (_saving) return;

    final name = _name.text.trim();
    final time = _selectedTime;
    final category = _category;
    final description = _description.text.trim();

    final message = name.isEmpty
        ? 'Enter a reminder name.'
        : time == null
        ? 'Select a time.'
        : _selectedDays.isEmpty
        ? 'Select at least one repeat day.'
        : category == null
        ? 'Select a category.'
        : null;

    if (message != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));

      return;
    }

    final selectedTime = time!;
    final selectedCategory = category!;

    final days = Set<String>.unmodifiable(_selectedDays);

    final categoryId = reminderCategories.indexOf(selectedCategory) + 1;

    final reminderTime =
        '${selectedTime.hour.toString().padLeft(2, '0')}:'
        '${selectedTime.minute.toString().padLeft(2, '0')}';

    final repeatDays = days
        .map((day) => Reminder.databaseWeekdays.indexOf(day) + 1)
        .toList();

    FocusScope.of(context).unfocus();

    setState(() => _saving = true);

    try {
      final service = ReminderService.instance;
      final int id;

      if (_editing) {
        final originalId = widget.original!.id;

        if (originalId == null) {
          throw StateError('Reminder ID is missing.');
        }

        await service.updateReminder(
          reminderId: originalId,
          categoryId: categoryId,
          name: name,
          reminderTime: reminderTime,
          days: repeatDays,
          description: description,
        );

        id = originalId;
      } else {
        id = await service.createReminder(
          categoryId: categoryId,
          name: name,
          reminderTime: reminderTime,
          days: repeatDays,
          description: description,
        );
      }

      if (!mounted) return;

      if (service.getNotificationError(id) != null) {
        await _showNotificationWarning(
          title: 'Reminder saved',
          message:
              'Your reminder has been saved, but its notifications '
              'could not be scheduled. Please check your notification '
              'and alarm permissions in device settings.',
        );
      }

      if (!mounted) return;

      Navigator.pop(
        context,
        Reminder(
          id: id,
          name: name,
          time: selectedTime,
          days: days,
          category: selectedCategory,
          description: description,
        ),
      );
    } catch (error) {
      debugPrint('Save reminder error: $error');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to save reminder. Please try again.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  static Color get ink => miraPrefs.ink;
  static Color get purple => miraPrefs.accent;
  static Color get fill => miraPrefs.tint;
  static Color get line => miraPrefs.edge;
  static Color get muted => miraPrefs.muted;

  Widget _label(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      title,
      style: TextStyle(color: ink, fontSize: 16, fontWeight: FontWeight.w700),
    ),
  );

  InputDecoration _decoration(String hint) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: line),
    );

    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: muted, fontSize: 15),
      filled: true,
      fillColor: fill,
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(borderSide: BorderSide(color: purple)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    );
  }

  Widget _selection(
    String asset,
    String text,
    VoidCallback onTap, {
    bool clock = false,
    bool selected = false,
  }) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(50),
        backgroundColor: fill,
        side: BorderSide(color: line),
        foregroundColor: ink,
        padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: clock ? miraPrefs.tint : fill,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Image.asset(
              asset,
              width: clock ? 36 : 25,
              excludeFromSemantics: true,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 16,
                color: selected ? ink : muted,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: muted, size: 22),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => MiraDisplay(builder: _content);

  Widget _content(BuildContext context) {
    final time = _selectedTime;

    final hour = time == null ? 0 : (time.hour + 11) % 12 + 1;

    final timeText = time == null
        ? 'Select time'
        : widget.use24Hours
        ? MaterialLocalizations.of(context)
              .formatTimeOfDay(time, alwaysUse24HourFormat: true)
        : "${hour.toString().padLeft(2, '0')}:"
              "${time.minute.toString().padLeft(2, '0')} "
              "${time.hour < 12 ? 'AM' : 'PM'}";

    return PopScope<Reminder>(
      canPop: !_changed && !_saving,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && !_saving) {
          _leave();
        }
      },
      child: Scaffold(
        backgroundColor: miraPrefs.page,
        body: AbsorbPointer(
          absorbing: _saving,
          child: SafeArea(
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Back',
                      onPressed: () => _leave(),
                      icon: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 20,
                        color: muted,
                      ),
                    ),
                    Material(
                      color: miraPrefs.tint,
                      borderRadius: BorderRadius.circular(9),
                      child: IconButton(
                        tooltip: 'Home',
                        onPressed: () => _leave(home: true),
                        icon: Icon(
                          Icons.home_outlined,
                          size: 26,
                          color: miraPrefs.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        _editing ? 'Edit Reminder' : 'Create Reminder',
                        style: TextStyle(
                          color: ink,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                _label('Reminder Name'),

                TextField(
                  controller: _name,
                  onChanged: _textChanged,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: _decoration('Enter reminder name').copyWith(
                    suffixIcon: !_editing
                        ? null
                        : IconButton(
                            tooltip: 'Clear reminder name',
                            onPressed: () => setState(_name.clear),
                            icon: const Icon(
                              Icons.cancel_rounded,
                              color: Color(0xFFC9BAE9),
                              size: 20,
                            ),
                          ),
                  ),
                ),

                const SizedBox(height: 24),

                _label('Time'),

                _selection(
                  'assets/mira/reminder_clock.png',
                  timeText,
                  _pickTime,
                  clock: true,
                  selected: time != null,
                ),

                const SizedBox(height: 22),

                _label('Repeat'),

                Row(
                  children: [
                    for (final day in _weekdays) ...[
                      if (day != _weekdays.first) const SizedBox(width: 5),
                      Expanded(
                        child: Semantics(
                          selected: _selectedDays.contains(day),
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 48),
                              padding: EdgeInsets.zero,
                              foregroundColor: _selectedDays.contains(day)
                                  ? Colors.white
                                  : muted,
                              backgroundColor: _selectedDays.contains(day)
                                  ? miraPrefs.button
                                  : fill,
                              side: BorderSide(color: line),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(9),
                              ),
                            ),
                            onPressed: () => setState(() {
                              if (!_selectedDays.remove(day)) {
                                _selectedDays.add(day);
                              }
                            }),
                            child: Text(
                              day,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),

                const SizedBox(height: 20),

                _label('Reminder Category'),

                _selection(
                  'assets/mira/reminder_tag.png',
                  _category ?? 'Select category',
                  _chooseCategory,
                  selected: _category != null,
                ),

                const SizedBox(height: 22),

                _label('Alarm Description'),

                Stack(
                  children: [
                    TextField(
                      controller: _description,
                      onChanged: _textChanged,
                      minLines: 3,
                      maxLines: 5,
                      keyboardType: TextInputType.multiline,
                      decoration: _decoration('Add description (optional)'),
                    ),
                    Positioned(
                      bottom: 6,
                      right: 8,
                      child: IgnorePointer(
                        child: Image.asset(
                          'assets/mira/reminder_grip.png',
                          width: 13,
                          excludeFromSemantics: true,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                _actions(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
