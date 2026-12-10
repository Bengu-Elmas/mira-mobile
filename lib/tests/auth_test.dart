
import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../repositories/user_repository.dart';
import '../database/database_helper.dart';

void check(bool condition, String message) {
  if (!condition) {
    throw StateError('TEST FAILED: $message');
  }

  debugPrint('PASS: $message');
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final auth = AuthService.instance;
  final repository = UserRepository();
  final db = await DatabaseHelper.instance.database;

  const testPhone = '+905550000099';

  String result = 'ALL AUTH TESTS PASSED';

  try {
    debugPrint('===== AUTH TEST STARTED =====');

    // Make sure there is no existing account
    if (await repository.getLocalUser() != null) {
      throw StateError('Database already contains a user.');
    }

    await auth.logout();

    // 1. Registration
    await auth.startRegistration(
      fullName: 'Mira Test User',
      gender: 'Female',
      birthDate: '1955-06-15',
      phoneNumber: '0555 000 00 99',
    );

    check(
      !await repository.userExists(testPhone),
      'Registration prepared without saving user',
    );

    // 2. Incorrect OTP
    bool wrongOtpRejected = false;

    try {
      await auth.verifyOtp('000000');
    } on ArgumentError {
      wrongOtpRejected = true;
    }

    check(
      wrongOtpRejected,
      'Incorrect OTP rejected',
    );

    check(
      !await repository.userExists(testPhone),
      'No user created with incorrect OTP',
    );

    // 3. Correct OTP
    final user = await auth.verifyOtp('123456');

    check(
      user.id != null && user.phoneNumber == testPhone,
      'User registered successfully',
    );

    // 4. Default settings
    final settings = await db.query(
      'UserSettings',
      where: 'UserId = ?',
      whereArgs: [user.id],
    );

    check(
      settings.length == 1 &&
          settings.first['FontSize'] == 'Medium',
      'Default user settings created',
    );

    // 5. Session
    check(
      await auth.isLoggedIn(),
      'User session created',
    );

    // 6. Logout
    await auth.logout();

    check(
      !await auth.isLoggedIn(),
      'Logout successful',
    );

    check(
      await repository.userExists(testPhone),
      'Account preserved after logout',
    );

    // 7. Login
    await auth.startLogin('05550000099');

    final loggedInUser =
        await auth.verifyOtp('123456');

    check(
      loggedInUser.id == user.id,
      'Login successful',
    );

    // 8. Current user
    final currentUser = await auth.getCurrentUser();

    check(
      currentUser?.id == user.id,
      'Current user retrieved',
    );

    // 9. Delete test account
    await auth.deleteAccount();

    check(
      !await repository.userExists(testPhone),
      'Account deleted',
    );

    check(
      !await auth.isLoggedIn(),
      'Session cleared after account deletion',
    );

    // 10. Cascade deletion
    final remainingSettings = await db.query(
      'UserSettings',
      where: 'UserId = ?',
      whereArgs: [user.id],
    );

    check(
      remainingSettings.isEmpty,
      'User settings deleted with account',
    );

    debugPrint('===== ALL AUTH TESTS PASSED =====');
  } catch (error) {
    result = 'AUTH TEST FAILED: $error';
    debugPrint(result);
  }

  runApp(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: Text(
            result,
            textAlign: TextAlign.center,
          ),
        ),
      ),
    ),
  );
}
