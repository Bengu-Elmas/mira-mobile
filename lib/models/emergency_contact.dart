class EmergencyContact {
  final int? id;
  final int userId;
  final String fullName;
  final String relationship;
  final String phoneNumber;

  const EmergencyContact({
    this.id,
    required this.userId,
    required this.fullName,
    required this.relationship,
    required this.phoneNumber,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'Id': id,
      'UserId': userId,
      'FullName': fullName,
      'Relationship': relationship,
      'PhoneNumber': phoneNumber,
    };
  }

  factory EmergencyContact.fromMap(Map<String, dynamic> map) {
    return EmergencyContact(
      id: map['Id'] as int?,
      userId: map['UserId'] as int,
      fullName: map['FullName'] as String,
      relationship: map['Relationship'] as String,
      phoneNumber: map['PhoneNumber'] as String,
    );
  }
}
