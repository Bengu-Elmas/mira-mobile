import 'dart:async';

import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/services.dart';

import 'services/notification_service.dart';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'services/reminder_completion_service.dart';
import 'add_reminder_screen.dart';
import 'login_screen.dart' show LoginScreen;
import 'mira_preferences.dart';
import 'services/auth_service.dart';
import 'services/reminder_service.dart';
import 'services/my_info_service.dart';
import 'services/emergency_contact_service.dart';
import 'services/medical_info_service.dart';
import 'services/medication_service.dart';
import 'services/settings_service.dart';
import 'services/alarm_service.dart';

part 'settings_screen.dart';
part 'reminder_list_screen.dart';
part 'my_info_screen.dart';

Color get _ink => miraPrefs.ink;
Color get _purple => miraPrefs.accent;
Color get _muted => miraPrefs.muted;

const _art = 'assets/mira/';

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

const _fullDays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const _descriptions = [
  'Medicines and appointments',
  'Meals and everyday habits',
  'Walks, calls and social time',
];

void _success(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..removeCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
        backgroundColor: const Color(0xFF402276),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        content: Row(
          children: [
            const Icon(
              Icons.check_circle_rounded,
              size: 28,
              color: Colors.white,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.displayName = '',
    this.birthDate,
    this.gender,
  });

  final String displayName;
  final DateTime? birthDate;
  final String? gender;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final _revision = ValueNotifier<int>(0);

  void _change(VoidCallback change) {
    if (!mounted) return;

    setState(change);
    _revision.value++;
  }

  late DateTime _now;
  late Timer _clock;

  bool get _use24Hours => miraPrefs.clock24;

  final List<Reminder> _reminders = [];

  bool _loadingReminders = true;
  bool _reminderLoadFailed = false;

  final Map<DateTime, Set<int>> _completed = {};

  final Set<DateTime> _completionLoads = {};
  final Set<int> _completionPending = {};

  static const EventChannel _completionChannel = EventChannel(
    'mira/completion_events',
  );

  StreamSubscription<dynamic>? _completionSubscription;

  final Set<DateTime> _completionReloads = {};

  DateTime get _day => DateTime(_now.year, _now.month, _now.day);

  Set<Reminder> get _done {
    final ids = _completed[_day] ?? const <int>{};

    return _reminders.where((reminder) => ids.contains(reminder.id)).toSet();
  }

  @override
  void initState() {
    super.initState();

    miraPrefs.load();

    // Bring this user's saved settings (UserSettings table) onto the screen.
    unawaited(
      SettingsService.instance.loadSettings().then((_) {}, onError: (_) {}),
    );

    _now = DateTime.now();
    _profile = _emptyInfo(widget.displayName);

    _profile['Gender'] = widget.gender ?? '';

    final birth = widget.birthDate;

    if (birth != null) {
      _profile['Age'] = _ageAt(birth, _now).toString();
    }

    WidgetsBinding.instance.addObserver(this);

    _listenForCompletionChanges();

    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      final next = DateTime.now();

      if (_now.millisecondsSinceEpoch ~/ 60000 !=
              next.millisecondsSinceEpoch ~/ 60000 ||
          _now.timeZoneOffset != next.timeZoneOffset) {
        final previousDay = _day;

        _change(() => _now = next);

        if (_day != previousDay && !_loadingReminders && !_reminderLoadFailed) {
          unawaited(_loadCompletions(_day, force: true));
        }
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(_initializeHome());
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    final subscription = _completionSubscription;

    if (subscription != null) {
      unawaited(subscription.cancel());
    }

    _clock.cancel();
    _revision.dispose();

    super.dispose();
  }

  void _listenForCompletionChanges() {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return;
    }

    _completionSubscription = _completionChannel
        .receiveBroadcastStream()
        .listen(
          (event) {
            if (!mounted || event is! Map) return;

            final occurrenceDate = event['occurrenceDate'];

            if (occurrenceDate is! String) return;

            final parsedDate = DateTime.tryParse(occurrenceDate);

            if (parsedDate == null) return;

            final date = DateTime(
              parsedDate.year,
              parsedDate.month,
              parsedDate.day,
            );

            unawaited(_loadCompletions(date, force: true));
          },
          onError: (Object error) {
            debugPrint('Completion event error: $error');
          },
        );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _change(() {
        _now = DateTime.now();
      });

      if (!_loadingReminders && !_reminderLoadFailed) {
        unawaited(_loadCompletions(_day, force: true));
      }
    }
  }

  Future<void> _initializeHome() async {
    String? warning;

    try {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        final notifications = NotificationService.instance;

        await notifications.initialize();

        if (!mounted) return;

        final notificationGranted = await notifications
            .requestNotificationPermission();

        if (!mounted) return;

        if (!notificationGranted) {
          warning =
              'Notifications are disabled. '
              'Enable them in device settings.';
        } else {
          final exactGranted = await notifications
              .requestExactAlarmPermission();

          if (!mounted) return;

          if (!exactGranted) {
            warning =
                'Alarm permission is required '
                'for scheduled reminders.';
          } else {
            final synchronized = await ReminderService.instance
                .synchronizeNotifications();

            if (!synchronized) {
              warning =
                  'Some reminder notifications '
                  'could not be scheduled.';
            }
          }
        }
      }
    } catch (error) {
      debugPrint('Notification initialization error: $error');

      warning = 'Unable to prepare reminder notifications.';
    }

    if (!mounted) return;

    await _loadReminders();

    if (!mounted) return;

    if (warning != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(warning), duration: const Duration(seconds: 6)),
      );
    }
  }

  Future<void> _loadReminders() async {
    _change(() {
      _loadingReminders = true;
      _reminderLoadFailed = false;
    });

    try {
      final service = ReminderService.instance;

      final records = await service.getReminders();

      final reminders = await Future.wait(
        records.map((record) async {
          final days = await service.getReminderDays(record.id!);

          return Reminder.fromDatabase(record, days);
        }),
      );

      final date = _day;

      final completedIds = await ReminderCompletionService.instance
          .getCompletedReminderIds(date);

      if (!mounted) return;

      _change(() {
        _reminders
          ..clear()
          ..addAll(reminders);

        _completed[date] = completedIds;

        _loadingReminders = false;
      });

      unawaited(_loadCompletions(date, force: true));

      if (_day != date) {
        unawaited(_loadCompletions(_day, force: true));
      }
    } catch (error) {
      debugPrint('Load reminders error: $error');

      if (!mounted) return;

      _change(() {
        _loadingReminders = false;
        _reminderLoadFailed = true;
      });
    }
  }

  Future<void> _loadCompletions(DateTime date, {bool force = false}) async {
    if (!mounted) return;

    if (!force && _completed.containsKey(date)) {
      return;
    }

    if (!_completionLoads.add(date)) {
      if (force) {
        _completionReloads.add(date);
      }

      return;
    }

    try {
      final ids = await ReminderCompletionService.instance
          .getCompletedReminderIds(date);

      if (!mounted) return;

      _change(() {
        _completed[date] = ids;
      });
    } catch (error) {
      debugPrint('Load completions error: $error');

      if (!mounted || _day != date) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to load completed reminders.')),
      );
    } finally {
      _completionLoads.remove(date);

      final reload = _completionReloads.remove(date);

      if (reload && mounted) {
        unawaited(_loadCompletions(date, force: true));
      }
    }
  }

  Future<void> _toggleCompletion(Reminder reminder) async {
    final id = reminder.id;
    final date = _day;

    if (id == null || !_completionPending.add(id)) {
      return;
    }

    try {
      if (!_completed.containsKey(date)) {
        await _loadCompletions(date);
      }

      if (!mounted || _day != date) return;

      final completedIds = _completed[date];

      if (completedIds == null) return;

      final completed = !completedIds.contains(id);

      await ReminderCompletionService.instance.setCompleted(
        reminderId: id,
        date: date,
        completed: completed,
      );

      if (!mounted) return;

      if (!_reminders.any((r) => r.id == id)) {
        return;
      }

      _change(() {
        final currentIds = _completed.putIfAbsent(date, () => <int>{});

        if (completed) {
          currentIds.add(id);
        } else {
          currentIds.remove(id);
        }
      });
    } catch (error) {
      debugPrint('Toggle completion error: $error');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to update reminder. Please try again.'),
        ),
      );
    } finally {
      _completionPending.remove(id);

      if (mounted) {
        unawaited(_loadCompletions(date, force: true));
      }
    }
  }

  String _format(TimeOfDay time) {
    final hours = _use24Hours ? time.hour : (time.hour + 11) % 12 + 1;

    final suffix = _use24Hours
        ? ''
        : time.hour < 12
        ? ' AM'
        : ' PM';

    return "${hours.toString().padLeft(_use24Hours ? 2 : 1, '0')}:"
        "${time.minute.toString().padLeft(2, '0')}$suffix";
  }

  void _goHome() {
    final home = ModalRoute.of(context);

    if (home != null) {
      Navigator.of(context).popUntil((route) => route == home);
    }
  }

  Future<void> _form({String? category, Reminder? original}) async {
    var deleted = false;

    final result = await Navigator.push<Reminder>(
      context,
      MaterialPageRoute<Reminder>(
        settings: RouteSettings(
          name: original == null ? '/create-reminder' : '/edit-reminder',
        ),
        builder: (_) => AddReminderScreen(
          initialCategory: category,
          original: original,
          onHome: _goHome,
          use24Hours: _use24Hours,
          onDelete: original == null
              ? null
              : () => _change(() {
                  deleted = _reminders.remove(original);

                  _medications.remove(original);

                  for (final ids in _completed.values) {
                    ids.remove(original.id);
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

        if (_medications.remove(original) &&
            result.category == reminderCategories.first) {
          _medications.add(result);
        }
      }
    });

    _success(
      context,
      original == null
          ? 'Reminder added successfully.'
          : 'Reminder updated successfully.',
    );
  }

  void _openCategory(String category) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ValueListenableBuilder<int>(
          valueListenable: _revision,
          builder: (_, version, child) {
            final items =
                _reminders.where((r) => r.category == category).toList()
                  ..sort((a, b) {
                    final order = (a.time.hour * 60 + a.time.minute).compareTo(
                      b.time.hour * 60 + b.time.minute,
                    );

                    return order != 0 ? order : a.name.compareTo(b.name);
                  });

            return _ReminderListScreen(
              category: category,
              items: items,
              date: _day,
              done: _done,
              format: _format,
              bar: _bottomBar(category),
              onEdit: (item) => _form(original: item),
              onToggle: (item) {
                unawaited(_toggleCompletion(item));
              },
            );
          },
        ),
      ),
    );
  }

  late Map<String, String> _profile;

  final _medications = <Reminder>{};

  String get firstName =>
      _profile['Full name']!.trim().split(RegExp(r'\s+')).first;

  final _infoService = MyInfoService();
  final _contactService = EmergencyContactService.instance;
  final _medicalService = MedicalInfoService.instance;
  final _medicationService = MedicationService.instance;
  bool _openingInfo = false;

  Future<void> _info() async {
    if (_openingInfo) return;
    setState(() => _openingInfo = true);

    try {
      var user = await _infoService.loadPersonalInfo();
      final contacts = await _contactService.getContacts();
      final medical = await _medicalService.getMedicalInfo();
      final medicationIds = await _medicationService.getSelectedReminderIds();

      if (!mounted) return;

      final birth = DateTime.parse(user.birthDate);

      _change(() {
        _profile = {
          ..._profile,
          'Full name': user.fullName,
          'Birth date': user.birthDate,
          'Age': _ageAt(birth, DateTime.now()).toString(),
          'Gender': user.gender,
          'Address': user.address ?? '',
          for (final i in [1, 2]) ...{
            'Name $i': contacts.length >= i ? contacts[i - 1].fullName : '',
            'Relationship $i':
                contacts.length >= i ? contacts[i - 1].relationship : '',
            'Phone $i': contacts.length >= i ? contacts[i - 1].phoneNumber : '',
          },
          'Conditions': medical.conditionsText,
          'Drug allergy': medical.drugAllergyText,
          'Food allergy': medical.foodAllergyText,
          'Hearing loss': medical.details.hearing,
          'Eyesight': medical.details.eyesight,
          'Right eye': medical.details.rightEye,
          'Left eye': medical.details.leftEye,
        };

        // "Medications I take" is saved in the database, so rebuild it
        // from the stored reminder ids.
        _medications
          ..clear()
          ..addAll(_reminders.where((r) => medicationIds.contains(r.id)));
      });

      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => _MyInfoScreen(
            profile: _profile,
            medications: _medications,
            health:
                _reminders
                    .where((r) => r.category == reminderCategories.first)
                    .toList()
                  ..sort(
                    (a, b) => (60 * a.time.hour + a.time.minute).compareTo(
                      60 * b.time.hour + b.time.minute,
                    ),
                  ),
            format: _format,
            onSave: (data, selected) async {
              user = await _infoService.savePersonalInfo(
                currentUser: user,
                fullName: data['Full name']!,
                gender: data['Gender']!,
                birthDate: DateTime.parse(data['Birth date']!),
                address: data['Address']!,
              );

              await _contactService.saveContacts([
                for (final i in [1, 2])
                  {
                    'name': data['Name $i']!,
                    'relationship': data['Relationship $i']!,
                    'phone': data['Phone $i']!,
                  },
              ]);

              final saved = await _medicalService.saveMedicalInfo(
                conditions: data['Conditions']!,
                drugAllergies: data['Drug allergy']!,
                foodAllergies: data['Food allergy']!,
                hearing: data['Hearing loss']!,
                eyesight: data['Eyesight']!,
                rightEye: data['Right eye']!,
                leftEye: data['Left eye']!,
              );

              // Show the cleaned-up values (e.g. "-2" becomes "-2.00").
              data
                ..['Conditions'] = saved.conditionsText
                ..['Drug allergy'] = saved.drugAllergyText
                ..['Food allergy'] = saved.foodAllergyText
                ..['Right eye'] = saved.details.rightEye
                ..['Left eye'] = saved.details.leftEye;

              await _medicationService.saveMedications([
                for (final item in selected)
                  if (item.id != null) item.id!,
              ]);

              _change(() {
                _profile = data;

                _medications
                  ..clear()
                  ..addAll(selected);
              });
            },
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to open your profile. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _openingInfo = false);
      }
    }
  }

  void _settings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _SettingsScreen(home: _goHome, add: () => _form()),
      ),
    );
  }

  Widget _bottomBar([String? category]) => _MiraNav(
    home: _goHome,
    add: () => _form(category: category),
    settings: _settings,
  );

  @override
  Widget build(BuildContext context) => MiraDisplay(builder: _content);

  Widget _content(BuildContext context) {
    if (_loadingReminders) {
      return Scaffold(
        backgroundColor: miraPrefs.page,
        body: Center(child: CircularProgressIndicator(color: miraPrefs.accent)),
      );
    }

    if (_reminderLoadFailed) {
      return Scaffold(
        backgroundColor: miraPrefs.page,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Unable to load reminders.',
                style: TextStyle(color: miraPrefs.ink),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _loadReminders,
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }

    final today = _reminders
        .where((r) => r.days.contains(_weekdays[_now.weekday - 1]))
        .toList();

    final greeting = _now.hour < 12
        ? 'Good morning'
        : _now.hour < 18
        ? 'Good afternoon'
        : 'Good evening';

    final u = (MediaQuery.sizeOf(context).width / 513)
        .clamp(.63, .90)
        .toDouble();

    return Scaffold(
      backgroundColor: miraPrefs.page,
      bottomNavigationBar: _bottomBar(),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(20 * u, 20 * u, 20 * u, 28 * u),
          children: [
            Row(
              children: [
                SvgPicture.asset(
                  '${_art}logo.svg',
                  width: 66 * u,
                  height: 66 * u,
                  excludeFromSemantics: true,
                ),
                SizedBox(width: 10 * u),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'MIRA',
                        style: TextStyle(
                          fontSize: 46 * u,
                          height: 1,
                          fontWeight: FontWeight.w800,
                          color: _ink,
                        ),
                      ),
                      Text(
                        'Mind & Recall Assistant',
                        style: TextStyle(fontSize: 16 * u, color: _muted),
                      ),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _openingInfo ? null : _info,
                  icon: Icon(Icons.badge_outlined, size: 32 * u),
                  label: const Text('My Info'),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: miraPrefs.tint,
                    foregroundColor: _ink,
                    minimumSize: Size(0, 60 * u),
                    padding: EdgeInsets.symmetric(horizontal: 17 * u),
                    textStyle: TextStyle(
                      fontFamily: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.fontFamily,
                      fontSize: 19 * u,
                      fontWeight: FontWeight.w700,
                    ),
                    side: BorderSide(color: miraPrefs.edge),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(21 * u),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 18 * u),
            Container(
              constraints: BoxConstraints(minHeight: 207 * u),
              padding: EdgeInsets.symmetric(
                horizontal: 19 * u,
                vertical: 20 * u,
              ),
              alignment: Alignment.centerLeft,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(17 * u),
                border: miraPrefs.contrast
                    ? Border.all(color: _ink, width: 2)
                    : null,
                image: DecorationImage(
                  colorFilter: miraPrefs.dark
                      ? const ColorFilter.mode(
                          Color(0xCA24163C),
                          BlendMode.srcATop,
                        )
                      : null,
                  image: AssetImage('${_art}home_landscape.png'),
                  fit: BoxFit.fill,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    firstName.isEmpty ? greeting : '$greeting, $firstName',
                    style: TextStyle(
                      fontSize: 31 * u,
                      height: 1.15,
                      fontWeight: FontWeight.w700,
                      color: _ink,
                    ),
                  ),
                  SizedBox(height: 6 * u),
                  Text(
                    '${_fullDays[_now.weekday - 1]}, '
                    '${_now.day} ${_months[_now.month - 1]}',
                    style: TextStyle(fontSize: 20 * u, color: _muted),
                  ),
                  SizedBox(height: 12 * u),
                  Text(
                    _format(TimeOfDay.fromDateTime(_now)),
                    style: TextStyle(
                      fontSize: 39 * u,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                      color: _ink,
                    ),
                  ),
                  SizedBox(height: 7 * u),
                  Text(
                    'One step at a time 💜',
                    style: TextStyle(fontSize: 19 * u, color: _muted),
                  ),
                ],
              ),
            ),
            SizedBox(height: 25 * u),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 4 * u),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Today’s plan',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 33 * u,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 4 * u),
                  Text(
                    today.isEmpty
                        ? 'No reminders for today'
                        : '${today.where(_done.contains).length}'
                              ' of ${today.length} tasks completed today',
                    style: TextStyle(color: _muted, fontSize: 19 * u),
                  ),
                ],
              ),
            ),
            SizedBox(height: 16 * u),
            for (var i = 0; i < reminderCategories.length; i++)
              _PlanCard(
                index: i,
                unit: u,
                total: today
                    .where((r) => r.category == reminderCategories[i])
                    .length,
                complete: today
                    .where(
                      (r) =>
                          r.category == reminderCategories[i] &&
                          _done.contains(r),
                    )
                    .length,
                onTap: () => _openCategory(reminderCategories[i]),
              ),
          ],
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.index,
    required this.unit,
    required this.total,
    required this.complete,
    required this.onTap,
  });

  final int index, total, complete;
  final double unit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final u = unit;

    return Padding(
      padding: EdgeInsets.only(bottom: 12 * u),
      child: Material(
        color: miraPrefs.card,
        elevation: 2,
        shadowColor: const Color(0x26634A91),
        borderRadius: BorderRadius.circular(18 * u),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18 * u),
              border: miraPrefs.contrast
                  ? Border.all(color: _ink, width: 2)
                  : null,
            ),
            constraints: BoxConstraints(minHeight: 136 * u),
            padding: EdgeInsets.symmetric(horizontal: 17 * u, vertical: 13 * u),
            child: Row(
              children: [
                _CategoryLogo(index, size: 88 * u),
                SizedBox(width: 17 * u),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        reminderCategories[index],
                        style: TextStyle(
                          color: _ink,
                          fontSize: 19 * u,
                          height: 1.16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 6 * u),
                      Text(
                        _descriptions[index],
                        style: TextStyle(
                          color: _muted,
                          fontSize: 17 * u,
                          height: 1.22,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 11 * u),
                SizedBox.square(
                  dimension: 78 * u,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(
                        child: CircularProgressIndicator(
                          value: total == 0 ? 0 : complete / total,
                          strokeWidth: 8 * u,
                          strokeCap: StrokeCap.round,
                          color: _purple,
                          backgroundColor: miraPrefs.tint,
                        ),
                      ),
                      Text(
                        '$complete/$total',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 21 * u,
                          color: _ink,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 12 * u),
                Icon(Icons.chevron_right_rounded, size: 22 * u, color: _muted),
              ],
            ),
          ),
        ),
      ),
    );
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
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
        paint,
      );
    }

    box(0, 0, 64, 64, 13, Paint()..color = const Color(0xFFF0EAFC));

    if (index == 0) {
      // Medication & Health

      box(17, 9, 26, 8, 2.5, violet);
      box(13, 20, 34, 31, 5, violet);

      box(20, 33, 18, 5, 1.4, white);
      box(26.5, 26.5, 5, 18, 1.4, white);

      canvas.save();

      canvas.translate(45, 46);
      canvas.rotate(-.72);

      box(-14, -7.5, 28, 15, 7.5, Paint()..color = const Color(0xFFF0EAFC));

      box(
        -12,
        -6,
        24,
        12,
        6,
        Paint()
          ..shader = const LinearGradient(
            colors: [
              Color(0xFF6225CE),
              Color(0xFF8042E6),
              Colors.white,
              Color(0xFFE5D6FF),
            ],
            stops: [0, .5, .5, 1],
          ).createShader(const Rect.fromLTWH(-12, -6, 24, 12)),
      );

      canvas.restore();
    } else if (index == 1) {
      // Daily Routines

      final roof = Path()
        ..moveTo(10, 31)
        ..lineTo(32, 11)
        ..lineTo(54, 31);

      canvas.drawPath(
        roof,
        Paint()
          ..shader = violet.shader
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 6,
      );

      final house = Path()
        ..moveTo(15, 32)
        ..lineTo(32, 17)
        ..lineTo(49, 32)
        ..lineTo(49, 49)
        ..quadraticBezierTo(49, 53, 45, 53)
        ..lineTo(38, 53)
        ..lineTo(38, 40)
        ..quadraticBezierTo(38, 37, 35, 37)
        ..lineTo(29, 37)
        ..quadraticBezierTo(26, 37, 26, 40)
        ..lineTo(26, 53)
        ..lineTo(19, 53)
        ..quadraticBezierTo(15, 53, 15, 49)
        ..close();

      canvas.drawPath(house, violet);
    } else {
      // Activities & Communication

      box(19, 8, 29, 20, 10, violet);

      canvas.drawPath(
        Path()
          ..moveTo(27, 25)
          ..lineTo(25, 32)
          ..lineTo(36, 26)
          ..close(),
        violet,
      );

      for (final x in [27.0, 33.5, 40.0]) {
        canvas.drawCircle(Offset(x, 18), 1.65, white);
      }

      for (final x in [19.0, 45.0]) {
        canvas.drawCircle(Offset(x, 36), 5.8, violet);

        canvas.drawPath(
          Path()
            ..moveTo(x - 11, 51)
            ..quadraticBezierTo(x - 11, 44, x, 44)
            ..quadraticBezierTo(x + 11, 44, x + 11, 51)
            ..quadraticBezierTo(x + 11, 54, x + 8, 54)
            ..lineTo(x - 8, 54)
            ..quadraticBezierTo(x - 11, 54, x - 11, 51)
            ..close(),
          violet,
        );
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_CategoryPainter oldDelegate) =>
      index != oldDelegate.index;
}
