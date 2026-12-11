import 'dart:convert';

// One row of the MedicalConditions table.
class MedicalCondition {
  final int? id;
  final int userId;
  final String conditionName;
  final String? notes;

  const MedicalCondition({
    this.id,
    required this.userId,
    required this.conditionName,
    this.notes,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'Id': id,
      'UserId': userId,
      'ConditionName': conditionName,
      'Notes': notes,
    };
  }

  factory MedicalCondition.fromMap(Map<String, dynamic> map) {
    return MedicalCondition(
      id: map['Id'] as int?,
      userId: map['UserId'] as int,
      conditionName: map['ConditionName'] as String,
      notes: map['Notes'] as String?,
    );
  }
}

// One row of the Allergies table. Type is 'Drug' or 'Food'.
class Allergy {
  static const String drug = 'Drug';
  static const String food = 'Food';

  final int? id;
  final int userId;
  final String allergyType;
  final String allergenName;
  final String? notes;

  const Allergy({
    this.id,
    required this.userId,
    required this.allergyType,
    required this.allergenName,
    this.notes,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'Id': id,
      'UserId': userId,
      'AllergyType': allergyType,
      'AllergenName': allergenName,
      'Notes': notes,
    };
  }

  factory Allergy.fromMap(Map<String, dynamic> map) {
    return Allergy(
      id: map['Id'] as int?,
      userId: map['UserId'] as int,
      allergyType: map['AllergyType'] as String,
      allergenName: map['AllergenName'] as String,
      notes: map['Notes'] as String?,
    );
  }
}

// The single MedicalDetails row for a user (hearing and eyesight).
//
// The table has one EyesightDetails column, but the screen has three
// eyesight fields. To avoid changing the shared database schema, they are
// stored together as JSON: {"summary": ..., "rightEye": ..., "leftEye": ...}.
// Plain text in that column (no JSON) is read as the summary.
class MedicalDetails {
  final int userId;
  final String hearing;
  final String eyesight;
  final String rightEye;
  final String leftEye;

  const MedicalDetails({
    required this.userId,
    this.hearing = '',
    this.eyesight = '',
    this.rightEye = '',
    this.leftEye = '',
  });

  bool get isEmpty =>
      hearing.isEmpty && eyesight.isEmpty && rightEye.isEmpty && leftEye.isEmpty;

  Map<String, dynamic> toMap() {
    final hasEyesight =
        eyesight.isNotEmpty || rightEye.isNotEmpty || leftEye.isNotEmpty;

    return {
      'UserId': userId,
      'HearingDetails': hearing.isEmpty ? null : hearing,
      'EyesightDetails': hasEyesight
          ? jsonEncode({
              'summary': eyesight,
              'rightEye': rightEye,
              'leftEye': leftEye,
            })
          : null,
    };
  }

  factory MedicalDetails.fromMap(Map<String, dynamic> map) {
    final raw = (map['EyesightDetails'] as String?) ?? '';

    var eyesight = raw;
    var rightEye = '';
    var leftEye = '';

    if (raw.startsWith('{')) {
      try {
        final json = jsonDecode(raw) as Map<String, dynamic>;
        eyesight = (json['summary'] as String?) ?? '';
        rightEye = (json['rightEye'] as String?) ?? '';
        leftEye = (json['leftEye'] as String?) ?? '';
      } on FormatException {
        // Not our JSON: keep the raw text as the summary.
      }
    }

    return MedicalDetails(
      userId: map['UserId'] as int,
      hearing: (map['HearingDetails'] as String?) ?? '',
      eyesight: eyesight,
      rightEye: rightEye,
      leftEye: leftEye,
    );
  }
}

// Everything on the "Medical history" card, loaded together.
class MedicalInfo {
  final List<MedicalCondition> conditions;
  final List<Allergy> allergies;
  final MedicalDetails details;

  const MedicalInfo({
    required this.conditions,
    required this.allergies,
    required this.details,
  });

  List<Allergy> get drugAllergies =>
      allergies.where((a) => a.allergyType == Allergy.drug).toList();

  List<Allergy> get foodAllergies =>
      allergies.where((a) => a.allergyType == Allergy.food).toList();

  // Text shown on the screen, e.g. "Alzheimer's disease, Hypertension".
  String get conditionsText =>
      conditions.map((c) => c.conditionName).join(', ');

  String get drugAllergyText =>
      drugAllergies.map((a) => a.allergenName).join(', ');

  String get foodAllergyText =>
      foodAllergies.map((a) => a.allergenName).join(', ');
}
