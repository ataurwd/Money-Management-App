class PersonModel {
  final String id;
  final String name;
  final String? phoneNumber;
  final String? note;
  final int createdAt;
  final int updatedAt;

  const PersonModel({
    required this.id,
    required this.name,
    this.phoneNumber,
    this.note,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone_number': phoneNumber,
      'note': note,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory PersonModel.fromMap(Map<String, dynamic> map) {
    return PersonModel(
      id: map['id'] as String,
      name: map['name'] as String,
      phoneNumber: map['phone_number'] as String?,
      note: map['note'] as String?,
      createdAt: map['created_at'] as int,
      updatedAt: map['updated_at'] as int,
    );
  }

  PersonModel copyWith({
    String? id,
    String? name,
    String? phoneNumber,
    String? note,
    int? createdAt,
    int? updatedAt,
  }) {
    return PersonModel(
      id: id ?? this.id,
      name: name ?? this.name,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
