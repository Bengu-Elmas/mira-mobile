import '../models/user.dart';
import '../repositories/user_repository.dart';

class MyInfoService {
  final UserRepository _users = UserRepository();

  Future<User> loadPersonalInfo() async {
    final user = await _users.getLocalUser();
    if (user == null) throw StateError('No registered user on this device.');
    return user;
  }

  Future<User> savePersonalInfo({
    required User currentUser,
    required String fullName,
    required String gender,
    required DateTime birthDate,
    required String address,
  }) async {
    final name = fullName.trim();
    final cleanAddress = address.trim();
    if (name.isEmpty) throw ArgumentError('Enter your name.');
    if (!const {'Female', 'Male', 'Other'}.contains(gender)) {
      throw ArgumentError('Select a valid gender.');
    }
    final date = DateTime(birthDate.year, birthDate.month, birthDate.day);
    if (date.isAfter(DateTime.now())) {
      throw ArgumentError('Birth date cannot be in the future.');
    }

    final updatedUser = User(
      id: currentUser.id,
      fullName: name,
      gender: gender,
      birthDate: date.toIso8601String().split('T').first,
      phoneNumber: currentUser.phoneNumber,
      address: cleanAddress.isEmpty ? null : cleanAddress,
      createdAt: currentUser.createdAt,
    );
    if (await _users.updateUser(updatedUser) != 1) {
      throw StateError('Personal information could not be saved.');
    }
    return updatedUser;
  }
}
