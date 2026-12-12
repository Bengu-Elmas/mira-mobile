import '../models/medication.dart';
import '../models/reminder.dart';
import '../repositories/medication_repository.dart';
import 'auth_service.dart';
import 'reminder_service.dart';

// "Medications I take" on the My Information screen.
//
// Medicines are not scheduled twice: each medication is a link to an
// existing "Medication & Health" reminder, which already owns the time,
// repeat days, alarm and daily completion. This service only stores which
// of those reminders the user lists as a medication, in the Medications
// table, and keeps the stored name, dose and schedule in step with them.
class MedicationService {
  MedicationService._();

  static final MedicationService instance = MedicationService._();

  // Seeded category "Medication & Health" (see DatabaseHelper._seedCategories).
  static const int medicationCategoryId = 1;

  final MedicationRepository _repository = MedicationRepository();

  final ReminderService _reminderService = ReminderService.instance;

  final AuthService _authService = AuthService.instance;

  // GET CURRENT USER ID
  Future<int> _requireUserId() async {
    final user = await _authService.getCurrentUser();

    if (user == null || user.id == null) {
      throw StateError('You must be logged in.');
    }

    return user.id!;
  }

  // GET MEDICATIONS
  // Also removes medications whose reminder was deleted or moved to another
  // category, and refreshes name/dose/time after a reminder was edited.
  Future<List<Medication>> getMedications() async {
    final userId = await _requireUserId();

    final saved = await _repository.getMedications(userId);

    if (saved.isEmpty) {
      return saved;
    }

    final reminders = await _medicationReminders();
    final result = <Medication>[];
    final seen = <int>{};

    for (final medication in saved) {
      final reminder = reminders[medication.reminderId];

      if (reminder == null || !seen.add(medication.reminderId)) {
        await _repository.deleteMedication(medication.id!, userId);
        continue;
      }

      final fresh = await _fromReminder(
        reminder,
        userId,
        id: medication.id,
        notes: medication.notes,
      );

      if (fresh.medicationName != medication.medicationName ||
          fresh.dosage != medication.dosage ||
          !fresh.schedule.sameAs(medication.schedule)) {
        await _repository.updateMedication(fresh);
      }

      result.add(fresh);
    }

    return result;
  }

  // GET IDS OF THE REMINDERS SHOWN UNDER "Medications I take"
  Future<Set<int>> getSelectedReminderIds() async {
    final medications = await getMedications();

    return medications.map((medication) => medication.reminderId).toSet();
  }

  // SAVE THE WHOLE LIST (used by the Edit My Information form)
  Future<List<Medication>> saveMedications(List<int> reminderIds) async {
    final userId = await _requireUserId();

    final reminders = await _medicationReminders();
    final medications = <Medication>[];

    for (final reminderId in reminderIds.toSet()) {
      final reminder = reminders[reminderId];

      if (reminder == null) {
        throw ArgumentError(
          'Only Medication & Health reminders can be listed as medications.',
        );
      }

      medications.add(await _fromReminder(reminder, userId));
    }

    await _repository.replaceMedications(userId, medications);

    return getMedications();
  }

  // CURRENT USER'S MEDICATION & HEALTH REMINDERS, BY ID
  Future<Map<int, Reminder>> _medicationReminders() async {
    final reminders = await _reminderService.getReminders(
      categoryId: medicationCategoryId,
    );

    return {for (final reminder in reminders) reminder.id!: reminder};
  }

  // BUILD A MEDICATIONS ROW FROM ITS REMINDER
  Future<Medication> _fromReminder(
    Reminder reminder,
    int userId, {
    int? id,
    String? notes,
  }) async {
    final days = await _reminderService.getReminderDays(reminder.id!);

    return Medication(
      id: id,
      userId: userId,
      medicationName: medicationNameFor(reminder.name),
      // The reminder description is where the dose is written ("5 mg").
      dosage: reminder.description?.trim() ?? '',
      schedule: MedicationSchedule(
        reminderId: reminder.id!,
        time: reminder.reminderTime,
        days: days,
      ),
      notes: notes,
    );
  }

  // "Take Donepezil" -> "Donepezil"
  static String medicationNameFor(String reminderName) {
    final name = reminderName
        .trim()
        .replaceFirst(RegExp(r'^take\s+', caseSensitive: false), '')
        .trim();

    return name.isEmpty ? reminderName.trim() : name;
  }
}
