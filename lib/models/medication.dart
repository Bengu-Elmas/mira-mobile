import 'dart:convert';

// One row of the Medications table.
//
// A medication is always linked to a "Medication & Health" reminder, so the
// time, days and alarm come from the reminder system. The Schedule column
// keeps that link plus a readable copy of the time and days as JSON, e.g.
// {"reminderId":12,"time":"09:00","days":[1,2,3,4,5,6,7]}
class Medication {
  final int? id;
  final int userId;
  final String medicationName;
  final String dosage;
  final MedicationSchedule schedule;
  final String? notes;

  const Medication({
    this.id,
    required this.userId,
    required this.medicationName,
    required this.dosage,
    required this.schedule,
    this.notes,
  });

  int get reminderId => schedule.reminderId;

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'Id': id,
      'UserId': userId,
      'MedicationName': medicationName,
      'Dosage': dosage,
      'Schedule': schedule.toJson(),
      'Notes': notes,
    };
  }

  factory Medication.fromMap(Map<String, dynamic> map) {
    return Medication(
      id: map['Id'] as int?,
      userId: map['UserId'] as int,
      medicationName: map['MedicationName'] as String,
      dosage: map['Dosage'] as String,
      schedule: MedicationSchedule.fromJson(map['Schedule'] as String),
      notes: map['Notes'] as String?,
    );
  }
}

class MedicationSchedule {
  // Id of the linked row in the Reminders table (0 if the JSON is unreadable).
  final int reminderId;

  // "HH:mm", same format as Reminders.ReminderTime.
  final String time;

  // 1 = Monday ... 7 = Sunday, same as ReminderDays.DayOfWeek.
  final List<int> days;

  const MedicationSchedule({
    required this.reminderId,
    required this.time,
    required this.days,
  });

  String toJson() {
    return jsonEncode({'reminderId': reminderId, 'time': time, 'days': days});
  }

  factory MedicationSchedule.fromJson(String value) {
    try {
      final map = jsonDecode(value) as Map<String, dynamic>;

      return MedicationSchedule(
        reminderId: (map['reminderId'] as num?)?.toInt() ?? 0,
        time: map['time'] as String? ?? '',
        days: [
          for (final day in map['days'] as List? ?? const [])
            (day as num).toInt(),
        ],
      );
    } catch (_) {
      return const MedicationSchedule(reminderId: 0, time: '', days: []);
    }
  }

  bool sameAs(MedicationSchedule other) {
    return reminderId == other.reminderId &&
        time == other.time &&
        days.join(',') == other.days.join(',');
  }
}
