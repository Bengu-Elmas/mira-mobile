class Category {
  final int id;
  final String name;

  const Category({required this.id, required this.name});

  Map<String, dynamic> toMap() {
    return {'Id': id, 'Name': name};
  }

  factory Category.fromMap(Map<String, dynamic> map) {
    return Category(id: map['Id'] as int, name: map['Name'] as String);
  }
}
