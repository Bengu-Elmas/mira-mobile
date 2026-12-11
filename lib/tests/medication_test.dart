import 'package:flutter/widgets.dart';

import '../services/auth_service.dart';
import '../services/medication_service.dart';
import '../services/reminder_service.dart';

int passedTests = 0;

void check(bool condition, String message) {
  if (!condition) {
    throw StateError('FAILED: $message');
  }

  passedTests++;
  debugPrint('PASS $passedTests: $message');
}

Future<void> expectError(Future<void> Function() action, String message) async {
  try {
    await action();
  } on ArgumentError {
    check(true, message);
    return;
  } on StateError {
    check(true, message);
    return;
  }

  throw StateError('FAILED: $message');
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  String result;

  try {
    await runMedicationTests();
    result = 'ALL MEDICATION TESTS PASSED ($passedTests)';
  } catch (error, stackTrace) {
    result = 'TEST FAILED: $error';
    debugPrintStack(stackTrace: stackTrace);
  }

  debugPrint(result);

  runApp(
    Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: const Color(0xFFFFFFFF),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              result,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF5931CF), fontSize: 22),
            ),
          ),
        ),
      ),
    ),
  );
}

const _everyDay = [1, 2, 3, 4, 5, 6, 7];

Future<void> runMedicationTests() async {
  final service = MedicationService.instance;
  final reminders = ReminderService.instance;
  final user = await AuthService.instance.getCurrentUser();

  // TEST 1: Active user
  check(user?.id != null, 'Active user found');

  // Keep the user's real "Medications I take" so we can put it back.
  final original = await service.getSelectedReminderIds();
  final testReminderIds = <int>[];

  try {
    // TEST 2: Start empty
    check((await service.saveMedications([])).isEmpty, 'Medications cleared');

    // Test reminders: one medicine, one daily routine.
    final medicineId = await reminders.createReminder(
      categoryId: MedicationService.medicationCategoryId,
      name: 'Take TEST Donepezil',
      reminderTime: '09:00',
      days: _everyDay,
      description: '5 mg',
    );
    testReminderIds.add(medicineId);

    final routineId = await reminders.createReminder(
      categoryId: 2,
      name: 'TEST Morning walk',
      reminderTime: '10:00',
      days: _everyDay,
    );
    testReminderIds.add(routineId);

    // TEST 3: Save a medication linked to its reminder
    final saved = await service.saveMedications([medicineId]);

    check(
      saved.length == 1 && saved.first.reminderId == medicineId,
      'Medication saved and linked to its reminder',
    );

    // TEST 4: Name, dose and schedule copied from the reminder
    final medicine = saved.first;

    check(
      medicine.medicationName == 'TEST Donepezil' &&
          medicine.dosage == '5 mg' &&
          medicine.schedule.time == '09:00' &&
          medicine.schedule.days.length == 7 &&
          medicine.userId == user?.id,
      'Name, dose and schedule saved',
    );

    // TEST 5: Read back the same from the database
    final ids = await service.getSelectedReminderIds();

    check(
      ids.length == 1 && ids.contains(medicineId),
      'Medications reloaded correctly',
    );

    // TEST 6: Only Medication & Health reminders are accepted
    await expectError(
      () => service.saveMedications([routineId]),
      'Daily routine reminder rejected',
    );

    await expectError(
      () => service.saveMedications([999999]),
      'Unknown reminder rejected',
    );

    check(
      (await service.getMedications()).length == 1,
      'Failed save did not delete data',
    );

    // TEST 7: Repeated ids are saved once
    check(
      (await service.saveMedications([medicineId, medicineId])).length == 1,
      'Repeated medication saved once',
    );

    // TEST 8: Editing the reminder updates the medication
    await reminders.updateReminder(
      reminderId: medicineId,
      categoryId: MedicationService.medicationCategoryId,
      name: 'Take TEST Donepezil',
      reminderTime: '21:00',
      days: [1, 2, 3, 4, 5],
      description: '10 mg',
    );

    final edited = (await service.getMedications()).first;

    check(
      edited.dosage == '10 mg' &&
          edited.schedule.time == '21:00' &&
          edited.schedule.days.join(',') == '1,2,3,4,5',
      'Medication follows reminder edits',
    );

    // TEST 9: Deleting the reminder removes the medication
    await reminders.deleteReminder(medicineId);
    testReminderIds.remove(medicineId);

    check(
      (await service.getMedications()).isEmpty,
      'Medication removed with its reminder',
    );

    // TEST 10: Name helper
    check(
      MedicationService.medicationNameFor('take Metoprolol') == 'Metoprolol' &&
          MedicationService.medicationNameFor('Vitamin D') == 'Vitamin D',
      'Medicine name taken from reminder name',
    );
  } finally {
    // Remove test reminders and put the user's real list back.
    for (final id in testReminderIds) {
      try {
        await reminders.deleteReminder(id);
      } catch (_) {}
    }

    final current = {
      for (final r in await reminders.getReminders(
        categoryId: MedicationService.medicationCategoryId,
      ))
        r.id!,
    };

    await service.saveMedications(original.where(current.contains).toList());
  }
}
