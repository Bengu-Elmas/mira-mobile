import '../models/emergency_contact.dart';
import '../repositories/emergency_contact_repository.dart';
import 'auth_service.dart';

class EmergencyContactService {
  EmergencyContactService._();

  static final EmergencyContactService instance = EmergencyContactService._();

  // The My Information screen has room for two contacts.
  static const int maxContacts = 2;

  final EmergencyContactRepository _repository = EmergencyContactRepository();

  final AuthService _authService = AuthService.instance;

  // GET CURRENT USER ID
  Future<int> _requireUserId() async {
    final user = await _authService.getCurrentUser();

    if (user == null || user.id == null) {
      throw StateError('You must be logged in.');
    }

    return user.id!;
  }

  // GET ALL CONTACTS
  Future<List<EmergencyContact>> getContacts() async {
    final userId = await _requireUserId();

    return _repository.getContacts(userId);
  }

  // GET CONTACT BY ID
  Future<EmergencyContact?> getContactById(int contactId) async {
    final userId = await _requireUserId();

    return _repository.getContactById(contactId, userId);
  }

  // ADD CONTACT
  Future<int> addContact({
    required String fullName,
    required String relationship,
    required String phoneNumber,
  }) async {
    final userId = await _requireUserId();

    final existing = await _repository.getContacts(userId);

    if (existing.length >= maxContacts) {
      throw StateError('You can save up to $maxContacts contacts.');
    }

    return _repository.createContact(
      _buildContact(
        userId: userId,
        fullName: fullName,
        relationship: relationship,
        phoneNumber: phoneNumber,
      ),
    );
  }

  // UPDATE CONTACT
  Future<void> updateContact({
    required int contactId,
    required String fullName,
    required String relationship,
    required String phoneNumber,
  }) async {
    final userId = await _requireUserId();

    final updatedRows = await _repository.updateContact(
      _buildContact(
        id: contactId,
        userId: userId,
        fullName: fullName,
        relationship: relationship,
        phoneNumber: phoneNumber,
      ),
    );

    if (updatedRows == 0) {
      throw StateError('Contact not found.');
    }
  }

  // DELETE CONTACT
  Future<void> deleteContact(int contactId) async {
    final userId = await _requireUserId();

    final deletedRows = await _repository.deleteContact(contactId, userId);

    if (deletedRows == 0) {
      throw StateError('Contact not found.');
    }
  }

  // SAVE ALL CONTACTS FROM THE EDIT FORM
  // Each entry is {'name': ..., 'relationship': ..., 'phone': ...}.
  // Empty entries are skipped, so clearing a contact in the form deletes it.
  Future<List<EmergencyContact>> saveContacts(
    List<Map<String, String>> entries,
  ) async {
    final userId = await _requireUserId();

    final filled = entries.where(
      (e) => [e['name'], e['relationship'], e['phone']]
          .any((value) => (value ?? '').trim().isNotEmpty),
    );

    final contacts = [
      for (final entry in filled)
        _buildContact(
          userId: userId,
          fullName: entry['name'] ?? '',
          relationship: entry['relationship'] ?? '',
          phoneNumber: entry['phone'] ?? '',
        ),
    ];

    if (contacts.length > maxContacts) {
      throw ArgumentError('You can save up to $maxContacts contacts.');
    }

    await _repository.replaceContacts(userId, contacts);

    return _repository.getContacts(userId);
  }

  // CLEAN PHONE NUMBER: keep digits and a leading +
  String normalizePhoneNumber(String phoneNumber) {
    final phone = phoneNumber.trim().replaceAll(RegExp(r'[\s()-]'), '');

    if (!RegExp(r'^\+?[0-9]{7,15}$').hasMatch(phone)) {
      throw ArgumentError('Check the phone number.');
    }

    return phone;
  }

  // VALIDATE AND BUILD
  EmergencyContact _buildContact({
    int? id,
    required int userId,
    required String fullName,
    required String relationship,
    required String phoneNumber,
  }) {
    final name = fullName.trim();

    if (name.isEmpty) {
      throw ArgumentError('Enter the contact name.');
    }

    return EmergencyContact(
      id: id,
      userId: userId,
      fullName: name,
      relationship: relationship.trim(),
      phoneNumber: normalizePhoneNumber(phoneNumber),
    );
  }
}
