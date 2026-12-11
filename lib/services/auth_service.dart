
import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;

import 'package:shared_preferences/shared_preferences.dart';

import '../models/user.dart';
import '../repositories/user_repository.dart';
import 'notification_service.dart';
class AuthService {
  static final AuthService instance = AuthService._();

  AuthService._();

  final UserRepository _userRepository = UserRepository();
  final SharedPreferencesAsync _preferences =
      SharedPreferencesAsync();

  static const String _sessionKey = 'current_user_id';
  static const String _demoOtp = '123456';

  User? _pendingRegistration;
  int? _pendingLoginId;

  bool _isVerifying = false;

  
  String normalizePhoneNumber(String phoneNumber) {
    String phone = phoneNumber.replaceAll(
      RegExp(r'[\s()-]'),
      '',
    );

    if (phone.startsWith('0090')) {
      phone = '+${phone.substring(2)}';
    } else if (phone.startsWith('90')) {
      phone = '+$phone';
    } else if (phone.startsWith('0')) {
      phone = '+90${phone.substring(1)}';
    } else if (RegExp(r'^5\d{9}$').hasMatch(phone)) {
      phone = '+90$phone';
    }

    if (!RegExp(r'^\+905\d{9}$').hasMatch(phone)) {
      throw FormatException('Invalid mobile phone number.');
    }

    return phone;
  }

  
  void cancelVerification() {
    _pendingRegistration = null;
    _pendingLoginId = null;
  }

  // Prepare registration
  Future<void> startRegistration({
    required String fullName,
    required String gender,
    required String birthDate,
    required String phoneNumber,
  }) async {
    cancelVerification();

    if (fullName.trim().isEmpty) {
      throw ArgumentError('Full name is required.');
    }

    if (!['Female', 'Male', 'Other'].contains(gender)) {
      throw ArgumentError('Invalid gender.');
    }

    final date = DateTime.tryParse(birthDate);

    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$')
            .hasMatch(birthDate) ||
        date == null ||
        date.toIso8601String().split('T').first !=
            birthDate ||
        date.isAfter(DateTime.now())) {
      throw ArgumentError('Invalid birth date.');
    }

    final normalizedPhone =
        normalizePhoneNumber(phoneNumber);

    final existingUser =
        await _userRepository.getLocalUser();

    if (existingUser != null) {
      throw StateError(
        'An account already exists on this device.',
      );
    }

    _pendingRegistration = User(
      fullName: fullName.trim(),
      gender: gender,
      birthDate: birthDate,
      phoneNumber: normalizedPhone,
    );
  }

  
  Future<void> startLogin(String phoneNumber) async {
    cancelVerification();

    final normalizedPhone =
        normalizePhoneNumber(phoneNumber);

    final user = await _userRepository.getUserByPhone(
      normalizedPhone,
    );

    if (user == null || user.id == null) {
      throw StateError('Account not found.');
    }

    _pendingLoginId = user.id;
  }

  
  Future<User> verifyOtp(String otp) async {
    if (_isVerifying) {
      throw StateError('Verification is in progress.');
    }

    if (_pendingRegistration == null &&
        _pendingLoginId == null) {
      throw StateError('No pending verification.');
    }

    if (otp.trim() != _demoOtp) {
      throw ArgumentError('Incorrect verification code.');
    }

    _isVerifying = true;

    try {
      int userId;

      if (_pendingRegistration != null) {
        userId = await _userRepository.createUser(
          _pendingRegistration!,
        );

        _pendingRegistration = null;
        _pendingLoginId = userId;
      } else {
        userId = _pendingLoginId!;
      }

      final user =
          await _userRepository.getUserById(userId);

      if (user == null) {
        cancelVerification();
        throw StateError('User not found.');
      }

      await _preferences.setInt(_sessionKey, userId);

      cancelVerification();

      return user;
    } finally {
      _isVerifying = false;
    }
  }

  
  Future<User?> getCurrentUser() async {
    final userId =
        await _preferences.getInt(_sessionKey);

    if (userId == null) {
      return null;
    }

    final user =
        await _userRepository.getUserById(userId);

    if (user == null) {
      await _preferences.remove(_sessionKey);
    }

    return user;
  }

 
  Future<bool> isLoggedIn() async {
    final user = await getCurrentUser();

    return user != null;
  }

 
  Future<void> logout() async {
    cancelVerification();

    await _preferences.remove(_sessionKey);
  }

  
    // DELETE ACCOUNT AND CANCEL NOTIFICATIONS
  Future<void> deleteAccount() async {
    final user = await getCurrentUser();

    if (user == null || user.id == null) {
      throw StateError('No active user session.');
    }

    if (!kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android) {
      await NotificationService.instance
          .cancelAllNotifications();
    }

    final deletedRows =
        await _userRepository.deleteUser(user.id!);

    if (deletedRows != 1) {
      throw StateError('Account could not be deleted.');
    }

    await logout();
  }
}
