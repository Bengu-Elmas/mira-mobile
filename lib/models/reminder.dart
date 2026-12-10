class Reminder {
  final int? id;
  final int userId;
  final int categoryId;
  final String name;
  final String reminderTime;
  final String? description;
  final String? createdAt;
  final String? updatedAt;

  const Reminder({
    this.id,
    required this.userId,
    required this.categoryId,
    required this.name,
    required this.reminderTime,
    this.description,
    this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'Id': id,
      'UserId': userId,
      'CategoryId': categoryId,
      'Name': name,
      'ReminderTime': reminderTime,
      'Description': description,
      if (createdAt != null) 'CreatedAt': createdAt,
      'UpdatedAt': updatedAt,
    };
  }

  factory Reminder.fromMap(Map<String, dynamic> map) {
    return Reminder(
      id: map['Id'] as int?,
      userId: map['UserId'] as int,
      categoryId: map['CategoryId'] as int,
      name: map['Name'] as String,
      reminderTime: map['ReminderTime'] as String,
      description: map['Description'] as String?,
      createdAt: map['CreatedAt'] as String?,
      updatedAt: map['UpdatedAt'] as String?,
    );
  }
}
