class User {
  final int? id;
  final String fullName;
  final String gender;
  final String birthDate;
  final String phoneNumber;
  final String? address;
  final String? createdAt;

  
  User({
    this.id,
    required this.fullName,
    required this.gender,
    required this.birthDate,
    required this.phoneNumber,
    this.address,
    this.createdAt,
  });

  
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'Id': id,
      'FullName': fullName,
      'Gender': gender,
      'BirthDate': birthDate,
      'PhoneNumber': phoneNumber,
      'Address': address,
      if (createdAt != null) 'CreatedAt': createdAt,
    };
  }

  
  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['Id'] as int?,
      fullName: map['FullName'] as String,
      gender: map['Gender'] as String,
      birthDate: map['BirthDate'] as String,
      phoneNumber: map['PhoneNumber'] as String,
      address: map['Address'] as String?,
      createdAt: map['CreatedAt'] as String?,
    );
  }
}