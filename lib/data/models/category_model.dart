class CategoryModel {
  final String id;
  final String name;
  final String type; // 'expense' or 'income'
  final String iconName;
  final String colorHex;
  final bool isDefault;
  final int createdAt;

  const CategoryModel({
    required this.id,
    required this.name,
    required this.type,
    required this.iconName,
    required this.colorHex,
    this.isDefault = false,
    required this.createdAt,
  });

  bool get isExpense => type == 'expense';
  bool get isIncome => type == 'income';

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'icon_name': iconName,
      'color_hex': colorHex,
      'is_default': isDefault ? 1 : 0,
      'created_at': createdAt,
    };
  }

  factory CategoryModel.fromMap(Map<String, dynamic> map) {
    return CategoryModel(
      id: map['id'] as String,
      name: map['name'] as String,
      type: map['type'] as String,
      iconName: map['icon_name'] as String,
      colorHex: map['color_hex'] as String,
      isDefault: (map['is_default'] as int? ?? 0) == 1,
      createdAt: map['created_at'] as int,
    );
  }

  CategoryModel copyWith({
    String? id,
    String? name,
    String? type,
    String? iconName,
    String? colorHex,
    bool? isDefault,
    int? createdAt,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      iconName: iconName ?? this.iconName,
      colorHex: colorHex ?? this.colorHex,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
