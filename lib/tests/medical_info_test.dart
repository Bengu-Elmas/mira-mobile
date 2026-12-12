import 'package:flutter/widgets.dart';

import '../models/medical_info.dart';
import '../services/auth_service.dart';
import '../services/medical_info_service.dart';

int passedTests = 0;

void check(bool condition, String message) {
  if (!condition) {
    throw StateError('FAILED: $message');
  }

  passedTests++;
  debugPrint('PASS $passedTests: $message');
}

Future<void> expectError(
  Future<void> Function() action,
  String message,
) async {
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
    await runMedicalInfoTests();
    result = 'ALL MEDICAL INFO TESTS PASSED ($passedTests)';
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

Future<void> _saveFromInfo(MedicalInfoService service, MedicalInfo info) {
  return service.saveMedicalInfo(
    conditions: info.conditionsText,
    drugAllergies: info.drugAllergyText,
    foodAllergies: info.foodAllergyText,
    hearing: info.details.hearing,
    eyesight: info.details.eyesight,
    rightEye: info.details.rightEye,
    leftEye: info.details.leftEye,
  );
}

Future<void> runMedicalInfoTests() async {
  final service = MedicalInfoService.instance;
  final user = await AuthService.instance.getCurrentUser();

  // TEST 1: Active user
  check(user?.id != null, 'Active user found');

  // Keep the user's real medical info so we can put it back at the end.
  final original = await service.getMedicalInfo();

  try {
    // TEST 2: Start empty
    final empty = await service.saveMedicalInfo(
      conditions: '',
      drugAllergies: '',
      foodAllergies: '',
      hearing: '',
      eyesight: '',
      rightEye: '',
      leftEye: '',
    );

    check(
      empty.conditions.isEmpty &&
          empty.allergies.isEmpty &&
          empty.details.isEmpty,
      'Medical info cleared',
    );

    // TEST 3: Save from the edit form
    final saved = await service.saveMedicalInfo(
      conditions: "TEST Alzheimer's disease, TEST Hypertension",
      drugAllergies: 'TEST Penicillin; TEST Aspirin',
      foodAllergies: ' TEST Peanuts ',
      hearing: 'Moderate, both ears',
      eyesight: 'Nearsighted (myopia)',
      rightEye: '−2',
      leftEye: '-1.75 D',
    );

    check(
      saved.conditions.length == 2 &&
          saved.conditionsText == "TEST Alzheimer's disease, TEST Hypertension",
      'Conditions split into two rows',
    );

    // TEST 4: Allergies split by type
    check(
      saved.drugAllergies.length == 2 &&
          saved.foodAllergies.length == 1 &&
          saved.foodAllergyText == 'TEST Peanuts',
      'Drug and food allergies saved',
    );

    // TEST 5: Hearing and eyesight saved, eye values cleaned
    check(
      saved.details.hearing == 'Moderate, both ears' &&
          saved.details.eyesight == 'Nearsighted (myopia)' &&
          saved.details.rightEye == '-2.00' &&
          saved.details.leftEye == '-1.75',
      'Hearing and eyesight saved',
    );

    // TEST 6: Data is read back the same from the database
    final reloaded = await service.getMedicalInfo();

    check(
      reloaded.conditionsText == saved.conditionsText &&
          reloaded.drugAllergyText == 'TEST Penicillin, TEST Aspirin' &&
          reloaded.details.rightEye == '-2.00' &&
          reloaded.conditions.every((c) => c.userId == user?.id),
      'Medical info reloaded correctly',
    );

    // TEST 7: Bad eye value rejected, nothing changed
    await expectError(
      () => service.saveMedicalInfo(
        conditions: '',
        drugAllergies: '',
        foodAllergies: '',
        hearing: '',
        eyesight: '',
        rightEye: 'abc',
        leftEye: '',
      ),
      'Invalid eye value rejected',
    );

    check(
      (await service.getMedicalInfo()).conditions.length == 2,
      'Failed save did not delete data',
    );

    // TEST 8: Add and delete a single condition
    final conditionId = await service.addCondition('TEST Diabetes');
    var info = await service.getMedicalInfo();

    check(info.conditions.length == 3, 'Condition added');

    await service.deleteCondition(conditionId);
    info = await service.getMedicalInfo();

    check(info.conditions.length == 2, 'Condition deleted');

    // TEST 9: Add and delete a single allergy
    final allergyId = await service.addAllergy(
      allergyType: Allergy.food,
      allergenName: 'TEST Shellfish',
    );
    info = await service.getMedicalInfo();

    check(info.foodAllergies.length == 2, 'Allergy added');

    await service.deleteAllergy(allergyId);
    info = await service.getMedicalInfo();

    check(info.foodAllergies.length == 1, 'Allergy deleted');

    // TEST 10: Bad input rejected
    await expectError(
      () => service.addAllergy(allergyType: 'Pollen', allergenName: 'Grass'),
      'Unknown allergy type rejected',
    );

    await expectError(
      () => service.addCondition('   '),
      'Empty condition rejected',
    );

    // TEST 11: Repeated items are saved once
    final dedup = await service.saveMedicalInfo(
      conditions: 'TEST Asthma, test asthma',
      drugAllergies: '',
      foodAllergies: '',
      hearing: '',
      eyesight: '',
      rightEye: '+0.5',
      leftEye: '0',
    );

    check(
      dedup.conditions.length == 1 &&
          dedup.details.rightEye == '+0.50' &&
          dedup.details.leftEye == '0.00',
      'Repeats removed and eye values formatted',
    );
  } finally {
    // Put the user's real medical info back.
    await _saveFromInfo(service, original);
  }
}
