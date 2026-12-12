import 'package:flutter/widgets.dart';

import '../services/emergency_contact_service.dart';
import '../services/auth_service.dart';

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
    await runEmergencyContactTests();
    result = 'ALL EMERGENCY CONTACT TESTS PASSED ($passedTests)';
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

Future<void> runEmergencyContactTests() async {
  final service = EmergencyContactService.instance;
  final user = await AuthService.instance.getCurrentUser();

  // Keep the user's real contacts so we can put them back at the end.
  final original = await service.getContacts();

  try {
    // TEST 1: Active user
    check(user?.id != null, 'Active user found');

    // TEST 2: Start from an empty list
    await service.saveContacts([]);
    check((await service.getContacts()).isEmpty, 'Contacts cleared');

    // TEST 3: Add contact
    final id = await service.addContact(
      fullName: '  TEST Anna Demir ',
      relationship: 'Daughter',
      phoneNumber: '+90 543 666 76 76',
    );

    check(id > 0, 'Contact created');

    // TEST 4: Read by ID (name trimmed, phone cleaned)
    final contact = await service.getContactById(id);

    check(
      contact != null &&
          contact.fullName == 'TEST Anna Demir' &&
          contact.relationship == 'Daughter' &&
          contact.phoneNumber == '+905436667676' &&
          contact.userId == user?.id,
      'Contact data saved correctly',
    );

    // TEST 5: Invalid phone rejected
    await expectError(
      () => service.addContact(
        fullName: 'TEST Bad Phone',
        relationship: 'Friend',
        phoneNumber: 'abc',
      ),
      'Invalid phone number rejected',
    );

    // TEST 6: Empty name rejected
    await expectError(
      () => service.addContact(
        fullName: '   ',
        relationship: 'Friend',
        phoneNumber: '05437778899',
      ),
      'Empty name rejected',
    );

    // TEST 7: Update contact
    await service.updateContact(
      contactId: id,
      fullName: 'TEST Anna Yilmaz',
      relationship: 'Daughter',
      phoneNumber: '05436667676',
    );

    final updated = await service.getContactById(id);

    check(
      updated != null &&
          updated.fullName == 'TEST Anna Yilmaz' &&
          updated.phoneNumber == '05436667676',
      'Contact updated correctly',
    );

    // TEST 8: Second contact, then the limit of two
    await service.addContact(
      fullName: 'TEST Mehmet Demir',
      relationship: 'Son',
      phoneNumber: '+905437778899',
    );

    await expectError(
      () => service.addContact(
        fullName: 'TEST Third Person',
        relationship: 'Friend',
        phoneNumber: '+905430000000',
      ),
      'Contact limit enforced',
    );

    // TEST 9: List keeps order
    final all = await service.getContacts();

    check(
      all.length == 2 &&
          all[0].fullName == 'TEST Anna Yilmaz' &&
          all[1].fullName == 'TEST Mehmet Demir',
      'Two contacts listed in order',
    );

    // TEST 10: Delete contact
    await service.deleteContact(id);

    check(await service.getContactById(id) == null, 'Contact deleted');

    // TEST 11: Save from the edit form (empty slot is skipped)
    final saved = await service.saveContacts([
      {'name': 'TEST Form One', 'relationship': '', 'phone': '0543 111 22 33'},
      {'name': '', 'relationship': '', 'phone': ''},
    ]);

    check(
      saved.length == 1 &&
          saved.first.fullName == 'TEST Form One' &&
          saved.first.phoneNumber == '05431112233',
      'Edit form contacts saved',
    );
  } finally {
    // Put the user's real contacts back.
    await service.saveContacts([
      for (final c in original)
        {
          'name': c.fullName,
          'relationship': c.relationship,
          'phone': c.phoneNumber,
        },
    ]);
  }
}
