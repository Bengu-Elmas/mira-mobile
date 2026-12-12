import '../models/medical_info.dart';
import '../repositories/medical_info_repository.dart';
import 'auth_service.dart';

class MedicalInfoService {
  MedicalInfoService._();

  static final MedicalInfoService instance = MedicalInfoService._();

  static const int maxNameLength = 100;
  static const int maxDetailsLength = 300;

  final MedicalInfoRepository _repository = MedicalInfoRepository();

  final AuthService _authService = AuthService.instance;

  // GET CURRENT USER ID
  Future<int> _requireUserId() async {
    final user = await _authService.getCurrentUser();

    if (user == null || user.id == null) {
      throw StateError('You must be logged in.');
    }

    return user.id!;
  }

  // GET ALL MEDICAL INFO
  Future<MedicalInfo> getMedicalInfo() async {
    final userId = await _requireUserId();

    return _repository.getMedicalInfo(userId);
  }

  // ADD CONDITION
  Future<int> addCondition(String conditionName, {String? notes}) async {
    final userId = await _requireUserId();

    return _repository.createCondition(
      MedicalCondition(
        userId: userId,
        conditionName: _cleanName(conditionName, 'condition'),
        notes: _cleanNotes(notes),
      ),
    );
  }

  // DELETE CONDITION
  Future<void> deleteCondition(int conditionId) async {
    final userId = await _requireUserId();

    if (await _repository.deleteCondition(conditionId, userId) == 0) {
      throw StateError('Condition not found.');
    }
  }

  // ADD ALLERGY (type is Allergy.drug or Allergy.food)
  Future<int> addAllergy({
    required String allergyType,
    required String allergenName,
    String? notes,
  }) async {
    final userId = await _requireUserId();

    return _repository.createAllergy(
      _buildAllergy(userId, allergyType, allergenName, notes: notes),
    );
  }

  // DELETE ALLERGY
  Future<void> deleteAllergy(int allergyId) async {
    final userId = await _requireUserId();

    if (await _repository.deleteAllergy(allergyId, userId) == 0) {
      throw StateError('Allergy not found.');
    }
  }

  // SAVE EVERYTHING FROM THE EDIT FORM
  // List fields are plain text: "Penicillin, Aspirin" becomes two rows.
  // Commas, semicolons, new lines and "·" all separate items.
  Future<MedicalInfo> saveMedicalInfo({
    required String conditions,
    required String drugAllergies,
    required String foodAllergies,
    required String hearing,
    required String eyesight,
    required String rightEye,
    required String leftEye,
  }) async {
    final userId = await _requireUserId();

    final conditionRows = [
      for (final name in splitList(conditions))
        MedicalCondition(
          userId: userId,
          conditionName: _cleanName(name, 'condition'),
        ),
    ];

    final allergyRows = [
      for (final name in splitList(drugAllergies))
        _buildAllergy(userId, Allergy.drug, name),
      for (final name in splitList(foodAllergies))
        _buildAllergy(userId, Allergy.food, name),
    ];

    final details = MedicalDetails(
      userId: userId,
      hearing: _cleanDetails(hearing, 'hearing'),
      eyesight: _cleanDetails(eyesight, 'eyesight'),
      rightEye: normalizeEyeValue(rightEye),
      leftEye: normalizeEyeValue(leftEye),
    );

    await _repository.replaceMedicalInfo(
      userId,
      conditions: conditionRows,
      allergies: allergyRows,
      details: details,
    );

    return _repository.getMedicalInfo(userId);
  }

  // SPLIT "A, B; C" INTO ["A", "B", "C"] (blanks and repeats removed)
  List<String> splitList(String text) {
    final seen = <String>{};

    return [
      for (final part in text.split(RegExp(r'[,;\n·]')))
        if (part.trim().isNotEmpty && seen.add(part.trim().toLowerCase()))
          part.trim(),
    ];
  }

  // EYE PRESCRIPTION: "-2", "−1.5", "+0.75 D" -> "-2.00", "-1.50", "+0.75"
  // Empty stays empty (the user may not know it).
  String normalizeEyeValue(String value) {
    final text = value
        .trim()
        .replaceAll('−', '-') // the minus sign the form hint shows
        .replaceAll(',', '.')
        .replaceFirst(RegExp(r'\s*[dD]$'), '')
        .replaceAll(' ', '');

    if (text.isEmpty) {
      return '';
    }

    if (!RegExp(r'^[+-]?\d{1,2}(\.\d{1,2})?$').hasMatch(text)) {
      throw ArgumentError('Check the eye prescription, like -2.00.');
    }

    final number = double.parse(text);

    if (number.abs() > 30) {
      throw ArgumentError('Eye prescription must be between -30 and +30.');
    }

    if (number == 0) {
      return '0.00';
    }

    return '${number > 0 ? '+' : ''}${number.toStringAsFixed(2)}';
  }

  // Used by the form to highlight a bad eye value before saving.
  bool isValidEyeValue(String value) {
    try {
      normalizeEyeValue(value);
      return true;
    } on ArgumentError {
      return false;
    }
  }

  // ---------- VALIDATION ----------

  Allergy _buildAllergy(
    int userId,
    String allergyType,
    String allergenName, {
    String? notes,
  }) {
    if (allergyType != Allergy.drug && allergyType != Allergy.food) {
      throw ArgumentError('Allergy type must be Drug or Food.');
    }

    return Allergy(
      userId: userId,
      allergyType: allergyType,
      allergenName: _cleanName(allergenName, 'allergy'),
      notes: _cleanNotes(notes),
    );
  }

  String _cleanName(String value, String label) {
    final name = value.trim();

    if (name.isEmpty) {
      throw ArgumentError('Enter the $label name.');
    }

    if (name.length > maxNameLength) {
      throw ArgumentError('The $label name is too long.');
    }

    return name;
  }

  String _cleanDetails(String value, String label) {
    final text = value.trim();

    if (text.length > maxDetailsLength) {
      throw ArgumentError('The $label details are too long.');
    }

    return text;
  }

  String? _cleanNotes(String? notes) {
    final text = notes?.trim() ?? '';

    return text.isEmpty ? null : text;
  }
}
